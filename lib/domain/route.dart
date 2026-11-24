import 'geo.dart';
import 'shape.dart';

/// Grading signals measured on the routed geometry — truth, not display copy.
class GradingSignals {
  final double distanceKm;
  final int durationMinutes;
  final double? targetDistanceKm;
  final bool bestEffort;
  final double repeatRatio;
  final bool isLoop;
  final bool shapeIsClosed;

  const GradingSignals({
    required this.distanceKm,
    required this.durationMinutes,
    required this.targetDistanceKm,
    required this.bestEffort,
    required this.repeatRatio,
    required this.isLoop,
    required this.shapeIsClosed,
  });

  Map<String, dynamic> toJson() => {
        'distanceKm': distanceKm,
        'durationMinutes': durationMinutes,
        'targetDistanceKm': targetDistanceKm,
        'bestEffort': bestEffort,
        'repeatRatio': repeatRatio,
        'isLoop': isLoop,
        'shapeIsClosed': shapeIsClosed,
      };

  factory GradingSignals.fromJson(Map<String, dynamic> json) => GradingSignals(
        distanceKm: (json['distanceKm'] as num).toDouble(),
        durationMinutes: json['durationMinutes'] as int,
        targetDistanceKm: json['targetDistanceKm'] == null
            ? null
            : (json['targetDistanceKm'] as num).toDouble(),
        bestEffort: json['bestEffort'] as bool,
        repeatRatio: (json['repeatRatio'] as num).toDouble(),
        isLoop: json['isLoop'] as bool,
        shapeIsClosed: json['shapeIsClosed'] as bool,
      );
}

/// A shape idea snapped onto the real street network.
/// `distanceMeters` exists ONLY for GPX export — it must never be rendered.
class GhostRoute {
  final ShapeIdea idea;
  final List<LngLat> coordinates;
  final BoundingBox bbox;
  final double distanceMeters;
  final GradingSignals grading;

  const GhostRoute({
    required this.idea,
    required this.coordinates,
    required this.bbox,
    required this.distanceMeters,
    required this.grading,
  });

  Map<String, dynamic> toJson() => {
        'idea': {
          'name': idea.name,
          'emoji': idea.emoji,
          'category': idea.category.name,
          'controlPoints': idea.controlPoints.map((p) => p.toList()).toList(),
          'neighborhoodSlug': idea.neighborhoodSlug,
        },
        'coordinates': coordinates.map((p) => p.toList()).toList(),
        'bbox': bbox.toList(),
        'distanceMeters': distanceMeters,
        'grading': grading.toJson(),
      };

  factory GhostRoute.fromJson(Map<String, dynamic> json) {
    final idea = json['idea'] as Map<String, dynamic>;
    return GhostRoute(
      idea: ShapeIdea(
        name: idea['name'] as String,
        emoji: idea['emoji'] as String,
        category: ShapeCategory.values.byName(idea['category'] as String),
        controlPoints: (idea['controlPoints'] as List<dynamic>)
            .map((p) => LngLat.fromList(p as List<dynamic>))
            .toList(),
        neighborhoodSlug: idea['neighborhoodSlug'] as String,
      ),
      coordinates: (json['coordinates'] as List<dynamic>)
          .map((p) => LngLat.fromList(p as List<dynamic>))
          .toList(),
      bbox: BoundingBox.fromList(json['bbox'] as List<dynamic>),
      distanceMeters: (json['distanceMeters'] as num).toDouble(),
      grading: GradingSignals.fromJson(json['grading'] as Map<String, dynamic>),
    );
  }
}

/// A route persisted to a user's library (anonymous device id).
class SavedRoute {
  final String id;
  final String deviceId;
  final String name;
  final String emoji;
  final ShapeCategory category;
  final String neighborhoodSlug;
  final List<LngLat> coordinates;
  final BoundingBox bbox;
  final double distanceMeters;
  final int createdAt;

  const SavedRoute({
    required this.id,
    required this.deviceId,
    required this.name,
    required this.emoji,
    required this.category,
    required this.neighborhoodSlug,
    required this.coordinates,
    required this.bbox,
    required this.distanceMeters,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'deviceId': deviceId,
        'name': name,
        'emoji': emoji,
        'category': category.name,
        'neighborhoodSlug': neighborhoodSlug,
        'coordinates': coordinates.map((p) => p.toList()).toList(),
        'bbox': bbox.toList(),
        'distanceMeters': distanceMeters,
        'createdAt': createdAt,
      };

  factory SavedRoute.fromJson(Map<String, dynamic> json) => SavedRoute(
        id: json['id'] as String,
        deviceId: json['deviceId'] as String,
        name: json['name'] as String,
        emoji: json['emoji'] as String,
        category: ShapeCategory.values.byName(json['category'] as String),
        neighborhoodSlug: json['neighborhoodSlug'] as String,
        coordinates: (json['coordinates'] as List<dynamic>)
            .map((p) => LngLat.fromList(p as List<dynamic>))
            .toList(),
        bbox: BoundingBox.fromList(json['bbox'] as List<dynamic>),
        distanceMeters: (json['distanceMeters'] as num).toDouble(),
        createdAt: json['createdAt'] as int,
      );

  GhostRoute toGhost() => GhostRoute(
        idea: ShapeIdea(
          name: name,
          emoji: emoji,
          category: category,
          controlPoints: const [],
          neighborhoodSlug: neighborhoodSlug,
        ),
        coordinates: coordinates,
        bbox: bbox,
        distanceMeters: distanceMeters,
        grading: GradingSignals(
          distanceKm: distanceMeters / 1000,
          durationMinutes: (distanceMeters / 1000 * 12).round(),
          targetDistanceKm: null,
          bestEffort: false,
          repeatRatio: 0,
          isLoop: false,
          shapeIsClosed: false,
        ),
      );
}
