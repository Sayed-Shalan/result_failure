# result_failure

[![CI](https://github.com/Sayed-Shalan/result_failure/actions/workflows/ci.yml/badge.svg)](https://github.com/Sayed-Shalan/result_failure/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

A typed `Result` and a small `Failure` hierarchy for Dart. Expected failures
become values the caller must handle, and a `switch` over them is checked by
the compiler. Pure Dart, no dependencies.

## Install

```sh
dart pub add result_failure
```

## Usage

```dart
import 'package:result_failure/result_failure.dart';

Future<String> fetchName(int id) async { /* may throw */ }

final mapper = FailureMapper()
  ..register<MyHttpException>((e, s) => ServerFailure(e.status, cause: e));

final result = await Result.guardAsync<String, Failure>(
  () => fetchName(7),
  mapper.map,
);

print(result
    .map((name) => name.toUpperCase())
    .fold((v) => 'hello $v', (f) => 'failed [${f.code}]: ${f.message}'));
```

Chain steps without nesting:

```dart
final r = parse(input).andThen(validate).andThen(save);
```

Handle failures exhaustively:

```dart
final label = switch (failure) {
  NetworkFailure() => 'check your connection',
  TimeoutFailure() => 'try again',
  ServerFailure(:final statusCode) => 'server said $statusCode',
  UnauthorizedFailure() => 'sign in again',
  NotFoundFailure() => 'nothing here',
  ValidationFailure(:final fieldErrors) => 'fix: $fieldErrors',
  StorageFailure() => 'storage problem',
  UnknownFailure() => 'something went wrong',
};
```

A runnable version is in [`example/main.dart`](example/main.dart).

## What is included

- `Result<T, E>` with `Ok` and `Err`: `map`, `mapError`, `andThen`,
  `recoverWith`, `fold`, `getOrElse`, `getOrCompute`, `getOrThrow`,
  `Result.guard`, `Result.guardAsync`, `Result.all`, and future helpers.
- `Failure`: sealed, each type has a stable `code` for logs and analytics.
- `FailureMapper`: converts thrown objects to failures. Register your own
  exception types; unknown ones become `UnknownFailure` with the cause and
  stack trace kept.

## Limitations

- `Failure` is sealed, so you cannot add subclasses outside this package.
  Use `UnknownFailure` with a cause, or define your own error type and use it
  as `E` in `Result<T, E>`. `Result` accepts any error type.
- `FailureMapper` knows `TimeoutException` and `FormatException` only, to stay
  free of `dart:io`. Map `SocketException` and HTTP client errors yourself with
  `register`.
- `Result.guard` catches what the body throws. It does not catch errors from
  futures the body starts and does not await.
- Requires Dart 3 (sealed classes and patterns).

## License

MIT. See [LICENSE](LICENSE).
