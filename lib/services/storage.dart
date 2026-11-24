/// Local-first persistence — library, anonymous device id, license key.
/// Server-sync-ready: docs are keyed by deviceId and sorted newest-first.

import 'dart:convert' as convert;

import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../domain/route.dart';
import 'contracts.dart';

const String _libraryKey = 'ghosttracks.library.v1';
const String _deviceKey = 'ghosttracks.deviceId';
const String _licenseKey = 'ghosttracks.licenseKey';

class LocalLibraryService implements LibraryService {
  LocalLibraryService(this._prefs);
  final SharedPreferences _prefs;

  List<SavedRoute> _readAll() {
    final raw = _prefs.getString(_libraryKey);
    if (raw == null) return [];
    try {
      final decoded = convert.jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((r) => SavedRoute.fromJson(r as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  void _writeAll(List<SavedRoute> routes) {
    _prefs.setString(
      _libraryKey,
      convert.jsonEncode(routes.map((r) => r.toJson()).toList()),
    );
  }

  @override
  Future<List<SavedRoute>> listRoutes(String deviceId) async {
    final all = _readAll();
    final matching =
        all.where((r) => r.deviceId == deviceId).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return matching;
  }

  @override
  Future<SavedRoute> saveRoute(SavedRoute draft) async {
    final all = _readAll();
    final saved = SavedRoute(
      id: const Uuid().v4(),
      deviceId: draft.deviceId,
      name: draft.name,
      emoji: draft.emoji,
      category: draft.category,
      neighborhoodSlug: draft.neighborhoodSlug,
      coordinates: draft.coordinates,
      bbox: draft.bbox,
      distanceMeters: draft.distanceMeters,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    _writeAll([saved, ...all]);
    return saved;
  }

  @override
  Future<void> removeRoute(String deviceId, String id) async {
    _writeAll(_readAll()
        .where((r) => !(r.deviceId == deviceId && r.id == id))
        .toList());
  }
}

class LocalIdentityService implements IdentityService {
  LocalIdentityService(this._prefs);
  final SharedPreferences _prefs;

  @override
  Future<String> getDeviceId() async => _stableId(_deviceKey);

  @override
  Future<String> getLicenseKey() async => _stableId(_licenseKey);

  String _stableId(String key) {
    final existing = _prefs.getString(key);
    if (existing != null) return existing;
    final id = const Uuid().v4();
    _prefs.setString(key, id);
    return id;
  }
}
