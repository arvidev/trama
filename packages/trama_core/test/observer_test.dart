import 'dart:async';

import 'package:test/test.dart';
import 'package:trama_core/renderer.dart';
import 'package:trama_core/testing.dart';

import 'support/screen.dart';

final class _Broken implements TramaObserver {
  int calls = 0;

  @override
  void observe(TramaObservation event) {
    calls++;
    throw StateError('broken observer');
  }
}

/// An observation the SDK does not have yet, as a future minor would add.
final class _NewEvent extends TramaObservation {
  const _NewEvent({super.screen, required this.name});

  final String name;
}

/// The observer an app writes today: a `switch` with `default`.
final class _WithDefault implements TramaObserver {
  final List<String> log = [];

  @override
  void observe(TramaObservation event) {
    switch (event) {
      case ScreenOpened(:final screen):
        log.add('opened $screen');
      case ActionFailed(:final name):
        log.add('failed $name');
      default:
        log.add('other ${event.runtimeType}');
    }
  }
}

final class _Order implements TramaObserver {
  _Order(this.log, this.name);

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
      {'do': 'emit', 'name': 'ready', 'data': 7},
    ],
    'fail': {
      'do': 'app.fail',
      'onError': {'do': 'set', 'path': 'failure', 'value': true},
    },
    'unhandled': {'do': 'app.fail'},
    'secret': {'do': 'app.secret', 'password': '123'},
    'secret_fail': {
      'do': 'app.secret_fail',
      'onError': {'do': 'set', 'path': 'failure', 'value': true},
    },
    'wait': {'do': 'app.wait'},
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
              'app.fail',
              (_) => throw ActionException('x', type: 'http'),
            ),
          )
          ..action(action('app.secret', (_) => 'token', sensitive: true))
          ..action(
            action(
              'app.secret_fail',
              (_) => throw StateError('leaked?'),
              sensitive: true,
            ),
          )
          ..action(action('app.wait', (_) => gate.future));
        for (final observer in extra) {
          r.observer(observer);
        }
        r.observer(recorder);
      },
    );
  }

  test('opening, action, state, event and closing, in order', () async {
    final view = screen();
    await view.run('ok');
    view.session.dispose();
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
    expect((emitted.name, emitted.data), ('ready', 7));
  });

  test('handled failure: ActionFailed with type and error', () async {
    final view = screen();
    await view.run('fail');
    final failed = recorder.of<ActionFailed>().single;
    expect(failed.name, 'app.fail');
    expect(failed.errorType, 'http');
    expect(failed.error, isA<ActionException>());
    expect(view.errors, isEmpty);
  });

  test('a failure without onError also becomes ErrorReported', () async {
    final view = screen();
    await view.run('unhandled');
    expect(recorder.of<ActionFailed>(), hasLength(1));
    final reported = recorder.of<ErrorReported>().single;
    expect(reported.error.kind, ErrorKind.action);
    expect(reported.error, same(view.errors.single));
  });

  test('sensitive: no args, result or error', () async {
    final view = screen();
    await view.run('secret');
    await view.run('secret_fail');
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
    expect(lines.join('\n'), isNot(contains('leaked')));
  });

  test('cancellation becomes ActionCancelled', () async {
    final view = screen();
    final running = view.run('wait');
    await Future<void>.delayed(Duration.zero);
    view.session.dispose();
    await running;
    expect(recorder.of<ActionCancelled>().single.name, 'app.wait');
    expect(recorder.of<ActionFailed>(), isEmpty);
  });

  test('several observers, in registration order', () async {
    final log = <String>[];
    final view = screen(extra: [_Order(log, 'a'), _Order(log, 'b')]);
    view.session.write('n', 2);
    expect(log, [
      'a:ScreenOpened',
      'b:ScreenOpened',
      'a:StateChanged',
      'b:StateChanged',
    ]);
  });

  test('an observer exception is isolated and reported to onError', () async {
    final broken = _Broken();
    final view = screen(extra: [broken]);
    await view.run('ok');
    expect(view.read('n'), 1);
    expect(recorder.of<ActionCompleted>(), hasLength(1));
    expect(broken.calls, 5);
    expect(view.errors, hasLength(5));
    expect(view.errors.first.kind, ErrorKind.extension);
    expect(view.errors.first.message, contains('_Broken'));
    expect(view.errors.first.documentId, 'ns/obs');
    expect(recorder.of<ErrorReported>(), isEmpty);
  });

  test('a write without a change does not emit StateChanged', () {
    final view = screen();
    view.session.write('n', 0);
    expect(recorder.of<StateChanged>(), isEmpty);
  });

  test('a defer child is observed with its source', () {
    final view = screen();
    final child = view.session.child(
      TramaDocument.parse({
        'sdui': 1,
        'root': {'type': 'box'},
      }),
      source: 'ns/part',
    );
    child.write('x', 1);
    expect(recorder.of<StateChanged>().single.screen, 'ns/part');
  });

  group('a new observer event', () {
    test('does not break a switch with default or the SDK observers', () {
      const novel = _NewEvent(screen: 'ns/obs', name: 'breakpoint');
      final withDefault = _WithDefault();
      final recorderB = RecordingObserver();
      final lines = <String>[];
      for (final observer in [
        withDefault,
        recorderB,
        LoggingObserver(lines.add),
      ]) {
        observer.observe(novel);
      }
      withDefault.observe(const ScreenOpened(screen: 'ns/obs'));
      expect(withDefault.log, ['other _NewEvent', 'opened ns/obs']);
      expect(recorderB.of<_NewEvent>().single.name, 'breakpoint');
      expect(lines, ['[trama] ns/obs _NewEvent']);
      expect(LoggingObserver.describe(novel), '_NewEvent');
    });
  });

  group('LoggingObserver', () {
    test('one line per event, with prefix and screen', () async {
      final lines = <String>[];
      final view = TestScreen(
        _doc,
        setup: (r) => r
          ..action(action('app.ok', (call) => call['v']))
          ..observer(LoggingObserver(lines.add)),
      );
      await view.run('ok');
      expect(lines.first, '[trama] ns/obs opened');
      expect(lines[1], '[trama] ns/obs action app.ok {v: 1}');
      expect(lines[2], startsWith('[trama] ns/obs action app.ok done in '));
      expect(lines[3], '[trama] ns/obs state n = 1');
      expect(lines[4], '[trama] ns/obs emit ready 7');
    });

    test('describes navigation, service and error', () {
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
