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
    test('o primeiro registrado é o mais externo', () async {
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

    test('curto-circuito não chama os de dentro nem o terminal', () async {
      final log = <String>[];
      final pipeline = Pipeline<int, int>([
        _trace(log, 'a'),
        Middleware.of((input, next) async => -1),
        _trace(log, 'c'),
      ], (input) async => throw StateError('não deveria rodar'));
      expect(await pipeline(1), -1);
      expect(log, ['a>', '<a']);
    });

    test('altera a entrada e a saída', () async {
      final pipeline = Pipeline<int, int>([
        Middleware.of((input, next) async => await next(input) * 10),
        Middleware.of((input, next) => next(input + 1)),
      ], (input) async => input);
      expect(await pipeline(1), 20);
    });

    test('exceção do terminal chega ao middleware, que pode tratar', () async {
      final pipeline = Pipeline<int, int>([
        Middleware.of((input, next) async {
          try {
            return await next(input);
          } on StateError {
            return 0;
          }
        }),
      ], (input) async => throw StateError('falhou'));
      expect(await pipeline(1), 0);
    });

    test('exceção não tratada sai pelo Future', () async {
      final pipeline = Pipeline<int, int>([
        Middleware.of((input, next) => next(input)),
      ], (input) async => throw StateError('falhou'));
      await expectLater(pipeline(1), throwsStateError);
    });

    test('lançamento síncrono de um middleware vira erro do Future', () async {
      final pipeline = Pipeline<int, int>([
        Middleware.of((input, next) => throw ArgumentError('síncrono')),
      ], (input) async => input);
      final result = pipeline(1);
      await expectLater(result, throwsArgumentError);
    });

    test('retentativa chama next de novo', () async {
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
          if (attempts < 3) throw StateError('instável');
          return input * 2;
        },
      );
      expect(await pipeline(4), 8);
      expect(attempts, 3);
    });

    test('sem middleware vai direto ao terminal', () async {
      Future<int> terminal(int input) async => input + 1;
      final pipeline = Pipeline<int, int>(const [], terminal);
      expect(pipeline.isEmpty, isTrue);
      expect(await pipeline(1), 2);
    });

    test('montado uma vez: mudar a lista depois não muda o pipeline', () async {
      final log = <String>[];
      final middlewares = [_trace(log, 'a')];
      final pipeline = Pipeline<int, int>(middlewares, (i) async => i);
      middlewares.add(_trace(log, 'b'));
      await pipeline(1);
      expect(log, ['a>', '<a']);
    });
  });

  group('StatePipeline', () {
    const write = StateWrite(['n'], old: 1, value: 2);

    test('síncrono, na ordem de registro, devolve o valor final', () {
      final log = <String>[];
      final pipeline = StatePipeline([
        _stateTrace(log, 'a'),
        _stateTrace(log, 'b'),
      ]);
      expect(pipeline(write), 2);
      expect(log, ['a>', 'b>', '<b', '<a']);
    });

    test('transforma a entrada e a saída', () {
      final pipeline = StatePipeline([
        StateMiddleware.of((w, next) => (next(w)! as int) * 10),
        StateMiddleware.of(
          (w, next) => next(w.withValue((w.value! as int) + 1)),
        ),
      ]);
      expect(pipeline(write), 30);
    });

    test('veto e curto-circuito', () {
      final log = <String>[];
      final pipeline = StatePipeline([
        _stateTrace(log, 'a'),
        StateMiddleware.of((w, next) => StateWrite.veto),
        _stateTrace(log, 'c'),
      ]);
      expect(pipeline(write), same(StateWrite.veto));
      expect(log, ['a>', '<a']);
    });

    test('exceção passa adiante; retentativa chama next de novo', () {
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
          if (calls == 1) throw StateError('uma vez');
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

    test('sem middleware devolve o valor', () {
      final pipeline = StatePipeline(const []);
      expect(pipeline.isEmpty, isTrue);
      expect(pipeline(write), 2);
    });

    test('StateWrite: path, key e withValue', () {
      const deep = StateWrite(['carrinho', 'itens', 0], value: 1);
      expect(deep.path, 'carrinho.itens[0]');
      expect(deep.key, 'carrinho');
      expect(deep.withValue(3).value, 3);
      expect(deep.withValue(3).segments, deep.segments);
      const all = StateWrite([], value: {});
      expect(all.key, isNull);
      expect(all.path, '');
      expect('${StateWrite.veto}', 'StateWrite.veto');
    });
  });
}
