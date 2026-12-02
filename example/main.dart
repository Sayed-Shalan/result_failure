// ignore_for_file: avoid_print
import 'package:result_failure/result_failure.dart';

Future<String> fetchName(int id) async {
  if (id < 0) throw FormatException('id must be positive');
  if (id == 0) throw StateError('backend exploded');
  return 'user-$id';
}

Future<void> main() async {
  final mapper = FailureMapper();

  for (final id in [7, -1, 0]) {
    final result = await Result.guardAsync<String, Failure>(
      () => fetchName(id),
      mapper.map,
    );

    final text = result
        .map((name) => name.toUpperCase())
        .fold((v) => 'hello $v', (f) => 'failed [${f.code}]: ${f.message}');
    print(text);
  }

  // Exhaustive switch over the failure type.
  const Failure f = NotFoundFailure();
  final label = switch (f) {
    NetworkFailure() => 'check your connection',
    TimeoutFailure() => 'try again',
    ServerFailure(:final statusCode) => 'server said $statusCode',
    UnauthorizedFailure() => 'sign in again',
    NotFoundFailure() => 'nothing here',
    ValidationFailure(:final fieldErrors) => 'fix: $fieldErrors',
    StorageFailure() => 'storage problem',
    UnknownFailure() => 'something went wrong',
  };
  print(label);
}
