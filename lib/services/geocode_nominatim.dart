/// Nominatim over OpenStreetMap data (free, keyless). Turns a typed query into
/// selectable Neighborhoods. Offline or empty results resolve to [] — the
/// seeded chips remain the offline floor.

import 'dart:convert' as convert;

import 'package:http/http.dart' as http;

import '../domain/geo.dart';
import '../domain/neighborhood.dart';
import '../logic/geo_math.dart';
import 'contracts.dart';

const double _maxAreaSpanKm = 5;
const String _nominatim = 'https://nominatim.openstreetmap.org/search';

class NominatimGeocodeService implements GeocodeService {
  NominatimGeocodeService({http.Client? client})
      : _client = client ?? http.Client();
  final http.Client _client;

  @override
  Future<List<Neighborhood>> searchPlaces(String query, {int limit = 5}) async {
    final q = query.trim();
    if (q.isEmpty) return [];
    final uri = Uri.parse(
      '$_nominatim?q=${Uri.encodeComponent(q)}&format=jsonv2'
      '&limit=$limit&addressdetails=1',
    );
    late final http.Response res;
    try {
      res = await _client.get(uri, headers: {'Accept-Language': 'en'});
    } catch (_) {
      return [];
    }
    if (res.statusCode != 200) return [];
    final hits = convert.jsonDecode(res.body) as List<dynamic>;
    return hits
        .map((h) => _toNeighborhood(h as Map<String, dynamic>))
        .whereType<Neighborhood>()
        .toList();
  }

  Neighborhood? _toNeighborhood(Map<String, dynamic> hit) {
    final box = hit['boundingbox'] as List<dynamic>?;
    final lat = double.tryParse(hit['lat'] as String? ?? '');
    final lng = double.tryParse(hit['lon'] as String? ?? '');
    if (box == null || box.length != 4 || lat == null || lng == null) {
      return null;
    }
    // Nominatim boundingbox order is [south, north, west, east].
    final parsed = box.map((v) => double.tryParse(v as String? ?? '')).toList();
    if (parsed.any((v) => v == null)) return null;
    final south = parsed[0]!;
    final north = parsed[1]!;
    final west = parsed[2]!;
    final east = parsed[3]!;
    final label = (hit['name'] as String?)?.trim().isNotEmpty == true
        ? (hit['name'] as String).trim()
        : (hit['display_name'] as String?)?.split(',').first.trim();
    if (label == null || label.isEmpty || south >= north || west >= east) {
      return null;
    }
    final address = (hit['address'] as Map<String, dynamic>?) ?? {};
    final city = address['city'] ??
        address['town'] ??
        address['village'] ??
        address['municipality'] ??
        address['state'] ??
        address['country'] ??
        label;
    return Neighborhood(
      slug: 'osm-${hit['place_id']}',
      label: label,
      icon: '📍',
      center: LngLat(lng, lat),
      bbox: clampBboxSpanKm(
        BoundingBox(west, south, east, north),
        _maxAreaSpanKm,
      ),
      seedCity: city as String,
    );
  }
}
