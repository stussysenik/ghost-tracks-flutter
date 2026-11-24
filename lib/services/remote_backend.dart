/// Typed HTTP client for the reference FastAPI backend — the single remote
/// seam. This class knows the wire contract and nothing about the UI.

import 'dart:convert' as convert;

import 'package:http/http.dart' as http;

import '../domain/geo.dart';
import '../domain/route.dart';
import '../domain/shape.dart';
import 'contracts.dart';
import 'mappers.dart';

class RemoteBackend implements BackendService {
  RemoteBackend({required String baseUrl, http.Client? client})
      : _base = baseUrl.replaceAll(RegExp(r'/+$'), ''),
        _client = client ?? http.Client();

  final String _base;
  final http.Client _client;

  @override
  bool get enabled => true;

  Future<dynamic> _post(String path, Map<String, dynamic> body) async {
    final res = await _client.post(
      Uri.parse('$_base$path'),
      headers: {'Content-Type': 'application/json'},
      body: convert.jsonEncode(body),
    );
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('$path failed (${res.statusCode}): ${res.body}');
    }
    return convert.jsonDecode(res.body);
  }

  Future<dynamic> _get(String path, Map<String, String> query) async {
    final uri = Uri.parse('$_base$path').replace(queryParameters: query);
    final res = await _client.get(uri);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('$path failed (${res.statusCode}): ${res.body}');
    }
    return convert.jsonDecode(res.body);
  }

  @override
  Future<WireGenerateResponse> generateIdeas({
    LngLat? center,
    double? targetDistanceKm,
    String? neighborhood,
    int count = 3,
  }) async {
    final json = await _post('/generate', {
      'center': center?.toJson(),
      'target_distance_km': targetDistanceKm ?? 5,
      'neighborhood': neighborhood,
      'count': count,
    });
    return WireGenerateResponse.fromJson(json as Map<String, dynamic>);
  }

  @override
  Future<GhostRoute> generate({
    required Sport sport,
    required BoundingBox bbox,
    int count = 3,
    int? seed,
    required String neighborhoodSlug,
  }) async {
    final ideas = await generateIdeas(
      targetDistanceKm: sportProfiles[sport]!.typicalDistanceKm.first,
      neighborhood: neighborhoodSlug,
      count: count,
    );
    return generatedIdeaToGhostRoute(ideas, neighborhoodSlug);
  }

  @override
  Future<WireDescribeResponse> describe({
    required String description,
    LngLat? center,
    double? targetDistanceKm,
    String? neighborhood,
  }) async {
    final json = await _post('/describe', {
      'description': description,
      'center': center?.toJson(),
      'target_distance_km': targetDistanceKm,
      'neighborhood': neighborhood,
    });
    return WireDescribeResponse.fromJson(json as Map<String, dynamic>);
  }

  @override
  Future<AreaCheck> checkArea({
    required LngLat center,
    double? targetDistanceKm,
  }) async {
    final json = await _post('/area/check', {
      'center': center.toJson(),
      'target_distance_km': targetDistanceKm,
    });
    return AreaCheck.fromJson(json as Map<String, dynamic>);
  }

  @override
  Future<BillingStatus> claimCredit(String licenseKey) async {
    final json = await _post('/billing/claim', {'license_key': licenseKey});
    return BillingStatus.fromJson(json as Map<String, dynamic>);
  }

  @override
  Future<BillingStatus> billingStatus(String licenseKey) async {
    final json = await _get('/billing/status', {'license_key': licenseKey});
    return BillingStatus.fromJson(json as Map<String, dynamic>);
  }

  @override
  Future<BillingStatus> consumeCredit(String licenseKey) async {
    final json = await _post('/billing/consume', {'license_key': licenseKey});
    return BillingStatus(
      json['ok'] as bool? ?? false,
      json['remaining'] as int? ?? 0,
    );
  }

  @override
  Future<CheckoutResult> checkoutCredits(String licenseKey,
          {int credits = 5}) async =>
      CheckoutResult.fromJson(
        (await _post('/billing/checkout', {
          'license_key': licenseKey,
          'credits': credits,
        })) as Map<String, dynamic>,
      );
}
