/// Geo primitives. Pure types, no I/O.
/// Coordinate order follows GeoJSON convention: (lng, lat).

class LngLat {
  final double lng;
  final double lat;

  const LngLat(this.lng, this.lat);

  List<double> toList() => [lng, lat];

  Map<String, dynamic> toJson() => {'lng': lng, 'lat': lat};

  factory LngLat.fromJson(Map<String, dynamic> json) => LngLat(
        (json['lng'] as num).toDouble(),
        (json['lat'] as num).toDouble(),
      );

  factory LngLat.fromList(List<dynamic> values) => LngLat(
        (values[0] as num).toDouble(),
        (values[1] as num).toDouble(),
      );

  @override
  bool operator ==(Object other) =>
      other is LngLat && other.lng == lng && other.lat == lat;

  @override
  int get hashCode => Object.hash(lng, lat);

  @override
  String toString() => 'LngLat($lng, $lat)';
}

/// [minLng, minLat, maxLng, maxLat].
class BoundingBox {
  final double minLng;
  final double minLat;
  final double maxLng;
  final double maxLat;

  const BoundingBox(this.minLng, this.minLat, this.maxLng, this.maxLat);

  List<double> toList() => [minLng, minLat, maxLng, maxLat];

  Map<String, dynamic> toJson() => {
        'min_lng': minLng,
        'min_lat': minLat,
        'max_lng': maxLng,
        'max_lat': maxLat,
      };

  factory BoundingBox.fromJson(Map<String, dynamic> json) => BoundingBox(
        (json['min_lng'] as num).toDouble(),
        (json['min_lat'] as num).toDouble(),
        (json['max_lng'] as num).toDouble(),
        (json['max_lat'] as num).toDouble(),
      );

  factory BoundingBox.fromList(List<dynamic> values) => BoundingBox(
        (values[0] as num).toDouble(),
        (values[1] as num).toDouble(),
        (values[2] as num).toDouble(),
        (values[3] as num).toDouble(),
      );

  @override
  bool operator ==(Object other) =>
      other is BoundingBox &&
      other.minLng == minLng &&
      other.minLat == minLat &&
      other.maxLng == maxLng &&
      other.maxLat == maxLat;

  @override
  int get hashCode => Object.hash(minLng, minLat, maxLng, maxLat);

  @override
  String toString() => 'BoundingBox($minLng, $minLat, $maxLng, $maxLat)';
}

/// A point in normalized 0..1 shape space (origin top-left, y down).
class NormalizedPoint {
  final double x;
  final double y;

  const NormalizedPoint(this.x, this.y);

  Map<String, dynamic> toJson() => {'x': x, 'y': y};

  @override
  bool operator ==(Object other) =>
      other is NormalizedPoint && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);

  @override
  String toString() => 'NormalizedPoint($x, $y)';
}
