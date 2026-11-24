/// Local demo engine — identical pure logic, zero secrets, zero backend.
/// Selected when `GHOST_BACKEND_URL` is unset, so the full generate -> draw ->
/// export loop runs offline. The HTTP client implements the same contract.

import '../domain/geo.dart';
import '../domain/neighborhood.dart';
import '../domain/route.dart';
import '../domain/shape.dart';
import '../logic/shape_fit.dart';
import '../logic/shape_generate.dart';
import 'contracts.dart';
import 'mappers.dart';

const WireBBox _demoBBox = WireBBox(14.42, 50.085, 14.45, 50.1);

final List<WireShapeIdea> _demoIdeas = [
  WireShapeIdea(
    name: 'Ghost',
    description: 'A running ghost outline',
    emoji: '👻',
    estimatedDistanceKm: 4.2,
    difficulty: 'moderate',
    controlPoints: [
      const WireCoordinate(14.43, 50.088),
      const WireCoordinate(14.438, 50.091),
      const WireCoordinate(14.428, 50.094),
    ],
    targetArea: 'demo',
  ),
  WireShapeIdea(
    name: 'Star Loop',
    description: 'A five-pointed loop',
    emoji: '⭐',
    estimatedDistanceKm: 5.0,
    difficulty: 'easy',
    controlPoints: [
      const WireCoordinate(14.435, 50.087),
      const WireCoordinate(14.44, 50.093),
      const WireCoordinate(14.43, 50.096),
    ],
    targetArea: 'demo',
  ),
];

class LocalDemoBackend implements BackendService {
  LocalDemoBackend(this._routing);
  final RoutingService _routing;
  final Map<String, int> _credits = {};

  @override
  bool get enabled => false;

  @override
  Future<WireGenerateResponse> generateIdeas({
    LngLat? center,
    double? targetDistanceKm,
    String? neighborhood,
    int count = 3,
  }) async =>
      WireGenerateResponse(
        ideas: _demoIdeas.take(count < 1 ? 1 : count).toList(),
        neighborhood: neighborhood ?? 'demo',
        bbox: _demoBBox,
      );

  @override
  Future<GhostRoute> generate({
    required Sport sport,
    required BoundingBox bbox,
    int count = 3,
    int? seed,
    required String neighborhoodSlug,
  }) async {
    final useSeed = seed ?? DateTime.now().millisecondsSinceEpoch & 0xffff;
    final candidates = generateForSport(sport, count: count, seed: useSeed);
    final best = candidates.first;
    final fitted = fitExprToGhostRoute(
      best.expr,
      bbox,
      FitMeta(
        name: best.label,
        emoji: sportProfiles[sport]!.icon,
        neighborhoodSlug: neighborhoodSlug,
      ),
    );
    try {
      return await _routing.snapRoute(fitted, sport);
    } catch (_) {
      return fitted;
    }
  }

  @override
  Future<WireDescribeResponse> describe({
    required String description,
    LngLat? center,
    double? targetDistanceKm,
    String? neighborhood,
  }) async {
    final idea = _demoIdeas[hashString(description).abs() % _demoIdeas.length];
    return WireDescribeResponse(
      shape: idea,
      neighborhood: neighborhood ?? 'demo',
      bbox: _demoBBox,
      similarityScore: 0.82,
      routedCoordinates: idea.controlPoints
          .map((c) => c.toLngLat().toList())
          .toList(),
      distanceKm: idea.estimatedDistanceKm,
      durationMinutes: (idea.estimatedDistanceKm * 12).round(),
      targetDistanceKm: null,
      bestEffort: false,
      repeatRatio: 0.12,
      isLoop: true,
      shapeIsClosed: true,
    );
  }

  @override
  Future<AreaCheck> checkArea({
    required LngLat center,
    double? targetDistanceKm,
  }) async =>
      const AreaCheck(true, BoundingBox(14.42, 50.085, 14.45, 50.1), null, 'demo');

  @override
  Future<BillingStatus> claimCredit(String licenseKey) async {
    _credits.putIfAbsent(licenseKey, () => 3);
    return BillingStatus(true, _credits[licenseKey]!);
  }

  @override
  Future<BillingStatus> billingStatus(String licenseKey) async {
    _credits.putIfAbsent(licenseKey, () => 3);
    return BillingStatus(true, _credits[licenseKey]!);
  }

  @override
  Future<BillingStatus> consumeCredit(String licenseKey) async {
    final remaining = _credits[licenseKey] ?? 0;
    if (remaining <= 0) return const BillingStatus(false, 0);
    final next = remaining - 1;
    _credits[licenseKey] = next;
    return BillingStatus(true, next);
  }

  @override
  Future<CheckoutResult> checkoutCredits(String licenseKey, {int credits = 5}) async =>
      const CheckoutResult('', 'demo');
}

/// Demo neighborhoods kept here so a backend swap can replace the seed list
/// without touching the picker's surface contract.
List<Neighborhood> demoAreas() => const [
      Neighborhood(
        slug: 'demo',
        label: 'Prague',
        icon: '📍',
        center: LngLat(14.42, 50.085),
        bbox: BoundingBox(14.42, 50.085, 14.45, 50.1),
        seedCity: 'Prague',
      ),
    ];
