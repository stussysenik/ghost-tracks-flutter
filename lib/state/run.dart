/// The active-run state machine — impossible states unrepresentable.
/// idle -> running <-> paused -> stopped. Time lives in the fixes, not a clock.

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../domain/geo.dart';
import '../logic/run_stats.dart';
import '../services/contracts.dart';

enum RunStatus { idle, running, paused, stopped }

class RunState {
  final RunStatus status;
  final List<RunFix> fixes;

  const RunState({required this.status, required this.fixes});
}

const RunState initialRunState = RunState(status: RunStatus.idle, fixes: []);

sealed class RunEvent {
  const RunEvent();
}

class RunStart extends RunEvent {
  const RunStart();
}

class RunFixEvent extends RunEvent {
  final LngLat position;
  final int timestamp;
  const RunFixEvent(this.position, this.timestamp);
}

class RunPause extends RunEvent {
  const RunPause();
}

class RunResume extends RunEvent {
  const RunResume();
}

class RunStop extends RunEvent {
  const RunStop();
}

class RunReset extends RunEvent {
  const RunReset();
}

RunState runReducer(RunState state, RunEvent event) => switch (event) {
      RunStart() => state.status == RunStatus.running
          ? state
          : const RunState(status: RunStatus.running, fixes: []),
      RunFixEvent(:final position, :final timestamp) =>
        state.status != RunStatus.running
            ? state
            : RunState(
                status: state.status,
                fixes: [...state.fixes, RunFix(position, timestamp)],
              ),
      RunPause() => state.status != RunStatus.running
          ? state
          : RunState(status: RunStatus.paused, fixes: state.fixes),
      RunResume() => state.status != RunStatus.paused
          ? state
          : RunState(status: RunStatus.running, fixes: state.fixes),
      RunStop() => (state.status == RunStatus.idle ||
              state.status == RunStatus.stopped)
          ? state
          : RunState(status: RunStatus.stopped, fixes: state.fixes),
      RunReset() => initialRunState,
    };

class RunController extends ChangeNotifier {
  RunController(this._location);
  final LocationService _location;
  StreamSubscription<RunFix>? _sub;

  RunState _state = initialRunState;
  RunState get state => _state;
  RunStats get stats => computeRunStats(_state.fixes);

  void _dispatch(RunEvent event) {
    _state = runReducer(_state, event);
    notifyListeners();
  }

  void _stopListening() {
    _sub?.cancel();
    _sub = null;
  }

  Future<void> start() async {
    _dispatch(const RunStart());
    _stopListening();
    try {
      _sub = _location.watchPosition().listen(
            (fix) => _dispatch(
              RunFixEvent(fix.position, fix.timestamp),
            ),
          );
    } catch (_) {
      // Leave the run in 'running' with no fixes; the screen shows 0s.
    }
  }

  void pause() => _dispatch(const RunPause());
  void resume() => _dispatch(const RunResume());
  void stop() {
    _dispatch(const RunStop());
    _stopListening();
  }

  void reset() => _dispatch(const RunReset());

  @override
  void dispose() {
    _stopListening();
    super.dispose();
  }
}
