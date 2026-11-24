/// The active-run surface — the ONLY place measured distance/pace/elapsed are
/// shown (Law 2). A live breadcrumb over the map, driven by the run machine.

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../domain/geo.dart';
import '../logic/run_stats.dart';
import '../state/run.dart';
import '../theme/tokens.dart';
import 'components.dart';
import 'ghost_map.dart';

const LngLat _prague = LngLat(14.42, 50.08);

class RunScreen extends StatefulWidget {
  const RunScreen({super.key, required this.run});
  final RunController run;

  @override
  State<RunScreen> createState() => _RunScreenState();
}

class _RunScreenState extends State<RunScreen> {
  final MapController _mapController = MapController();

  @override
  Widget build(BuildContext context) {
    final p = ghostPalette(context);
    return AnimatedBuilder(
      animation: widget.run,
      builder: (context, _) {
        final s = widget.run.state;
        final stats = widget.run.stats;
        final fixes = s.fixes.map((f) => f.position).toList();
        final showing = fixes.length >= 2 ? fixes : <LngLat>[];
        final isRunning = s.status == RunStatus.running;
        final isPaused = s.status == RunStatus.paused;
        final isStopped = s.status == RunStatus.stopped;
        final idle = s.status == RunStatus.idle;

        return Scaffold(
          backgroundColor: p.ink,
          body: Stack(
            children: [
              GhostMap(
                controller: _mapController,
                coordinates: showing,
                fallbackCenter: _prague,
                fitSignal: fixes.length ~/ 5,
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  margin: const EdgeInsets.all(GhostSpace.lg),
                  padding: const EdgeInsets.all(GhostSpace.lg),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(GhostRadius.sheet),
                    border: Border.all(color: p.hairline),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _Metric(
                            label: 'Distance',
                            value: (stats.distanceMeters / 1000).toStringAsFixed(2),
                            unit: 'km',
                            large: true,
                          ),
                          _Metric(
                            label: 'Elapsed',
                            value: formatClock(stats.elapsedSeconds),
                            unit: '',
                          ),
                        ],
                      ),
                      const SizedBox(height: GhostSpace.lg),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _Metric(
                            label: 'Current pace',
                            value: formatPace(stats.currentPaceMinPerKm),
                            unit: '',
                            accent: true,
                          ),
                          _Metric(
                            label: 'Avg pace',
                            value: formatPace(stats.averagePaceMinPerKm),
                            unit: '',
                          ),
                        ],
                      ),
                      const SizedBox(height: GhostSpace.lg),
                      Row(
                        children: [
                          if (idle)
                            Expanded(
                              child: GhostButton(
                                label: 'Start run',
                                variant: GhostButtonVariant.primary,
                                onPressed: () => widget.run.start(),
                              ),
                            ),
                          if (isRunning) ...[
                            Expanded(
                              child: GhostButton(
                                label: 'Pause',
                                variant: GhostButtonVariant.primary,
                                onPressed: widget.run.pause,
                              ),
                            ),
                            const SizedBox(width: GhostSpace.sm),
                            Expanded(
                              child: GhostButton(
                                label: 'Stop',
                                onPressed: widget.run.stop,
                              ),
                            ),
                          ],
                          if (isPaused) ...[
                            Expanded(
                              child: GhostButton(
                                label: 'Resume',
                                variant: GhostButtonVariant.primary,
                                onPressed: widget.run.resume,
                              ),
                            ),
                            const SizedBox(width: GhostSpace.sm),
                            Expanded(
                              child: GhostButton(
                                label: 'Stop',
                                onPressed: widget.run.stop,
                              ),
                            ),
                          ],
                          if (isStopped)
                            Expanded(
                              child: GhostButton(
                                label: 'Done',
                                variant: GhostButtonVariant.primary,
                                onPressed: widget.run.reset,
                              ),
                            ),
                        ],
                      ),
                    ],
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

class _Metric extends StatelessWidget {
  const _Metric({
    required this.label,
    required this.value,
    required this.unit,
    this.large = false,
    this.accent = false,
  });

  final String label;
  final String value;
  final String unit;
  final bool large;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final p = ghostPalette(context);
    return Column(
      crossAxisAlignment:
          accent ? CrossAxisAlignment.start : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: GhostFont.caption, color: p.muted),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: large ? 32 : 22,
                fontWeight: FontWeight.w900,
                color: accent ? p.line : p.text,
              ),
            ),
            if (unit.isNotEmpty) ...[
              const SizedBox(width: GhostSpace.xs),
              Text(
                unit,
                style: TextStyle(
                  fontSize: GhostFont.body,
                  color: p.muted,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
