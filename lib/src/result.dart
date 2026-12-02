/// The outcome of an operation: either a value ([Ok]) or an error ([Err]).
///
/// Use it where failure is expected and should be handled by the caller, in
/// place of throwing. It is a sealed class, so a `switch` over it is checked
/// for exhaustiveness by the compiler.
sealed class Result<T, E> {
  const Result();

  /// Creates a successful result.
  const factory Result.ok(T value) = Ok<T, E>;

  /// Creates a failed result.
  const factory Result.err(E error) = Err<T, E>;

  /// Runs [body] and returns [Ok] with its value, or [Err] with whatever
  /// [onError] makes of a thrown object.
  ///
  /// Only exceptions and errors thrown synchronously by [body] are caught.
  static Result<T, E> guard<T, E>(
    T Function() body,
    E Function(Object error, StackTrace stackTrace) onError,
  ) {
    try {
      return Ok<T, E>(body());
    } catch (e, s) {
      return Err<T, E>(onError(e, s));
    }
  }

  /// The async version of [guard]. Catches errors from the returned future too.
  static Future<Result<T, E>> guardAsync<T, E>(
    Future<T> Function() body,
    E Function(Object error, StackTrace stackTrace) onError,
  ) async {
    try {
      return Ok<T, E>(await body());
    } catch (e, s) {
      return Err<T, E>(onError(e, s));
    }
  }

  /// Collects [results] into one result.
  ///
  /// Returns [Ok] with every value in order, or the first [Err] found.
  static Result<List<T>, E> all<T, E>(Iterable<Result<T, E>> results) {
    final values = <T>[];
    for (final r in results) {
      switch (r) {
        case Ok<T, E>(:final value):
          values.add(value);
        case Err<T, E>(:final error):
          return Err<List<T>, E>(error);
      }
    }
    return Ok<List<T>, E>(values);
  }

  /// Whether this is an [Ok].
  bool get isOk => this is Ok<T, E>;

  /// Whether this is an [Err].
  bool get isErr => this is Err<T, E>;

  /// The value, or `null` for an [Err].
  T? get valueOrNull => switch (this) {
        Ok<T, E>(:final value) => value,
        Err<T, E>() => null,
      };

  /// The error, or `null` for an [Ok].
  E? get errorOrNull => switch (this) {
        Ok<T, E>() => null,
        Err<T, E>(:final error) => error,
      };

  /// Calls [ok] or [err] depending on the case and returns its result.
  R fold<R>(R Function(T value) ok, R Function(E error) err) => switch (this) {
        Ok<T, E>(:final value) => ok(value),
        Err<T, E>(:final error) => err(error),
      };

  /// Transforms the value, leaving an [Err] untouched.
  Result<U, E> map<U>(U Function(T value) transform) => switch (this) {
        Ok<T, E>(:final value) => Ok<U, E>(transform(value)),
        Err<T, E>(:final error) => Err<U, E>(error),
      };

  /// Transforms the error, leaving an [Ok] untouched.
  Result<T, F> mapError<F>(F Function(E error) transform) => switch (this) {
        Ok<T, E>(:final value) => Ok<T, F>(value),
        Err<T, E>(:final error) => Err<T, F>(transform(error)),
      };

  /// Chains another fallible step. [next] only runs for an [Ok].
  Result<U, E> andThen<U>(Result<U, E> Function(T value) next) =>
      switch (this) {
        Ok<T, E>(:final value) => next(value),
        Err<T, E>(:final error) => Err<U, E>(error),
      };

  /// Turns an [Err] into a result by calling [handler]. An [Ok] is returned
  /// as is.
  Result<T, F> recoverWith<F>(Result<T, F> Function(E error) handler) =>
      switch (this) {
        Ok<T, E>(:final value) => Ok<T, F>(value),
        Err<T, E>(:final error) => handler(error),
      };

  /// The value, or [fallback] for an [Err].
  T getOrElse(T fallback) => switch (this) {
        Ok<T, E>(:final value) => value,
        Err<T, E>() => fallback,
      };

  /// The value, or the result of [fallback] for an [Err].
  T getOrCompute(T Function(E error) fallback) => switch (this) {
        Ok<T, E>(:final value) => value,
        Err<T, E>(:final error) => fallback(error),
      };

  /// The value, or throws for an [Err].
  ///
  /// If the error is an [Object] that is an [Exception] or [Error], it is
  /// thrown as is. Otherwise a [StateError] describing it is thrown.
  T getOrThrow() => switch (this) {
        Ok<T, E>(:final value) => value,
        Err<T, E>(:final error) => error is Exception || error is Error
            ? throw error as Object
            : throw StateError('Result is Err: $error'),
      };
}

/// A successful [Result].
final class Ok<T, E> extends Result<T, E> {
  /// Creates a successful result holding [value].
  const Ok(this.value);

  /// The successful value.
  final T value;

  @override
  bool operator ==(Object other) => other is Ok<T, E> && other.value == value;

  @override
  int get hashCode => Object.hash(Ok, value);

  @override
  String toString() => 'Ok($value)';
}

/// A failed [Result].
final class Err<T, E> extends Result<T, E> {
  /// Creates a failed result holding [error].
  const Err(this.error);

  /// The error.
  final E error;

  @override
  bool operator ==(Object other) => other is Err<T, E> && other.error == error;

  @override
  int get hashCode => Object.hash(Err, error);

  @override
  String toString() => 'Err($error)';
}

/// Helpers for results held in a [Future].
extension FutureResultX<T, E> on Future<Result<T, E>> {
  /// Transforms the value of the eventual result.
  Future<Result<U, E>> mapAsync<U>(U Function(T value) transform) =>
      then((r) => r.map(transform));

  /// Chains an async fallible step onto the eventual result.
  Future<Result<U, E>> andThenAsync<U>(
    Future<Result<U, E>> Function(T value) next,
  ) async {
    final r = await this;
    return switch (r) {
      Ok<T, E>(:final value) => next(value),
      Err<T, E>(:final error) => Err<U, E>(error),
    };
  }
}
