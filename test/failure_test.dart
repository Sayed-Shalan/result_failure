import 'dart:async';

import 'package:result_failure/result_failure.dart';
import 'package:test/test.dart';

class _Boom implements Exception {}

void main() {
  group('failures', () {
    test('codes are stable', () {
      expect(const NetworkFailure().code, 'network');
      expect(const TimeoutFailure().code, 'timeout');
      expect(const ServerFailure(500).code, 'server');
      expect(const UnauthorizedFailure().code, 'unauthorized');
      expect(const NotFoundFailure().code, 'not_found');
      expect(const ValidationFailure('x').code, 'validation');
      expect(const StorageFailure('x').code, 'storage');
      expect(const UnknownFailure('x').code, 'unknown');
    });

    test('defaults and custom messages', () {
      expect(const NetworkFailure().message, 'Network unavailable');
      expect(const NetworkFailure(message: 'offline').message, 'offline');
      expect(const ServerFailure(503).message, 'Server error 503');
      expect(const ServerFailure(503, message: 'down').message, 'down');
      expect(const ServerFailure(503).statusCode, 503);
    });

    test('validation keeps field errors', () {
      const f = ValidationFailure('bad', fieldErrors: {'email': 'invalid'});
      expect(f.fieldErrors['email'], 'invalid');
      expect(const ValidationFailure('bad').fieldErrors, isEmpty);
    });

    test('toString names type and code', () {
      expect(const NotFoundFailure().toString(),
          'NotFoundFailure(not_found): Not found');
    });

    test('is an Exception and keeps cause and stack', () {
      final st = StackTrace.current;
      final f = UnknownFailure('x', cause: 'c', stackTrace: st);
      expect(f, isA<Exception>());
      expect(f.cause, 'c');
      expect(f.stackTrace, st);
    });
  });

  group('FailureMapper', () {
    test('returns an existing Failure unchanged', () {
      const f = NotFoundFailure();
      expect(identical(FailureMapper().map(f), f), isTrue);
    });

    test('maps TimeoutException', () {
      final f = FailureMapper().map(TimeoutException('slow'));
      expect(f, isA<TimeoutFailure>());
      expect(f.message, 'slow');
      expect(f.cause, isA<TimeoutException>());
    });

    test('TimeoutException without message gets the default', () {
      expect(FailureMapper().map(TimeoutException(null)).message,
          'Operation timed out');
    });

    test('maps FormatException to validation', () {
      final f = FailureMapper().map(const FormatException('nope'));
      expect(f, isA<ValidationFailure>());
      expect(f.message, 'nope');
    });

    test('falls back to unknown with cause and stack', () {
      final st = StackTrace.current;
      final err = StateError('x');
      final f = FailureMapper().map(err, st);
      expect(f, isA<UnknownFailure>());
      expect(f.cause, err);
      expect(f.stackTrace, st);
    });

    test('registered mappers win over built-ins, first registered first', () {
      final m = FailureMapper()
        ..register<_Boom>((e, s) => const ServerFailure(500))
        ..register<_Boom>((e, s) => const NetworkFailure())
        ..register<FormatException>((e, s) => const StorageFailure('own'));
      expect(m.map(_Boom()), isA<ServerFailure>());
      expect(m.map(const FormatException('x')), isA<StorageFailure>());
    });

    test('constructor mappers can decline with null', () {
      final m = FailureMapper(
          [(e, s) => e is _Boom ? const NotFoundFailure() : null]);
      expect(m.map(_Boom()), isA<NotFoundFailure>());
      expect(m.map(StateError('x')), isA<UnknownFailure>());
    });

    test('works as the onError of Result.guard', () {
      final r =
          Result.guard<int, Failure>(() => throw _Boom(), FailureMapper().map);
      expect(r.errorOrNull, isA<UnknownFailure>());
    });
  });
}
