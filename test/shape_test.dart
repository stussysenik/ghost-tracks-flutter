import 'package:flutter_test/flutter_test.dart';
import 'package:ghost_tracks/domain/geo.dart';
import 'package:ghost_tracks/domain/shape.dart';
import 'package:ghost_tracks/logic/shape_compile.dart';
import 'package:ghost_tracks/logic/shape_draw.dart';
import 'package:ghost_tracks/logic/shape_eval.dart';
import 'package:ghost_tracks/logic/shape_fit.dart';
import 'package:ghost_tracks/logic/shape_generate.dart';

void main() {
  group('compile', () {
    test('loop produces the requested point count; compileClosed closes it', () {
      const expr = LoopExpr(radius: 0.4, eccentricity: 0, points: 12);
      expect(compile(expr).length, 12);
      final closed = compileClosed(expr);
      expect(closed.length, 13);
      expect(isClosed(closed), isTrue);
    });

    test('compileClosed appends the start when needed', () {
      const expr = LineExpr(angle: 0, length: 0.5);
      final pts = compileClosed(expr);
      expect(pts.length, 3);
      expect(pts.first, pts.last);
    });

    test('repeat and transform produce non-empty points', () {
      final expr = RepeatExpr(
        child: const LoopExpr(radius: 0.3, eccentricity: 0.5, points: 10),
        times: 3,
        rotateBy: 0.7,
      );
      expect(compile(expr).length, 30);
      expect(
        compile(TransformExpr(child: expr, rotate: 0.2, scale: 0.8, flipX: true)),
        isNotEmpty,
      );
    });
  });

  group('eval', () {
    test('a closed clean loop scores well and registers as closed', () {
      const expr = LoopExpr(radius: 0.45, eccentricity: 0, points: 24);
      final score = scoreShape(compileClosed(expr));
      expect(score.closed, isTrue);
      expect(score.selfIntersections, 0);
      expect(score.quality, greaterThan(0.6));
    });

    test('a bowtie self-intersects', () {
      final pts = <NormalizedPoint>[
        const NormalizedPoint(0, 0),
        const NormalizedPoint(1, 1),
        const NormalizedPoint(0, 1),
        const NormalizedPoint(1, 0),
        const NormalizedPoint(0, 0),
      ];
      expect(selfIntersections(pts), greaterThan(0));
    });

    test('scoreShape components are rounded to 2 decimals', () {
      const expr = LoopExpr(radius: 0.45, eccentricity: 0.1, points: 20);
      final s = scoreShape(compile(expr));
      expect(s.quality, (s.quality * 100).round() / 100);
      expect(s.fillRatio, (s.fillRatio * 100).round() / 100);
    });
  });

  group('fit', () {
    test('fits normalized points into the bbox with y flipped', () {
      const bbox = BoundingBox(10, 50, 20, 60);
      final pts = fitExprToPoints(
        const LineExpr(angle: 0, length: 0.5),
        bbox,
      );
      expect(pts.length, 2);
      expect(pts.first, const LngLat(15, 55));
      expect(pts.last.lng, greaterThan(15));
      expect(pts.last.lat, closeTo(55, 1e-9));
    });

    test('fitted route carries honest, unrounded grading', () {
      final route = fitExprToGhostRoute(
        const LoopExpr(radius: 0.4, eccentricity: 0, points: 24),
        const BoundingBox(14.4, 50.0, 14.5, 50.1),
        const FitMeta(name: 'Test', emoji: '👻', neighborhoodSlug: 'demo'),
      );
      expect(route.idea.name, 'Test');
      expect(route.distanceMeters, greaterThan(0));
      expect(route.grading.distanceKm, route.distanceMeters / 1000);
      expect(route.grading.durationMinutes,
          (route.grading.distanceKm * 12).round());
      // Faithful to the source: fit uses compile() (not compileClosed), so
      // eval's isLoop is false while the expr's shapeIsClosed is true. OSRM
      // snapping later re-derives isLoop from the snapped endpoints.
      expect(route.grading.isLoop, isFalse);
      expect(route.grading.shapeIsClosed, isTrue);
    });
  });

  group('draw', () {
    test('screenToNormalized fits a stroke into its own bbox', () {
      final norm = screenToNormalized([
        const ScreenPoint(10, 20),
        const ScreenPoint(30, 60),
      ]);
      expect(norm.first, const NormalizedPoint(0, 0));
      expect(norm.last, const NormalizedPoint(1, 1));
    });

    test('liveScore is null until the minimum point count', () {
      final short = List.generate(7, (i) => ScreenPoint(i.toDouble(), 0));
      expect(liveScore(short), isNull);
      final enough = List.generate(8, (i) => ScreenPoint(i.toDouble(), 0));
      expect(liveScore(enough), isNotNull);
    });

    test('commit builds a drawable route', () {
      final stroke = List.generate(
        12,
        (i) => ScreenPoint(
          50 + 40 * (i / 11),
          50 + 40 * (i / 11),
        ),
      );
      final route = buildDrawnRoute(
        stroke,
        const BoundingBox(14, 50, 15, 51),
        name: 'My drawing',
        emoji: '✏️',
        neighborhoodSlug: 'demo',
      );
      expect(route.coordinates.length, 12);
      expect(route.idea.category, ShapeCategory.geometric);
      expect(route.distanceMeters, greaterThan(0));
    });
  });

  group('generate', () {
    test('makeRng matches the backend engine byte-for-byte', () {
      final a = makeRng(42);
      expect(a.next(), closeTo(0.601103752, 1e-9));
      expect(a.next(), closeTo(0.448290559, 1e-9));
      expect(a.next(), closeTo(0.852465793, 1e-9));
    });

    test('makeRng is deterministic and stays in [0,1)', () {
      final a = makeRng(42);
      final b = makeRng(42);
      expect([a.next(), a.next(), a.next()],
          [b.next(), b.next(), b.next()]);
      final r = makeRng(7);
      for (var i = 0; i < 100; i++) {
        expect(r.next(), inClosedOpenRange(0, 1));
      }
    });

    test('candidate families match sport geometry bias', () {
      expect(generateCandidate(makeRng(1), true), isA<LoopExpr>());
      // JS mulberry32(1) rolls 0.627 -> open-biased line branch.
      expect(generateCandidate(makeRng(1), false), isA<LineExpr>());
    });

    test('generateForSport ranks descending and is deterministic', () {
      final a = generateForSport(Sport.running, count: 3, seed: 5);
      final b = generateForSport(Sport.running, count: 3, seed: 5);
      expect(a.length, 3);
      for (var i = 1; i < a.length; i++) {
        expect(a[i - 1].score, greaterThanOrEqualTo(a[i].score));
      }
      expect(a.map((c) => c.score).toList(),
          b.map((c) => c.score).toList());
    });

    test('blend and sport-fit are exact', () {
      for (final c in generateForSport(Sport.cycling, count: 2, seed: 11)) {
        expect(c.score, closeTo(0.5 * c.shape.quality + 0.5 * c.sportFit, 1e-12));
        expect(c.sportFit,
            closeTo(sportFitScore(c.expr, sportProfiles[Sport.cycling]!), 1e-12));
      }
    });

    test('loop and open sports both average a high fit', () {
      for (final sport in [Sport.running, Sport.hiking]) {
        final out = generateForSport(sport, count: 3, seed: 5);
        final avg = out.map((c) => c.sportFit).reduce((a, b) => a + b) / out.length;
        expect(avg, greaterThan(0.6));
      }
    });
  });
}

Matcher inClosedOpenRange(num low, num high) =>
    _InClosedOpenRange(low, high);

class _InClosedOpenRange extends Matcher {
  final num _low;
  final num _high;
  const _InClosedOpenRange(this._low, this._high);

  @override
  bool matches(Object? item, Map matchState) {
    final v = item as num;
    return v >= _low && v < _high;
  }

  @override
  Description describe(Description description) =>
      description.add('a number in [$_low, $_high)');
}
