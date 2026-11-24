/// OSRM over OpenStreetMap data (FOSSGIS public instances — free, keyless).
/// The `RoutingService` seam keeps the provider swappable. Offline-first:
/// callers treat a thrown RoutingError as "keep the fitted geometry".

import 'dart:convert' as convert;
import 'dart:math' as math;

import 'package:http/http.dart' as http;

import '../domain/errors.dart';
import '../domain/geo.dart';
import '../domain/route.dart';
import '../domain/shape.dart';
import '../logic/geo_math.dart';
import 'contracts.dart';

const int _maxWaypoints = 25;
const String _profileBase = 'https://routing.openstreetmap.de';

String _osrmPath(Sport sport) =>
    sport == Sport.cycling ? 'routed-bike' : 'routed-foot';

String _osrmProfile(Sport sport) =>
    sport == Sport.cycling ? 'bike' : 'foot';

class OsrmRoutingService implements RoutingService {
  OsrmRoutingService({http.Client? client}) : _client = client ?? http.Client();
  final http.Client _client;

  @override
  Future<List<LngLat>> snapToStreets(List<LngLat> points, Sport sport) async {
    if (points.length < 2) {
      throw const RoutingError(
        RoutingErrorKind.empty,
        'need at least two control points',
        segmentIndex: 0,
      );
    }

    final chunks = <List<LngLat>>[];
    for (var i = 0; i < points.length - 1; i += _maxWaypoints - 1) {
      chunks.add(points.sublist(
        i,
        math.min(i + _maxWaypoints, points.length),
      ));
    }

    final legs = await Future.wait(
      List.generate(
        chunks.length,
        (i) => _requestLeg(chunks[i], i * (_maxWaypoints - 1), sport),
      ),
    );

    final joined = <LngLat>[];
    for (var i = 0; i < legs.length; i++) {
      joined.addAll(i == 0 ? legs[i] : legs[i].skip(1));
    }
    return joined;
  }

  Future<List<LngLat>> _requestLeg(
    List<LngLat> chunk,
    int startIndex,
    Sport sport,
  ) async {
    final coordStr = chunk.map((p) => '${p.lng},${p.lat}').join(';');
    final url =
        '$_profileBase/${_osrmPath(sport)}/route/v1/${_osrmProfile(sport)}/$coordStr'
        '?overview=full&geometries=geojson';
    late final http.Response res;
    try {
      res = await _client.get(Uri.parse(url));
    } catch (_) {
      throw RoutingError(
        RoutingErrorKind.providerUnavailable,
        'network unreachable at segment $startIndex',
        segmentIndex: startIndex,
      );
    }
    if (res.statusCode != 200) {
      throw RoutingError(
        RoutingErrorKind.providerUnavailable,
        'routing failed (${res.statusCode}) at segment $startIndex',
        segmentIndex: startIndex,
      );
    }
    final data = convert.jsonDecode(res.body) as Map<String, dynamic>;
    final routes = data['routes'] as List<dynamic>?;
    final geometry = (routes != null && routes.isNotEmpty)
        ? routes.first['geometry'] as Map<String, dynamic>?
        : null;
    final line = geometry?['coordinates'] as List<dynamic>?;
    if (data['code'] != 'Ok' || line == null || line.isEmpty) {
      throw RoutingError(
        RoutingErrorKind.unroutableSegment,
        'unroutable segment at index $startIndex',
        segmentIndex: startIndex,
      );
    }
    return line.map((c) => LngLat.fromList(c as List<dynamic>)).toList();
  }

  @override
  Future<GhostRoute> snapRoute(GhostRoute route, Sport sport) async {
    final snapped = await snapToStreets(route.idea.controlPoints, sport);
    final meters = pathLengthMeters(snapped);
    final start = snapped.first;
    final end = snapped.last;
    return GhostRoute(
      idea: route.idea,
      coordinates: snapped,
      bbox: route.bbox,
      distanceMeters: meters,
      grading: GradingSignals(
        distanceKm: meters / 1000,
        durationMinutes: (meters / 1000 * 12).round(),
        targetDistanceKm: route.grading.targetDistanceKm,
        bestEffort: route.grading.bestEffort,
        repeatRatio: route.grading.repeatRatio,
        isLoop: math.sqrt((end.lng - start.lng) * (end.lng - start.lng) +
                (end.lat - start.lat) * (end.lat - start.lat)) <
            0.0005,
        shapeIsClosed: route.grading.shapeIsClosed,
      ),
    );
  }
}
