import 'dart:async';

import 'package:test/test.dart';
import 'package:trama_core/renderer.dart';

import 'support/core_functions.dart';

/// App actions whose answers the test controls: `app.wait` waits for the
/// completer of its `key` and logs when it starts.
final class _Gates {
  final Map<String, Completer<Object?>> pending = {};
  final List<String> started = [];

  Completer<Object?> of(String key) => pending[key] ??= Completer<Object?>();

  ActionDefinition get wait => ActionDefinition(const ActionSpec('app.wait'), (
    call,
  ) {
    final key = '${call.args['key']}';
    started.add(key);
    return of(key).future;
  });
}

final class _Screen {
  _Screen(Map<String, Object?> json, this.gates) {
    session = TramaSession(
      document: TramaDocument.parse(<String, Object?>{
        'sdui': 1,
        'root': <String, Object?>{'type': 'box'},
        ...json,
      }),
      functions: coreFunctionMap,
      actions: tramaActions({'app.wait': gates.wait}),
      onError: errors.add,
    );
  }

  final _Gates gates;
  late final TramaSession session;
  final List<TramaError> errors = [];

  Object? read(String path) => session.read(path);
}

Map<String, Object?> _wait(String key, {String? as}) => {
  'do': 'app.wait',
  'key': key,
  'as': ?as,
};

Map<String, Object?> _log(String entry) => {
  'do': 'set',
  'path': 'log',
  'value': {r'$': "log + ['$entry']"},
};

Map<String, Object?> _set(String path, String expr) => {
  'do': 'set',
  'path': path,
  'value': {r'$': expr},
};

