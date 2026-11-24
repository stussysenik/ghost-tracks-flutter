/// Canonical grading rule — the single source of truth for route quality.
/// The app badges and the backend scoreboard MUST produce identical tones.

enum GradeTone { good, warn, bad, neutral }

class LoopGrade {
  final String label;
  final GradeTone tone;
  const LoopGrade(this.label, this.tone);
}

class DistanceGrade {
  final String label;
  final GradeTone tone;
  final double achievedKm;
  final double? targetKm;
  const DistanceGrade(this.label, this.tone, this.achievedKm, this.targetKm);
}

class RepeatGrade {
  final String label;
  final GradeTone tone;
  const RepeatGrade(this.label, this.tone);
}

class RouteGrades {
  final LoopGrade loop;
  final DistanceGrade distance;
  final RepeatGrade repeat;
  const RouteGrades({
    required this.loop,
    required this.distance,
    required this.repeat,
  });
}

/// Loop badge: closed shapes grade by whether they actually looped.
LoopGrade gradeLoop(bool isLoop, bool shapeIsClosed) {
  if (!shapeIsClosed) return const LoopGrade('Point to point', GradeTone.neutral);
  return isLoop
      ? const LoopGrade('Loop ✓', GradeTone.good)
      : const LoopGrade('Loop ✗', GradeTone.bad);
}

/// Distance badge: best-effort is reported honestly, never as target reached.
DistanceGrade gradeDistance(
  double distanceKm,
  double? targetKm,
  bool bestEffort,
) {
  if (targetKm == null) {
    return DistanceGrade(
      '${distanceKm.toStringAsFixed(1)} km',
      GradeTone.neutral,
      distanceKm,
      null,
    );
  }
  if (!bestEffort && (distanceKm - targetKm).abs() < 0.05) {
    return DistanceGrade(
      '${targetKm.toStringAsFixed(1)} km target ✓',
      GradeTone.good,
      distanceKm,
      targetKm,
    );
  }
  final delta = distanceKm - targetKm;
  final sign = delta >= 0 ? '+' : '−';
  return DistanceGrade(
    '$sign${delta.abs().toStringAsFixed(1)} km off target',
    GradeTone.warn,
    distanceKm,
    targetKm,
  );
}

/// Repeat ratio escalates good -> warn -> bad at the contract thresholds.
RepeatGrade gradeRepeat(double repeatRatio) {
  final pct = '${(repeatRatio * 100).round()}% overlap';
  if (repeatRatio <= 0.25) return RepeatGrade(pct, GradeTone.good);
  if (repeatRatio <= 0.4) return RepeatGrade(pct, GradeTone.warn);
  return RepeatGrade(pct, GradeTone.bad);
}

/// Grade a fully-described route in one call.
RouteGrades gradeRoute({
  required bool isLoop,
  required bool shapeIsClosed,
  required double distanceKm,
  required double? targetKm,
  required bool bestEffort,
  required double repeatRatio,
}) =>
    RouteGrades(
      loop: gradeLoop(isLoop, shapeIsClosed),
      distance: gradeDistance(distanceKm, targetKm, bestEffort),
      repeat: gradeRepeat(repeatRatio),
    );
