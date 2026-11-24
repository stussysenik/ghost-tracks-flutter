/// The seam between the Flutter client and every side-effecting adapter.
/// The UI depends only on these abstractions. Swapping the HTTP backend for
/// the local demo engine (or a different provider) changes no view or state.

import '../domain/geo.dart';
import '../domain/neighborhood.dart';
import '../domain/route.dart';
import '../domain/shape.dart';
import '../logic/run_stats.dart';

class WireCoordinate {
  final double lng;
  final double lat;
  const WireCoordinate(this.lng, this.lat);

  Map<String, dynamic> toJson() => {'lng': lng, 'lat': lat};

  factory WireCoordinate.fromJson(Map<String, dynamic> j) =>
      WireCoordinate((j['lng'] as num).toDouble(), (j['lat'] as num).toDouble());

  LngLat toLngLat() => LngLat(lng, lat);
}

class WireBBox {
  final double minLng;
  final double minLat;
  final double maxLng;
  final double maxLat;
  const WireBBox(this.minLng, this.minLat, this.maxLng, this.maxLat);

  Map<String, dynamic> toJson() => {
        'min_lng': minLng,
        'min_lat': minLat,
        'max_lng': maxLng,
        'max_lat': maxLat,
      };

  factory WireBBox.fromJson(Map<String, dynamic> j) => WireBBox(
        (j['min_lng'] as num).toDouble(),
        (j['min_lat'] as num).toDouble(),
        (j['max_lng'] as num).toDouble(),
        (j['max_lat'] as num).toDouble(),
      );

  BoundingBox toBoundingBox() =>
      BoundingBox(minLng, minLat, maxLng, maxLat);
}

class WireShapeIdea {
  final String name;
  final String description;
  final String emoji;
  final double estimatedDistanceKm;
  final String difficulty;
  final List<WireCoordinate> controlPoints;
  final String targetArea;

  const WireShapeIdea({
    required this.name,
    required this.description,
    required this.emoji,
    required this.estimatedDistanceKm,
    required this.difficulty,
    required this.controlPoints,
    required this.targetArea,
  });

  factory WireShapeIdea.fromJson(Map<String, dynamic> j) => WireShapeIdea(
        name: j['name'] as String,
        description: (j['description'] as String?) ?? '',
        emoji: j['emoji'] as String,
        estimatedDistanceKm: (j['estimated_distance_km'] as num).toDouble(),
        difficulty: j['difficulty'] as String? ?? 'moderate',
        controlPoints: (j['control_points'] as List<dynamic>)
            .map((c) => WireCoordinate.fromJson(c as Map<String, dynamic>))
            .toList(),
        targetArea: j['target_area'] as String? ?? 'demo',
      );
}

class WireGenerateResponse {
  final List<WireShapeIdea> ideas;
  final String neighborhood;
  final WireBBox bbox;

  const WireGenerateResponse({
    required this.ideas,
    required this.neighborhood,
    required this.bbox,
  });

  factory WireGenerateResponse.fromJson(Map<String, dynamic> j) =>
      WireGenerateResponse(
        ideas: (j['ideas'] as List<dynamic>)
            .map((i) => WireShapeIdea.fromJson(i as Map<String, dynamic>))
            .toList(),
        neighborhood: j['neighborhood'] as String? ?? 'demo',
        bbox: WireBBox.fromJson(j['bbox'] as Map<String, dynamic>),
      );
}

class WireDescribeResponse {
  final WireShapeIdea shape;
  final String neighborhood;
  final WireBBox bbox;
  final double similarityScore;
  final List<List<double>> routedCoordinates;
  final double distanceKm;
  final int durationMinutes;
  final double? targetDistanceKm;
  final bool bestEffort;
  final double repeatRatio;
  final bool isLoop;
  final bool shapeIsClosed;

  const WireDescribeResponse({
    required this.shape,
    required this.neighborhood,
    required this.bbox,
    required this.similarityScore,
    required this.routedCoordinates,
    required this.distanceKm,
    required this.durationMinutes,
    required this.targetDistanceKm,
    required this.bestEffort,
    required this.repeatRatio,
    required this.isLoop,
    required this.shapeIsClosed,
  });

