/// Device location seam via geolocator. The reducers never touch the device;
/// this adapter translates fixes into timestamped RunFix events.

import 'package:geolocator/geolocator.dart';

import '../domain/geo.dart';
import '../logic/run_stats.dart';
import 'contracts.dart';

class GeoLocationService implements LocationService {
  @override
  Future<bool> hasServicesEnabled() => Geolocator.isLocationServiceEnabled();

  @override
  Future<bool> requestForegroundPermission() async {
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse;
  }

  @override
  Future<LngLat?> currentPosition() async {
    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
      ),
    );
    return LngLat(pos.longitude, pos.latitude);
  }

  @override
  Stream<RunFix> watchPosition() => Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 1,
        ),
      ).map((pos) => RunFix(
            LngLat(pos.longitude, pos.latitude),
            pos.timestamp.millisecondsSinceEpoch,
          ));
}
