/// Fit a generated shape expression into a real bounding box.
/// The expression supplies proportions; the bbox supplies location.

import '../domain/geo.dart';
import '../domain/route.dart';
import '../domain/shape.dart';
import 'geo_math.dart';
import 'shape_compile.dart';
import 'shape_eval.dart';

class FitMeta {
  final String name;
  final String emoji;
  final String neighborhoodSlug;

  const FitMeta({
    required this.name,
    required this.emoji,
    required this.neighborhoodSlug,
  });
}

List<LngLat> fitExprToPoints(ShapeExpr expr, BoundingBox bbox) =>
    compile(expr).map((p) => normalizedToLngLat(p, bbox)).toList();

/// Turn an abstract shape expression into a concrete, drawable route pinned to
/// `bbox`. Grading is measured from the fitted geometry — honest, never rounded.
GhostRoute fitExprToGhostRoute(ShapeExpr expr, BoundingBox bbox, FitMeta meta) {
  final coordinates = fitExprToPoints(expr, bbox);
  final norm = compile(expr);
  final score = scoreShape(norm);
  final distance = pathLengthMeters(coordinates);

  return GhostRoute(
    idea: ShapeIdea(
      name: meta.name,
      emoji: meta.emoji,
      category: ShapeCategory.creature,
      controlPoints: coordinates,
      neighborhoodSlug: meta.neighborhoodSlug,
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
      shapeIsClosed: exprIsClosed(expr),
    ),
  );
}
