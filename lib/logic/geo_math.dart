/// Geo math. Pure functions, no I/O.

import 'dart:math' as math;

import '../domain/geo.dart';

double _toRad(double d) => d * math.pi / 180;

/// Compute the bounding box enclosing all coordinates.
BoundingBox bboxOf(List<LngLat> coords) {
  if (coords.isEmpty) {
    throw ArgumentError('bboxOf: empty coordinate list');
  }
  var minLng = double.infinity;
  var minLat = double.infinity;
  var maxLng = double.negativeInfinity;
  var maxLat = double.negativeInfinity;
  for (final p in coords) {
    if (p.lng < minLng) minLng = p.lng;
    if (p.lat < minLat) minLat = p.lat;
    if (p.lng > maxLng) maxLng = p.lng;
    if (p.lat > maxLat) maxLat = p.lat;
  }
  return BoundingBox(minLng, minLat, maxLng, maxLat);
}

/// Grow a bbox outward by a fraction of its own span (for camera padding).
BoundingBox padBbox(BoundingBox bbox, [double fraction = 0.15]) {
  final dLng = (bbox.maxLng - bbox.minLng) * fraction;
  final dLat = (bbox.maxLat - bbox.minLat) * fraction;
  return BoundingBox(
    bbox.minLng - (dLng != 0 ? dLng : 0.002),
    bbox.minLat - (dLat != 0 ? dLat : 0.002),
    bbox.maxLng + (dLng != 0 ? dLng : 0.002),
    bbox.maxLat + (dLat != 0 ? dLat : 0.002),
  );
}

double _clamp01(double n) => n < 0 ? 0 : n > 1 ? 1 : n;

/// Map a normalized 0..1 point into a bounding box.
/// y is flipped so y=0 (top of shape) maps to the north edge.
LngLat normalizedToLngLat(NormalizedPoint p, BoundingBox bbox) => LngLat(
      bbox.minLng + _clamp01(p.x) * (bbox.maxLng - bbox.minLng),
      bbox.maxLat - _clamp01(p.y) * (bbox.maxLat - bbox.minLat),
    );

/// Center of a bounding box as LngLat.
LngLat bboxCenter(BoundingBox bbox) => LngLat(
      (bbox.minLng + bbox.maxLng) / 2,
      (bbox.minLat + bbox.maxLat) / 2,
    );

/// Cap a bbox's span at `maxSpanKm`, shrinking it to a centered window.
/// A city-wide search hit must become a runnable summon area.
BoundingBox clampBboxSpanKm(BoundingBox bbox, double maxSpanKm) {
  final centerLng = (bbox.minLng + bbox.maxLng) / 2;
  final centerLat = (bbox.minLat + bbox.maxLat) / 2;
  final kmPerDegLng = 111.32 * math.cos(_toRad(centerLat));
  final halfLat = math.min((bbox.maxLat - bbox.minLat) / 2, maxSpanKm / 2 / 111.32);
  final halfLng = math.min(
    (bbox.maxLng - bbox.minLng) / 2,
    maxSpanKm / 2 / (kmPerDegLng != 0 ? kmPerDegLng : 1e-9),
  );
  return BoundingBox(
    centerLng - halfLng,
    centerLat - halfLat,
    centerLng + halfLng,
    centerLat + halfLat,
  );
}

/// Haversine distance in meters between two (lng, lat) points.
double haversineMeters(LngLat a, LngLat b) {
  const R = 6371000.0;
  final dLat = _toRad(b.lat - a.lat);
  final dLng = _toRad(b.lng - a.lng);
  final lat1 = _toRad(a.lat);
  final lat2 = _toRad(b.lat);
  final h = math.pow(math.sin(dLat / 2), 2) +
      math.cos(lat1) * math.cos(lat2) * math.pow(math.sin(dLng / 2), 2);
  return 2 * R * math.asin(math.sqrt(h));
}

/// Total path length in meters along an ordered coordinate list.
double pathLengthMeters(List<LngLat> coords) {
  var total = 0.0;
  for (var i = 1; i < coords.length; i++) {
    total += haversineMeters(coords[i - 1], coords[i]);
  }
  return total;
}
