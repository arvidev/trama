import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:test/test.dart';
import 'package:trama_core/renderer.dart';

import 'support/core_functions.dart';

enum _Color { blue }

class _Point {
  const _Point(this.x, this.color);
  final int x;
  final _Color color;
  Map<String, Object?> toJson() => {'x': x, 'child': _Child(x * 2)};
}

class _Child {
  const _Child(this.y);
  final int y;
  Map<String, Object?> toJson() => {'y': y};
}

class _Opaque {
  const _Opaque();
}

class _Event {
  const _Event();
  Map<String, Object?> toJson() => {
    'color': _Color.blue,
    'when': DateTime.utc(2026, 11, 18),
    'items': {_Color.blue: const _Child(3)},
    'empty': null,
  };
}

class _Items {
  const _Items();
  List<Object?> toJson() => [_Color.blue, const _Event()];
}

class _Recursive {
  const _Recursive();
  Object toJson() => this;
}

class _ToJsonField {
  const _ToJsonField();
  final int toJson = 1;
}

class _Screen {
  _Screen(
    Map<String, Object?> json, {
    List<ActionDefinition> actions = const [],
  }) {
    session = TramaSession(
      document: TramaDocument.parse(<String, Object?>{
        'sdui': 1,
        'root': <String, Object?>{'type': 'box'},
        ...json,
      }),
      functions: coreFunctionMap,
      actions: tramaActions({
        for (final action in actions) action.spec.name: action,
      }),
      onError: errors.add,
    );
  }

  late final TramaSession session;
  final List<TramaError> errors = [];

  Future<Object?> run(String name) => session.run(name);

  Object? read(String path) => session.read(path);
}

ActionDefinition _action(
  String name,
  ActionHandler handler, {
  bool sensitive = false,
  Duration? timeout,
}) => ActionDefinition(
  ActionSpec(name, sensitive: sensitive, timeout: timeout),
  handler,
);

Map<String, Object?> _guard(String path) => {
  'do': 'set',
  'path': path,
  'value': {r'$': 'error'},
};

