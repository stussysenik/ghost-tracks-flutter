/// Wire DTO -> domain projection. Pure.

import '../domain/geo.dart';
import '../domain/route.dart';
import '../domain/shape.dart';
import 'contracts.dart';

GhostRoute describeToGhostRoute(
  WireDescribeResponse r,
  String neighborhoodSlug,
) =>
    GhostRoute(
      idea: ShapeIdea(
        name: r.shape.name,
        emoji: r.shape.emoji,
        category: ShapeCategory.geometric,
        controlPoints: r.shape.controlPoints
            .map((c) => c.toLngLat())
            .toList(),
        neighborhoodSlug: neighborhoodSlug,
      ),
      coordinates: r.routedCoordinates
          .map((c) => LngLat(c[0], c[1]))
          .toList(),
      bbox: r.bbox.toBoundingBox(),
      distanceMeters: r.distanceKm * 1000,
      grading: GradingSignals(
        distanceKm: r.distanceKm,
        durationMinutes: r.durationMinutes,
        targetDistanceKm: r.targetDistanceKm,
        bestEffort: r.bestEffort,
        repeatRatio: r.repeatRatio,
        isLoop: r.isLoop,
        shapeIsClosed: r.shapeIsClosed,
      ),
    );

GhostRoute generatedIdeaToGhostRoute(
  WireGenerateResponse r,
  String neighborhoodSlug,
) {
  final idea = r.ideas.first;
  final coordinates = idea.controlPoints.map((c) => c.toLngLat()).toList();
  return GhostRoute(
    idea: ShapeIdea(
      name: idea.name,
      emoji: idea.emoji,
      category: ShapeCategory.creature,
      controlPoints: coordinates,
      neighborhoodSlug: neighborhoodSlug,
    ),
    coordinates: coordinates,
    bbox: r.bbox.toBoundingBox(),
    distanceMeters: idea.estimatedDistanceKm * 1000,
    grading: GradingSignals(
      distanceKm: idea.estimatedDistanceKm,
      durationMinutes: (idea.estimatedDistanceKm * 12).round(),
      targetDistanceKm: null,
      bestEffort: false,
      repeatRatio: 0.12,
      isLoop: true,
      shapeIsClosed: true,
    ),
  );
}

int hashString(String s) {
  var h = 0;
  for (var i = 0; i < s.length; i++) {
    h = (h * 31 + s.codeUnitAt(i)) & 0x7fffffff;
  }
  return h;
}
