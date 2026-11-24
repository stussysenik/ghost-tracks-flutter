/// The drawing flow: ready -> drawing -> committed.
/// Pure reducer core; the controller just derives the live score.

import 'package:flutter/foundation.dart';

import '../domain/geo.dart';
import '../domain/route.dart';
import '../logic/shape_draw.dart';

enum DrawStatus { ready, drawing, committed }

class DrawState {
  final DrawStatus status;
  final List<ScreenPoint> points;
  final GhostRoute? route;

  const DrawState({
    required this.status,
    required this.points,
    required this.route,
  });
}

const DrawState initialDrawState = DrawState(
  status: DrawStatus.ready,
  points: [],
  route: null,
);

sealed class DrawEvent {
  const DrawEvent();
}

class DrawStart extends DrawEvent {
  const DrawStart();
}

class AddPoint extends DrawEvent {
  final ScreenPoint point;
  const AddPoint(this.point);
}

class DrawCommit extends DrawEvent {
  final BoundingBox bbox;
  final DrawMeta meta;
  const DrawCommit(this.bbox, this.meta);
}

class DrawUndo extends DrawEvent {
  const DrawUndo();
}

class DrawReset extends DrawEvent {
  const DrawReset();
}

class DrawMeta {
  final String name;
  final String emoji;
  final String neighborhoodSlug;

  const DrawMeta({
    required this.name,
    required this.emoji,
    required this.neighborhoodSlug,
  });
}

DrawState drawReducer(DrawState state, DrawEvent event) => switch (event) {
      DrawStart() => const DrawState(
          status: DrawStatus.drawing,
          points: [],
          route: null,
        ),
      AddPoint(:final point) => DrawState(
          status: state.status,
          points: [...state.points, point],
          route: state.route,
        ),
      DrawCommit(:final bbox, :final meta) => DrawState(
          status: DrawStatus.committed,
          points: state.points,
          route: buildDrawnRoute(
            state.points,
            bbox,
            name: meta.name,
            emoji: meta.emoji,
            neighborhoodSlug: meta.neighborhoodSlug,
          ),
        ),
      DrawUndo() => DrawState(
          status: state.status,
          points: state.points.sublist(0, state.points.length - 1).toList(),
          route: state.route,
        ),
      DrawReset() => initialDrawState,
    };

class DrawingController extends ChangeNotifier {
  DrawState _state = initialDrawState;
  DrawState get state => _state;

  ShapeScore? get score =>
      _state.points.isEmpty ? null : liveScore(_state.points);

  bool get canCommit => _state.points.length >= minDrawPoints;

  void _dispatch(DrawEvent event) {
    _state = drawReducer(_state, event);
    notifyListeners();
  }

  void start() => _dispatch(const DrawStart());
  void addPoint(ScreenPoint p) => _dispatch(AddPoint(p));
  void commit(BoundingBox bbox, DrawMeta meta) =>
      _dispatch(DrawCommit(bbox, meta));
  void undo() => _dispatch(const DrawUndo());
  void reset() => _dispatch(const DrawReset());
}
