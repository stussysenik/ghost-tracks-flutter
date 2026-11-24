/// Shape evals — data-oriented proof that a path is any good.
/// Every function is pure: NormalizedPoint[] -> a number or a small report.

import 'dart:math' as math;

import '../domain/geo.dart';

const double _eps = 1e-6;

double _hypot(double a, double b) => math.sqrt(a * a + b * b);

double dist(NormalizedPoint a, NormalizedPoint b) =>
    _hypot(a.x - b.x, a.y - b.y);

double pathLengthLocal(List<NormalizedPoint> pts) {
  var total = 0.0;
  for (var i = 1; i < pts.length; i++) {
    total += dist(pts[i - 1], pts[i]);
  }
  return total;
}

bool isClosed(List<NormalizedPoint> pts, [double tol = 1e-3]) {
  if (pts.length < 3) return false;
  return dist(pts.first, pts.last) < tol;
}

double polygonArea(List<NormalizedPoint> pts) {
  var area = 0.0;
  for (var i = 0; i < pts.length; i++) {
    final a = pts[i];
    final b = pts[(i + 1) % pts.length];
    area += a.x * b.y - b.x * a.y;
  }
  return (area / 2).abs();
}

({double minX, double minY, double maxX, double maxY}) _bbox(
    List<NormalizedPoint> pts) {
  var minX = double.infinity;
  var minY = double.infinity;
  var maxX = double.negativeInfinity;
  var maxY = double.negativeInfinity;
  for (final p in pts) {
    if (p.x < minX) minX = p.x;
    if (p.y < minY) minY = p.y;
    if (p.x > maxX) maxX = p.x;
    if (p.y > maxY) maxY = p.y;
  }
  return (minX: minX, minY: minY, maxX: maxX, maxY: maxY);
}

/// How much of its own bounding box the path encloses (0..1).
double fillRatio(List<NormalizedPoint> pts) {
  if (pts.length < 3) return 0;
  final b = _bbox(pts);
  final boxArea = math.max((b.maxX - b.minX) * (b.maxY - b.minY), _eps);
  return math.min(1, polygonArea(pts) / boxArea);
}

double _cross(NormalizedPoint o, NormalizedPoint a, NormalizedPoint b) =>
    (a.x - o.x) * (b.y - o.y) - (a.y - o.y) * (b.x - o.x);

bool _segmentsCross(
    NormalizedPoint a, NormalizedPoint b, NormalizedPoint c, NormalizedPoint d) {
  final d1 = _cross(c, d, a);
  final d2 = _cross(c, d, b);
  final d3 = _cross(a, b, c);
  final d4 = _cross(a, b, d);
  return ((d1 > 0 && d2 < 0) || (d1 < 0 && d2 > 0)) &&
      ((d3 > 0 && d4 < 0) || (d3 < 0 && d4 > 0));
}

/// Count of self-intersections — the key "is this a tangled mess" signal.
int selfIntersections(List<NormalizedPoint> pts) {
  var count = 0;
  final n = pts.length;
  if (n < 4) return 0;
  for (var i = 0; i < n - 1; i++) {
    for (var j = i + 2; j < n - 1; j++) {
      if (i == 0 && j == n - 1) continue;
      if (_segmentsCross(pts[i], pts[i + 1], pts[j], pts[j + 1])) count++;
    }
  }
  return count;
}

/// Mirror-symmetry score about the vertical center line (0..1).
double symmetryScore(List<NormalizedPoint> pts) {
  if (pts.length < 2) return 1;
  final b = _bbox(pts);
  final mid = (b.minX + b.maxX) / 2;
  final span = math.max(b.maxX - b.minX, _eps);
  var err = 0.0;
  for (final p in pts) {
    final mirrorX = 2 * mid - p.x;
    var best = double.infinity;
    for (final q in pts) {
      final d = _hypot(q.x - mirrorX, q.y - p.y);
      if (d < best) best = d;
    }
    err += best;
  }
  final meanErr = err / pts.length;
  return math.max(0, 1 - meanErr / (span / 2));
}

/// Turn complexity — count of sharp direction changes per unit length (0..1).
double turnComplexity(List<NormalizedPoint> pts) {
  if (pts.length < 3) return 0;
  var sharp = 0;
  for (var i = 1; i < pts.length - 1; i++) {
    final a = pts[i - 1];
    final b = pts[i];
    final c = pts[i + 1];
    final v1x = b.x - a.x;
    final v1y = b.y - a.y;
    final v2x = c.x - b.x;
    final v2y = c.y - b.y;
    final dot = v1x * v2x + v1y * v2y;
    final m1 = _hypot(v1x, v1y);
    final m2 = _hypot(v2x, v2y);
    if (m1 < _eps || m2 < _eps) continue;
    final cosang = (dot / (m1 * m2)).clamp(-1.0, 1.0);
    final ang = math.acos(cosang);
    if (ang > math.pi / 4) sharp++;
  }
  final len = pathLengthLocal(pts) != 0 ? pathLengthLocal(pts) : 1;
  return math.min(1, sharp / (len * 4));
}

double _round2(double n) => (n * 100).round() / 100;

/// A scored, falsifiable summary of a shape's quality.
class ShapeScore {
  final double quality;
  final bool closed;
  final int selfIntersections;
  final double fillRatio;
  final double symmetry;
  final double turnComplexity;

  const ShapeScore({
    required this.quality,
    required this.closed,
    required this.selfIntersections,
    required this.fillRatio,
    required this.symmetry,
    required this.turnComplexity,
  });

  @override
  String toString() =>
      'ShapeScore(quality: $quality, closed: $closed, x: $selfIntersections)';
}

/// Score a compiled shape. Clean, balanced, space-filling; penalize jaggedness.
ShapeScore scoreShape(List<NormalizedPoint> pts) {
  final closed = isClosed(pts);
  final crossings = selfIntersections(pts);
  final fill = fillRatio(pts);
  final symmetry = symmetryScore(pts);
  final turns = turnComplexity(pts);

  final crossingPenalty = math.min(1.0, crossings * 0.35);
  final closedBonus = closed ? 0.1 : 0.0;

  final quality = (0.3 * fill +
          0.25 * symmetry +
          0.2 * (1 - turns) +
          closedBonus -
          crossingPenalty)
      .clamp(0.0, 1.0);

  return ShapeScore(
    quality: _round2(quality),
    closed: closed,
    selfIntersections: crossings,
    fillRatio: _round2(fill),
    symmetry: _round2(symmetry),
    turnComplexity: _round2(turns),
  );
}
