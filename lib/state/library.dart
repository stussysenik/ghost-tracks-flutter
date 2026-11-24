/// Local-first library controller, keyed by the anonymous device id.

import 'package:flutter/foundation.dart';

import '../domain/route.dart';
import '../services/contracts.dart';

class LibraryController extends ChangeNotifier {
  LibraryController({
    required LibraryService library,
    required IdentityService identity,
  })  : _library = library,
        _identity = identity {
    _init();
  }

  final LibraryService _library;
  final IdentityService _identity;

  String? _deviceId;
  List<SavedRoute> _routes = [];
  bool _isLoading = true;

  String? get deviceId => _deviceId;
  List<SavedRoute> get routes => _routes;
  bool get isLoading => _isLoading;

  Future<void> _init() async {
    _deviceId = await _identity.getDeviceId();
    await refresh();
  }

  Future<void> refresh() async {
    final id = _deviceId;
    if (id == null) return;
    _routes = await _library.listRoutes(id);
    _isLoading = false;
    notifyListeners();
  }

  Future<void> save(GhostRoute route) async {
    final id = _deviceId;
    if (id == null) return;
    await _library.saveRoute(SavedRoute(
      id: '',
      deviceId: id,
      name: route.idea.name,
      emoji: route.idea.emoji,
      category: route.idea.category,
      neighborhoodSlug: route.idea.neighborhoodSlug,
      coordinates: route.coordinates,
      bbox: route.bbox,
      distanceMeters: route.distanceMeters,
      createdAt: 0,
    ));
    await refresh();
  }

  Future<void> remove(String id) async {
    final deviceId = _deviceId;
    if (deviceId == null) return;
    await _library.removeRoute(deviceId, id);
    await refresh();
  }
}
