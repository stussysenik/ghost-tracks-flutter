import 'geo.dart';

class Neighborhood {
  final String slug;
  final String label;
  final String icon;
  final LngLat center;
  final BoundingBox bbox;
  final String seedCity;

  const Neighborhood({
    required this.slug,
    required this.label,
    required this.icon,
    required this.center,
    required this.bbox,
    required this.seedCity,
  });

  Map<String, dynamic> toJson() => {
        'slug': slug,
        'label': label,
        'icon': icon,
        'center': center.toList(),
        'bbox': bbox.toList(),
        'seedCity': seedCity,
      };

  factory Neighborhood.fromJson(Map<String, dynamic> json) => Neighborhood(
        slug: json['slug'] as String,
        label: json['label'] as String,
        icon: json['icon'] as String,
        center: LngLat.fromList(json['center'] as List<dynamic>),
        bbox: BoundingBox.fromList(json['bbox'] as List<dynamic>),
        seedCity: json['seedCity'] as String,
      );

  @override
  bool operator ==(Object other) => other is Neighborhood && other.slug == slug;

  @override
  int get hashCode => slug.hashCode;
}
