import 'package:test/test.dart';
import 'package:trama_core/trama.dart';

typedef _Log = List<String>;

Middleware<int, int> _trace(_Log log, String name) =>
    Middleware.of((input, next) async {
      log.add('$name>');
      final output = await next(input);
      log.add('<$name');
      return output;
    });

StateMiddleware _stateTrace(_Log log, String name) =>
    StateMiddleware.of((write, next) {
      log.add('$name>');
      final value = next(write);
      log.add('<$name');
      return value;
    });

void main() {
  group('Pipeline', () {
    test('the first registered is the outermost', () async {
      final log = <String>[];
      final pipeline = Pipeline<int, int>(
        [_trace(log, 'a'), _trace(log, 'b'), _trace(log, 'c')],
        (input) async {
          log.add('terminal');
          return input;
        },
      );
      expect(await pipeline(1), 1);
      expect(log, ['a>', 'b>', 'c>', 'terminal', '<c', '<b', '<a']);
      expect(pipeline.length, 3);
      expect(pipeline.isEmpty, isFalse);
    });

    test(
      'a short circuit calls neither the inner ones nor the terminal',
      () async {
        final log = <String>[];
        final pipeline = Pipeline<int, int>([
          _trace(log, 'a'),
          Middleware.of((input, next) async => -1),
          _trace(log, 'c'),
        ], (input) async => throw StateError('should not run'));
        expect(await pipeline(1), -1);
        expect(log, ['a>', '<a']);
      },
    );

    test('changes the input and the output', () async {
      final pipeline = Pipeline<int, int>([
        Middleware.of((input, next) async => await next(input) * 10),
        Middleware.of((input, next) => next(input + 1)),
      ], (input) async => input);
      expect(await pipeline(1), 20);
    });

    test('an exception from the terminal reaches the middleware, which can handle it', () async {
      final pipeline = Pipeline<int, int>([
        Middleware.of((input, next) async {
          try {
            return await next(input);
          } on StateError {
            return 0;
          }
        }),
      ], (input) async => throw StateError('failed'));
      expect(await pipeline(1), 0);
    });

    test('an unhandled exception comes out through the Future', () async {
      final pipeline = Pipeline<int, int>([
        Middleware.of((input, next) => next(input)),
      ], (input) async => throw StateError('failed'));
      await expectLater(pipeline(1), throwsStateError);
    });

    test(
      'a synchronous throw from a middleware becomes a Future error',
      () async {
        final pipeline = Pipeline<int, int>([
          Middleware.of((input, next) => throw ArgumentError('synchronous')),
        ], (input) async => input);
        final result = pipeline(1);
        await expectLater(result, throwsArgumentError);
      },
    );

    test('a retry calls next again', () async {
      var attempts = 0;
      final pipeline = Pipeline<int, int>(
        [
          Middleware.of((input, next) async {
            for (var i = 0; ; i++) {
              try {
                return await next(input);
              } on StateError {
                if (i == 2) rethrow;
              }
            }
          }),
        ],
        (input) async {
          attempts++;
          if (attempts < 3) throw StateError('flaky');
          return input * 2;
        },
      );
      expect(await pipeline(4), 8);
      expect(attempts, 3);
    });

    test('without middleware it goes straight to the terminal', () async {
      Future<int> terminal(int input) async => input + 1;
      final pipeline = Pipeline<int, int>(const [], terminal);
      expect(pipeline.isEmpty, isTrue);
      expect(await pipeline(1), 2);
    });

    test(
      'built once: changing the list afterwards does not change the pipeline',
      () async {
        final log = <String>[];
        final middlewares = [_trace(log, 'a')];
        final pipeline = Pipeline<int, int>(middlewares, (i) async => i);
        middlewares.add(_trace(log, 'b'));
        await pipeline(1);
        expect(log, ['a>', '<a']);
      },
    );
  });

  group('StatePipeline', () {
    const write = StateWrite(['n'], old: 1, value: 2);

    test('synchronous, in registration order, returns the final value', () {
      final log = <String>[];
      final pipeline = StatePipeline([
        _stateTrace(log, 'a'),
        _stateTrace(log, 'b'),
      ]);
      expect(pipeline(write), 2);
      expect(log, ['a>', 'b>', '<b', '<a']);
    });

    test('transforms the input and the output', () {
      final pipeline = StatePipeline([
        StateMiddleware.of((w, next) => (next(w)! as int) * 10),
        StateMiddleware.of(
          (w, next) => next(w.withValue((w.value! as int) + 1)),
        ),
      ]);
      expect(pipeline(write), 30);
    });

    test('veto and short circuit', () {
      final log = <String>[];
      final pipeline = StatePipeline([
        _stateTrace(log, 'a'),
        StateMiddleware.of((w, next) => StateWrite.veto),
        _stateTrace(log, 'c'),
      ]);
      expect(pipeline(write), same(StateWrite.veto));
      expect(log, ['a>', '<a']);
    });

    test('an exception propagates; a retry calls next again', () {
      var calls = 0;
      final pipeline = StatePipeline([
        StateMiddleware.of((w, next) {
          try {
            return next(w);
          } on StateError {
            return next(w);
          }
        }),
        StateMiddleware.of((w, next) {
          calls++;
          if (calls == 1) throw StateError('once');
          return next(w);
        }),
      ]);
      expect(pipeline(write), 2);
      expect(calls, 2);
      expect(
        () => StatePipeline([
          StateMiddleware.of((w, next) => throw StateError('x')),
        ])(write),
        throwsStateError,
      );
    });

    test('without middleware it returns the value', () {
      final pipeline = StatePipeline(const []);
      expect(pipeline.isEmpty, isTrue);
      expect(pipeline(write), 2);
    });

    test('StateWrite: path, key and withValue', () {
      const deep = StateWrite(['cart', 'items', 0], value: 1);
      expect(deep.path, 'cart.items[0]');
      expect(deep.key, 'cart');
      expect(deep.withValue(3).value, 3);
      expect(deep.withValue(3).segments, deep.segments);
      const all = StateWrite([], value: {});
      expect(all.key, isNull);
      expect(all.path, '');
      expect('${StateWrite.veto}', 'StateWrite.veto');
    });
  });
}
