/// Local-first route library — anonymous device id, offline from day one.

import 'package:flutter/material.dart';

import '../domain/route.dart';
import '../services/contracts.dart';
import '../state/library.dart';
import '../theme/tokens.dart';
import 'components.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({
    super.key,
    required this.library,
    required this.gpx,
  });

  final LibraryController library;
  final GpxService gpx;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  @override
  Widget build(BuildContext context) {
    final p = ghostPalette(context);
    return AnimatedBuilder(
      animation: widget.library,
      builder: (context, _) => Scaffold(
        backgroundColor: p.ink,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: GhostSpace.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: GhostSpace.md),
                Text(
                  'Your Ghosts',
                  style: TextStyle(
                    fontSize: GhostFont.hero,
                    fontWeight: FontWeight.w900,
                    color: p.text,
                  ),
                ),
                const SizedBox(height: GhostSpace.md),
                if (!widget.library.isLoading && widget.library.routes.isEmpty)
                  Expanded(
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('👻', style: TextStyle(fontSize: 40)),
                          const SizedBox(height: GhostSpace.sm),
                          Text(
                            'No saved routes yet.',
                            style: TextStyle(
                              fontSize: GhostFont.body,
                              color: p.muted,
                            ),
                          ),
                          Text(
                            'Summon one in Discover, then tap Save.',
                            style: TextStyle(
                              fontSize: GhostFont.caption,
                              color: p.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.only(bottom: GhostSpace.xl),
                      itemCount: widget.library.routes.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: GhostSpace.sm),
                      itemBuilder: (context, i) => _RouteRow(
                        route: widget.library.routes[i],
                        onDelete: () =>
                            widget.library.remove(widget.library.routes[i].id),
                        onExport: () =>
                            widget.gpx.export(widget.library.routes[i].toGhost()),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RouteRow extends StatelessWidget {
  const _RouteRow({
    required this.route,
    required this.onDelete,
    required this.onExport,
  });

  final SavedRoute route;
  final VoidCallback onDelete;
  final VoidCallback onExport;

  @override
  Widget build(BuildContext context) {
    final p = ghostPalette(context);
    return Container(
      padding: const EdgeInsets.all(GhostSpace.md),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(GhostRadius.lg),
        border: Border.all(color: p.hairline),
      ),
      child: Row(
        children: [
          Text(route.emoji, style: const TextStyle(fontSize: 26)),
          const SizedBox(width: GhostSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  route.name,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: GhostFont.body,
                    fontWeight: FontWeight.w700,
                    color: p.text,
                  ),
                ),
                Text(
                  route.neighborhoodSlug,
                  style: TextStyle(fontSize: GhostFont.caption, color: p.muted),
                ),
              ],
            ),
          ),
          GhostButton(
            label: 'Export',
            compact: true,
            variant: GhostButtonVariant.primary,
            onPressed: onExport,
          ),
          const SizedBox(width: GhostSpace.sm),
          GhostButton(
            label: 'Delete',
            compact: true,
            variant: GhostButtonVariant.chromeless,
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}
