import 'dart:async';
import 'dart:convert';

import 'package:test/test.dart';
import 'package:trama/trama.dart' show basicCatalog;
import 'package:trama_core/renderer.dart';
import 'package:trama_core/testing.dart';

RegistrySnapshot<void> _registry([void Function(TramaRegistry<void>)? setup]) {
  final registry = TramaRegistry<void>()
    ..use(coreFunctions)
    ..use(sdkActions);
  setup?.call(registry);
  return registry.freeze();
}

TramaSession _open(
  Map<String, Object?> json, {
  RegistrySnapshot<void>? registry,
  List<TramaError>? errors,
  Map<String, Object?> params = const {},
}) {
  final snapshot = registry ?? _registry();
  return TramaSession(
    document: TramaDocument.parse({
      'sdui': 1,
      'root': {'type': 'x'},
      ...json,
    }),
    params: params,
    functions: snapshot.functions,
    actions: snapshot.actions,
    extensions: snapshot.extensions,
    onError: errors?.add,
  );
}

Object? _eval(TramaSession session, String source) =>
    session.evaluate(TramaExpr.parse(source), TramaSession.rootScope);

Matcher _expressionError(String fragment) => throwsA(
  isA<ExpressionException>().having(
    (e) => e.message,
    'message',
    contains(fragment),
  ),
);

List<int> _bytes(Object? value) => utf8.encode(jsonEncode(value));

Object? _decoded(List<int>? bytes) =>
    bytes == null ? null : jsonDecode(utf8.decode(bytes));

final class _SlowStorage implements TramaStorage {
  final Map<String, String> data = {};

  @override
  Future<List<int>?> read(String key) async => null;

  @override
  Future<void> write(String key, List<int> value) async {
    await Future<void>.delayed(const Duration(milliseconds: 5));
    data[key] = utf8.decode(value);
  }

  @override
  Future<void> delete(String key) async => data.remove(key);

  @override
  Future<List<String>> keys({String prefix = ''}) async => data.keys.toList();
}

