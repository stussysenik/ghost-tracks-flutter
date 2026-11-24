/// Full-bleed OSM map with the neon ghost line. The line is the hero; chrome
/// stays out of the way. OSM tiles are keyless, matching the source's open-data
/// promise ("summon anywhere, no API keys").

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../domain/geo.dart';
import '../theme/tokens.dart';

class GhostMap extends StatefulWidget {
  const GhostMap({
    super.key,
    required this.controller,
    required this.coordinates,
    required this.fallbackCenter,
    required this.fitSignal,
  });

  final MapController controller;
  final List<LngLat> coordinates;
  final LngLat fallbackCenter;
  final int fitSignal;

  @override
  State<GhostMap> createState() => _GhostMapState();
}

class _GhostMapState extends State<GhostMap> {
  String _routeKey = '';

  @override
  void initState() {
    super.initState();
    _routeKey = _keyFor(widget.coordinates);
    WidgetsBinding.instance.addPostFrameCallback((_) => _reframe(animate: false));
  }

  @override
  void didUpdateWidget(GhostMap old) {
    super.didUpdateWidget(old);
    final key = _keyFor(widget.coordinates);
    final routeChanged = key != _routeKey;
    final fitChanged = widget.fitSignal != old.fitSignal;
    final centerChanged = widget.fallbackCenter != old.fallbackCenter;
    if (routeChanged || fitChanged || centerChanged) {
      _routeKey = key;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _reframe(animate: routeChanged || fitChanged);
      });
    }
  }

  String _keyFor(List<LngLat> coords) => coords.length >= 2
      ? 'r-${coords.length}-${coords.first.lng}-${coords.first.lat}'
      : 'empty';

  void _reframe({required bool animate}) {
    final coords = widget.coordinates;
    if (coords.length >= 2) {
      final bounds = LatLngBounds(
        LatLng(coords.first.lat, coords.first.lng),
        LatLng(coords.last.lat, coords.last.lng),
      );
      for (final p in coords.skip(2)) {
        bounds.extend(LatLng(p.lat, p.lng));
      }
      widget.controller.fitCamera(
        CameraFit.bounds(
          bounds: bounds,
          padding: const EdgeInsets.only(bottom: 280, top: 24),
          maxZoom: 16,
        ),
      );
      return;
    }
    // No route yet: center on the resolved location / fallback, biased north
    // so the bottom sheet does not cover it.
    final target = LatLng(widget.fallbackCenter.lat, widget.fallbackCenter.lng);
    widget.controller.move(target, 14);
  }

  @override
  Widget build(BuildContext context) {
    final p = ghostPalette(context);
    final coords = widget.coordinates
        .map((c) => LatLng(c.lat, c.lng))
        .toList(growable: false);
    return FlutterMap(
      mapController: widget.controller,
      options: MapOptions(
        initialCenter: LatLng(widget.fallbackCenter.lat, widget.fallbackCenter.lng),
        initialZoom: 14,
        backgroundColor: p.ink,
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
        ),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.stussysenik.ghosttracks',
          maxZoom: 19,
        ),
        if (coords.length >= 2)
          PolylineLayer<Object>(
            polylines: [
              Polyline(
                points: coords,
                color: p.line,
                strokeWidth: 5,
                borderStrokeWidth: 1.5,
                borderColor: p.ink,
              ),
            ],
          ),
      ],
    );
  }
}
