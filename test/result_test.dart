import 'package:result_failure/result_failure.dart';
import 'package:test/test.dart';

void main() {
  const Result<int, String> ok = Ok(2);
  const Result<int, String> err = Err('bad');

  group('basics', () {
    test('flags and accessors', () {
      expect(ok.isOk, isTrue);
      expect(ok.isErr, isFalse);
      expect(ok.valueOrNull, 2);
      expect(ok.errorOrNull, isNull);
      expect(err.isErr, isTrue);
      expect(err.valueOrNull, isNull);
      expect(err.errorOrNull, 'bad');
    });

    test('Ok(null) is still Ok', () {
      const Result<int?, String> r = Ok(null);
      expect(r.isOk, isTrue);
      expect(r.valueOrNull, isNull);
    });

    test('equality, hashCode and toString', () {
      expect(const Ok<int, String>(1), const Ok<int, String>(1));
      expect(const Ok<int, String>(1) == const Ok<int, String>(2), isFalse);
      expect(const Err<int, String>('a'), const Err<int, String>('a'));
      expect(const Ok<int, String>(1) == Object(), isFalse);
      expect(
          const Err<int, String>('1') == const Err<int, String>('2'), isFalse);
      expect(
          const Ok<int, String>(1).hashCode, const Ok<int, String>(1).hashCode);
      expect(const Ok<int, String>(1).toString(), 'Ok(1)');
      expect(const Err<int, String>('x').toString(), 'Err(x)');
    });

    test('factories', () {
      expect(const Result<int, String>.ok(1), isA<Ok<int, String>>());
      expect(const Result<int, String>.err('e'), isA<Err<int, String>>());
    });

    test('exhaustive switch compiles and works', () {
      String describe(Result<int, String> r) => switch (r) {
            Ok(:final value) => 'ok $value',
            Err(:final error) => 'err $error',
          };
      expect(describe(ok), 'ok 2');
      expect(describe(err), 'err bad');
    });
  });

  group('transformations', () {
    test('fold', () {
      expect(ok.fold((v) => 'v$v', (e) => 'e$e'), 'v2');
      expect(err.fold((v) => 'v$v', (e) => 'e$e'), 'ebad');
    });

    test('map only touches Ok', () {
      expect(ok.map((v) => v * 10), const Ok<int, String>(20));
      expect(err.map((v) => v * 10), const Err<int, String>('bad'));
    });

    test('map does not call the function for Err', () {
      var called = false;
      err.map((v) {
        called = true;
        return v;
      });
      expect(called, isFalse);
    });

    test('mapError only touches Err', () {
      expect(err.mapError((e) => e.length), const Err<int, int>(3));
      expect(ok.mapError((e) => e.length), const Ok<int, int>(2));
    });

    test('andThen chains and short circuits', () {
      Result<int, String> half(int v) => v.isEven ? Ok(v ~/ 2) : Err('odd $v');
      expect(ok.andThen(half), const Ok<int, String>(1));
      expect(const Result<int, String>.ok(3).andThen(half),
          const Err<int, String>('odd 3'));
      var called = false;
      err.andThen((v) {
        called = true;
        return Ok(v);
      });
      expect(called, isFalse);
    });

    test('recoverWith', () {
      expect(err.recoverWith((e) => const Ok<int, String>(0)),
          const Ok<int, String>(0));
      expect(err.recoverWith((e) => Err<int, int>(e.length)),
          const Err<int, int>(3));
      expect(ok.recoverWith((e) => const Ok<int, String>(0)), ok);
    });

    test('getOrElse and getOrCompute', () {
      expect(ok.getOrElse(9), 2);
      expect(err.getOrElse(9), 9);
      expect(ok.getOrCompute((e) => 9), 2);
      expect(err.getOrCompute((e) => e.length), 3);
    });

    test('getOrThrow', () {
      expect(ok.getOrThrow(), 2);
      expect(() => err.getOrThrow(), throwsStateError);
      final boom = FormatException('x');
      expect(() => Result<int, Object>.err(boom).getOrThrow(),
          throwsA(same(boom)));
      expect(() => Result<int, Object>.err(ArgumentError('a')).getOrThrow(),
          throwsArgumentError);
    });
  });

  group('guard', () {
    test('returns Ok when nothing throws', () {
      final r = Result.guard<int, String>(() => 5, (e, s) => 'x');
      expect(r, const Ok<int, String>(5));
    });

    test('maps thrown objects, including non-Exceptions', () {
      final r = Result.guard<int, String>(
        () => throw 'plain string',
        (e, s) => 'caught $e',
      );
      expect(r, const Err<int, String>('caught plain string'));
    });

    test('passes the stack trace', () {
      StackTrace? seen;
      Result.guard<int, String>(() => throw StateError('x'), (e, s) {
        seen = s;
        return '';
      });
      expect(seen, isNotNull);
    });

    test('guardAsync catches async and sync throws', () async {
      final a = await Result.guardAsync<int, String>(
        () async => throw StateError('later'),
        (e, s) => 'a',
      );
      expect(a, const Err<int, String>('a'));
      final b = await Result.guardAsync<int, String>(
        () => throw StateError('now'),
        (e, s) => 'b',
      );
      expect(b, const Err<int, String>('b'));
      final c = await Result.guardAsync<int, String>(
        () async => 3,
        (e, s) => 'c',
      );
      expect(c, const Ok<int, String>(3));
    });
  });

  group('all', () {
    test('collects values in order', () {
      final r = Result.all<int, String>([const Ok(1), const Ok(2)]);
      expect(r.valueOrNull, [1, 2]);
    });

    test('returns the first error', () {
      final r = Result.all<int, String>(
          [const Ok(1), const Err('first'), const Err('second')]);
      expect(r.errorOrNull, 'first');
    });

    test('empty input is Ok with an empty list', () {
      expect(Result.all<int, String>([]).valueOrNull, isEmpty);
    });
  });

  group('future helpers', () {
    test('mapAsync', () async {
      final r = await Future.value(ok).mapAsync((v) => v + 1);
      expect(r, const Ok<int, String>(3));
    });

    test('andThenAsync chains and short circuits', () async {
      final r = await Future.value(ok)
          .andThenAsync((v) async => Ok<String, String>('n$v'));
      expect(r, const Ok<String, String>('n2'));
      var called = false;
      final e = await Future.value(err).andThenAsync((v) async {
        called = true;
        return Ok<String, String>('x');
      });
      expect(e, const Err<String, String>('bad'));
      expect(called, isFalse);
    });
  });
}