  factory WireDescribeResponse.fromJson(Map<String, dynamic> j) =>
      WireDescribeResponse(
        shape: WireShapeIdea.fromJson(j['shape'] as Map<String, dynamic>),
        neighborhood: j['neighborhood'] as String? ?? 'demo',
        bbox: WireBBox.fromJson(j['bbox'] as Map<String, dynamic>),
        similarityScore: (j['similarity_score'] as num?)?.toDouble() ?? 0,
        routedCoordinates: (j['routed_coordinates'] as List<dynamic>)
            .map((c) => (c as List<dynamic>)
                .map((n) => (n as num).toDouble())
                .toList())
            .toList(),
        distanceKm: (j['distance_km'] as num).toDouble(),
        durationMinutes: j['duration_minutes'] as int,
        targetDistanceKm: j['target_distance_km'] == null
            ? null
            : (j['target_distance_km'] as num).toDouble(),
        bestEffort: j['best_effort'] as bool? ?? false,
        repeatRatio: (j['repeat_ratio'] as num?)?.toDouble() ?? 0,
        isLoop: j['is_loop'] as bool? ?? false,
        shapeIsClosed: j['shape_is_closed'] as bool? ?? false,
      );
}

class AreaCheck {
  final bool ok;
  final BoundingBox bbox;
  final int? wayCount;
  final String message;
  const AreaCheck(this.ok, this.bbox, this.wayCount, this.message);

  factory AreaCheck.fromJson(Map<String, dynamic> j) => AreaCheck(
        j['ok'] as bool,
        WireBBox.fromJson(j['bbox'] as Map<String, dynamic>).toBoundingBox(),
        j['way_count'] as int?,
        j['message'] as String? ?? '',
      );
}

class BillingStatus {
  final bool licensed;
  final int remaining;
  const BillingStatus(this.licensed, this.remaining);

  Map<String, dynamic> toJson() => {'licensed': licensed, 'remaining': remaining};

  factory BillingStatus.fromJson(Map<String, dynamic> j) =>
      BillingStatus(j['licensed'] as bool, j['remaining'] as int);
}

class CheckoutResult {
  final String sessionUrl;
  final String sessionId;
  const CheckoutResult(this.sessionUrl, this.sessionId);

  factory CheckoutResult.fromJson(Map<String, dynamic> j) =>
      CheckoutResult(j['session_url'] as String? ?? '', j['session_id'] as String? ?? '');
}

/// The single backend seam.
abstract class BackendService {
  /// False when running the local demo engine (no `GHOST_BACKEND_URL`).
  bool get enabled;

  Future<WireGenerateResponse> generateIdeas({
    LngLat? center,
    double? targetDistanceKm,
    String? neighborhood,
    int count = 3,
  });

  Future<GhostRoute> generate({
    required Sport sport,
    required BoundingBox bbox,
    int count = 3,
    int? seed,
    required String neighborhoodSlug,
  });

  Future<WireDescribeResponse> describe({
    required String description,
    LngLat? center,
    double? targetDistanceKm,
    String? neighborhood,
  });

  Future<AreaCheck> checkArea({
    required LngLat center,
    double? targetDistanceKm,
  });

  Future<BillingStatus> claimCredit(String licenseKey);
  Future<BillingStatus> billingStatus(String licenseKey);
  Future<BillingStatus> consumeCredit(String licenseKey);
  Future<CheckoutResult> checkoutCredits(String licenseKey, {int credits = 5});
}

/// Provider-agnostic street snapping seam.
abstract class RoutingService {
  Future<List<LngLat>> snapToStreets(List<LngLat> points, Sport sport);
  Future<GhostRoute> snapRoute(GhostRoute route, Sport sport);
}

/// Keyless place search seam.
abstract class GeocodeService {
  Future<List<Neighborhood>> searchPlaces(String query, {int limit = 5});
}

/// Local-first library seam, keyed by an anonymous device id.
abstract class LibraryService {
  Future<List<SavedRoute>> listRoutes(String deviceId);
  Future<SavedRoute> saveRoute(SavedRoute draft);
  Future<void> removeRoute(String deviceId, String id);
}

/// Stable anonymous identities: device id + billing license key.
abstract class IdentityService {
  Future<String> getDeviceId();
  Future<String> getLicenseKey();
}

/// Device location seam (permission, one-shot fix, live stream).
abstract class LocationService {
  Future<bool> hasServicesEnabled();
  Future<bool> requestForegroundPermission();
  Future<LngLat?> currentPosition();
  Stream<RunFix> watchPosition();
}

/// GPX export seam.
abstract class GpxService {
  Future<void> export(GhostRoute route);
}
