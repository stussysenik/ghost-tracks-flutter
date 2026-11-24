import 'package:flutter_test/flutter_test.dart';
import 'package:ghost_tracks/domain/geo.dart';
import 'package:ghost_tracks/domain/neighborhood.dart';
import 'package:ghost_tracks/domain/neighborhoods.dart';
import 'package:ghost_tracks/logic/shape_draw.dart';
import 'package:ghost_tracks/state/drawing.dart';
import 'package:ghost_tracks/state/generation.dart';
import 'package:ghost_tracks/state/location.dart';
import 'package:ghost_tracks/state/run.dart';

void main() {
  group('generation machine', () {
    test('selecting a neighborhood moves to selectingShape', () {
      final s = genReducer(initialGenState,
          const SelectNeighborhood('prague-vinohrady'));
      expect(s.status, GenStatus.selectingShape);
      expect(s.neighborhoodSlug, 'prague-vinohrady');
      expect(canStart(s), isTrue);
    });

    test('start/resolve/reject transitions', () {
      var s = genReducer(initialGenState, const GenStart());
      expect(s.status, GenStatus.generating);
      expect(canStart(s), isFalse);
      s = genReducer(s, const GenReject('boom'));
      expect(s.status, GenStatus.failure);
      expect(s.error, 'boom');
    });

    test('describe mode can start without a neighborhood', () {
      final s = genReducer(initialGenState, const SetMode(GenMode.describe));
      expect(s.mode, GenMode.describe);
      expect(canStart(s), isTrue);
    });

    test('addPlace is idempotent by slug', () {
      var s = genReducer(initialGenState, AddPlace(demoNeighborhoods.first));
      expect(s.places.length, demoNeighborhoods.length);
      s = genReducer(s, AddPlace(const Neighborhood(
        slug: 'x',
        label: 'X',
        icon: '📍',
        center: LngLat(0, 0),
        bbox: BoundingBox(-1, -1, 1, 1),
        seedCity: 'X',
      )));
      expect(s.places.length, demoNeighborhoods.length + 1);
    });
  });

  group('run machine forbids impossible states', () {
    test('cannot pause before start or resume before pause', () {
      expect(runReducer(initialRunState, const RunPause()).status,
          RunStatus.idle);
      expect(runReducer(initialRunState, const RunResume()).status,
          RunStatus.idle);
    });

    test('fixes are ignored while paused', () {
      var s = runReducer(initialRunState, const RunStart());
      s = runReducer(s, const RunFixEvent(LngLat(1, 2), 10));
      s = runReducer(s, const RunPause());
      final paused = runReducer(s, const RunFixEvent(LngLat(3, 4), 20));
      expect(paused.fixes.length, 1);
      final resumed = runReducer(paused, const RunResume());
      expect(resumed.status, RunStatus.running);
    });

    test('stop is terminal until reset', () {
      var s = runReducer(initialRunState, const RunStart());
      s = runReducer(s, const RunStop());
      expect(s.status, RunStatus.stopped);
      expect(runReducer(s, const RunStart()).status, RunStatus.running);
      expect(runReducer(s, const RunReset()).status, RunStatus.idle);
    });
  });

  group('drawing machine', () {
    test('undo removes the last point, reset clears everything', () {
      var s = drawReducer(initialDrawState, const DrawStart());
      s = drawReducer(s, const AddPoint(ScreenPoint(0, 0)));
      s = drawReducer(s, const AddPoint(ScreenPoint(1, 1)));
      expect(s.points.length, 2);
      s = drawReducer(s, const DrawUndo());
      expect(s.points.length, 1);
      s = drawReducer(s, const DrawReset());
      expect(s.status, DrawStatus.ready);
      expect(s.points, isEmpty);
    });
  });

  group('location machine', () {
    test('deny and unavailable resolve the onboarding ask', () {
      final denied = locationReducer(initialLocationState, const LocationDeny());
      expect(denied.status, LocationStatus.denied);
      expect(locationResolved(denied), isTrue);
      final granted = locationReducer(
        initialLocationState,
        const LocationGrant(LngLat(14, 50)),
      );
      expect(granted.position, const LngLat(14, 50));
      expect(locationResolved(granted), isTrue);
    });
  });
}
