import 'geo.dart';

enum ShapeCategory { creature, letter, geometric }

/// A shape as a pure, composable expression tree — data, not drawing.
/// An expr compiles to normalized control points which are fitted to a bbox.
sealed class ShapeExpr {
  const ShapeExpr();
}

class LoopExpr extends ShapeExpr {
  final double radius;
  final double eccentricity;
  final int points;

  const LoopExpr({
    required this.radius,
    required this.eccentricity,
    required this.points,
  });
}

class ArcExpr extends ShapeExpr {
  final double startAngle;
  final double endAngle;
  final double radius;

  const ArcExpr({
    required this.startAngle,
    required this.endAngle,
    required this.radius,
  });
}

class LineExpr extends ShapeExpr {
  final double angle;
  final double length;

  const LineExpr({required this.angle, required this.length});
}

class FreeformExpr extends ShapeExpr {
  final List<NormalizedPoint> points;

  const FreeformExpr(this.points);
}

class RepeatExpr extends ShapeExpr {
  final ShapeExpr child;
  final int times;
  final double rotateBy;

  const RepeatExpr({
    required this.child,
    required this.times,
    required this.rotateBy,
  });
}

class ComposeExpr extends ShapeExpr {
  final List<ShapeExpr> parts;

  const ComposeExpr(this.parts);
}

class TransformExpr extends ShapeExpr {
  final ShapeExpr child;
  final double? rotate;
  final double? scale;
  final bool flipX;

  const TransformExpr({
    required this.child,
    this.rotate,
    this.scale,
    this.flipX = false,
  });
}

/// A closed path returns to its start (loops, composed loops).
bool exprIsClosed(ShapeExpr expr) => switch (expr) {
      LoopExpr() => true,
      ComposeExpr(:final parts) =>
        parts.isNotEmpty && parts.every(exprIsClosed),
      RepeatExpr(:final child) => exprIsClosed(child),
      TransformExpr(:final child) => exprIsClosed(child),
      ArcExpr() || LineExpr() || FreeformExpr() => false,
    };

/// Coarse category an expression describes — drives badge + sport fit.
ShapeCategory exprCategory(ShapeExpr expr) => switch (expr) {
      FreeformExpr() || LineExpr() => ShapeCategory.geometric,
      LoopExpr() ||
      ArcExpr() ||
      RepeatExpr() ||
      TransformExpr() ||
      ComposeExpr() => ShapeCategory.creature,
    };

enum Sport { running, cycling, hiking, trail, walking }

class SportProfile {
  final Sport sport;
  final String label;
  final String icon;
  /// Loops are the natural shape for this sport (running/cycling).
  final bool prefersLoop;
  /// Honest typical range in km — metadata only, never shown in the generator.
  final List<double> typicalDistanceKm;

  const SportProfile({
    required this.sport,
    required this.label,
    required this.icon,
    required this.prefersLoop,
    required this.typicalDistanceKm,
  });
}

const Map<Sport, SportProfile> sportProfiles = {
  Sport.running: SportProfile(
    sport: Sport.running,
    label: 'Running',
    icon: '🏃',
    prefersLoop: true,
    typicalDistanceKm: [3, 21],
  ),
  Sport.cycling: SportProfile(
    sport: Sport.cycling,
    label: 'Cycling',
    icon: '🚴',
    prefersLoop: true,
    typicalDistanceKm: [15, 100],
  ),
  Sport.hiking: SportProfile(
    sport: Sport.hiking,
    label: 'Hiking',
    icon: '🥾',
    prefersLoop: false,
    typicalDistanceKm: [5, 30],
  ),
  Sport.trail: SportProfile(
    sport: Sport.trail,
    label: 'Trail',
    icon: '🌲',
    prefersLoop: true,
    typicalDistanceKm: [5, 25],
  ),
  Sport.walking: SportProfile(
    sport: Sport.walking,
    label: 'Walking',
    icon: '🚶',
    prefersLoop: false,
    typicalDistanceKm: [2, 10],
  ),
};

/// 0..1 score describing how well an expression suits a sport's geometry.
double sportFitScore(ShapeExpr expr, SportProfile profile) {
  final closed = exprIsClosed(expr);
  var score = 0.5;
  if (profile.prefersLoop && closed) {
    score = 0.9;
  } else if (!profile.prefersLoop && !closed) {
    score = 0.85;
  } else if (profile.prefersLoop && !closed) {
    score = 0.4;
  } else {
    score = 0.55;
  }
  if (expr is FreeformExpr) score = (score + 0.1).clamp(0, 1);
  return score;
}

/// A reusable shape definition in normalized 0..1 space.
class ShapeTemplate {
  final String name;
  final String emoji;
  final ShapeCategory category;
  final List<NormalizedPoint> controlPoints;
  final List<String> tags;

  const ShapeTemplate({
    required this.name,
    required this.emoji,
    required this.category,
    required this.controlPoints,
    required this.tags,
  });
}

/// A concrete shape idea fitted to a neighborhood.
class ShapeIdea {
  final String name;
  final String emoji;
  final ShapeCategory category;
  final List<LngLat> controlPoints;
  final String neighborhoodSlug;

  const ShapeIdea({
    required this.name,
    required this.emoji,
    required this.category,
    required this.controlPoints,
    required this.neighborhoodSlug,
  });
}
