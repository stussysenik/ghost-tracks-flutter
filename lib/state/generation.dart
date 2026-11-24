/// Pure generation state machine (port of the XState flow):
/// idle -> selectingShape -> generating -> success | failure.

import 'package:flutter/foundation.dart';

import '../domain/neighborhood.dart';
import '../domain/neighborhoods.dart';
import '../domain/route.dart';
import '../domain/shape.dart';
import '../services/contracts.dart';
import '../services/mappers.dart';

enum GenMode { generate, describe, draw }

enum GenStatus { idle, selectingShape, generating, success, failure }

class GenState {
  final GenStatus status;
  final GenMode mode;
  final Sport sport;
  final String? neighborhoodSlug;
  /// Seeded demo areas plus every place the user has searched for.
  final List<Neighborhood> places;
  final GhostRoute? route;
  final String? error;

  const GenState({
    required this.status,
    required this.mode,
    required this.sport,
    required this.neighborhoodSlug,
    required this.places,
    required this.route,
    required this.error,
  });

  GenState copyWith({
    GenStatus? status,
    GenMode? mode,
    Sport? sport,
    String? neighborhoodSlug,
    List<Neighborhood>? places,
    GhostRoute? route,
    String? error,
    bool clearRoute = false,
    bool clearError = false,
    bool clearNeighborhood = false,
  }) =>
      GenState(
        status: status ?? this.status,
        mode: mode ?? this.mode,
        sport: sport ?? this.sport,
        neighborhoodSlug: clearNeighborhood
            ? null
            : neighborhoodSlug ?? this.neighborhoodSlug,
        places: places ?? this.places,
        route: clearRoute ? null : route ?? this.route,
        error: clearError ? null : error ?? this.error,
      );
}

const GenState initialGenState = GenState(
  status: GenStatus.idle,
  mode: GenMode.generate,
  sport: Sport.running,
  neighborhoodSlug: null,
  places: demoNeighborhoods,
  route: null,
  error: null,
);

sealed class GenEvent {
  const GenEvent();
}

class SetMode extends GenEvent {
  final GenMode mode;
  const SetMode(this.mode);
}

class SelectSport extends GenEvent {
  final Sport sport;
  const SelectSport(this.sport);
}

class SelectNeighborhood extends GenEvent {
  final String slug;
  const SelectNeighborhood(this.slug);
}

class AddPlace extends GenEvent {
  final Neighborhood place;
  const AddPlace(this.place);
}

class GenStart extends GenEvent {
  const GenStart();
}

class GenResolve extends GenEvent {
  final GhostRoute route;
  const GenResolve(this.route);
}

class GenReject extends GenEvent {
  final String error;
  const GenReject(this.error);
}

class GenReset extends GenEvent {
  const GenReset();
}

GenState genReducer(GenState state, GenEvent event) => switch (event) {
      SetMode(:final mode) => initialGenState.copyWith(
          mode: mode,
          sport: state.sport,
          places: state.places,
        ),
      SelectSport(:final sport) => state.copyWith(sport: sport),
      SelectNeighborhood(:final slug) => state.copyWith(
          neighborhoodSlug: slug,
          status: GenStatus.selectingShape,
        ),
      AddPlace(:final place) => state.copyWith(
          places: state.places.any((p) => p.slug == place.slug)
              ? state.places
              : [...state.places, place],
        ),
      GenStart() => state.copyWith(
          status: GenStatus.generating,
          clearError: true,
        ),
      GenResolve(:final route) => state.copyWith(
          status: GenStatus.success,
          route: route,
          clearError: true,
        ),
      GenReject(:final error) => state.copyWith(
          status: GenStatus.failure,
          error: error,
        ),
      GenReset() => initialGenState.copyWith(
          mode: state.mode,
          places: state.places,
        ),
    };

bool _canStartState(GenState state) {
  if (state.status == GenStatus.generating) return false;
  return state.mode == GenMode.describe
      ? true
      : state.neighborhoodSlug != null;
}

bool canStart(GenState state) => _canStartState(state);

/// Impure shell: owns the machine and calls the backend through its seam.
class GenerationController extends ChangeNotifier {
  GenerationController({
    required BackendService backend,
    required GeocodeService geocode,
  })  : _backend = backend,
        _geocode = geocode;

  final BackendService _backend;
  final GeocodeService _geocode;
  GenState _state = initialGenState;

  GenState get state => _state;
  bool get canStart => _canStartState(_state);

  void _dispatch(GenEvent event) {
    _state = genReducer(_state, event);
    notifyListeners();
  }

  void setMode(GenMode mode) => _dispatch(SetMode(mode));
  void selectSport(Sport sport) => _dispatch(SelectSport(sport));
  void selectNeighborhood(String slug) => _dispatch(SelectNeighborhood(slug));
  void addPlace(Neighborhood place) => _dispatch(AddPlace(place));
  void reset() => _dispatch(const GenReset());

  Future<void> run({String? prompt}) async {
    _dispatch(const GenStart());
    try {
      if (_state.mode == GenMode.generate) {
        final hood = _state.places
            .where((n) => n.slug == _state.neighborhoodSlug)
            .toList();
        final place = hood.isNotEmpty ? hood.first : demoNeighborhoods.first;
        final route = await _backend.generate(
          sport: _state.sport,
          bbox: place.bbox,
          neighborhoodSlug: place.slug,
        );
        _dispatch(GenResolve(route));
        return;
      }
      final description = prompt?.trim().isNotEmpty == true
          ? prompt!.trim()
          : 'a friendly loop';
      final result = await _backend.describe(description: description);
      _dispatch(GenResolve(describeToGhostRoute(
        result,
        _state.neighborhoodSlug ?? result.neighborhood,
      )));
    } catch (e) {
      _dispatch(GenReject(e.toString()));
    }
  }

  /// Search anywhere on Earth (OSM/Nominatim); returns the top hit or null.
  Future<Neighborhood?> searchNeighborhood(String query) async {
    final results = await _geocode.searchPlaces(query);
    if (results.isEmpty) return null;
    final top = results.first;
    _dispatch(AddPlace(top));
    _dispatch(SelectNeighborhood(top.slug));
    return top;
  }
}