void main() {
  group('B1 recursive run', () {
    test(
      'fails with a clear error after Protocol.maxRunDepth levels',
      () async {
        final errors = <TramaError>[];
        final session = _open({
          'state': {'n': 0},
          'actions': {
            'loop': [
              {
                'do': 'set',
                'path': 'n',
                'value': {r'$': 'n + 1'},
              },
              {'do': 'run', 'name': 'loop'},
            ],
          },
          'on': {
            'go': [
              {'do': 'run', 'name': 'loop'},
            ],
          },
        }, errors: errors);
        await session.dispatch('go');
        expect(session.read('n'), Protocol.maxRunDepth);
        expect(errors, hasLength(1));
        expect(errors.single.message, contains('nested more than 64 levels'));
      },
    );

    test(
      'the caller onError receives the failure and the sequence goes on',
      () async {
        final errors = <TramaError>[];
        final session = _open({
          'state': {'caught': null, 'after': false},
          'actions': {
            'loop': [
              {'do': 'run', 'name': 'loop'},
            ],
          },
          'on': {
            'go': [
              {
                'do': 'run',
                'name': 'loop',
                'onError': [
                  {
                    'do': 'set',
                    'path': 'caught',
                    'value': {r'$': 'error.message'},
                  },
                ],
              },
              {'do': 'set', 'path': 'after', 'value': true},
            ],
          },
        }, errors: errors);
        await session.dispatch('go');
        expect(session.read('caught'), contains('nested more than'));
        expect(session.read('after'), isTrue);
        expect(errors, isEmpty);
      },
    );

    test(
      'exponential recursion yields to the event loop and dispose cancels it',
      () async {
        final session = _open({
          'state': {'n': 0},
          'actions': {
            'tree': [
              {
                'do': 'set',
                'path': 'n',
                'value': {r'$': 'n + 1'},
              },
              {'do': 'run', 'name': 'tree', 'onError': <Object?>[]},
              {'do': 'run', 'name': 'tree', 'onError': <Object?>[]},
            ],
          },
          'on': {
            'go': [
              {'do': 'run', 'name': 'tree'},
            ],
          },
        });
        var fired = false;
        Timer(const Duration(milliseconds: 20), () {
          fired = true;
          session.dispose();
        });
        await session.dispatch('go').timeout(const Duration(seconds: 10));
        expect(fired, isTrue);
        expect(session.read('n'), greaterThan(Protocol.maxRunDepth));
      },
    );

    test('validation: recursive-action is an error without a condition and a warning with one', () {
      final document = TramaDocument.parse({
        'sdui': 1,
        'root': {'type': 'box'},
        'state': {'n': 0},
        'actions': {
          'always': [
            {'do': 'run', 'name': 'other'},
          ],
          'other': [
            {'do': 'run', 'name': 'always'},
          ],
          'retry': [
            {
              'do': 'if',
              'when': 'n < 3',
              'then': [
                {'do': 'run', 'name': 'retry'},
              ],
            },
          ],
        },
      });
      final issues = [
        for (final issue in tramaValidate(document, basicCatalog))
          if (issue.code == 'recursive-action') (issue.path, issue.severity),
      ];
      expect(issues, [
        ('actions.always', Severity.error),
        ('actions.other', Severity.error),
        ('actions.retry', Severity.warning),
      ]);
    });
  });

  group('B2 fetch path', () {
    const bad = [
      '/../../internal/admin',
      '/%2e%2e/%2e%2e/internal',
      '/a/%2E/b',
      '/x?y=1',
      '/x#f',
      r'/\evil.com',
      '/%2Fevil.com',
      '/%zz',
    ];

    test('fetchPathProblem rejects escapes from the base path', () {
      for (final path in bad) {
        expect(SdkActionSpecs.fetchPathProblem(path), isNotNull, reason: path);
      }
      for (final path in ['/orders/1', '/a.b/c..d', '/%20x', '/']) {
        expect(SdkActionSpecs.fetchPathProblem(path), isNull, reason: path);
      }
    });

    test('the runtime rejects without calling the service', () async {
      final api = FakeService();
      final errors = <TramaError>[];
      final session = _open(
        {
          'state': {'p': ''},
          'on': {
            'go': [
              {
                'do': 'fetch',
                'service': 'app.api',
                'path': {r'$': 'p'},
              },
            ],
          },
        },
        registry: _registry(
          (r) => r.service(const ServiceSpec('app.api'), api),
        ),
        errors: errors,
      );
      for (final path in bad) {
        session.write('p', path);
        await session.dispatch('go');
      }
      expect(api.requests, isEmpty);
      expect(errors, hasLength(bad.length));
      expect(errors.first.message, contains('relative to the service'));
    });

    test('validation flags a constant and an interpolated fetch-path', () {
      final document = TramaDocument.parse({
        'sdui': 1,
        'root': {'type': 'box'},
        'state': {'id': 1},
        'on': {
          'a': [
            {'do': 'fetch', 'service': 'app.api', 'path': '/../x'},
          ],
          'b': [
            {
              'do': 'fetch',
              'service': 'app.api',
              'path': {r'$': r"'/x/${id}?all=1'"},
            },
          ],
          'c': [
            {
              'do': 'fetch',
              'service': 'app.api',
              'path': {r'$': r"'/x/../${id}'"},
            },
          ],
          'd': [
            {
              'do': 'fetch',
              'service': 'app.api',
              'path': {r'$': r"'/x/${id}'"},
            },
          ],
        },
      });
      final catalog = TramaCatalog.merge([
        basicCatalog,
        TramaCatalog(services: const [ServiceSpec('app.api')]),
      ]);
      expect(
        [
          for (final issue in tramaValidate(document, catalog))
            if (issue.code == 'fetch-path') issue.path,
        ],
        ['on.a[0].path', 'on.b[0].path', 'on.c[0].path'],
      );
    });
  });

  group('I1 and I2 PersistedState', () {
    test(
      'writing the whole state does not erase a key the screen does not declare',
      () async {
        final storage = MemoryStorage({
          'trama.state/cart': _bytes({
            'items': [1],
          }),
        });
        final persisted = PersistedState(storage, keys: ['cart']);
        final session = _open({
          'state': {'form': <String, Object?>{}},
          'on': {
            'reset': [
              {
                'do': 'set',
                'path': 'state',
                'value': {'form': <String, Object?>{}},
              },
            ],
          },
        }, registry: _registry((r) => r.stateMiddleware(persisted)));
        await session.start();
        await session.dispatch('reset');
        await persisted.flush();
        expect(_decoded(storage.entries['trama.state/cart']), {
          'items': [1],
        });
      },
    );

    test(
      'a screen that declares the key and removes it from the state erases it',
      () async {
        final storage = MemoryStorage({
          'trama.state/cart': _bytes([1]),
        });
        final persisted = PersistedState(storage, keys: ['cart']);
        final session = _open({
          'state': {'cart': <Object?>[]},
          'on': {
            'reset': [
              {'do': 'set', 'path': 'state', 'value': <String, Object?>{}},
            ],
          },
        }, registry: _registry((r) => r.stateMiddleware(persisted)));
        await session.start();
        await session.dispatch('reset');
        await persisted.flush();
        expect(storage.entries, isEmpty);
      },
    );

    test('a key that is not an identifier is read literally', () async {
      final storage = MemoryStorage();
      final persisted = PersistedState(storage, keys: ['user-prefs', 'null']);
      final session = _open({
        'state': {
          'user-prefs': {'dark': false},
          'null': 0,
        },
      }, registry: _registry((r) => r.stateMiddleware(persisted)));
      await session.start();
      session.assign(
        TramaExpr.parse("state['user-prefs']"),
        TramaSession.rootScope,
        {
          'dark': true,
        },
      );
      session.assign(
        TramaExpr.parse("state['null']"),
        TramaSession.rootScope,
        7,
      );
      await persisted.flush();
      expect(_decoded(storage.entries['trama.state/user-prefs']), {
        'dark': true,
      });
      expect(_decoded(storage.entries['trama.state/null']), 7);
    });
  });

  group('I3 frozen constants', () {
    test(
      'the initial state and the constant args do not change from outside',
      () async {
        Object? failure;
        final registry = _registry(
          (r) => r.action(
            ActionDefinition(const ActionSpec('app.m'), (call) {
              try {
                (call.args['body']! as Map)['x'] = 'changed';
              } on UnsupportedError catch (error) {
                failure = error;
              }
              return null;
            }),
          ),
        );
        final document = TramaDocument.parse({
          'sdui': 1,
          'root': {'type': 'x'},
          'state': {
            'form': {'a': 1},
          },
          'on': {
            'go': [
              {
                'do': 'app.m',
                'body': {'x': 1},
              },
            ],
          },
        });
        TramaSession open() => TramaSession(
          document: document,
          functions: registry.functions,
          actions: registry.actions,
        );
        final first = open();
        expect(
          () => (first.read('form')! as Map)['a'] = 999,
          throwsUnsupportedError,
        );
        await first.dispatch('go');
        expect(failure, isA<UnsupportedError>());
        first.write('form.a', 2);
        expect(first.read('form.a'), 2);
        expect(open().read('form.a'), 1);
        expect(document.initialState, {
          'form': {'a': 1},
        });
      },
    );
  });

  group('I4 and I5 format limits', () {
    test('nested interpolation is an ExpressionException, not an overflow', () {
      var source = '1';
      for (var i = 0; i < 3000; i++) {
        source = "'\${$source}'";
      }
      expect(
        () => TramaExpr.parse(source),
        throwsA(isA<ExpressionException>()),
      );
      var ok = '1';
      for (var i = 0; i < 20; i++) {
        ok = "'\${$ok}'";
      }
      expect(TramaExpr.parse(ok), isA<TramaExpr>());
    });

    test('deep JSON is a TramaFormatException', () {
      const depth = 20000;
      final lists =
          '{"sdui":1,"root":{"type":"x","p":${'[' * depth}1${']' * depth}}}';
      final nodes =
          '{"sdui":1,"root":${'{"type":"x","children":[' * depth}{"type":"y"}${']}' * depth}}';
      final steps =
          '{"sdui":1,"root":{"type":"x"},"on":{"go":${'{"do":"if","when":true,"then":' * depth}{"do":"emit","name":"e"}${'}' * depth}}}';
      final state =
          '{"sdui":1,"root":{"type":"x"},"state":{"s":${'[' * depth}${']' * depth}}}';
      for (final json in [lists, nodes, steps, state]) {
        expect(
          () => TramaDocument.parse(json),
          throwsA(
            isA<TramaFormatException>().having(
              (e) => e.message,
              'message',
              contains('nested deeper than'),
            ),
          ),
        );
      }
    });

    test('a huge integer literal is an expression and format error', () {
      expect(
        () => TramaExpr.parse('99999999999999999999'),
        throwsA(isA<ExpressionException>()),
      );
      expect(
        () => TramaDocument.parse({
          'sdui': 1,
          'root': {
            'type': 'x',
            'a': {r'$': '99999999999999999999'},
          },
        }),
        throwsA(isA<TramaFormatException>()),
      );
    });
  });

  group('I6 round', () {
    test('limited decimal places and a correct result', () {
      final session = _open({});
      expect(_eval(session, 'round(1.23456, 3)'), 1.235);
      expect(_eval(session, 'round(123456.789, 2)'), 123456.79);
      expect(_eval(session, 'round(1.23456, 15)'), 1.23456);
      expect(_eval(session, 'round(2.5)'), 3);
      final watch = Stopwatch()..start();
      expect(
        () => _eval(session, 'round(1, 300000000)'),
        _expressionError('0 to 15'),
      );
      expect(
        () => _eval(session, 'round(1, 9e18)'),
        throwsA(isA<ExpressionException>()),
      );
      expect(
        () => _eval(session, 'round(1.2, 20)'),
        _expressionError('0 to 15'),
      );
      expect(
        () => _eval(session, 'round(1.2, -1)'),
        _expressionError('0 to 15'),
      );
      expect(watch.elapsedMilliseconds, lessThan(100));
    });
  });

  group('I7 evaluation budget', () {
    test(
      'an exponential function and a list of lists fail within the budget',
      () {
        final session = _open({
          'functions': {
            'f': '(n) => n == 0 ? 0 : f(n - 1) + f(n - 1)',
            'twice': '(s) => s + s',
          },
        });
        final watch = Stopwatch()..start();
        expect(() => _eval(session, 'f(30)'), _expressionError('budget'));
        expect(
          () => _eval(session, 'len(map(range(10000), (i) => range(10000)))'),
          _expressionError('budget'),
        );
        expect(
          () => _eval(
            session,
            "${'twice(' * 30}'ab'${')' * 30}",
          ),
          _expressionError('budget'),
        );
        expect(watch.elapsedMilliseconds, lessThan(5000));
        expect(_eval(session, 'f(5)'), 0);
        expect(_eval(session, 'len(range(10000))'), 10000);
      },
    );

    test('the budget is configurable in the registry', () {
      final session = _open(
        {},
        registry: _registry(
          (r) => r.evaluationLimits(const EvaluationLimits(maxSteps: 50)),
        ),
      );
      expect(_eval(session, 'len(range(10))'), 10);
      expect(
        () => _eval(session, 'len(range(100))'),
        _expressionError('50 steps'),
      );
      expect(_eval(session, '1 + 1'), 2);
    });
  });

  group('I8 finally', () {
    test(
      'a failure in finally is reported and does not swallow the return',
      () async {
        final errors = <TramaError>[];
        final session = _open({
          'actions': {
            'f': [
              {
                'do': 'return',
                'value': 42,
                'finally': [
                  {'do': 'nope.missing'},
                ],
              },
            ],
          },
        }, errors: errors);
        expect(await session.run('f'), 42);
        expect(errors.single.message, contains('nope.missing'));
      },
    );
  });

  group('I9 sensitive', () {
    test('a service given by expression also omits the details', () async {
      final errors = <TramaError>[];
      final api = FakeService()
        ..fail('POST', '/pay', Exception('card=4111111111111111'));
      final session = _open(
        {
          'state': {'svc': 'app.pay', 'message': null},
          'on': {
            'a': [
              {
                'do': 'fetch',
                'service': {r'$': 'svc'},
                'method': 'POST',
                'path': '/pay',
              },
            ],
            'b': [
              {
                'do': 'fetch',
                'service': {r'$': 'svc'},
                'method': 'POST',
                'path': '/pay',
                'onError': [
                  {
                    'do': 'set',
                    'path': 'message',
                    'value': {r'$': 'error.message'},
                  },
                ],
              },
            ],
          },
        },
        registry: _registry(
          (r) => r.service(const ServiceSpec('app.pay', sensitive: true), api),
        ),
        errors: errors,
      );
      await session.dispatch('a');
      await session.dispatch('b');
      expect(errors.single.message, isNot(contains('4111')));
      expect(errors.single.message, contains('sensitive'));
      expect(errors.single.cause, isNull);
      expect(session.read('message'), isNot(contains('4111')));
    });
  });

  group('I10 onError of run and if', () {
    Map<String, Object?> handled(Map<String, Object?> step) => {
      ...step,
      'onError': [
        {
          'do': 'set',
          'path': 'handled',
          'value': {r'$': 'error.message'},
        },
      ],
    };

    test('if catches the failure of a step in the branch', () async {
      final errors = <TramaError>[];
      final session = _open({
        'state': {'handled': null, 'after': false},
        'on': {
          'go': [
            handled({
              'do': 'if',
              'when': true,
              'then': [
                {'do': 'nope.missing'},
              ],
            }),
            {'do': 'set', 'path': 'after', 'value': true},
          ],
        },
      }, errors: errors);
      await session.dispatch('go');
      expect(session.read('handled'), contains('not registered'));
      expect(session.read('after'), isTrue);
      expect(errors, isEmpty);
    });

    test('run catches the failure at any level and as stays null', () async {
      final errors = <TramaError>[];
      final session = _open({
        'state': {'handled': null, 'result': 'x', 'inner': false},
        'actions': {
          'outer': [
            {'do': 'run', 'name': 'inner'},
            {'do': 'set', 'path': 'inner', 'value': true},
          ],
          'inner': [
            {'do': 'nope.missing'},
          ],
        },
        'on': {
          'go': [
            handled({'do': 'run', 'name': 'outer', 'as': 'r'}),
            {
              'do': 'set',
              'path': 'result',
              'value': {r'$': 'r'},
            },
          ],
        },
      }, errors: errors);
      await session.dispatch('go');
      expect(session.read('handled'), contains('not registered'));
      expect(session.read('inner'), isFalse);
      expect(session.read('result'), isNull);
      expect(errors, isEmpty);
    });

    test('the innermost onError wins and the caller never sees it', () async {
      final session = _open({
        'state': {'handled': null, 'inner': null},
        'actions': {
          'inner': [
            {
              'do': 'nope.missing',
              'onError': [
                {'do': 'set', 'path': 'inner', 'value': 'own'},
              ],
            },
          ],
        },
        'on': {
          'go': [
            handled({'do': 'run', 'name': 'inner'}),
          ],
        },
      });
      await session.dispatch('go');
      expect(session.read('inner'), 'own');
      expect(session.read('handled'), isNull);
    });

    test(
      'with no onError on the way, it reports once with the inner location',
      () async {
        final errors = <TramaError>[];
        final session = _open({
          'state': {'after': false},
          'actions': {
            'inner': [
              {'do': 'nope.missing'},
            ],
          },
          'on': {
            'go': [
              {'do': 'run', 'name': 'inner'},
              {'do': 'set', 'path': 'after', 'value': true},
            ],
          },
        }, errors: errors);
        await session.dispatch('go');
        expect(session.read('after'), isFalse);
        expect(errors.single.source, 'actions.inner[0]');
      },
    );

    test('a failure inside onError goes up to the outer onError', () async {
      final session = _open({
        'state': {'handled': null},
        'on': {
          'go': [
            handled({
              'do': 'if',
              'when': true,
              'then': [
                {
                  'do': 'nope.first',
                  'onError': [
                    {'do': 'nope.second'},
                  ],
                },
              ],
            }),
          ],
        },
      });
      await session.dispatch('go');
      expect(session.read('handled'), contains('not registered'));
    });
  });

  group('M1 to M7 session and state', () {
    test(
      'M1 flush right after the write waits for the scheduled save',
      () async {
        final storage = _SlowStorage();
        final persisted = PersistedState(storage, keys: ['cart']);
        final session = _open({
          'state': {'cart': 0},
        }, registry: _registry((r) => r.stateMiddleware(persisted)));
        await session.start();
        session.write('cart', 5);
        await persisted.flush();
        expect(storage.data, {'trama.state/cart': '5'});
      },
    );

    test(
      'M2 a restored value of another type is not accepted and is reported',
      () async {
        final storage = MemoryStorage({'trama.state/cart': _bytes('oops')});
        final persisted = PersistedState(storage, keys: ['cart']);
        final errors = <TramaError>[];
        final session = _open(
          {
            'state': {
              'cart': {'items': <Object?>[]},
            },
            'on': {
              'init': [
                {'do': 'set', 'path': 'cart.items[0]', 'value': 1},
              ],
            },
          },
          registry: _registry((r) => r.stateMiddleware(persisted)),
          errors: errors,
        );
        await session.start();
        expect(session.read('cart'), {
          'items': [1],
        });
        expect(errors.single.kind, ErrorKind.extension);
        expect(errors.single.message, contains('not restored'));
      },
    );

    test('M3 a child of CancelSignal.never does not listen to the parent', () {
      var registered = 0;
      runZoned(
        () {
          final token = CancelToken.child(CancelSignal.never);
          expect(token.isCancelled, isFalse);
        },
        zoneSpecification: ZoneSpecification(
          registerUnaryCallback: <R, T>(self, parent, zone, f) {
            registered++;
            return parent.registerUnaryCallback(zone, f);
          },
        ),
      );
      expect(registered, 0);
      final parent = CancelToken();
      final child = CancelToken.child(parent);
      parent.cancel();
      return parent.cancelled.then((_) => expect(child.isCancelled, isTrue));
    });

    test('M4 child() of a disposed session is born disposed', () {
      final session = _open({})..dispose();
      final child = session.child(
        TramaDocument.parse({
          'sdui': 1,
          'root': {'type': 'x'},
        }),
      );
      expect(child.isDisposed, isTrue);
    });

    test(
      'M5 replace revalidates params, cancels sequences and checks dispose',
      () async {
        final api = FakeService()
          ..reply(
            'GET',
            '/x',
            const TramaResponse(200, body: {'v': 1}),
            delay: const Duration(milliseconds: 20),
          );
        final errors = <TramaError>[];
        final session = _open(
          {
            'params': {
              'a': {'type': 'string'},
            },
            'state': {'v': null},
            'on': {
              'go': [
                {'do': 'fetch', 'service': 'app.api', 'path': '/x', 'as': 'r'},
                {
                  'do': 'set',
                  'path': 'v',
                  'value': {r'$': 'r.body.v'},
                },
              ],
            },
          },
          params: {'a': 'x', 'b': 'y'},
          registry: _registry(
            (r) => r.service(const ServiceSpec('app.api'), api),
          ),
          errors: errors,
        );
        TramaDocument next(Map<String, Object?> params) => TramaDocument.parse({
          'sdui': 1,
          'root': {'type': 'x'},
          'params': params,
          'state': {'v': null},
        });
        final running = session.dispatch('go');
        await Future<void>.delayed(Duration.zero);
        expect(
          () => session.replace(
            next({
              'c': {'type': 'string', 'required': true},
            }),
          ),
          throwsArgumentError,
        );
        expect(session.document.params.keys, ['a']);
        session.replace(
          next({
            'a': {'type': 'string'},
            'b': {'type': 'string'},
          }),
        );
        expect(session.read('params.b'), 'y');
        await running;
        expect(session.read('v'), isNull);
        expect(errors, isEmpty);
        session.dispose();
        expect(() => session.replace(next({})), throwsStateError);
      },
    );

    test(
      'M6 a listener that throws does not stop the others or the set',
      () async {
        final errors = <TramaError>[];
        final session = _open({
          'state': {'a': 0},
          'on': {
            'go': [
              {'do': 'set', 'path': 'a', 'value': 1},
              {'do': 'set', 'path': 'a', 'value': 2},
            ],
          },
        }, errors: errors);
        var second = 0;
        session.subscribe([
          ['state', 'a'],
        ], () => throw StateError('boom'));
        session.subscribe([
          ['state', 'a'],
        ], () => second++);
        await session.dispatch('go');
        expect(session.read('a'), 2);
        expect(second, 2);
        expect(errors, hasLength(2));
        expect(errors.first.kind, ErrorKind.extension);
      },
    );

    test('M6 a store without a callback rethrows after calling all', () {
      final store = TramaStore(state: {'a': 0});
      var second = 0;
      store.subscribe([
        ['state', 'a'],
      ], () => throw StateError('boom'));
      store.subscribe([
        ['state', 'a'],
      ], () => second++);
      expect(() => store.write(['state', 'a'], 1), throwsStateError);
      expect(second, 1);
      expect(store.state['a'], 1);
    });

    test('M7 double index, NaN, infinity and lambda in the state', () async {
      final errors = <TramaError>[];
      final session = _open({
        'state': {
          'items': [1, 2, 3],
          'f': null,
        },
        'on': {
          'go': [
            {
              'do': 'set',
              'path': 'f',
              'value': {r'$': '[(a) => a]'},
            },
          ],
          'index': [
            {'do': 'set', 'path': 'items[4 / 2]', 'value': 9},
          ],
        },
      }, errors: errors);
      expect(session.read('items[4/2]'), 3);
      expect(_eval(session, "num('NaN')"), isNull);
      expect(_eval(session, "num('Infinity')"), isNull);
      expect(_eval(session, "int('-Infinity')"), isNull);
      expect(
        () => _eval(session, "num('1e308') * 10"),
        _expressionError('out of range'),
      );
      await session.dispatch('go');
      expect(session.read('f'), isNull);
      expect(errors.single.message, contains('cannot be stored'));
      await session.dispatch('index');
      expect(session.read('items'), [1, 2, 9]);
    });
  });

  group('M13 tie-break key', () {
    test('does not collide with a real key', () {
      final errors = <TramaError>[];
      final session = _open({
        'state': {
          'items': ['a', 'a', 'a#1', 'a#1#'],
        },
        'root': {
          'type': 'column',
          'children': [
            {
              'type': 'text',
              'for': {'each': 'items', 'as': 'item', 'key': 'item'},
            },
          ],
        },
      }, errors: errors);
      final keys = [
        for (final instance in expandNodes(
          session,
          session.document.root.children,
          TramaSession.rootScope,
          Tracker(),
        ))
          instance.key,
      ];
      expect(keys.toSet(), hasLength(4));
      expect(keys[0], '@root/0/a');
      expect(keys[2], '@root/0/a#1');
      expect(errors, hasLength(1));
    });
  });

  group('handle(owner:)', () {
    test('accepts text and number as the owner, comparing by value', () async {
      final api = FakeService()
        ..reply(
          'GET',
          '/x',
          const TramaResponse(200),
          delay: const Duration(milliseconds: 5),
        );
      final session = _open(
        {
          'on': {
            'go': [
              {'do': 'fetch', 'service': 'app.api', 'path': '/x'},
            ],
          },
        },
        registry: _registry(
          (r) => r.service(const ServiceSpec('app.api'), api),
        ),
      );
      final handler = session.document.on['go']!;
      await Future.wait([
        session.handle(handler, TramaSession.rootScope, owner: 'abc'),
        session.handle(handler, TramaSession.rootScope, owner: 'abc'),
        session.handle(handler, TramaSession.rootScope, owner: 7),
        session.handle(handler, TramaSession.rootScope, owner: (1, 'x')),
      ]);
      expect(api.requests, hasLength(3));
    });
  });
}