Future<void> _settle() async {
  for (var i = 0; i < 5; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  group('parallel', () {
    late _Gates gates;
    setUp(() => gates = _Gates());

    test('starts every branch at once and waits for all of them', () async {
      final screen = _Screen({
        'state': {'log': <Object?>[]},
        'actions': {
          'a': [
            {
              'do': 'parallel',
              'branches': [
                [_wait('one'), _log('one')],
                [_wait('two'), _log('two')],
              ],
            },
            _log('after'),
          ],
        },
      }, gates);
      final running = screen.session.run('a');
      await _settle();
      expect(gates.started, ['one', 'two']);

      gates.of('two').complete(null);
      await _settle();
      expect(screen.read('log'), ['two']);

      gates.of('one').complete(null);
      await running;
      expect(screen.read('log'), ['two', 'one', 'after']);
    });

    test('a branch runs its steps in order', () async {
      final screen = _Screen({
        'state': {'log': <Object?>[]},
        'actions': {
          'a': [
            {
              'do': 'parallel',
              'branches': [
                [_wait('a1'), _wait('a2')],
                [_wait('b')],
              ],
            },
          ],
        },
      }, gates);
      final running = screen.session.run('a');
      await _settle();
      expect(gates.started, ['a1', 'b']);
      gates.of('a1').complete(null);
      await _settle();
      expect(gates.started, ['a1', 'b', 'a2']);
      gates.of('a2').complete(null);
      gates.of('b').complete(null);
      await running;
    });

    test('the results of the branches are visible after the group', () async {
      final screen = _Screen({
        'state': {'sum': 0},
        'actions': {
          'a': [
            {
              'do': 'parallel',
              'branches': [
                [_wait('x', as: 'x')],
                [_wait('y', as: 'y')],
              ],
            },
            _set('sum', 'x + y'),
          ],
        },
      }, gates);
      final running = screen.session.run('a');
      gates.of('x').complete(2);
      gates.of('y').complete(3);
      await running;
      expect(screen.read('sum'), 5);
      expect(screen.errors, isEmpty);
    });

    test('a nested parallel leaves its results to the outer one', () async {
      final screen = _Screen({
        'state': {'sum': 0},
        'actions': {
          'a': [
            {
              'do': 'parallel',
              'branches': [
                [
                  {
                    'do': 'parallel',
                    'branches': [
                      [_wait('x', as: 'x')],
                    ],
                  },
                ],
                [_wait('y', as: 'y')],
              ],
            },
            _set('sum', 'x + y'),
          ],
        },
      }, gates);
      final running = screen.session.run('a');
      gates.of('x').complete(4);
      gates.of('y').complete(5);
      await running;
      expect(screen.read('sum'), 9);
    });

    test('a failure waits for the other branches, then goes to onError, '
        'with the results of the branches that ended', () async {
      final screen = _Screen({
        'state': {'log': <Object?>[], 'message': '', 'gotX': -1, 'gotY': -1},
        'actions': {
          'a': [
            {
              'do': 'parallel',
              'branches': [
                [_wait('x', as: 'x'), _log('x')],
                [_wait('y', as: 'y'), _log('y')],
              ],
              'onError': [_set('message', 'error.message')],
            },
            _set('gotX', 'x'),
            _set('gotY', 'y'),
            _log('after'),
          ],
        },
      }, gates);
      final running = screen.session.run('a');
      await _settle();
      gates.of('x').completeError(ActionException('offline'));
      await _settle();
      expect(screen.read('log'), isEmpty, reason: 'y is still running');

      gates.of('y').complete(7);
      await running;
      expect(screen.errors, isEmpty);
      expect(screen.read('log'), ['y', 'after']);
      expect(screen.read('message'), contains('offline'));
      expect(screen.read('gotX'), isNull);
      expect(screen.read('gotY'), 7);
      expect(screen.errors, isEmpty);
    });

    test('the first failure in time is the one reported', () async {
      final screen = _Screen({
        'actions': {
          'a': [
            {
              'do': 'parallel',
              'branches': [
                [_wait('one')],
                [_wait('two')],
              ],
            },
            _log('never'),
          ],
        },
        'state': {'log': <Object?>[]},
      }, gates);
      final running = screen.session.run('a');
      await _settle();
      gates.of('two').completeError(ActionException('second branch'));
      await _settle();
      gates.of('one').completeError(ActionException('first branch'));
      await running;
      expect(screen.errors.single.message, contains('second branch'));
      expect(screen.read('log'), isEmpty);
    });

    test('dispose cancels every branch and finally still runs', () async {
      final screen = _Screen({
        'state': {'log': <Object?>[]},
        'actions': {
          'a': [
            {
              'do': 'parallel',
              'branches': [
                [_wait('one'), _log('one')],
                [_wait('two'), _log('two')],
              ],
              'finally': [_log('finally')],
            },
            _log('after'),
          ],
        },
      }, gates);
      final running = screen.session.run('a');
      await _settle();
      screen.session.dispose();
      await running;
      gates.of('one').complete(null);
      gates.of('two').complete(null);
      await _settle();
      expect(screen.read('log'), ['finally']);
      expect(screen.errors, isEmpty);
    });
  });

  group('unawaited', () {
    late _Gates gates;
    setUp(() => gates = _Gates());

    test('goes on at once; the steps run on their own', () async {
      final screen = _Screen({
        'state': {'log': <Object?>[]},
        'actions': {
          'a': [
            {
              'do': 'unawaited',
              'steps': [_wait('slow'), _log('background')],
            },
            _log('after'),
          ],
        },
      }, gates);
      await screen.session.run('a');
      expect(gates.started, ['slow']);
      expect(screen.read('log'), ['after']);

      gates.of('slow').complete(null);
      await _settle();
      expect(screen.read('log'), ['after', 'background']);
    });

    test('a failure without onError is reported and does not stop the '
        'sequence', () async {
      final screen = _Screen({
        'state': {'log': <Object?>[]},
        'actions': {
          'a': [
            {
              'do': 'unawaited',
              'steps': [_wait('slow')],
            },
            _wait('next'),
            _log('after'),
          ],
        },
      }, gates);
      final running = screen.session.run('a');
      await _settle();
      gates.of('slow').completeError(ActionException('lost'));
      await _settle();
      expect(screen.errors.single.message, contains('lost'));
      gates.of('next').complete(null);
      await running;
      expect(screen.read('log'), ['after']);
    });

    test('onError and finally run with the background work', () async {
      final screen = _Screen({
        'state': {'log': <Object?>[]},
        'actions': {
          'a': [
            {
              'do': 'unawaited',
              'steps': [_wait('slow')],
              'onError': [_log('onError')],
              'finally': [_log('finally')],
            },
            _log('after'),
          ],
        },
      }, gates);
      await screen.session.run('a');
      expect(screen.read('log'), ['after']);
      gates.of('slow').completeError(ActionException('x'));
      await _settle();
      expect(screen.read('log'), ['after', 'onError', 'finally']);
      expect(screen.errors, isEmpty);
    });

    test('its locals stay among its steps', () async {
      final screen = _Screen({
        'state': {'got': 0},
        'actions': {
          'a': [
            {
              'do': 'unawaited',
              'steps': [_wait('v', as: 'v'), _set('got', 'v')],
            },
          ],
        },
      }, gates);
      await screen.session.run('a');
      gates.of('v').complete(9);
      await _settle();
      expect(screen.read('got'), 9);
    });

    test('dispose cancels it', () async {
      final screen = _Screen({
        'state': {'log': <Object?>[]},
        'actions': {
          'a': [
            {
              'do': 'unawaited',
              'steps': [_wait('slow'), _log('background')],
              'finally': [_log('finally')],
            },
          ],
        },
      }, gates);
      await screen.session.run('a');
      screen.session.dispose();
      gates.of('slow').complete(null);
      await _settle();
      expect(screen.read('log'), ['finally']);
      expect(screen.errors, isEmpty);
    });

    test('the restart policy does not cancel it, and the event does not '
        'wait for it', () async {
      final screen = _Screen({
        'state': {'log': <Object?>[]},
        'on': {
          'go': {
            'do': [
              {
                'do': 'unawaited',
                'steps': [_wait('slow'), _log('background')],
              },
              _wait('step'),
            ],
            'policy': 'restart',
          },
        },
      }, gates);
      final first = screen.session.dispatch('go');
      await _settle();
      final second = screen.session.dispatch('go');
      await _settle();
      await first;
      expect(gates.started, ['slow', 'step', 'slow', 'step']);

      gates.of('step').complete(null);
      await second;
      gates.of('slow').complete(null);
      await _settle();
      expect(screen.read('log'), ['background', 'background']);
    });
  });

  group('reading', () {
    TramaDocument parse(Map<String, Object?> step) =>
        TramaDocument.parse(<String, Object?>{
          'sdui': 1,
          'root': <String, Object?>{'type': 'box'},
          'actions': {
            'a': [step],
          },
        });

    test('parallel has its branches; unawaited its steps', () {
      final document = parse({
        'do': 'parallel',
        'branches': [
          [_wait('x', as: 'x')],
          [
            {
              'do': 'unawaited',
              'steps': [_wait('y')],
            },
          ],
        ],
      });
      final step = document.actions['a']!.single as ParallelStep;
      expect(step.branches, hasLength(2));
      expect(step.exports, {'x'});
      expect(step.branches[1].single, isA<UnawaitedStep>());
      final names = <String>[];
      step.visit((nested) => names.add(nested.name));
      expect(names, ['parallel', 'app.wait', 'unawaited', 'app.wait']);
    });

    test('rejects branches that are not a list, "as" and unknown keys', () {
      expect(
        () => parse({'do': 'parallel', 'branches': {}}),
        throwsA(isA<TramaFormatException>()),
      );
      expect(
        () => parse({'do': 'parallel', 'branches': [], 'as': 'x'}),
        throwsA(isA<TramaFormatException>()),
      );
      expect(
        () => parse({'do': 'unawaited', 'steps': [], 'branches': []}),
        throwsA(isA<TramaFormatException>()),
      );
      expect(
        () => parse({'do': 'unawaited'}),
        throwsA(isA<TramaFormatException>()),
      );
    });

    test('parallel and unawaited cannot be registered by the app', () {
      expect(Protocol.controlActions, containsAll(['parallel', 'unawaited']));
    });
  });

  group('validation', () {
    List<String> codes(Map<String, Object?> json) => [
      for (final issue in tramaValidate(
        TramaDocument.parse(<String, Object?>{
          'sdui': 1,
          'root': <String, Object?>{'type': 'box'},
          ...json,
        }),
        TramaCatalog(
          components: const [ComponentSpec('box')],
          actions: const [
            ActionSpec('app.wait', args: {'key': Prop(PropType.string)}),
          ],
        ),
      ))
        issue.code,
    ];

    test('the results of the branches are known after the group', () {
      expect(
        codes({
          'state': {'sum': 0},
          'on': {
            'go': [
              {
                'do': 'parallel',
                'branches': [
                  [_wait('x', as: 'x')],
                  [_wait('y', as: 'y')],
                ],
              },
              _set('sum', 'x + y'),
            ],
          },
        }),
        isEmpty,
      );
    });

    test('a branch does not see the results of another one', () {
      expect(
        codes({
          'state': {'sum': 0},
          'on': {
            'go': [
              {
                'do': 'parallel',
                'branches': [
                  [_wait('x', as: 'x')],
                  [_set('sum', 'x')],
                ],
              },
            ],
          },
        }),
        ['unknown-identifier'],
      );
    });

    test('the results of unawaited are not known after it', () {
      expect(
        codes({
          'state': {'sum': 0},
          'on': {
            'go': [
              {
                'do': 'unawaited',
                'steps': [_wait('x', as: 'x'), _set('sum', 'x')],
              },
              _set('sum', 'x'),
            ],
          },
        }),
        ['unknown-identifier'],
      );
    });

    test('return is not valid inside parallel or unawaited', () {
      expect(
        codes({
          'actions': {
            'a': [
              {
                'do': 'parallel',
                'branches': [
                  [
                    {'do': 'return', 'value': 1},
                  ],
                ],
              },
              {
                'do': 'unawaited',
                'steps': [
                  {'do': 'return'},
                ],
                'onError': [
                  {'do': 'return'},
                ],
              },
            ],
          },
        }),
        ['return-in-parallel', 'return-in-unawaited', 'return-in-unawaited'],
      );
    });
  });
}
