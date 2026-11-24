/// Typed domain errors so the UI can react precisely (retry, regenerate, ...).

enum IdeationErrorKind { providerUnavailable, invalidOutput, empty }

class IdeationError implements Exception {
  final IdeationErrorKind kind;
  final String message;

  const IdeationError(this.kind, this.message);

  @override
  String toString() => 'IdeationError($kind): $message';
}

enum RoutingErrorKind { providerUnavailable, unroutableSegment, empty }

class RoutingError implements Exception {
  final RoutingErrorKind kind;
  final String message;
  /// Index of the control-point segment that failed, when known.
  final int? segmentIndex;

  const RoutingError(this.kind, this.message, {this.segmentIndex});

  @override
  String toString() => 'RoutingError($kind): $message';
}
