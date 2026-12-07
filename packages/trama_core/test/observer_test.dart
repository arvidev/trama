import 'dart:async';

import 'package:test/test.dart';
import 'package:trama_core/renderer.dart';
import 'package:trama_core/testing.dart';

import 'support/screen.dart';

final class _Quebrado implements TramaObserver {
  int calls = 0;

  @override
  void observe(TramaObservation event) {
    calls++;
    throw StateError('observador quebrado');
  }
}

/// An observation the SDK does not have yet, as a future minor would add.
final class _EventoNovo extends TramaObservation {
  const _EventoNovo({super.screen, required this.nome});

  final String nome;
}

/// The observer an app writes today: a `switch` with `default`.
final class _ComDefault implements TramaObserver {
  final List<String> log = [];

  @override
  void observe(TramaObservation event) {
    switch (event) {
      case ScreenOpened(:final screen):
        log.add('aberta $screen');
      case ActionFailed(:final name):
        log.add('falhou $name');
      default:
        log.add('outro ${event.runtimeType}');
    }
  }
}

final class _Ordem implements TramaObserver {
  _Ordem(this.log, this.name);

  final List<String> log;
  final String name;

  @override
  void observe(TramaObservation event) => log.add('$name:${event.runtimeType}');
}

Map<String, Object?> _doc = {
  'id': 'ns/obs',
  'state': {'n': 0},
  'actions': {
    'ok': [
      {'do': 'app.ok', 'v': 1, 'as': 'r'},
      {
        'do': 'set',
        'path': 'n',
        'value': {r'$': 'r'},
      },
      {'do': 'emit', 'name': 'pronto', 'data': 7},
    ],
    'falha': {
      'do': 'app.falha',
      'onError': {'do': 'set', 'path': 'erro', 'value': true},
    },
    'sem_tratar': {'do': 'app.falha'},
    'segredo': {'do': 'app.segredo', 'senha': '123'},
    'segredo_falha': {
      'do': 'app.segredo_falha',
      'onError': {'do': 'set', 'path': 'erro', 'value': true},
    },
    'espera': {'do': 'app.espera'},
  },
};

