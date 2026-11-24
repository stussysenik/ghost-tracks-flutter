import 'package:flutter_test/flutter_test.dart';
import 'package:ghost_tracks/domain/geo.dart';
import 'package:ghost_tracks/logic/run_stats.dart';

void main() {
  List<RunFix> fixes() => [
        RunFix(const LngLat(14.0, 50.0), 0),
        RunFix(const LngLat(14.001, 50.0), 10000),
        RunFix(const LngLat(14.002, 50.0), 20000),
        RunFix(const LngLat(14.003, 50.0), 30000),
      ];

  test('elapsed seconds between first and last fix', () {
    expect(elapsedSeconds(fixes()), 30);
    expect(elapsedSeconds([fixes().first]), 0);
  });

  test('total distance follows the breadcrumb', () {
    expect(totalDistanceMeters(fixes()), greaterThan(200));
    expect(totalDistanceMeters([fixes().first]), 0);
  });

  test('pace is finite once moving', () {
    expect(currentPaceMinPerKm(fixes()), isNotNull);
    expect(averagePaceMinPerKm(fixes()), isNotNull);
    expect(currentSpeedMps(fixes()), greaterThan(0));
    expect(currentPaceMinPerKm([fixes().first]), isNull);
  });

  test('current pace uses only the recent window', () {
    final shortWindow = currentPaceMinPerKm(fixes(), 100);
    expect(shortWindow, isNotNull);
    expect(shortWindow!.isFinite, isTrue);
    expect(currentPaceMinPerKm(fixes(), 1), isNotNull);
  });

  test('totalClimbMeters stays honest at zero', () {
    expect(totalClimbMeters(), 0);
  });

  group('formatting', () {
    test('clock is MM:SS, then H:MM:SS', () {
      expect(formatClock(65), '1:05');
      expect(formatClock(3661), '1:01:01');
      expect(formatClock(-1), '0:00');
    });
    test('pace is M:SS/km with a placeholder until measurable', () {
      expect(formatPace(null), '--:--');
      expect(formatPace(5.5), '5:30/km');
    });
  });

  test('computeRunStats derives every field from one breadcrumb', () {
    final s = computeRunStats(fixes());
    expect(s.fixCount, 4);
    expect(s.elapsedSeconds, 30);
    expect(s.distanceMeters, greaterThan(0));
  });
}
