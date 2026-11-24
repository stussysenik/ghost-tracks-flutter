/// Discover surface — the home screen. Full-bleed map, discrete bottom dock,
/// shape-first chrome. No distance/time/pace in the generator (Law 2); the
/// honest grading badges are the one exception.

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:url_launcher/url_launcher.dart';

import '../domain/geo.dart';
import '../domain/neighborhoods.dart';
import '../domain/route.dart';
import '../logic/geo_math.dart';
import '../logic/grading.dart';
import '../services/contracts.dart';
import '../state/credits.dart';
import '../state/drawing.dart';
import '../state/generation.dart';
import '../state/location.dart';
import '../state/library.dart';
import '../theme/tokens.dart';
import 'components.dart';
import 'drawing_overlay.dart';
import 'ghost_map.dart';

const LngLat _prague = LngLat(14.42, 50.08);

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({
    super.key,
    required this.generation,
    required this.library,
    required this.credits,
    required this.drawing,
    required this.location,
    required this.gpx,
  });

  final GenerationController generation;
  final LibraryController library;
  final CreditsController credits;
  final DrawingController drawing;
  final LocationController location;
  final GpxService gpx;

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final MapController _mapController = MapController();
  final GlobalKey<DrawingOverlayState> _overlayKey = GlobalKey();
  final TextEditingController _prompt = TextEditingController();
  final TextEditingController _place = TextEditingController();

  int _fitSignal = 0;
  bool _placeBusy = false;
  bool _exporting = false;
  bool _showBuyCredits = false;
  List<LngLat> _drawingCoords = [];

  @override
  void initState() {
    super.initState();
    widget.generation.addListener(_onGenerationChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.generation.state.mode == GenMode.generate &&
          widget.generation.state.neighborhoodSlug == null) {
        widget.generation.selectNeighborhood(demoNeighborhoods.first.slug);
      }
    });
  }

  void _onGenerationChanged() {
    if (widget.generation.state.mode != GenMode.draw &&
        widget.drawing.state.points.isNotEmpty) {
      widget.drawing.reset();
      _overlayKey.currentState?.clear();
      _drawingCoords = [];
    }
  }

  @override
  void dispose() {
    widget.generation.removeListener(_onGenerationChanged);
    _prompt.dispose();
    _place.dispose();
    super.dispose();
  }

  Future<void> _searchPlace() async {
    setState(() => _placeBusy = true);
    try {
      await widget.generation.searchNeighborhood(_place.text);
    } finally {
      _place.clear();
      if (mounted) setState(() => _placeBusy = false);
    }
  }

  Future<void> _export(GhostRoute route) async {
    final ok = await widget.credits.consume();
    if (!ok) {
      if (mounted) setState(() => _showBuyCredits = true);
      return;
    }
    setState(() => _exporting = true);
    try {
      await widget.gpx.export(route);
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _buyCredits() async {
    final url = await widget.credits.buyCredits();
    if (!mounted) return;
    setState(() => _showBuyCredits = false);
    if (url.isNotEmpty) await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final p = ghostPalette(context);
    final center = widget.location.state.position ?? _prague;
    final gen = widget.generation.state;

    return AnimatedBuilder(
      animation: Listenable.merge([
        widget.generation,
        widget.drawing,
        widget.credits,
        widget.location,
      ]),
      builder: (context, _) {
        final route = widget.drawing.state.route ?? gen.route;
        final busy = gen.status == GenStatus.generating;
        final grades = route == null
            ? null
            : gradeRoute(
                isLoop: route.grading.isLoop,
                shapeIsClosed: route.grading.shapeIsClosed,
                distanceKm: route.grading.distanceKm,
                targetKm: route.grading.targetDistanceKm,
                bestEffort: route.grading.bestEffort,
                repeatRatio: route.grading.repeatRatio,
              );

        return Scaffold(
          backgroundColor: p.ink,
          body: Stack(
            children: [
              GhostMap(
                controller: _mapController,
                coordinates: route?.coordinates ?? _drawingCoords,
                fallbackCenter: center,
                fitSignal: _fitSignal,
              ),
              if (gen.mode == GenMode.draw)
                DrawingOverlay(
                  key: _overlayKey,
                  active: true,
                  score: widget.drawing.score,
                  mapController: _mapController,
                  onStart: widget.drawing.start,
                  onPoint: widget.drawing.addPoint,
                  onCoordinate: (ll) {
                    setState(() => _drawingCoords = [..._drawingCoords, ll]);
                  },
                  onEnd: () {},
                ),
              Align(
                alignment: Alignment.bottomCenter,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(context).size.height * 0.66,
                  ),
                  child: Container(
                    width: double.infinity,
                    padding: EdgeInsets.only(
                      left: GhostSpace.lg,
                      right: GhostSpace.lg,
                      top: GhostSpace.lg,
                      bottom: MediaQuery.of(context).padding.bottom + GhostSpace.lg,
                    ),
                    decoration: BoxDecoration(
                      color: p.surface,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(GhostRadius.sheet),
                      ),
                      border: Border(top: BorderSide(color: p.hairline)),
                    ),
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ModeSwitcher(
                            mode: gen.mode,
                            onChange: widget.generation.setMode,
                          ),
                          const SizedBox(height: GhostSpace.lg),
                          if (gen.mode == GenMode.generate) ...[
                            const SectionLabel('Sport'),
                            const SizedBox(height: GhostSpace.sm),
                            SportPicker(
                              selected: gen.sport,
                              onSelect: widget.generation.selectSport,
                            ),
                            const SizedBox(height: GhostSpace.md),
                            const SectionLabel('Anywhere on Earth'),
                            const SizedBox(height: GhostSpace.sm),
                            Row(
                              children: [
                                Expanded(
                                  child: GhostTextField(
                                    controller: _place,
                                    hint: 'Search a city or neighborhood',
                                    onSubmitted: _placeBusy ? null : _searchPlace,
                                  ),
                                ),
                                const SizedBox(width: GhostSpace.sm),
                                GhostButton(
                                  label: _placeBusy ? '…' : 'Find',
                                  compact: true,
                                  onPressed: _placeBusy ? null : _searchPlace,
                                ),
                              ],
                            ),
                            const SizedBox(height: GhostSpace.md),
                            const SectionLabel('Nearby'),
                            const SizedBox(height: GhostSpace.sm),
                            NeighborhoodPicker(
                              neighborhoods: gen.places,
                              selected: gen.neighborhoodSlug,
                              onSelect: widget.generation.selectNeighborhood,
                            ),
                            const SizedBox(height: GhostSpace.md),
                            GhostButton(
                              label: busy ? 'Summoning…' : 'Summon a ghost route',
                              variant: GhostButtonVariant.primary,
                              enabled: widget.generation.canStart && !busy,
                              onPressed: () => widget.generation.run(),
                            ),
                          ] else if (gen.mode == GenMode.describe) ...[
                            const SectionLabel('Describe your ghost'),
                            const SizedBox(height: GhostSpace.sm),
                            GhostTextField(
                              controller: _prompt,
                              hint: 'e.g. a fox, a paper crane…',
                              enabled: !busy,
                              onSubmitted: busy ? null : () => widget.generation.run(prompt: _prompt.text),
                            ),
                            const SizedBox(height: GhostSpace.md),
                            GhostButton(
                              label: busy ? 'Summoning…' : 'Describe and summon',
                              variant: GhostButtonVariant.primary,
                              enabled: !busy,
                              onPressed: () => widget.generation.run(prompt: _prompt.text),
                            ),
                          ] else ...[
                            const SectionLabel('Draw your ghost'),
                            const SizedBox(height: GhostSpace.sm),
                            Text(
                              'Trace a shape on the map. The live grade updates as you draw.',
                              style: TextStyle(
                                fontSize: GhostFont.caption,
                                color: p.muted,
                              ),
                            ),
                            const SizedBox(height: GhostSpace.md),
                            DrawPanel(
                              canCommit: widget.drawing.canCommit,
                              committed: widget.drawing.state.status == DrawStatus.committed,
                              onUndo: () {
                                widget.drawing.undo();
                                if (_drawingCoords.isNotEmpty) {
                                  setState(() => _drawingCoords
                                      .sublist(0, _drawingCoords.length - 1));
                                }
                              },
                              onClear: () {
                                widget.drawing.reset();
                                _overlayKey.currentState?.clear();
                                setState(() => _drawingCoords = []);
                              },
                              onCommit: () {
                                final coords = _drawingCoords.length >= 2
                                    ? _drawingCoords
                                    : [center, center];
                                widget.drawing.commit(
                                  padBbox(bboxOf(coords)),
                                  DrawMeta(
                                    name: 'My drawing',
                                    emoji: '✏️',
                                    neighborhoodSlug:
                                        gen.neighborhoodSlug ?? 'demo',
                                  ),
                                );
                                setState(() => _drawingCoords = []);
                              },
                            ),
                          ],
                          if (busy) ...[
                            const SizedBox(height: GhostSpace.md),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: p.line,
                                  ),
                                ),
                                const SizedBox(width: GhostSpace.sm),
                                Text(
                                  'Tracing streets…',
                                  style: TextStyle(
                                    fontSize: GhostFont.caption,
                                    color: p.muted,
                                  ),
                                ),
                              ],
                            ),
                          ],
                          if (gen.status == GenStatus.failure) ...[
                            const SizedBox(height: GhostSpace.sm),
                            Text(
                              'Couldn’t draw that one. Try again.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: GhostFont.caption,
                                color: p.danger,
                              ),
                            ),
                          ],
                          if (route != null && grades != null) ...[
                            const SizedBox(height: GhostSpace.lg),
                            const Divider(height: 1),
                            const SizedBox(height: GhostSpace.md),
                            Grades(grades: grades),
                            const SizedBox(height: GhostSpace.md),
                            RouteActionBar(
                              name: route.idea.name,
                              emoji: route.idea.emoji,
                              busy: busy || _exporting,
                              trailing: widget.credits.licensed
                                  ? CreditIndicator(
                                      remaining: widget.credits.remaining)
                                  : null,
                              onRegenerate: () => widget.generation.run(
                                prompt: _prompt.text,
                              ),
                              onSave: () => widget.library.save(route),
                              onExport: () => _export(route),
                              onRefit: () =>
                                  setState(() => _fitSignal++),
                            ),
                            if (_showBuyCredits) ...[
                              const SizedBox(height: GhostSpace.md),
                              BuyCreditsPrompt(
                                busy: _exporting,
                                onBuy: _buyCredits,
                                onDismiss: () =>
                                    setState(() => _showBuyCredits = false),
                              ),
                            ],
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
