import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:test/test.dart';
import 'package:trama_core/renderer.dart';

import 'support/screen.dart';

enum _Level { high }

ActionMiddleware _trace(List<String> log, String name) =>
    ActionMiddleware.of((invocation, next) async {
      log.add('$name>${invocation.name}');
      final result = await next(invocation);
      log.add('<$name');
      return result;
    });

Map<String, Object?> _call(
  String name, {
  Map<String, Object?> args = const {},
}) => {
  'actions': {
    'a': [
      {
        'do': name,
        ...args,
        'as': 'r',
        'onError': {
          'do': 'set',
          'path': 'failure',
          'value': {r'$': 'error'},
        },
      },
      {
        'do': 'return',
        'value': {r'$': 'r'},
      },
    ],
  },
};

void main() {
  test('registration order: the first is the outermost', () async {
    final log = <String>[];
    final view = TestScreen(
      _call('app.x'),
      setup: (r) => r
        ..action(
          action('app.x', (call) {
            log.add('handler');
            return 1;
          }),
        )
        ..actionMiddleware(_trace(log, 'a'))
        ..actionMiddleware(_trace(log, 'b')),
    );
    expect(await view.run('a'), 1);
    expect(log, ['a>app.x', 'b>app.x', 'handler', '<b', '<a']);
  });

  test('sees name, spec, args, state, context and cancellation', () async {
    ActionInvocation? seen;
    final view = TestScreen(
      {
        'id': 'ns/screen',
        'state': {'n': 5},
        ..._call(
          'app.x',
          args: {
            'v': {r'$': 'n + 1'},
          },
        ),
      },
      setup: (r) => r
        ..action(
          action(
            'app.x',
            (call) => call['v'],
            timeout: const Duration(seconds: 1),
          ),
        )
        ..actionMiddleware(
          ActionMiddleware.of((invocation, next) {
            seen = invocation;
            return next(invocation);
          }),
        ),
    );
    expect(await view.run('a'), 6);
    final invocation = seen!;
    expect(invocation.name, 'app.x');
    expect(invocation.spec.timeout, const Duration(seconds: 1));
    expect(invocation.args, {'v': 6});
    expect(invocation.state.read('n'), 5);
    expect(invocation.context, same(ActionContext.none));
    expect(invocation.screen, 'ns/screen');
    expect(invocation.isCancelled, isFalse);
  });

  test(
    'short circuit: the handler does not run and the value comes back in as',
    () async {
      var ran = false;
      final view = TestScreen(
        _call('app.x'),
        setup: (r) => r
          ..action(action('app.x', (_) => ran = true))
          ..actionMiddleware(
            ActionMiddleware.of((invocation, next) async => 'denied'),
          ),
      );
      expect(await view.run('a'), 'denied');
      expect(ran, isFalse);
    },
  );

  test('changes the args the handler receives', () async {
    final view = TestScreen(
      _call('app.echo', args: {'v': 1}),
      setup: (r) => r
        ..action(action('app.echo', (call) => call.args))
        ..actionMiddleware(
          ActionMiddleware.of(
            (invocation, next) => next(
              invocation.copyWith(args: {...invocation.args, 'extra': true}),
            ),
          ),
        ),
    );
    expect(await view.run('a'), {'v': 1, 'extra': true});
  });

  test('changes the result, which is still normalized to JSON', () async {
    final view = TestScreen(
      _call('app.x'),
      setup: (r) => r
        ..action(action('app.x', (_) => 1))
        ..actionMiddleware(
          ActionMiddleware.of(
            (invocation, next) async => {
              'before': await next(invocation),
              'level': _Level.high,
            },
          ),
        ),
    );
    expect(await view.run('a'), {'before': 1, 'level': 'high'});
  });

  test('a middleware exception falls to the document onError', () async {
    final view = TestScreen(
      _call('app.x'),
      setup: (r) => r
        ..action(action('app.x', (_) => 1))
        ..actionMiddleware(
          ActionMiddleware.of(
            (invocation, next) =>
                throw ActionException('no permission', type: 'permission'),
          ),
        ),
    );
    await view.run('a');
    expect(view.read('failure'), {
      'type': 'permission',
      'message': 'no permission',
      'data': null,
    });
    expect(view.errors, isEmpty);
  });

  test('middleware sees and handles the handler exception', () async {
    final view = TestScreen(
      _call('app.x'),
      setup: (r) => r
        ..action(action('app.x', (_) => throw ActionException('network')))
        ..actionMiddleware(
          ActionMiddleware.of((invocation, next) async {
            try {
              return await next(invocation);
            } on ActionException catch (error) {
              return 'handled: ${error.message}';
            }
          }),
        ),
    );
    expect(await view.run('a'), 'handled: network');
  });

  test('a retry calls the handler again', () async {
    var attempts = 0;
    final view = TestScreen(
      _call('app.x'),
      setup: (r) => r
        ..action(
          action('app.x', (_) {
            attempts++;
            if (attempts < 3) throw ActionException('unstable');
            return attempts;
          }),
        )
        ..actionMiddleware(
          ActionMiddleware.of((invocation, next) async {
            for (var i = 0; ; i++) {
              try {
                return await next(invocation);
              } on ActionException {
                if (i == 4) rethrow;
              }
            }
          }),
        ),
    );
    expect(await view.run('a'), 3);
    expect(attempts, 3);
  });

  test('the timeout stays inside: each attempt gets a fresh deadline', () {
    fakeAsync((async) {
      var attempts = 0;
      final cancelled = <bool>[];
      final view = TestScreen(
        _call('app.slow'),
        setup: (r) => r
          ..action(
            action('app.slow', (call) {
              attempts++;
              final mine = attempts;
              unawaited(call.cancelled.then((_) => cancelled.add(true)));
              return Future<Object?>.delayed(
                Duration(milliseconds: mine == 1 ? 500 : 50),
                () => 'ok $mine',
              );
            }, timeout: const Duration(milliseconds: 100)),
          )
          ..actionMiddleware(
            ActionMiddleware.of((invocation, next) async {
              try {
                return await next(invocation);
              } on ActionException catch (error) {
                if (error.type != 'timeout') rethrow;
                return next(invocation);
              }
            }),
          ),
      );
      Object? result;
      unawaited(view.run('a').then((value) => result = value));
      async.elapse(const Duration(milliseconds: 200));
      expect(result, 'ok 2');
      expect(attempts, 2);
      expect(cancelled, [true]);
    });
  });

  test('a slow middleware is not cut off by the spec timeout', () {
    fakeAsync((async) {
      final view = TestScreen(
        _call('app.x'),
        setup: (r) => r
          ..action(
            action(
              'app.x',
              (_) => 'done',
              timeout: const Duration(milliseconds: 100),
            ),
          )
          ..actionMiddleware(
            ActionMiddleware.of((invocation, next) async {
              await Future<void>.delayed(const Duration(seconds: 1));
              return next(invocation);
            }),
          ),
      );
      Object? result;
      unawaited(view.run('a').then((value) => result = value));
      async.elapse(const Duration(seconds: 2));
      expect(result, 'done');
    });
  });

  test('screen cancellation discards the pipeline result', () async {
    final gate = Completer<Object?>();
    var sawCancel = false;
    final view = TestScreen(
      {
        'actions': {
          'a': [
            {'do': 'app.x', 'as': 'r'},
            {'do': 'set', 'path': 'after', 'value': true},
          ],
        },
      },
      setup: (r) => r
        ..action(action('app.x', (_) => gate.future))
        ..actionMiddleware(
          ActionMiddleware.of((invocation, next) {
            unawaited(invocation.cancelled.then((_) => sawCancel = true));
            return next(invocation);
          }),
        ),
    );
    final running = view.run('a');
    await Future<void>.delayed(Duration.zero);
    view.session.dispose();
    gate.complete(1);
    await running;
    expect(sawCancel, isTrue);
    expect(view.read('after'), isNull);
    expect(view.errors, isEmpty);
  });

  test(
    'without middleware: a synchronous handler runs right away, no pipeline',
    () async {
      final view = TestScreen(
        _call('app.x'),
        setup: (r) => r..action(action('app.x', (_) => _Level.high)),
      );
      expect(view.snapshot.extensions.actions, isNull);
      expect(await view.run('a'), 'high');
    },
  );

  test('the pipeline is built once at freeze and shared by the sessions', () {
    final registry = TramaRegistry<void>()
      ..actionMiddleware(ActionMiddleware.of((i, next) => next(i)));
    final snapshot = registry.freeze();
    expect(snapshot.extensions.actions, isNotNull);
    expect(snapshot.extensions.actions!.length, 1);
    expect(
      identical(registry.freeze().extensions, snapshot.extensions),
      isTrue,
    );
    registry.actionMiddleware(ActionMiddleware.of((i, next) => next(i)));
    expect(registry.freeze().extensions.actions!.length, 2);
  });

  test(
    'named actions (run) and SDK steps do not go through the middleware',
    () async {
      final names = <String>[];
      final view = TestScreen(
        {
          'actions': {
            'a': [
              {'do': 'set', 'path': 'x', 'value': 1},
              {'do': 'run', 'name': 'b'},
            ],
            'b': {'do': 'app.x'},
          },
        },
        setup: (r) => r
          ..action(action('app.x', (_) => null))
          ..actionMiddleware(
            ActionMiddleware.of((invocation, next) {
              names.add(invocation.name);
              return next(invocation);
            }),
          ),
      );
      await view.run('a');
      expect(names, ['app.x']);
    },
  );
}
