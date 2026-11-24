/// Sport-aware candidate generation — the "all sports, ranked by quality" seam.
/// Pure and deterministic (seedable RNG) so it is unit-testable.

import 'dart:math' as math;

import '../domain/shape.dart';
import 'shape_compile.dart';
import 'shape_eval.dart';

class ScoredCandidate {
  final ShapeExpr expr;
  /// 0..1 blend of sport fit + shape quality.
  final double score;
  final double sportFit;
  final ShapeScore shape;
  final String label;

  const ScoredCandidate({
    required this.expr,
    required this.score,
    required this.sportFit,
    required this.shape,
    required this.label,
  });
}

/// JS `Math.imul`: 32-bit signed multiplication. Dart `*` is arbitrary
/// precision, so the low 32 bits must be masked explicitly to stay identical.
int _imul(int a, int b) {
  final low = ((a & 0xffffffff) * (b & 0xffffffff)) & 0xffffffff;
  return low >= 0x80000000 ? low - 0x100000000 : low;
}

/// Small, fast, seedable PRNG (mulberry32) — deterministic for tests.
Rng makeRng(int seed) => Rng(seed);

class Rng {
  int _a;
  Rng(this._a);

  double next() {
    // JS `>>>` is a 32-bit unsigned shift; Dart's `>>>` is 64-bit, so mask
    // explicitly before every shift. Otherwise the sequence diverges.
    _a = (_a + 0x6d2b79f5) & 0xffffffff;
    var t = _imul(_a ^ (_a >> 15), 1 | _a);
    final u = t & 0xffffffff;
    t = (t + _imul(u ^ (u >> 7), 61 | t)) ^ t;
    final v = t & 0xffffffff;
    return (v ^ (v >> 14)) / 4294967296;
  }

  int intBetween(int min, int max) =>
      (next() * (max - min + 1)).floor() + min;

  double doubleBetween(double min, double max) =>
      next() * (max - min) + min;
}

/// Generate one raw candidate expression, biased toward the sport's geometry.
ShapeExpr generateCandidate(Rng rng, bool prefersLoop) {
  final roll = rng.next();
  if (prefersLoop) {
    if (roll < 0.7) {
      return LoopExpr(
        radius: rng.doubleBetween(0.3, 0.5),
        eccentricity: rng.doubleBetween(0.6, 1.2),
        points: rng.intBetween(10, 24),
      );
    }
    if (roll < 0.85) {
      return RepeatExpr(
        child: LoopExpr(
          radius: rng.doubleBetween(0.2, 0.35),
          eccentricity: rng.doubleBetween(0.7, 1),
          points: rng.intBetween(8, 14),
        ),
        times: rng.intBetween(2, 3),
        rotateBy: rng.doubleBetween(0.4, 1.1),
      );
    }
    return ComposeExpr(List.generate(
      rng.intBetween(2, 3),
      (_) => LoopExpr(
        radius: rng.doubleBetween(0.15, 0.3),
        eccentricity: rng.doubleBetween(0.7, 1.1),
        points: rng.intBetween(8, 14),
      ),
    ));
  }

  if (roll < 0.6) {
    final start = rng.doubleBetween(0, math.pi);
    return ArcExpr(
      startAngle: start,
      endAngle: start + rng.doubleBetween(1.2, 2.5),
      radius: rng.doubleBetween(0.3, 0.5),
    );
  }
  if (roll < 0.8) {
    return LineExpr(
      angle: rng.doubleBetween(0, math.pi * 2),
      length: rng.doubleBetween(0.3, 0.6),
    );
  }
  return ComposeExpr(List.generate(
    rng.intBetween(2, 3),
    (_) {
      final start = rng.doubleBetween(0, math.pi);
      return ArcExpr(
        startAngle: start,
        endAngle: start + rng.doubleBetween(0.8, 2),
        radius: rng.doubleBetween(0.2, 0.4),
      );
    },
  ));
}

/// Curated route names — "the ideation should feel human and playful."
const List<String> ghostNames = [
  'Midnight Fox',
  'Paper Crane',
  'Amber Hare',
  'Quiet Comet',
  'Neon Sparrow',
  'Velvet Wolf',
  'Glass Koi',
  'Cinder Moth',
  'Lantern Owl',
  'Marble Hare',
  'Echo Hound',
  'Fog Swan',
  'Ember Lynx',
  'Willow Wisp',
  'Copper Raven',
  'Silent Orca',
  'Dune Cat',
  'Plume Heron',
  'Sable Stag',
  'Drift Jelly',
];

/// Generate and rank `count` candidates for a sport, highest score first.
List<ScoredCandidate> generateForSport(
  Sport sport, {
  int count = 3,
  int seed = 1,
}) {
  final profile = sportProfiles[sport]!;
  final rng = makeRng(seed);
  final candidates = <ScoredCandidate>[];

  for (var i = 0; i < count * 4; i++) {
    final expr = generateCandidate(rng, profile.prefersLoop);
    final shape = scoreShape(compile(expr));
    final sportFit = sportFitScore(expr, profile);
    final score = 0.5 * shape.quality + 0.5 * sportFit;
    candidates.add(ScoredCandidate(
      expr: expr,
      score: score,
      sportFit: sportFit,
      shape: shape,
      label: ghostNames[(seed + i) % ghostNames.length],
    ));
  }

  candidates.sort((a, b) => b.score.compareTo(a.score));
  return candidates.take(count).toList();
}