void main() {
  late RecordingObserver recorder;
  late Completer<Object?> gate;

  TestScreen screen({List<TramaObserver> extra = const []}) {
    recorder = RecordingObserver();
    gate = Completer<Object?>();
    return TestScreen(
      _doc,
      setup: (r) {
        r
          ..action(action('app.ok', (call) => call['v']))
          ..action(
            action(
              'app.falha',
              (_) => throw ActionException('x', type: 'http'),
            ),
          )
          ..action(action('app.segredo', (_) => 'token', sensitive: true))
          ..action(
            action(
              'app.segredo_falha',
              (_) => throw StateError('vazou?'),
              sensitive: true,
            ),
          )
          ..action(action('app.espera', (_) => gate.future));
        for (final observer in extra) {
          r.observer(observer);
        }
        r.observer(recorder);
      },
    );
  }

  test('abertura, ação, estado, evento e fechamento, em ordem', () async {
    final tela = screen();
    await tela.run('ok');
    tela.session.dispose();
    expect(recorder.events.map((e) => e.runtimeType), [
      ScreenOpened,
      ActionStarted,
      ActionCompleted,
      StateChanged,
      EventEmitted,
      ScreenClosed,
    ]);
    expect(recorder.events.every((e) => e.screen == 'ns/obs'), isTrue);
    final started = recorder.of<ActionStarted>().single;
    expect(started.name, 'app.ok');
    expect(started.args, {'v': 1});
    final done = recorder.of<ActionCompleted>().single;
    expect(done.result, 1);
    expect(done.duration.isNegative, isFalse);
    final changed = recorder.of<StateChanged>().single;
    expect((changed.path, changed.old, changed.value), ('n', 0, 1));
    final emitted = recorder.of<EventEmitted>().single;
    expect((emitted.name, emitted.data), ('pronto', 7));
  });

  test('falha tratada: ActionFailed com type e erro', () async {
    final tela = screen();
    await tela.run('falha');
    final failed = recorder.of<ActionFailed>().single;
    expect(failed.name, 'app.falha');
    expect(failed.errorType, 'http');
    expect(failed.error, isA<ActionException>());
    expect(tela.errors, isEmpty);
  });

  test('falha sem onError também vira ErrorReported', () async {
    final tela = screen();
    await tela.run('sem_tratar');
    expect(recorder.of<ActionFailed>(), hasLength(1));
    final reported = recorder.of<ErrorReported>().single;
    expect(reported.error.kind, ErrorKind.action);
    expect(reported.error, same(tela.errors.single));
  });

  test('sensitive: sem args nem resultado nem erro', () async {
    final tela = screen();
    await tela.run('segredo');
    await tela.run('segredo_falha');
    final started = recorder.of<ActionStarted>();
    expect(started.map((e) => (e.sensitive, e.args)), [
      (true, null),
      (true, null),
    ]);
    final done = recorder.of<ActionCompleted>().single;
    expect((done.sensitive, done.result), (true, null));
    final failed = recorder.of<ActionFailed>().single;
    expect(
      (failed.sensitive, failed.error, failed.errorType),
      (true, null, 'action'),
    );
    final lines = <String>[];
    final logger = LoggingObserver(lines.add);
    recorder.events.forEach(logger.observe);
    expect(lines.join('\n'), isNot(contains('token')));
    expect(lines.join('\n'), isNot(contains('123')));
    expect(lines.join('\n'), isNot(contains('vazou')));
  });

  test('cancelamento vira ActionCancelled', () async {
    final tela = screen();
    final running = tela.run('espera');
    await Future<void>.delayed(Duration.zero);
    tela.session.dispose();
    await running;
    expect(recorder.of<ActionCancelled>().single.name, 'app.espera');
    expect(recorder.of<ActionFailed>(), isEmpty);
  });

  test('vários observadores, na ordem de registro', () async {
    final log = <String>[];
    final tela = screen(extra: [_Ordem(log, 'a'), _Ordem(log, 'b')]);
    tela.session.write('n', 2);
    expect(log, [
      'a:ScreenOpened',
      'b:ScreenOpened',
      'a:StateChanged',
      'b:StateChanged',
    ]);
  });

  test('exceção de observador é isolada e relatada ao onError', () async {
    final quebrado = _Quebrado();
    final tela = screen(extra: [quebrado]);
    await tela.run('ok');
    expect(tela.read('n'), 1);
    expect(recorder.of<ActionCompleted>(), hasLength(1));
    expect(quebrado.calls, 5);
    expect(tela.errors, hasLength(5));
    expect(tela.errors.first.kind, ErrorKind.extension);
    expect(tela.errors.first.message, contains('_Quebrado'));
    expect(tela.errors.first.documentId, 'ns/obs');
    expect(recorder.of<ErrorReported>(), isEmpty);
  });

  test('escrita sem mudança não gera StateChanged', () {
    final tela = screen();
    tela.session.write('n', 0);
    expect(recorder.of<StateChanged>(), isEmpty);
  });

  test('filho de defer é observado com o source', () {
    final tela = screen();
    final child = tela.session.child(
      TramaDocument.parse({
        'sdui': 1,
        'root': {'type': 'box'},
      }),
      source: 'ns/parte',
    );
    child.write('x', 1);
    expect(recorder.of<StateChanged>().single.screen, 'ns/parte');
  });

  group('evento novo de observador', () {
    test('não quebra switch com default nem os observadores do SDK', () {
      const novo = _EventoNovo(screen: 'ns/obs', nome: 'breakpoint');
      final comDefault = _ComDefault();
      final gravador = RecordingObserver();
      final linhas = <String>[];
      for (final observer in [
        comDefault,
        gravador,
        LoggingObserver(linhas.add),
      ]) {
        observer.observe(novo);
      }
      comDefault.observe(const ScreenOpened(screen: 'ns/obs'));
      expect(comDefault.log, ['outro _EventoNovo', 'aberta ns/obs']);
      expect(gravador.of<_EventoNovo>().single.nome, 'breakpoint');
      expect(linhas, ['[trama] ns/obs _EventoNovo']);
      expect(LoggingObserver.describe(novo), '_EventoNovo');
    });
  });

  group('LoggingObserver', () {
    test('uma linha por evento, com prefixo e tela', () async {
      final lines = <String>[];
      final tela = TestScreen(
        _doc,
        setup: (r) => r
          ..action(action('app.ok', (call) => call['v']))
          ..observer(LoggingObserver(lines.add)),
      );
      await tela.run('ok');
      expect(lines.first, '[trama] ns/obs opened');
      expect(lines[1], '[trama] ns/obs action app.ok {v: 1}');
      expect(lines[2], startsWith('[trama] ns/obs action app.ok done in '));
      expect(lines[3], '[trama] ns/obs state n = 1');
      expect(lines[4], '[trama] ns/obs emit pronto 7');
    });

    test('descreve navegação, serviço e erro', () {
      const request = TramaRequest(method: 'GET', path: '/a');
      expect(
        LoggingObserver.describe(
          Navigated(
            request: Push(ScreenTarget(ScreenId.parse('ns/b'))),
            duration: Duration.zero,
            result: 1,
          ),
        ),
        'push screen ns/b in 0 ms -> 1',
      );
      expect(
        LoggingObserver.describe(
          const ServiceResponded(
            service: 's',
            request: request,
            duration: Duration.zero,
            response: TramaResponse(200),
          ),
        ),
        's GET /a 200 in 0 ms',
      );
      expect(
        LoggingObserver.describe(
          const ErrorReported(TramaError(kind: ErrorKind.action, message: 'm')),
        ),
        'error TramaError(action): m',
      );
    });
  });
}
