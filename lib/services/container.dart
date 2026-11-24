/// Composition root. The only place concrete adapters are chosen. Set
/// `GHOST_BACKEND_URL` (via `--dart-define`) to switch from the local demo
/// engine to the HTTP backend; nothing in `state/` or `ui/` changes.

import 'package:shared_preferences/shared_preferences.dart';

import 'contracts.dart';
import 'geocode_nominatim.dart';
import 'gpx.dart';
import 'local_demo.dart';
import 'location.dart';
import 'remote_backend.dart';
import 'routing_osrm.dart';
import 'storage.dart';

class ServiceContainer {
  ServiceContainer({
    required this.backend,
    required this.routing,
    required this.geocode,
    required this.library,
    required this.identity,
    required this.location,
    required this.gpx,
  });

  final BackendService backend;
  final RoutingService routing;
  final GeocodeService geocode;
  final LibraryService library;
  final IdentityService identity;
  final LocationService location;
  final GpxService gpx;

  static Future<ServiceContainer> create() async {
    const backendUrl = String.fromEnvironment('GHOST_BACKEND_URL');
    final routing = OsrmRoutingService();
    final backend = backendUrl.isEmpty
        ? LocalDemoBackend(routing)
        : RemoteBackend(baseUrl: backendUrl);
    final prefs = await SharedPreferences.getInstance();
    return ServiceContainer(
      backend: backend,
      routing: routing,
      geocode: NominatimGeocodeService(),
      library: LocalLibraryService(prefs),
      identity: LocalIdentityService(prefs),
      location: GeoLocationService(),
      gpx: NativeGpxService(),
    );
  }
}