void main() {
  group('finally', () {
    Map<String, Object?> doc(Map<String, Object?> step) => {
      'state': {'loading': false, 'order': <Object?>[]},
      'actions': {
        'a': [
          {'do': 'set', 'path': 'loading', 'value': true},
          {
            ...step,
            'finally': [
              {'do': 'set', 'path': 'loading', 'value': false},
              {
                'do': 'set',
                'path': 'order',
                'value': {r'$': "order + ['finally']"},
              },
            ],
          },
          {
            'do': 'set',
            'path': 'order',
            'value': {r'$': "order + ['after']"},
          },
        ],
      },
    };

    test('runs after success, before the next step', () async {
      final screen = _Screen(
        doc({'do': 'app.ok'}),
        actions: [_action('app.ok', (_) => 1)],
      );
      await screen.run('a');
      expect(screen.read('loading'), false);
      expect(screen.read('order'), ['finally', 'after']);
    });

    test('runs after onError', () async {
      final screen = _Screen(
        doc({
          'do': 'app.fail',
          'onError': {
            'do': 'set',
            'path': 'order',
            'value': {r'$': "order + ['onError']"},
          },
        }),
        actions: [_action('app.fail', (_) => throw ActionException('x'))],
      );
      await screen.run('a');
      expect(screen.read('order'), ['onError', 'finally', 'after']);
      expect(screen.errors, isEmpty);
    });

    test('runs when a failure without onError ends the sequence', () async {
      final screen = _Screen(
        doc({'do': 'app.fail'}),
        actions: [_action('app.fail', (_) => throw ActionException('x'))],
      );
      await screen.run('a');
      expect(screen.read('loading'), false);
      expect(screen.read('order'), ['finally']);
      expect(screen.errors.single.kind, ErrorKind.action);
    });

    test('runs when the sequence is cancelled', () async {
      final gate = Completer<Object?>();
      final screen = _Screen(
        doc({'do': 'app.wait'}),
        actions: [_action('app.wait', (_) => gate.future)],
      );
      final running = screen.run('a');
      await Future<void>.delayed(Duration.zero);
      expect(screen.read('loading'), true);
      screen.session.dispose();
      await running;
      expect(screen.read('loading'), false);
      expect(screen.read('order'), ['finally']);
      expect(screen.errors, isEmpty);
    });

    test('does not see the step result and a return goes through it', () async {
      final screen = _Screen({
        'actions': {
          'a': [
            {
              'do': 'if',
              'when': true,
              'then': {'do': 'return', 'value': 7},
              'finally': {'do': 'set', 'path': 'f', 'value': true},
            },
            {'do': 'set', 'path': 'never', 'value': true},
          ],
        },
      });
      expect(await screen.run('a'), 7);
      expect(screen.read('f'), true);
      expect(screen.read('never'), isNull);
    });
  });

  group('error shape', () {
    Future<Object?> failure(
      ActionHandler handler, {
      bool sensitive = false,
      Map<String, Object?> args = const {},
    }) async {
      final screen = _Screen(
        {
          'actions': {
            'a': {'do': 'app.x', ...args, 'onError': _guard('failure')},
          },
        },
        actions: [_action('app.x', handler, sensitive: sensitive)],
      );
      await screen.run('a');
      expect(screen.errors, isEmpty);
      return screen.read('failure');
    }

    test('default: type action, message and null data', () async {
      expect(await failure((_) => throw StateError('broke')), {
        'type': 'action',
        'message': 'broke',
        'data': null,
      });
    });

    test('a host ActionException carries type and data', () async {
      expect(
        await failure(
          (_) => throw ActionException(
            'not found',
            type: 'http',
            data: {'status': 404},
          ),
        ),
        {
          'type': 'http',
          'message': 'not found',
          'data': {'status': 404},
        },
      );
    });

    test('an expression error in the argument has type expression', () async {
      final value = await failure(
        (_) => null,
        args: {
          'v': {r'$': "-'a'"},
        },
      );
      expect((value! as Map)['type'], 'expression');
    });

    test('an ActionException without an explicit type is action', () {
      expect(ActionException('x').type, 'action');
    });
  });

  group('result normalization', () {
    Future<Object?> result(Object? value) async {
      final screen = _Screen(
        {
          'actions': {
            'a': [
              {'do': 'app.x', 'as': 'r', 'onError': _guard('failure')},
              {
                'do': 'set',
                'path': 'output',
                'value': {r'$': 'r'},
              },
            ],
          },
        },
        actions: [_action('app.x', (_) async => value)],
      );
      await screen.run('a');
      return screen.read('failure') ?? screen.read('output');
    }

    test('JSON types pass without a copy', () async {
      final payload = {
        'a': [1, 'b', true, null, 2.5],
      };
      expect(await result(payload), same(payload));
    });

    test('an enum becomes its name and a DateTime becomes ISO-8601', () async {
      expect(await result(_Color.blue), 'blue');
      expect(
        await result(DateTime.utc(2026, 11, 18, 9, 30)),
        '2026-11-18T09:30:00.000Z',
      );
    });

    test('maps, sets and non-string keys, recursively', () async {
      expect(
        await result({
          _Color.blue: {1, 2},
          3: [DateTime.utc(2026)],
        }),
        {
          'blue': [1, 2],
          '3': ['2026-01-01T00:00:00.000Z'],
        },
      );
    });

    test('an object with toJson, including nested', () async {
      expect(await result(const _Point(2, _Color.blue)), {
        'x': 2,
        'child': {'y': 4},
      });
      expect(await result([const _Child(1)]), [
        {'y': 1},
      ]);
    });

    test(
      'the toJson return is normalized: enum and DateTime inside it',
      () async {
        expect(await result(const _Event()), {
          'color': 'blue',
          'when': '2026-11-18T00:00:00.000Z',
          'items': {
            'blue': {'y': 3},
          },
          'empty': null,
        });
        expect(await result(const _Items()), [
          'blue',
          {
            'color': 'blue',
            'when': '2026-11-18T00:00:00.000Z',
            'items': {
              'blue': {'y': 3},
            },
            'empty': null,
          },
        ]);
      },
    );

    test(
      'a toJson that returns the object itself stops at the level limit',
      () async {
        final failure = await result(const _Recursive()) as Map;
        expect(failure['type'], 'action');
        expect(failure['message'], contains('levels'));
      },
    );

    test('a toJson that is not a method becomes an action error', () async {
      final failure = await result(const _ToJsonField()) as Map;
      expect(failure['type'], 'action');
      expect(failure['message'], contains('_ToJsonField'));
    });

    test('any other type becomes a clear action error', () async {
      final failure = await result(const _Opaque()) as Map;
      expect(failure['type'], 'action');
      expect(failure['message'], contains('_Opaque'));
      expect(failure['message'], contains('toJson'));
    });

    test('a synchronous result is also normalized', () async {
      final screen = _Screen(
        {
          'actions': {
            'b': [
              {'do': 'app.x', 'as': 'r'},
              {
                'do': 'return',
                'value': {r'$': 'r'},
              },
            ],
          },
        },
        actions: [_action('app.x', (_) => _Color.blue)],
      );
      expect(await screen.run('b'), 'blue');
    });
  });

  group('sensitive', () {
    test('arguments and result stay out of the reported error', () async {
      final screen = _Screen(
        {
          'state': {'password': 'secret-123'},
          'actions': {
            'a': {
              'do': 'app.login',
              'password': {r'$': 'password'},
            },
          },
        },
        actions: [
          _action(
            'app.login',
            (call) => throw StateError('password ${call['password']} rejected'),
            sensitive: true,
          ),
        ],
      );
      await screen.run('a');
      final error = screen.errors.single;
      expect(error.message, isNot(contains('secret-123')));
      expect(error.message, contains('app.login'));
      expect(error.message, contains('sensitive'));
      expect(error.cause, isNull);
      expect('$error', isNot(contains('secret-123')));
    });

    test('a non-JSON result does not appear in the error', () async {
      final screen = _Screen(
        {
          'actions': {
            'a': {'do': 'app.token'},
          },
        },
        actions: [
          _action('app.token', (_) => const _Opaque(), sensitive: true),
        ],
      );
      await screen.run('a');
      expect(screen.errors.single.message, isNot(contains('_Opaque')));
      expect(screen.errors.single.cause, isNull);
    });

    test('onError gets a generic message, but the host one passes', () async {
      Future<Object?> failure(Object exception) async {
        final screen = _Screen(
          {
            'actions': {
              'a': {
                'do': 'app.login',
                'password': 'secret-123',
                'onError': _guard('failure'),
              },
            },
          },
          actions: [
            _action('app.login', (_) => throw exception, sensitive: true),
          ],
        );
        await screen.run('a');
        return screen.read('failure');
      }

      expect(await failure(StateError('secret-123')), {
        'type': 'action',
        'message': 'action "app.login" failed',
        'data': null,
      });
      expect(await failure(ActionException('invalid password', type: 'auth')), {
        'type': 'auth',
        'message': 'invalid password',
        'data': null,
      });
    });
  });

  group('timeout', () {
    test(
      'an expired deadline becomes a timeout error and cancels the call',
      () {
        fakeAsync((async) {
          ActionCall? received;
          final screen = _Screen(
            {
              'actions': {
                'a': [
                  {'do': 'app.slow', 'as': 'r', 'onError': _guard('failure')},
                  {
                    'do': 'set',
                    'path': 'output',
                    'value': {r'$': 'r'},
                  },
                ],
              },
            },
            actions: [
              _action('app.slow', (call) {
                received = call;
                return Completer<Object?>().future;
              }, timeout: const Duration(milliseconds: 300)),
            ],
          );
          var done = false;
          screen.run('a').then((_) => done = true);
          async.elapse(const Duration(milliseconds: 299));
          expect(done, false);
          expect(received!.isCancelled, false);
          async.elapse(const Duration(milliseconds: 1));
          expect(done, true);
          expect(received!.isCancelled, true);
          expect((screen.read('failure')! as Map)['type'], 'timeout');
          expect(
            (screen.read('failure')! as Map)['message'],
            contains('300 ms'),
          );
          expect(screen.read('output'), isNull);
          expect(screen.errors, isEmpty);
        });
      },
    );

    test(
      'without a timeout in the spec, the action may take as long as it needs',
      () {
        fakeAsync((async) {
          final screen = _Screen(
            {
              'actions': {
                'a': [
                  {'do': 'app.slow', 'as': 'r'},
                  {
                    'do': 'set',
                    'path': 'output',
                    'value': {r'$': 'r'},
                  },
                ],
              },
            },
            actions: [
              _action(
                'app.slow',
                (_) =>
                    Future<Object?>.delayed(const Duration(hours: 2), () => 1),
              ),
            ],
          );
          screen.run('a');
          async.elapse(const Duration(hours: 2));
          expect(screen.read('output'), 1);
          expect(screen.errors, isEmpty);
        });
      },
    );
  });

  group('cancellation', () {
    test(
      'dispose cancels the call, drops the result and silences the error',
      () async {
        final gate = Completer<Object?>();
        ActionCall? received;
        var wasCancelled = false;
        final screen = _Screen(
          {
            'actions': {
              'a': [
                {
                  'do': 'app.wait',
                  'as': 'r',
                  'onError': {'do': 'set', 'path': 'handled', 'value': true},
                },
                {
                  'do': 'set',
                  'path': 'output',
                  'value': {r'$': 'r'},
                },
              ],
            },
          },
          actions: [
            _action('app.wait', (call) {
              received = call;
              call.cancelled.then((_) => wasCancelled = true);
              return gate.future;
            }),
          ],
        );
        final running = screen.run('a');
        await Future<void>.delayed(Duration.zero);
        screen.session.dispose();
        expect(received!.isCancelled, true);
        await running;
        expect(wasCancelled, true);
        gate.completeError(StateError('too late'));
        await Future<void>.delayed(Duration.zero);
        expect(screen.read('output'), isNull);
        expect(screen.read('handled'), isNull);
        expect(screen.errors, isEmpty);
      },
    );

    test(
      'an error thrown by the host after cancellation does not call onError',
      () async {
        final screen = _Screen(
          {
            'actions': {
              'a': {
                'do': 'app.x',
                'onError': {'do': 'set', 'path': 'handled', 'value': true},
              },
            },
          },
          actions: [
            _action('app.x', (call) async {
              await call.cancelled;
              throw ActionException('cancelled');
            }),
          ],
        );
        final running = screen.run('a');
        await Future<void>.delayed(Duration.zero);
        screen.session.dispose();
        await running;
        await Future<void>.delayed(Duration.zero);
        expect(screen.read('handled'), isNull);
        expect(screen.errors, isEmpty);
      },
    );
  });

  group('ActionCall', () {
    test('state reads and writes; context comes from the caller', () async {
      ActionCall? received;
      final screen = _Screen(
        {
          'state': {'n': 1},
          'actions': {
            'a': {'do': 'app.x'},
          },
        },
        actions: [
          _action('app.x', (call) {
            received = call;
            call.state.write('n', (call.state.read('n')! as int) + 1);
            return null;
          }),
        ],
      );
      await screen.session.run('a');
      expect(screen.read('n'), 2);
      expect(received!.context, same(ActionContext.none));
      expect(received!.isCancelled, false);
    });

    test('can be built by hand to test a handler', () async {
      final token = CancelToken();
      final call = ActionCall(name: 'app.x', args: {'n': 2}, token: token);
      expect(call.number('n'), 2);
      expect(call.state.read('anything'), isNull);
      expect(() => call.state.write('x', 1), throwsStateError);
      token.cancel();
      expect(call.isCancelled, true);
      await call.cancelled;
    });
  });
}
