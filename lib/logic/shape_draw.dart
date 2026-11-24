/// The drawing seam — turns a freehand stroke into a scored, savable route.
/// Pure: no Flutter, no I/O.

import '../domain/geo.dart';
import '../domain/route.dart';
import '../domain/shape.dart';
import 'geo_math.dart';
import 'shape_eval.dart';
export 'shape_eval.dart' show ShapeScore;

/// A raw screen-space touch point (px from a drag event).
class ScreenPoint {
  final double x;
  final double y;

  const ScreenPoint(this.x, this.y);
}

/// Few points -> shape is too small to judge. Mirrors eval's minimums.
const int minDrawPoints = 8;

/// Map screen px into 0..1 normalized space within the stroke's own bbox.
List<NormalizedPoint> screenToNormalized(List<ScreenPoint> points) {
  var minX = double.infinity;
  var minY = double.infinity;
  var maxX = double.negativeInfinity;
  var maxY = double.negativeInfinity;
  for (final p in points) {
    if (p.x < minX) minX = p.x;
    if (p.y < minY) minY = p.y;
    if (p.x > maxX) maxX = p.x;
    if (p.y > maxY) maxY = p.y;
  }
  final w = maxX - minX != 0 ? maxX - minX : 1;
  final h = maxY - minY != 0 ? maxY - minY : 1;
  return points
      .map((p) => NormalizedPoint((p.x - minX) / w, (p.y - minY) / h))
      .toList();
}

/// Live quality signal, or null until there are enough points to judge.
ShapeScore? liveScore(List<ScreenPoint> points) {
  if (points.length < minDrawPoints) return null;
  return scoreShape(screenToNormalized(points));
}

/// Commit a finished stroke into a real route, fitted into `bbox`.
GhostRoute buildDrawnRoute(
  List<ScreenPoint> points,
  BoundingBox bbox, {
  required String name,
  required String emoji,
  required String neighborhoodSlug,
}) {
  final norm = screenToNormalized(points);
  final coordinates = norm.map((p) => normalizedToLngLat(p, bbox)).toList();
  final score = scoreShape(norm);
  final distance = pathLengthMeters(coordinates);

  return GhostRoute(
    idea: ShapeIdea(
      name: name,
      emoji: emoji,
      category: ShapeCategory.geometric,
      controlPoints: coordinates,
      neighborhoodSlug: neighborhoodSlug,
    ),
    coordinates: coordinates,
    bbox: bboxOf(coordinates),
    distanceMeters: distance,
    grading: GradingSignals(
      distanceKm: distance / 1000,
      durationMinutes: (distance / 1000 * 12).round(),
      targetDistanceKm: null,
      bestEffort: false,
      repeatRatio: score.turnComplexity,
      isLoop: isClosed(norm),
      shapeIsClosed: isClosed(norm),
    ),
  );
}
