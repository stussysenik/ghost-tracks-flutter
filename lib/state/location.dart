/// Location onboarding: idle -> requesting -> granted | denied | unavailable.
/// The map renders on its fallback center until the ask resolves.

import 'package:flutter/foundation.dart';

import '../domain/geo.dart';
import '../services/contracts.dart';

enum LocationStatus { idle, requesting, granted, denied, unavailable }

class LocationState {
  final LocationStatus status;
  final LngLat? position;
  final String? error;

  const LocationState({
    required this.status,
    required this.position,
    required this.error,
  });
}

const LocationState initialLocationState = LocationState(
  status: LocationStatus.idle,
  position: null,
  error: null,
);

sealed class LocationEvent {
  const LocationEvent();
}

class LocationRequest extends LocationEvent {
  const LocationRequest();
}

class LocationGrant extends LocationEvent {
  final LngLat position;
  const LocationGrant(this.position);
}

class LocationDeny extends LocationEvent {
  const LocationDeny();
}

class LocationUnavailable extends LocationEvent {
  const LocationUnavailable();
}

class LocationReset extends LocationEvent {
  const LocationReset();
}

LocationState locationReducer(LocationState state, LocationEvent event) =>
    switch (event) {
      LocationRequest() => LocationState(
          status: LocationStatus.requesting,
          position: state.position,
          error: null,
        ),
      LocationGrant(:final position) => LocationState(
          status: LocationStatus.granted,
          position: position,
          error: null,
        ),
      LocationDeny() => LocationState(
          status: LocationStatus.denied,
          position: state.position,
          error: 'Location permission denied',
        ),
      LocationUnavailable() => LocationState(
          status: LocationStatus.unavailable,
          position: state.position,
          error: 'Location services are off',
        ),
      LocationReset() => initialLocationState,
    };

bool locationResolved(LocationState state) =>
    state.status == LocationStatus.granted ||
    state.status == LocationStatus.denied ||
    state.status == LocationStatus.unavailable;

class LocationController extends ChangeNotifier {
  LocationController(this._location) {
    request();
  }
  final LocationService _location;
  LocationState _state = initialLocationState;

  LocationState get state => _state;

  void _dispatch(LocationEvent event) {
    _state = locationReducer(_state, event);
    notifyListeners();
  }

  Future<void> request() async {
    _dispatch(const LocationRequest());
    try {
      if (!await _location.hasServicesEnabled()) {
        _dispatch(const LocationUnavailable());
        return;
      }
      if (!await _location.requestForegroundPermission()) {
        _dispatch(const LocationDeny());
        return;
      }
      final position = await _location.currentPosition();
      if (position == null) {
        _dispatch(const LocationUnavailable());
        return;
      }
      _dispatch(LocationGrant(position));
    } catch (_) {
      _dispatch(const LocationUnavailable());
    }
  }
}
