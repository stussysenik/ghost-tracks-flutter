import 'package:flutter_test/flutter_test.dart';
import 'package:ghost_tracks/domain/geo.dart';
import 'package:ghost_tracks/logic/geo_math.dart';

void main() {
  group('bboxOf', () {
    test('encloses all coordinates', () {
      final box = bboxOf([
        const LngLat(1, 2),
        const LngLat(3, 4),
        const LngLat(-1, 0),
      ]);
      expect(box.toList(), [-1.0, 0.0, 3.0, 4.0]);
    });

    test('throws on empty input', () {
      expect(() => bboxOf([]), throwsA(isA<ArgumentError>()));
    });
  });

  group('normalizedToLngLat', () {
    const bbox = BoundingBox(10, 50, 20, 60);
    test('maps corners with y flipped (y=0 -> north)', () {
      expect(normalizedToLngLat(const NormalizedPoint(0, 0), bbox),
          const LngLat(10, 60));
      expect(normalizedToLngLat(const NormalizedPoint(1, 1), bbox),
          const LngLat(20, 50));
    });
    test('clamps out-of-range values', () {
      expect(normalizedToLngLat(const NormalizedPoint(-1, 2), bbox),
          const LngLat(10, 50));
    });
  });

  test('padBbox grows outward', () {
    final box = padBbox(const BoundingBox(0, 0, 10, 10), 0.1);
    expect(box.minLng, lessThan(0));
    expect(box.maxLng, greaterThan(10));
    expect(box.minLat, lessThan(0));
    expect(box.maxLat, greaterThan(10));
  });

  test('bboxCenter returns midpoint', () {
    expect(bboxCenter(const BoundingBox(0, 0, 10, 20)),
        const LngLat(5, 10));
  });

  group('clampBboxSpanKm', () {
    test('shrinks an oversized bbox to a centered window', () {
      final box = clampBboxSpanKm(const BoundingBox(13, 52, 14, 53), 5);
      expect(box.maxLat - box.minLat, lessThan(0.05));
      expect(box.maxLng - box.minLng, lessThan(0.09));
      expect(bboxCenter(box), const LngLat(13.5, 52.5));
    });
    test('leaves a small bbox untouched', () {
      const box = BoundingBox(13.4, 52.5, 13.42, 52.515);
      expect(clampBboxSpanKm(box, 5), box);
    });
  });

  group('pathLengthMeters', () {
    test('is zero for a single point', () {
      expect(pathLengthMeters([const LngLat(0, 0)]), 0);
    });
    test('is ~111km per degree of latitude', () {
      final d = pathLengthMeters([const LngLat(0, 0), const LngLat(0, 1)]);
      expect(d, greaterThan(110000));
      expect(d, lessThan(112000));
    });
  });
}
