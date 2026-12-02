import 'dart:async';

import 'failure.dart';

/// Turns thrown objects into [Failure]s.
///
/// Register mappers for your own exception types (an HTTP client's exception,
/// a database error). The first mapper that returns a non-null failure wins.
/// Anything unmatched falls back to [UnknownFailure]. Built-in handling covers
/// [Failure] (returned unchanged), [TimeoutException] and [FormatException].
class FailureMapper {
  /// Creates a mapper with optional extra [mappers] tried before the built-in
  /// rules.
  FailureMapper([
    Iterable<Failure? Function(Object error, StackTrace? stack)>? mappers,
  ]) : _mappers = List.of(mappers ?? const []);

  final List<Failure? Function(Object error, StackTrace? stack)> _mappers;

  /// Adds a mapper for a specific error type [E].
  ///
  /// Mappers added first are tried first.
  void register<E extends Object>(
    Failure Function(E error, StackTrace? stack) mapper,
  ) {
    _mappers.add((error, stack) => error is E ? mapper(error, stack) : null);
  }

  /// Maps [error] to a [Failure].
  Failure map(Object error, [StackTrace? stackTrace]) {
    for (final m in _mappers) {
      final f = m(error, stackTrace);
      if (f != null) return f;
    }
    if (error is Failure) return error;
    if (error is TimeoutException) {
      return TimeoutFailure(
        message: error.message ?? 'Operation timed out',
        cause: error,
        stackTrace: stackTrace,
      );
    }
    if (error is FormatException) {
      return ValidationFailure(error.message);
    }
    return UnknownFailure(
      error.toString(),
      cause: error,
      stackTrace: stackTrace,
    );
  }
}
