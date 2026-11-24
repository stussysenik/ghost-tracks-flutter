/// Cross-language parity probe: dart run tool/parity.dart
/// Prints canonical values that backend/engine.py must reproduce exactly.

import 'dart:convert' as convert;

import 'package:ghost_tracks/domain/shape.dart';
import 'package:ghost_tracks/logic/shape_compile.dart';
import 'package:ghost_tracks/logic/shape_eval.dart';
import 'package:ghost_tracks/logic/shape_generate.dart';

void main() {
  final rng = makeRng(42);
  final seq = List.generate(3, (_) => (rng.next() * 1e9).round() / 1e9);
  final score = scoreShape(compile(const LoopExpr(
    radius: 0.4,
    eccentricity: 0.2,
    points: 16,
  )));
  final candidates = generateForSport(Sport.running, count: 3, seed: 5);
  // ignore: avoid_print
  print(convert.jsonEncode({
    'rng42': seq,
    'score': {
      'quality': score.quality,
      'fillRatio': score.fillRatio,
      'symmetry': score.symmetry,
      'turnComplexity': score.turnComplexity,
    },
    'running5': candidates
        .map((c) => {
              'label': c.label,
              'score': (c.score * 1e9).round() / 1e9,
            })
        .toList(),
  }));
}
