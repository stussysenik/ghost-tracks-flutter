import 'package:flutter_test/flutter_test.dart';
import 'package:ghost_tracks/logic/grading.dart';

void main() {
  group('gradeLoop', () {
    test('closed loop that closes is good', () {
      final g = gradeLoop(true, true);
      expect(g.label, 'Loop ✓');
      expect(g.tone, GradeTone.good);
    });
    test('closed shape that fails to close is bad', () {
      expect(gradeLoop(false, true).tone, GradeTone.bad);
    });
    test('open shape is neutral', () {
      final g = gradeLoop(false, false);
      expect(g.label, 'Point to point');
      expect(g.tone, GradeTone.neutral);
    });
  });

  group('gradeDistance', () {
    test('on-target is good', () {
      expect(gradeDistance(5.0, 5.0, false).tone, GradeTone.good);
    });
    test('best-effort miss is honest warn', () {
      final g = gradeDistance(4.2, 5.0, true);
      expect(g.tone, GradeTone.warn);
      expect(g.label, contains('off target'));
      expect(g.achievedKm, 4.2);
    });
    test('no target is neutral', () {
      final g = gradeDistance(3.0, null, false);
      expect(g.tone, GradeTone.neutral);
      expect(g.label, '3.0 km');
    });
  });

  test('gradeRepeat escalates good -> warn -> bad', () {
    expect(gradeRepeat(0.2).tone, GradeTone.good);
    expect(gradeRepeat(0.4).tone, GradeTone.warn);
    expect(gradeRepeat(0.6).tone, GradeTone.bad);
  });

  test('gradeRoute combines all three badges', () {
    final g = gradeRoute(
      isLoop: true,
      shapeIsClosed: true,
      distanceKm: 5,
      targetKm: 5,
      bestEffort: false,
      repeatRatio: 0.2,
    );
    expect(g.loop.tone, GradeTone.good);
    expect(g.distance.tone, GradeTone.good);
    expect(g.repeat.tone, GradeTone.good);
  });
}
