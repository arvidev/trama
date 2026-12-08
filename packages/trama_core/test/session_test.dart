import 'dart:async';

import 'package:test/test.dart';
import 'package:trama_core/renderer.dart';

import 'support/core_functions.dart';

class _Context implements ActionContext {
  const _Context(this.name);
  final String name;

  @override
  TramaNavigator? get navigator => null;
}

class _Harness {
  _Harness(
    Map<String, Object?> json, {
    Map<String, ActionHandler> actions = const {},
    Map<String, Object?> env = const {},
  }) {
    session = TramaSession(
      document: TramaDocument.parse(<String, Object?>{
        'sdui': 1,
        'root': <String, Object?>{'type': 'box'},
        ...json,
      }),
      env: env,
      functions: coreFunctionMap,
      actions: tramaActions({
        for (final MapEntry(:key, :value) in actions.entries)
          key: ActionDefinition(ActionSpec(key), value),
      }),
      onError: errors.add,
      onEvent: events.add,
    );
  }

  late final TramaSession session;
  final List<TramaError> errors = [];
  final List<TramaEvent> events = [];

  Future<void> run(String name, [Map<String, Object?> args = const {}]) =>
      session.run(name, args: args);

  Object? read(String path) => session.read(path);
}

void main() {
  group('set', () {
    test('writes to the state evaluating the value', () async {
      final h = _Harness({
        'state': {'counter': 0},
        'actions': {
          'inc': {
            'do': 'set',
            'path': 'counter',
            'value': {r'$': 'counter + 1'},
          },
        },
      });
      await h.run('inc');
      await h.run('inc');
      expect(h.read('counter'), 2);
      expect(h.errors, isEmpty);
    });

    test('a compound path and an index coming from a variable', () async {
      final h = _Harness({
        'state': {
          'user': {'name': 'A'},
          'items': [
            {'n': 0},
            {'n': 0},
          ],
        },
        'actions': {
          'a': [
            {'do': 'set', 'path': 'user.name', 'value': 'B'},
            {
              'do': 'set',
              'path': 'items[i].n',
              'value': {r'$': 'i * 10'},
            },
          ],
        },
      });
      await h.run('a', {'i': 1});
      expect(h.read('user.name'), 'B');
      expect(h.read('items[1].n'), 10);
      expect(h.read('items[0].n'), 0);
    });

    test('a compound value with expressions in depth', () async {
      final h = _Harness({
        'state': {'x': 2},
        'actions': {
          'a': {
            'do': 'set',
            'path': 'obj',
            'value': {
              'fixed': 1,
              'list': [
                {r'$': 'x'},
                {r'$': 'x * 2'},
              ],
            },
          },
        },
      });
      await h.run('a');
      expect(h.read('obj'), {
        'fixed': 1,
        'list': [2, 4],
      });
    });

    test('set on a variable with an alias writes to the origin', () async {
      final h = _Harness({
        'state': {
          'items': [
            {'name': 'a'},
          ],
        },
        'actions': {
          'a': {'do': 'set', 'path': 'product.name', 'value': 'b'},
        },
      });
      final scope = TramaSession.rootScope.child(
        {'product': h.read('items[0]')},
        aliases: {
          'product': ['state', 'items', 0],
        },
      );
      await h.session.handle(
        EventHandler(h.session.document.actions['a']!),
        scope,
      );
      expect(h.read('items[0].name'), 'b');
      expect(h.errors, isEmpty);
    });
  });

  group('handleReturning', () {
    test('answers with the return value, reading event', () async {
      final h = _Harness({
        'state': {'n': 0},
        'actions': {
          'a': [
            {
              'do': 'set',
              'path': 'n',
              'value': {r'$': 'n + 1'},
            },
            {
              'do': 'return',
              'value': {r'$': "event == 'endToStart'"},
            },
          ],
          'b': {'do': 'set', 'path': 'n', 'value': 10},
        },
      });
      final a = EventHandler(h.session.document.actions['a']!);
      expect(
        await h.session.handleReturning(
          a,
          TramaSession.rootScope.child({'event': 'endToStart'}),
        ),
        isTrue,
      );
      expect(
        await h.session.handleReturning(
          a,
          TramaSession.rootScope.child({'event': 'startToEnd'}),
        ),
        isFalse,
      );
      expect(h.read('n'), 2);
      expect(
        await h.session.handleReturning(
          EventHandler(h.session.document.actions['b']!),
          TramaSession.rootScope,
        ),
        isNull,
      );
      h.session.dispose();
      expect(
        await h.session.handleReturning(a, TramaSession.rootScope),
        isNull,
      );
    });
  });

  group('if', () {
    Map<String, Object?> doc() => {
      'state': {'x': 0, 'r': ''},
      'actions': {
        'a': {
          'do': 'if',
          'when': {r'$': 'x > 1'},
          'then': [
            {'do': 'set', 'path': 'r', 'value': 'then'},
          ],
          'else': {'do': 'set', 'path': 'r', 'value': 'else'},
        },
      },
    };

    test('runs then when true', () async {
      final h = _Harness(doc());
      h.session.write('x', 5);
      await h.run('a');
      expect(h.read('r'), 'then');
    });

    test('runs else when false', () async {
      final h = _Harness(doc());
      await h.run('a');
      expect(h.read('r'), 'else');
    });

    test('0 and an empty string are truthy', () async {
      final h = _Harness({
        'state': {'r': ''},
        'actions': {
          'a': {
            'do': 'if',
            'when': '0',
            'then': {'do': 'set', 'path': 'r', 'value': 'then'},
          },
        },
      });
      await h.run('a');
      expect(h.read('r'), 'then');
    });

    test('without else it does nothing when false', () async {
      final h = _Harness({
        'state': {'r': 'initial'},
        'actions': {
          'a': {
            'do': 'if',
            'when': 'null',
            'then': {'do': 'set', 'path': 'r', 'value': 'then'},
          },
        },
      });
      await h.run('a');
      expect(h.read('r'), 'initial');
    });
  });

  group('if with a string when', () {
    test(r'"when": "x > 1" with x = 0 runs the else', () async {
      final h = _Harness({
        'state': {'x': 0, 'r': ''},
        'actions': {
          'a': {
            'do': 'if',
            'when': 'x > 1',
            'then': {'do': 'set', 'path': 'r', 'value': 'then'},
            'else': {'do': 'set', 'path': 'r', 'value': 'else'},
          },
        },
      });
      await h.run('a');
      expect(h.read('r'), 'else');
      h.session.write('x', 2);
      await h.run('a');
      expect(h.read('r'), 'then');
    });

    test(
      'isNotEmpty(trim(fresh)) with an empty string does not run the then',
      () async {
        final h = _Harness({
          'state': {'fresh': '  ', 'items': <Object?>[]},
          'actions': {
            'add': {
              'do': 'if',
              'when': 'isNotEmpty(trim(fresh))',
              'then': {
                'do': 'set',
                'path': 'items',
                'value': {r'$': 'append(items, fresh)'},
              },
            },
          },
        });
        await h.run('add');
        expect(h.read('items'), isEmpty);
      },
    );

    test('a constant false runs the else', () async {
      final h = _Harness({
        'actions': {
          'a': {
            'do': 'if',
            'when': false,
            'else': {'do': 'set', 'path': 'r', 'value': 'else'},
          },
        },
      });
      await h.run('a');
      expect(h.read('r'), 'else');
    });

    test('an error in the condition makes the action fail', () async {
      final h = _Harness({
        'actions': {
          'a': {
            'do': 'if',
            'when': "-'a'",
            'then': {'do': 'set', 'path': 'r', 'value': 'then'},
          },
        },
      });
      await h.run('a');
      expect(h.read('r'), isNull);
      expect(h.errors.single.kind, ErrorKind.action);
      expect(h.errors.single.source, 'actions.a');
    });
  });

  group('run', () {
    test('runs a named action with args as local variables', () async {
      final h = _Harness({
        'state': {'x': 5, 'total': 0},
        'actions': {
          'sum': {
            'do': 'set',
            'path': 'total',
            'value': {r'$': 'a + b'},
          },
          'call': {
            'do': 'run',
            'name': 'sum',
            'args': {
              'a': 1,
              'b': {r'$': 'x'},
            },
          },
        },
      });
      await h.run('call');
      expect(h.read('total'), 6);
      expect(h.errors, isEmpty);
    });

    test('args evaluated in the scope of the caller', () async {
      final h = _Harness({
        'state': {'total': 0},
        'actions': {
          'doubles': {
            'do': 'set',
            'path': 'total',
            'value': {r'$': 'v * 2'},
          },
          'call': {
            'do': 'run',
            'name': 'doubles',
            'args': {
              'v': {r'$': 'event'},
            },
          },
        },
      });
      await h.run('call', {'event': 21});
      expect(h.read('total'), 42);
    });

    test('the called action runs before the next one', () async {
      final order = <String>[];
      final h = _Harness(
        {
          'actions': {
            'inner': {'do': 'mark', 'v': 'inner'},
            'outer': [
              {'do': 'run', 'name': 'inner'},
              {'do': 'mark', 'v': 'after'},
            ],
          },
        },
        actions: {
          'mark': (call) async {
            await Future<void>.delayed(Duration.zero);
            order.add(call.string('v')!);
            return null;
          },
        },
      );
      await h.run('outer');
      expect(order, ['inner', 'after']);
    });

    test('run for a missing action throws ArgumentError', () {
      final h = _Harness({});
      expect(() => h.run('nothing'), throwsArgumentError);
    });
  });

  group('return', () {
    test('run with as receives the return value', () async {
      final h = _Harness({
        'state': {'total': 0},
        'actions': {
          'double': {
            'do': 'return',
            'value': {r'$': 'n * 2'},
          },
          'uses': [
            {
              'do': 'run',
              'name': 'double',
              'args': {'n': 21},
              'as': 'r',
            },
            {
              'do': 'set',
              'path': 'total',
              'value': {r'$': 'r'},
            },
          ],
        },
      });
      await h.run('uses');
      expect(h.read('total'), 42);
      expect(h.errors, isEmpty);
    });

    test('return ends only the named action, including inside an if', () async {
      final h = _Harness({
        'state': {'steps': <Object?>[]},
        'actions': {
          'choose': [
            {
              'do': 'if',
              'when': {r'$': 'n > 0'},
              'then': [
                {'do': 'return', 'value': 'positive'},
              ],
            },
            {
              'do': 'set',
              'path': 'steps',
              'value': {r'$': "append(steps, 'not positive')"},
            },
            {'do': 'return', 'value': 'other'},
          ],
          'uses': [
            {
              'do': 'run',
              'name': 'choose',
              'args': {'n': 1},
              'as': 'a',
            },
            {
              'do': 'run',
              'name': 'choose',
              'args': {'n': 0},
              'as': 'b',
            },
            {
              'do': 'set',
              'path': 'steps',
              'value': {r'$': 'append(append(steps, a), b)'},
            },
          ],
        },
      });
      await h.run('uses');
      expect(h.read('steps'), ['not positive', 'positive', 'other']);
    });

    test('without return, run with as receives null', () async {
      final h = _Harness({
        'state': {'r': 'before'},
        'actions': {
          'empty': <Object?>[],
          'uses': [
            {'do': 'run', 'name': 'empty', 'as': 'x'},
            {
              'do': 'set',
              'path': 'r',
              'value': {r'$': 'x'},
            },
          ],
        },
      });
      await h.run('uses');
      expect(h.read('r'), isNull);
    });

    test('run returns the return value', () async {
      final h = _Harness({
        'actions': {
          'sum': {
            'do': 'return',
            'value': {r'$': 'a + b'},
          },
        },
      });
      expect(await h.session.run('sum', args: {'a': 1, 'b': 2}), 3);
    });

    test('return in an event ends the list', () async {
      final h = _Harness({
        'state': {'x': 0},
        'on': {
          'init': [
            {'do': 'return'},
            {'do': 'set', 'path': 'x', 'value': 1},
          ],
        },
      });
      await h.session.start();
      expect(h.read('x'), 0);
      expect(h.errors, isEmpty);
    });

    test('return does not fall to onError', () async {
      final h = _Harness({
        'actions': {
          'a': [
            {
              'do': 'return',
              'value': 1,
              'onError': {'do': 'emit', 'name': 'failure'},
            },
          ],
        },
      });
      expect(await h.session.run('a'), 1);
      expect(h.events, isEmpty);
    });
  });

  group('emit', () {
    test('delivers an event with a name and data to the host', () async {
      final h = _Harness({
        'state': {'id': 7},
        'actions': {
          'a': {
            'do': 'emit',
            'name': 'purchase',
            'data': {
              'product': {r'$': 'id'},
            },
          },
          'b': {'do': 'emit', 'name': 'simple'},
        },
      });
      await h.run('a');
      await h.run('b');
      expect(h.events, hasLength(2));
      expect(h.events[0].name, 'purchase');
      expect(h.events[0].data, {'product': 7});
      expect(h.events[1].name, 'simple');
      expect(h.events[1].data, isNull);
    });
  });

  group('host actions', () {
    test('an async one with as feeding the next action', () async {
      ActionCall? received;
      final h = _Harness(
        {
          'state': {'coupon': 'ABC', 'discount': 0},
          'actions': {
            'apply': [
              {
                'do': 'http',
                'url': '/coupon',
                'body': {
                  'code': {r'$': 'coupon'},
                },
                'as': 'r',
              },
              {
                'do': 'if',
                'when': {r'$': 'r.valid'},
                'then': [
                  {
                    'do': 'set',
                    'path': 'discount',
                    'value': {r'$': 'r.value'},
                  },
                ],
              },
            ],
          },
        },
        actions: {
          'http': (call) async {
            received = call;
            await Future<void>.delayed(const Duration(milliseconds: 1));
            return {'valid': true, 'value': 10};
          },
        },
      );
      await h.run('apply');
      expect(received!.name, 'http');
      expect(received!.string('url'), '/coupon');
      expect(received!['body'], {'code': 'ABC'});
      expect(h.read('discount'), 10);
      expect(h.errors, isEmpty);
    });

    test('a synchronous action also feeds as', () async {
      final h = _Harness(
        {
          'actions': {
            'a': [
              {'do': 'get', 'as': 'v'},
              {
                'do': 'set',
                'path': 'r',
                'value': {r'$': 'v + 1'},
              },
            ],
          },
        },
        actions: {'get': (_) => 41},
      );
      await h.run('a');
      expect(h.read('r'), 42);
    });

    test('ActionCall helpers', () async {
      ActionCall? received;
      final h = _Harness(
        {
          'actions': {
            'a': {'do': 'x', 'n': 2.5, 's': 3, 'f': 0, 'nothing': null},
          },
        },
        actions: {'x': (call) => received = call},
      );
      await h.session.run('a', context: const _Context('ctx'));
      expect(received!.number('n'), 2.5);
      expect(received!.number('s'), 3);
      expect(received!.string('s'), '3');
      expect(received!.string('nothing'), isNull);
      expect(received!.flag('f'), true);
      expect(received!.flag('nothing'), false);
      expect((received!.context as _Context).name, 'ctx');
    });
  });

  group('ActionCall.state', () {
    test('the handler reads and writes the screen state', () async {
      final h = _Harness(
        {
          'state': {
            'user': {'name': 'Ann'},
            'total': 1,
          },
          'actions': {
            'a': {'do': 'app.copy'},
          },
        },
        env: {'locale': 'fr'},
        actions: {
          'app.copy': (call) {
            call.state.write(
              'copy',
              '${call.state.read('user.name')}/${call.state.read('env.locale')}',
            );
            call.state.write('total', (call.state.read('total')! as int) + 1);
            return null;
          },
        },
      );
      await h.run('a');
      expect(h.read('copy'), 'Ann/fr');
      expect(h.read('total'), 2);
      expect(h.errors, isEmpty);
    });

    test('a write to env fails as an action error', () async {
      final h = _Harness(
        {
          'actions': {
            'a': {'do': 'app.env'},
          },
        },
        actions: {'app.env': (call) => call.state.write('env.locale', 'en')},
      );
      await h.run('a');
      expect(h.errors.single.kind, ErrorKind.action);
    });
  });

  group('documentId', () {
    test(
      'the session fills in the screen id in the errors it reports',
      () async {
        final h = _Harness({
          'id': 'example/home',
          'actions': {
            'a': {'do': 'fail'},
          },
        });
        await h.run('a');
        h.session.evaluateSafe(TramaExpr.parse("-'a'"), TramaSession.rootScope);
        h.session.report(
          const TramaError(kind: ErrorKind.build, message: 'from the renderer'),
        );
        expect(h.errors, hasLength(3));
        expect(h.errors.map((e) => e.documentId), everyElement('example/home'));
        expect(h.errors.last.message, 'from the renderer');
        expect(h.errors.last.kind, ErrorKind.build);
        expect('${h.errors.last}', contains('screen example/home'));
      },
    );

    test('keeps the documentId of whoever already filled it', () {
      final h = _Harness({'id': 'example/home'});
      h.session.report(
        const TramaError(
          kind: ErrorKind.defer,
          message: 'child',
          documentId: 'offers/featured',
        ),
      );
      expect(h.errors.single.documentId, 'offers/featured');
    });

    test('a document without an id leaves documentId null', () async {
      final h = _Harness({
        'actions': {
          'a': {'do': 'fail'},
        },
      });
      await h.run('a');
      expect(h.errors.single.documentId, isNull);
    });
  });

  group('errors in actions', () {
    test('onError receives error.message and the sequence continues', () async {
      final h = _Harness(
        {
          'actions': {
            'a': [
              {
                'do': 'http',
                'as': 'r',
                'onError': [
                  {
                    'do': 'set',
                    'path': 'failure',
                    'value': {r'$': 'error.message'},
                  },
                ],
              },
              {
                'do': 'set',
                'path': 'after',
                'value': {r'$': 'r ?? "no result"'},
              },
            ],
          },
        },
        actions: {'http': (_) async => throw ActionException('invalid coupon')},
      );
      await h.run('a');
      expect(h.read('failure'), 'invalid coupon');
      expect(h.read('after'), 'no result');
      expect(h.errors, isEmpty);
    });

    test('onError receives the data of the ActionException', () async {
      final h = _Harness(
        {
          'actions': {
            'a': {
              'do': 'http',
              'onError': {
                'do': 'set',
                'path': 'code',
                'value': {r'$': 'error.data.status'},
              },
            },
          },
        },
        actions: {
          'http': (_) => throw ActionException('failed', data: {'status': 404}),
        },
      );
      await h.run('a');
      expect(h.read('code'), 404);
    });

    test(
      'a failure without onError interrupts the sequence and reports',
      () async {
        final h = _Harness(
          {
            'actions': {
              'a': [
                {'do': 'http'},
                {'do': 'set', 'path': 'after', 'value': true},
              ],
            },
          },
          actions: {'http': (_) async => throw StateError('network down')},
        );
        await h.run('a');
        expect(h.read('after'), isNull);
        expect(h.errors, hasLength(1));
        expect(h.errors.single.kind, ErrorKind.action);
        expect(h.errors.single.message, contains('network down'));
        expect(h.errors.single.source, 'actions.a[0]');
        expect(h.errors.single.cause, isA<StateError>());
      },
    );

    test('a failure inside run also interrupts the caller', () async {
      final h = _Harness(
        {
          'actions': {
            'inner': {'do': 'fail'},
            'outer': [
              {'do': 'run', 'name': 'inner'},
              {'do': 'set', 'path': 'after', 'value': true},
            ],
          },
        },
        actions: {'fail': (_) => throw ActionException('x')},
      );
      await h.run('outer');
      expect(h.read('after'), isNull);
      expect(h.errors, hasLength(1));
    });

    test('an unknown action is reported as action', () async {
      final h = _Harness({
        'actions': {
          'a': [
            {'do': 'navigate', 'to': '/x'},
            {'do': 'set', 'path': 'after', 'value': true},
          ],
        },
      });
      await h.run('a');
      expect(h.read('after'), isNull);
      expect(h.errors.single.kind, ErrorKind.action);
      expect(h.errors.single.message, contains('navigate'));
    });

    test('an expression error in an argument makes the action fail', () async {
      final h = _Harness({
        'actions': {
          'a': {
            'do': 'set',
            'path': 'x',
            'value': {r'$': "-'a'"},
            'onError': {
              'do': 'set',
              'path': 'failure',
              'value': {r'$': 'error.message'},
            },
          },
        },
      });
      await h.run('a');
      expect(h.read('x'), isNull);
      expect(h.read('failure'), isA<String>());
      expect(h.read('failure'), isNotEmpty);
    });

    test('a failure inside onError is reported', () async {
      final h = _Harness(
        {
          'actions': {
            'a': [
              {
                'do': 'fail',
                'onError': {'do': 'fail'},
              },
              {'do': 'set', 'path': 'after', 'value': true},
            ],
          },
        },
        actions: {'fail': (_) => throw ActionException('x')},
      );
      await h.run('a');
      expect(h.errors, hasLength(1));
      expect(h.read('after'), isNull);
    });
  });

  group('read, write and setEnv', () {
    test('read evaluates a path and write writes', () {
      final h = _Harness({
        'state': {
          'user': {'name': 'A'},
        },
      });
      expect(h.read('user.name'), 'A');
      h.session.write('user.name', 'B');
      expect(h.read('user.name'), 'B');
      h.session.write('fresh.field', 1);
      expect(h.read('fresh'), {'field': 1});
    });

    test('write notifies whoever read the path', () {
      final h = _Harness({
        'state': {
          'user': {'name': 'A'},
          'm': {'1': 'first'},
        },
      });
      final tracker = Tracker();
      h.session.evaluate(
        TramaExpr.parse('user.name + m[1]'),
        TramaSession.rootScope,
        tracker: tracker,
      );
      var calls = 0;
      h.session.subscribe(tracker.deps, () => calls++);
      h.session.write('user.name', 'B');
      expect(calls, 1);
      h.session.write('m[1]', 'one');
      expect(h.read('m[1]'), 'one');
      expect(calls, 2);
    });

    test('setEnv changes env and notifies', () {
      final h = _Harness({}, env: {'locale': 'fr'});
      expect(h.read('env.locale'), 'fr');
      var calls = 0;
      h.session.subscribe([
        ['env', 'locale'],
      ], () => calls++);
      h.session.setEnv('locale', 'en');
      expect(h.read('env.locale'), 'en');
      expect(calls, 1);
    });

    test('env is read-only for the document', () async {
      final h = _Harness(
        {
          'actions': {
            'a': {'do': 'set', 'path': 'env.locale', 'value': 'en'},
          },
        },
        env: {'locale': 'fr'},
      );
      expect(
        () => h.session.write('env.locale', 'en'),
        throwsA(isA<ExpressionException>()),
      );
      await h.run('a');
      expect(h.read('env.locale'), 'fr');
      expect(h.errors.single.kind, ErrorKind.action);
    });

    test('a local variable cannot be written', () async {
      final h = _Harness({
        'actions': {
          'a': {'do': 'set', 'path': 'v', 'value': 2},
        },
      });
      await h.run('a', {'v': 1});
      expect(h.read('v'), isNull);
      expect(h.errors.single.kind, ErrorKind.action);
    });
  });

  group('replace', () {
    Map<String, Object?> v1() => {
      'sdui': 1,
      'state': {'a': 1, 'b': 1},
      'functions': {'f': '() => "v1"'},
      'root': {'type': 'box'},
    };

    Map<String, Object?> v2() => {
      'sdui': 1,
      'state': {'b': 2, 'c': 2},
      'functions': {'f': '() => "v2"'},
      'actions': {
        'x': {'do': 'emit', 'name': 'v2'},
      },
      'root': {'type': 'text'},
    };

    TramaSession build() => TramaSession(
      document: TramaDocument.parse(v1()),
      functions: coreFunctionMap,
    );

    test(
      'without keepState it returns to the initial state of the new document',
      () {
        final session = build()..write('a', 10);
        final newDoc = TramaDocument.parse(v2());
        session.replace(newDoc);
        expect(identical(session.document, newDoc), true);
        expect(session.read('state'), {'b': 2, 'c': 2});
        expect(
          session.evaluate(TramaExpr.parse('f()'), TramaSession.rootScope),
          'v2',
        );
      },
    );

    test('with keepState it keeps the values and adds the new keys', () {
      final session = build()..write('b', 10);
      session.replace(TramaDocument.parse(v2()), keepState: true);
      expect(session.read('b'), 10);
      expect(session.read('c'), 2);
      expect(
        session.evaluate(TramaExpr.parse('f()'), TramaSession.rootScope),
        'v2',
      );
    });

    test('replace notifies the state subscribers', () {
      final session = build();
      var calls = 0;
      session.subscribe([
        ['state', 'a'],
      ], () => calls++);
      session.replace(TramaDocument.parse(v2()));
      expect(calls, 1);
    });

    test('the actions of the new document are available', () async {
      final events = <TramaEvent>[];
      final session = TramaSession(
        document: TramaDocument.parse(v1()),
        onEvent: events.add,
      )..replace(TramaDocument.parse(v2()));
      await session.run('x');
      expect(events.single.name, 'v2');
    });
  });

  group('lifecycle', () {
    test('start runs on.init', () async {
      final h = _Harness({
        'on': {
          'init': [
            {'do': 'emit', 'name': 'screen_opened'},
            {'do': 'set', 'path': 'started', 'value': true},
          ],
        },
      });
      await h.session.start();
      expect(h.events.single.name, 'screen_opened');
      expect(h.read('started'), true);
    });

    test('start without on.init does nothing', () async {
      final h = _Harness({});
      await h.session.start();
      expect(h.events, isEmpty);
      expect(h.errors, isEmpty);
    });

    test('dispose runs on.dispose', () async {
      final h = _Harness({
        'on': {
          'dispose': {'do': 'emit', 'name': 'leaving'},
        },
      });
      h.session.dispose();
      await Future<void>.delayed(Duration.zero);
      expect(h.events.single.name, 'leaving');
      expect(h.session.isDisposed, true);
    });

    test(
      'a running sequence stops at the next step after dispose',
      () async {
        final gate = Completer<Object?>();
        final h = _Harness(
          {
            'state': {'x': 0},
            'actions': {
              'seq': [
                {'do': 'pause'},
                {'do': 'set', 'path': 'x', 'value': 1},
              ],
            },
          },
          actions: {'pause': (_) => gate.future},
        );
        final running = h.run('seq');
        await Future<void>.delayed(Duration.zero);
        h.session.dispose();
        expect(h.session.isDisposed, true);
        gate.complete(null);
        await running;
        expect(h.read('x'), 0);
        expect(h.errors, isEmpty);
      },
    );

    test(
      'the sequence stops after dispose even with an async on.dispose',
      () async {
        final gate = Completer<Object?>();
        final never = Completer<Object?>();
        final h = _Harness(
          {
            'state': {'x': 0},
            'actions': {
              'seq': [
                {'do': 'pause'},
                {'do': 'set', 'path': 'x', 'value': 1},
              ],
            },
            'on': {
              'dispose': {'do': 'save'},
            },
          },
          actions: {'pause': (_) => gate.future, 'save': (_) => never.future},
        );
        final running = h.run('seq');
        await Future<void>.delayed(Duration.zero);
        h.session.dispose();
        gate.complete(null);
        await running;
        expect(h.read('x'), 0);
      },
    );

    test('a new sequence after dispose runs nothing', () async {
      final h = _Harness({
        'actions': {
          'a': {'do': 'emit', 'name': 'x'},
        },
      });
      h.session.dispose();
      await h.run('a');
      expect(h.events, isEmpty);
    });

    test('dispose twice runs on.dispose once', () async {
      final h = _Harness({
        'on': {
          'dispose': {'do': 'emit', 'name': 'leaving'},
        },
      });
      h.session
        ..dispose()
        ..dispose();
      await Future<void>.delayed(Duration.zero);
      expect(h.events, hasLength(1));
    });
  });

  group('evaluation', () {
    test('evaluateSafe returns null and reports', () {
      final h = _Harness({});
      final value = h.session.evaluateSafe(
        TramaExpr.parse("-'a'"),
        TramaSession.rootScope,
        nodeId: 'title',
      );
      expect(value, isNull);
      final error = h.errors.single;
      expect(error.kind, ErrorKind.expression);
      expect(error.nodeId, 'title');
      expect(error.source, "-'a'");
      expect(error.message, isNotEmpty);
    });

    test('evaluateSafe returns the value when there is no error', () {
      final h = _Harness({
        'state': {'x': 2},
      });
      expect(
        h.session.evaluateSafe(
          TramaExpr.parse('x * 2'),
          TramaSession.rootScope,
        ),
        4,
      );
      expect(h.errors, isEmpty);
    });

    test('evaluateSafe with endless recursion returns null and reports', () {
      final h = _Harness({
        'functions': {'f': '() => f()'},
      });
      expect(
        h.session.evaluateSafe(TramaExpr.parse('f()'), TramaSession.rootScope),
        isNull,
      );
      expect(h.errors.single.kind, ErrorKind.expression);
    });

    test('resolve evaluates compound values and isolates errors per item', () {
      final h = _Harness({
        'state': {'x': 3},
        'root': {
          'type': 'box',
          'style': {
            'a': {r'$': 'x'},
            'b': [
              1,
              {r'$': "-'a'"},
            ],
          },
        },
      });
      final value = h.session.resolve(
        h.session.document.root.props['style']!,
        TramaSession.rootScope,
        nodeId: 'r',
      );
      expect(value, {
        'a': 3,
        'b': [1, null],
      });
      expect(h.errors.single.kind, ErrorKind.expression);
    });

    test('a strict resolve throws', () {
      final h = _Harness({
        'root': {
          'type': 'box',
          'v': {r'$': "-'a'"},
        },
      });
      expect(
        () => h.session.resolve(
          h.session.document.root.props['v']!,
          TramaSession.rootScope,
          strict: true,
        ),
        throwsA(isA<ExpressionException>()),
      );
    });

    test('the initial session state is not the document map', () {
      final doc = TramaDocument.parse(<String, Object?>{
        'sdui': 1,
        'state': {'a': 1},
        'root': {'type': 'box'},
      });
      TramaSession(document: doc).write('a', 2);
      expect(doc.initialState, {'a': 1});
      expect(TramaSession(document: doc).read('a'), 1);
    });
  });
}
