/// A typed description of what went wrong.
///
/// Subclasses are sealed so a `switch` over a [Failure] is exhaustive. Each
/// carries a stable [code] that is safe to log, send to analytics or map to a
/// localized message, and an optional [cause] and [stackTrace] for debugging.
sealed class Failure implements Exception {
  /// Creates a failure.
  const Failure(this.message, {this.cause, this.stackTrace});

  /// A short human-readable description, for logs and developers.
  final String message;

  /// The underlying error, if any.
  final Object? cause;

  /// The stack trace of [cause], if known.
  final StackTrace? stackTrace;

  /// A stable machine-readable identifier such as `network` or `not_found`.
  String get code;

  @override
  String toString() => '$runtimeType($code): $message';
}

/// No usable connection, DNS failure or connection reset.
final class NetworkFailure extends Failure {
  /// Creates a network failure.
  const NetworkFailure({
    String message = 'Network unavailable',
    super.cause,
    super.stackTrace,
  }) : super(message);

  @override
  String get code => 'network';
}

/// An operation took longer than allowed.
final class TimeoutFailure extends Failure {
  /// Creates a timeout failure.
  const TimeoutFailure({
    String message = 'Operation timed out',
    super.cause,
    super.stackTrace,
  }) : super(message);

  @override
  String get code => 'timeout';
}

/// The server answered with an error status.
final class ServerFailure extends Failure {
  /// Creates a server failure for [statusCode].
  const ServerFailure(
    this.statusCode, {
    String? message,
    super.cause,
    super.stackTrace,
  }) : super(message ?? 'Server error $statusCode');

  /// The HTTP status code, or another protocol-specific code.
  final int statusCode;

  @override
  String get code => 'server';
}

/// The caller is not signed in, or the session expired.
final class UnauthorizedFailure extends Failure {
  /// Creates a unauthorized failure.
  const UnauthorizedFailure({
    String message = 'Not authorized',
    super.cause,
    super.stackTrace,
  }) : super(message);

  @override
  String get code => 'unauthorized';
}

/// The requested thing does not exist.
final class NotFoundFailure extends Failure {
  /// Creates a notfound failure.
  const NotFoundFailure({
    String message = 'Not found',
    super.cause,
    super.stackTrace,
  }) : super(message);

  @override
  String get code => 'not_found';
}

/// Input did not meet the rules.
final class ValidationFailure extends Failure {
  /// Creates a validation failure.
  ///
  /// [fieldErrors] maps a field name to what is wrong with it.
  const ValidationFailure(super.message, {this.fieldErrors = const {}});

  /// Problems keyed by field name. May be empty for whole-form errors.
  final Map<String, String> fieldErrors;

  @override
  String get code => 'validation';
}

/// Reading from or writing to local storage failed.
final class StorageFailure extends Failure {
  /// Creates a storage failure.
  const StorageFailure(super.message, {super.cause, super.stackTrace});

  @override
  String get code => 'storage';
}

/// Anything that does not fit another category. Prefer a specific failure.
final class UnknownFailure extends Failure {
  /// Creates an unknown failure wrapping [cause].
  const UnknownFailure(super.message, {super.cause, super.stackTrace});

  @override
  String get code => 'unknown';
}
