/// Pure run statistics — the measured truth behind the on-wrist readback.
/// No Flutter, no clock: every input is an argument, fully unit-testable.
/// Per Law 2 these values surface only during an active run.

import '../domain/geo.dart';
import 'geo_math.dart';

class RunFix {
  final LngLat position;
  /// Epoch milliseconds of the fix.
  final int timestamp;

  const RunFix(this.position, this.timestamp);
}

double? _toMinPerKm(double meters, double seconds) {
  if (seconds <= 0 || meters <= 0) return null;
  final km = meters / 1000;
  return (seconds / 60) / km;
}

double elapsedSeconds(List<RunFix> fixes) {
  if (fixes.length < 2) return 0;
  return (fixes.last.timestamp - fixes.first.timestamp) / 1000;
}

double totalDistanceMeters(List<RunFix> fixes) {
  if (fixes.length < 2) return 0;
  return pathLengthMeters(fixes.map((f) => f.position).toList());
}

/// Current pace over the most recent `windowMeters`, in min/km.
double? currentPaceMinPerKm(List<RunFix> fixes, [double windowMeters = 200]) {
  if (fixes.length < 2) return null;
  var remaining = windowMeters;
  var seconds = 0.0;
  var covered = 0.0;
  for (var i = fixes.length - 1; i > 0; i--) {
    final seg = haversineMeters(fixes[i - 1].position, fixes[i].position);
    final dt = (fixes[i].timestamp - fixes[i - 1].timestamp) / 1000;
    if (seg >= remaining) {
      seconds += dt * (remaining / seg);
      covered += remaining;
      break;
    }
    seconds += dt;
    covered += seg;
    remaining -= seg;
  }
  if (covered <= 0) return null;
  return _toMinPerKm(covered, seconds);
}

double? averagePaceMinPerKm(List<RunFix> fixes) =>
    _toMinPerKm(totalDistanceMeters(fixes), elapsedSeconds(fixes));

double currentSpeedMps(List<RunFix> fixes) {
  if (fixes.length < 2) return 0;
  final dt = (fixes.last.timestamp - fixes[fixes.length - 2].timestamp) / 1000;
  if (dt <= 0) return 0;
  return haversineMeters(
        fixes[fixes.length - 2].position,
        fixes.last.position,
      ) /
      dt;
}

/// Altitude is unreliable; report 0 honestly rather than fabricate a number.
double totalClimbMeters() => 0;

class RunStats {
  final double elapsedSeconds;
  final double distanceMeters;
  final double? averagePaceMinPerKm;
  final double? currentPaceMinPerKm;
  final double speedMps;
  final int fixCount;

  const RunStats({
    required this.elapsedSeconds,
    required this.distanceMeters,
    required this.averagePaceMinPerKm,
    required this.currentPaceMinPerKm,
    required this.speedMps,
    required this.fixCount,
  });
}

RunStats computeRunStats(List<RunFix> fixes) => RunStats(
      elapsedSeconds: elapsedSeconds(fixes),
      distanceMeters: totalDistanceMeters(fixes),
      averagePaceMinPerKm: averagePaceMinPerKm(fixes),
      currentPaceMinPerKm: currentPaceMinPerKm(fixes),
      speedMps: currentSpeedMps(fixes),
      fixCount: fixes.length,
    );

/// Format seconds as MM:SS (or H:MM:SS past an hour).
String formatClock(double totalSeconds) {
  final s = totalSeconds < 0 ? 0 : totalSeconds.floor();
  final h = s ~/ 3600;
  final m = (s % 3600) ~/ 60;
  final sec = s % 60;
  final mm = m.toString().padLeft(2, '0');
  final ss = sec.toString().padLeft(2, '0');
  return h > 0 ? '$h:$mm:$ss' : '$m:$ss';
}

/// Format a min/km pace as M:SS/km, or '--:--' when not yet measurable.
String formatPace(double? pace) {
  if (pace == null || !pace.isFinite) return '--:--';
  final m = pace.floor();
  final s = ((pace - m) * 60).round();
  return '$m:${s.toString().padLeft(2, '0')}/km';
}
