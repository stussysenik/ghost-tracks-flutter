/// Compile a ShapeExpr to normalized 0..1 control points.
/// Pure and deterministic: the same expr always yields the same points.

import 'dart:math' as math;

import '../domain/geo.dart';
import '../domain/shape.dart';

const double _tau = math.pi * 2;

List<NormalizedPoint> _loopPoints(double radius, double eccentricity, int n) {
  final pts = <NormalizedPoint>[];
  final rx = radius;
  final ry = radius * (1 - eccentricity);
  for (var i = 0; i < n; i++) {
    final t = (i / n) * _tau;
    pts.add(NormalizedPoint(0.5 + rx * math.cos(t), 0.5 + ry * math.sin(t)));
  }
  return pts;
}

List<NormalizedPoint> _arcPoints(double start, double end, double radius) {
  final span = end - start;
  final n = math.max(3, (span.abs() / _tau * 24).round());
  final pts = <NormalizedPoint>[];
  for (var i = 0; i <= n; i++) {
    final t = start + (span * i) / n;
    pts.add(NormalizedPoint(0.5 + radius * math.cos(t), 0.5 + radius * math.sin(t)));
  }
  return pts;
}

List<NormalizedPoint> _linePoints(double angle, double length) => [
      const NormalizedPoint(0.5, 0.5),
      NormalizedPoint(
        0.5 + (length / 2) * math.cos(angle),
        0.5 + (length / 2) * math.sin(angle),
      ),
    ];

/// Rotate points around the center (0.5, 0.5) by `rad` radians.
List<NormalizedPoint> _rotate(List<NormalizedPoint> pts, double rad) {
  final c = math.cos(rad);
  final s = math.sin(rad);
  return pts
      .map((p) => NormalizedPoint(
            0.5 + (p.x - 0.5) * c - (p.y - 0.5) * s,
            0.5 + (p.x - 0.5) * s + (p.y - 0.5) * c,
          ))
      .toList();
}

List<NormalizedPoint> _scale(List<NormalizedPoint> pts, double factor) => pts
    .map((p) => NormalizedPoint(
          0.5 + (p.x - 0.5) * factor,
          0.5 + (p.y - 0.5) * factor,
        ))
    .toList();

List<NormalizedPoint> _flipX(List<NormalizedPoint> pts) =>
    pts.map((p) => NormalizedPoint(1 - p.x, p.y)).toList();

/// Concatenate point arrays, dropping the duplicate shared vertex.
List<NormalizedPoint> _concat(List<List<NormalizedPoint>> parts) {
  if (parts.isEmpty) return [];
  final out = <NormalizedPoint>[...parts[0]];
  for (var i = 1; i < parts.length; i++) {
    final p = parts[i];
    if (p.isEmpty) continue;
    final drop = out.isNotEmpty &&
        out.last.x == p.first.x &&
        out.last.y == p.first.y;
    out.addAll(p.skip(drop ? 1 : 0));
  }
  return out;
}

/// Compile an expression to a normalized point list.
List<NormalizedPoint> compile(ShapeExpr expr) => switch (expr) {
      LoopExpr(:final radius, :final eccentricity, :final points) =>
        _loopPoints(radius, eccentricity, math.max(8, points)),
      ArcExpr(
        :final startAngle,
        :final endAngle,
        :final radius
      ) => _arcPoints(startAngle, endAngle, radius),
      LineExpr(:final angle, :final length) => _linePoints(angle, length),
      FreeformExpr(:final points) => points,
      RepeatExpr(:final child, :final times, :final rotateBy) => _concat(
          List.generate(times, (i) => _rotate(compile(child), rotateBy * i))),
      ComposeExpr(:final parts) => _concat(parts.map(compile).toList()),
      TransformExpr(
        :final child,
        :final rotate,
        :final scale,
        :final flipX
      ) => () {
          var pts = compile(child);
          if (rotate != null) pts = _rotate(pts, rotate);
          if (scale != null) pts = _scale(pts, scale);
          if (flipX) pts = _flipX(pts);
          return pts;
        }(),
    };

/// Compile and close the loop by appending the start point if not already closed.
List<NormalizedPoint> compileClosed(ShapeExpr expr) {
  final pts = compile(expr);
  if (pts.length < 2) return pts;
  final a = pts.first;
  final b = pts.last;
  if (a.x != b.x || a.y != b.y) pts.add(NormalizedPoint(a.x, a.y));
  return pts;
}
