/// Freehand capture over the map. The overlay lives in screen px; the pure
/// `lib/shape/draw` seam normalizes it and scores the in-progress stroke.

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../domain/geo.dart';
import '../logic/shape_draw.dart';
import '../theme/tokens.dart';

class DrawingOverlay extends StatefulWidget {
  const DrawingOverlay({
    super.key,
    required this.active,
    required this.score,
    required this.mapController,
    required this.onStart,
    required this.onPoint,
    required this.onCoordinate,
    required this.onEnd,
  });

  final bool active;
  final ShapeScore? score;
  final MapController mapController;
  final VoidCallback onStart;
  final void Function(ScreenPoint point) onPoint;
  final void Function(LngLat coordinate) onCoordinate;
  final VoidCallback onEnd;

  @override
  State<DrawingOverlay> createState() => DrawingOverlayState();
}

class DrawingOverlayState extends State<DrawingOverlay> {
  final List<Offset> _stroke = [];

  void _down(PointerDownEvent e) {
    if (!widget.active) return;
    _stroke
      ..clear()
      ..add(e.localPosition);
    widget.onStart();
    _emit(e.localPosition);
    setState(() {});
  }

  void _move(PointerMoveEvent e) {
    if (!widget.active || _stroke.isEmpty) return;
    final last = _stroke.last;
    if ((e.localPosition - last).distance < 2) return;
    _stroke.add(e.localPosition);
    _emit(e.localPosition);
    setState(() {});
  }

  void _up(PointerUpEvent e) {
    if (!widget.active || _stroke.isEmpty) return;
    widget.onEnd();
    // Keep the committed stroke visible until the parent clears draw mode.
  }

  void _cancel(PointerCancelEvent e) {
    if (!widget.active || _stroke.isEmpty) return;
    widget.onEnd();
  }

  void _emit(Offset offset) {
    widget.onPoint(ScreenPoint(offset.dx, offset.dy));
    final ll = widget.mapController.camera.screenOffsetToLatLng(offset);
    widget.onCoordinate(LngLat(ll.longitude, ll.latitude));
  }

  void clear() {
    _stroke.clear();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active) return const SizedBox.shrink();
    final p = ghostPalette(context);
    return Positioned.fill(
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: _down,
        onPointerMove: _move,
        onPointerUp: _up,
        onPointerCancel: _cancel,
        child: IgnorePointer(
          child: Stack(
            children: [
              CustomPaint(
                painter: _StrokePainter(_stroke, p.line, p.ink),
                size: Size.infinite,
              ),
              if (widget.score != null)
                Positioned(
                  top: 16,
                  left: 16,
                  child: _GradeBadge(letter: gradeLetter(widget.score!.quality)),
                )
              else if (_stroke.isNotEmpty)
                const Positioned(
                  top: 16,
                  left: 16,
                  child: _GradeBadge(letter: '···'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

String gradeLetter(double quality) => quality >= 0.8
    ? 'S'
    : quality >= 0.6
        ? 'A'
        : quality >= 0.4
            ? 'B'
            : 'C';

class _GradeBadge extends StatelessWidget {
  const _GradeBadge({required this.letter});
  final String letter;

  @override
  Widget build(BuildContext context) {
    final p = ghostPalette(context);
    return Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: p.line,
        borderRadius: BorderRadius.circular(GhostRadius.md),
        boxShadow: [
          BoxShadow(color: p.ink.withValues(alpha: 0.35), blurRadius: 12),
        ],
      ),
      child: Text(
        letter,
        style: TextStyle(
          color: p.ink,
          fontSize: 20,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _StrokePainter extends CustomPainter {
  _StrokePainter(this.points, this.color, this.outline);
  final List<Offset> points;
  final Color color;
  final Color outline;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = outline.withValues(alpha: 0.7),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_StrokePainter old) =>
      old.points.length != points.length || old.color != color;
}
