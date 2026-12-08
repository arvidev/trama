// These tests check the JSON of each form of the DSL: ForEach without key,
// requests without onError and parameters only declared, on purpose.
// ignore_for_file: trama_lint/missing_foreach_key, trama_lint/unhandled_request_error, trama_lint/unused_param

import 'dart:convert';

import 'package:test/test.dart';
import 'package:trama/trama.dart'
    show TramaDocument, basicCatalog, tramaValidate;
import 'package:trama/widgets.dart';

import 'support/inline_screen.dart';

const _api = ServiceSpec('test.api');

final _catalog = TramaCatalog.merge([
  basicCatalog,
  TramaCatalog(services: const [_api]),
]);

Matcher _authorError(String fragment) => throwsA(
  isA<AuthorException>().having(
    (e) => e.message,
    'message',
    contains(fragment),
  ),
);

Map<String, Object?> _x(String source) => {r'$': source};

Map<String, Object?> _roundTrip(
  Screen screen, {
  Map<String, Map<String, Prop>> screens = const {},
}) {
  final json = jsonDecode(jsonEncode(screen.toJson())) as Map<String, Object?>;
  final document = TramaDocument.parse(json);
  expect(tramaValidate(document, _catalog, screens: screens), isEmpty);
  return json;
}

Screen _tap(
  Action actions, {
  List<ParamRef<Object?>> params = const [],
}) => InlineScreen(
  id: 'test/screen',
  params: params,
  build: () => FilledButton(onPressed: actions, child: const Text('x')),
);

Object? _tapJson(Screen screen) {
  final root = _roundTrip(screen)['root']! as Map<String, Object?>;
  return (root['on']! as Map<String, Object?>)['pressed'];
}

final counter = state('counter', 0);
final quantity = state('quantity', 2);

final label = DocFunction<String>(
  'label',
  (Expr<num> n) => when(
    n.eq(const .literal(1)),
    const .literal('1 click'),
    .literal('$n clicks'),
  ),
);

void main() {
  group('DocFunction', () {
    test('is emitted once in functions and called by name', () {
      final total = DocFunction<num>(
        'total',
        (Expr<num> price, Expr<num> qty) => price * qty,
      );
      final now = DocFunction<String>('now', () => 'always');
      final json = _roundTrip(
        InlineScreen(
          id: 'test/functions',
          build: () => Column(
            children: [
              Text(label(counter).asText),
              Text(label(quantity).asText),
              Text('Total: ${total(quantity, const .literal(2.5))}'),
              Text(now().asText),
            ],
          ),
        ),
      );
      expect(json['functions'], {
        'label': "_1 => _1 == 1 ? '1 click' : '\${_1} clicks'",
        'total': '(_1, _2) => _1 * _2',
        'now': "() => 'always'",
      });
      final children = (json['root']! as Map)['children'] as List;
      expect(
        [for (final c in children) (c as Map)['data']],
        [
          _x('label(counter)'),
          _x('label(quantity)'),
          _x(r"'Total: ${total(quantity, 2.5)}'"),
          _x('now()'),
        ],
      );
      expect(json['state'], {'counter': 0, 'quantity': 2});
    });

    test('can read state, call another function and use lambdas', () {
      final numbers = state<List<Object?>>('numbers', [1, 2]);
      final twice = DocFunction<num>(
        'twice',
        (Expr<num> n) => n * const .literal(2),
      );
      final mapTwice = DocFunction<List<Object?>>(
        'mapTwice',
        (Expr<List<Object?>> xs) => xs.map(twice.call),
      );
      final json = _roundTrip(
        InlineScreen(
          id: 'test/functions',
          build: () => Text('${mapTwice(numbers)} of $counter'),
        ),
      );
      expect(json['functions'], {
        'mapTwice': '_1 => map(_1, _2 => twice(_2))',
        'twice': '_1 => _1 * 2',
      });
    });

    test('the same function used inside a NamedAction is emitted once', () {
      final action = NamedAction(
        'action',
        build: (_) => counter.set((label(counter)).cast()),
      );
      final json = _roundTrip(_tap(action));
      expect((json['functions']! as Map).keys, ['label']);
    });

    test('errors: arity, ForEach item, name and built-in function', () {
      expect(
        () => _tap(
          counter.set((label(const .literal(1), const .literal(2))).cast()),
        ).toJson(),
        _authorError('takes 1 argument and got 2'),
      );
      final capture = DocFunction<Object?>('capture', (Expr<Object?> x) => x);
      final items = state<List<Object?>>('items', [1]);
      final usesItem = InlineScreen(
        id: 'test/screen',
        build: () => Column(
          children: [
            ForEach(
              items,
              (item) => Text(
                DocFunction<String>('bad', () => '$item').call().asText,
              ),
            ),
          ],
        ),
      );
      expect(usesItem.toJson, _authorError('DocFunction "bad"'));
      expect(capture.arity, 1);
      expect(
        () => DocFunction<num>('len', (Expr<num> n) => n),
        _authorError('built-in function'),
      );
      expect(
        () => DocFunction<num>('a.b', (Expr<num> n) => n),
        _authorError('is invalid'),
      );
      expect(
        () => DocFunction<num>(
          'many',
          (
            Expr<num> a,
            Expr<num> b,
            Expr<num> c,
            Expr<num> d,
            Expr<num> e,
            Expr<num> f,
            Expr<num> g,
          ) => a,
        ),
        _authorError('up to six'),
      );
    });

    test('two functions with the same name and different bodies', () {
      final a = DocFunction<num>('f', (Expr<num> n) => n + const .literal(1));
      final b = DocFunction<num>('f', (Expr<num> n) => n + const .literal(2));
      expect(
        () => _tap(
          Do.all([
            counter.set((a(const .literal(1))).cast()),
            counter.set((b(const .literal(1))).cast()),
          ]),
        ).toJson(),
        _authorError('two DocFunction "f"'),
      );
    });
  });

  group('NamedAction<T> and Return', () {
    test('run ... as receives the return value', () {
      final twice = NamedAction<int>(
        'twice',
        params: ['n'],
        build: (p) => Return(p<int>('n') * const .literal(2)),
      );
      final r = local<int>('r');
      final json = _roundTrip(
        _tap(
          Do.all([
            twice({'n': counter}, result: r),
            counter.set(r),
          ]),
        ),
      );
      expect(json['actions'], {
        'twice': [
          {'do': 'return', 'value': _x('n * 2')},
        ],
      });
      final tap = (json['root']! as Map)['on'] as Map;
      expect(tap['pressed'], [
        {
          'do': 'run',
          'name': 'twice',
          'args': {'n': _x('counter')},
          'as': 'r',
        },
        {'do': 'set', 'path': 'counter', 'value': _x('r')},
      ]);
    });

    test('run with onError and whenComplete', () {
      final failing = NamedAction('failing', build: (_) => Emit('x'));
      expect(
        _tapJson(
          _tap(
            failing(
              {},
              onError: counter.set(error['message'].cast()),
              whenComplete: counter.set(const .literal(0)),
            ),
          ),
        ),
        [
          {
            'do': 'run',
            'name': 'failing',
            'onError': [
              {'do': 'set', 'path': 'counter', 'value': _x('error.message')},
            ],
            'finally': [
              {'do': 'set', 'path': 'counter', 'value': 0},
            ],
          },
        ],
      );
    });

    test('Return outside NamedAction and onPopRequest is an error', () {
      expect(
        () => _tap(Return(const .literal(1))).toJson(),
        _authorError('Return only works inside a NamedAction'),
      );
      expect(
        () => InlineScreen(
          id: 'test/screen',
          onInit: Return(),
          build: () => const Text('x'),
        ).toJson(),
        _authorError('Return only works'),
      );
    });
  });

  group('fetch', () {
    test('all the options', () {
      final id = param<String>('id');
      final r = local<Map<String, Object?>>('r');
      final json = _roundTrip(
        _tap(
          params: [id],
          Do.all([
            fetch(
              _api,
              method: HttpMethod.put,
              path: '/items/$id',
              query: {'page': counter, 'fixed': const .literal('a')},
              headers: {'x-channel': const .literal('app')},
              body: .literal({'quantity': quantity}),
              result: r,
              onError: counter.set(error['data']['status'].cast()),
              whenComplete: quantity.set(const .literal(0)),
            ),
            counter.set(r['body']['total'].cast()),
          ]),
        ),
      );
      final tap = ((json['root']! as Map)['on'] as Map)['pressed'];
      expect(tap, [
        {
          'do': 'fetch',
          'service': 'test.api',
          'method': 'PUT',
          'path': _x(r"'/items/${params.id}'"),
          'query': {'page': _x('counter'), 'fixed': 'a'},
          'headers': {'x-channel': 'app'},
          'body': {'quantity': _x('quantity')},
          'as': 'r',
          'onError': [
            {'do': 'set', 'path': 'counter', 'value': _x('error.data.status')},
          ],
          'finally': [
            {'do': 'set', 'path': 'quantity', 'value': 0},
          ],
        },
        {'do': 'set', 'path': 'counter', 'value': _x('r.body.total')},
      ]);
    });

    test('minimal: implicit GET and constant path', () {
      expect(_tapJson(_tap(fetch(_api, path: '/x'))), [
        {'do': 'fetch', 'service': 'test.api', 'path': '/x'},
      ]);
    });

    test('errors: absolute path, non-constant service, result', () {
      expect(
        () => _tap(fetch(_api, path: 'https://x.com/a')).toJson(),
        _authorError('must be relative to the service'),
      );
      expect(
        () => _tap(fetch(_api, path: '//x')).toJson(),
        _authorError('must be relative'),
      );
      expect(
        () => _tap(fetch(ServiceSpec('svc.$counter'), path: '/x')).toJson(),
        _authorError('must be a constant ServiceSpec'),
      );
      expect(
        () => _tap(fetch(_api, path: '/x', result: counter)).toJson(),
        _authorError("must be created with local('name')"),
      );
    });
  });

  group('open and close', () {
    final idParam = param<String>('id');
    final tabParam = param<int?>('tab');
    final target = InlineScreen(
      id: 'test/target',
      params: [idParam, tabParam],
      build: () => Text('$idParam'),
    );

    test('push of a Screen checks params and generates as', () {
      final choice = local<Object?>('choice');
      expect(
        _tapJson(
          _tap(
            Do.all([
              Do.pushReplacement(
                target,
                params: {'id': const .literal('a'), 'tab': const .literal(2)},
                into: choice,
              ),
              counter.set(choice.cast()),
            ]),
          ),
        ),
        [
          {
            'do': 'pushReplacement',
            'screen': 'test/target',
            'params': {'id': 'a', 'tab': 2},
            'as': 'choice',
          },
          {'do': 'set', 'path': 'counter', 'value': _x('choice')},
        ],
      );
    });

    test('push by id, by expression and by route', () {
      expect(
        _tapJson(
          _tap(
            Do.all([
              Do.push(const .id('other/screen'), params: {'x': counter}),
              Do.push(.id('test/${counter}')),
              Do.pushNamed('/profile', arguments: const .literal({'tab': 2})),
            ]),
          ),
        ),
        [
          {
            'do': 'push',
            'screen': 'other/screen',
            'params': {'x': _x('counter')},
          },
          {'do': 'push', 'screen': _x(r"'test/${counter}'")},
          {
            'do': 'push',
            'route': '/profile',
            'arguments': {'tab': 2},
          },
        ],
      );
    });

    test('pop with and without a value', () {
      expect(
        _tapJson(
          _tap(
            Do.all([
              Do.pop(),
              Do.pop(.literal({'ok': counter})),
            ]),
          ),
        ),
        [
          {'do': 'pop'},
          {
            'do': 'pop',
            'result': {'ok': _x('counter')},
          },
        ],
      );
    });

    test('push errors', () {
      expect(
        () => _tap(Do.push(const .id('Invalid'))).toJson(),
        _authorError('is not a screen id'),
      );
      expect(
        () => _tap(Do.push(target)).toJson(),
        _authorError('requires the parameter "id"'),
      );
      expect(
        () => _tap(
          Do.push(
            target,
            params: {'id': const .literal('a'), 'color': const .literal(1)},
          ),
        ).toJson(),
        _authorError('does not declare the parameter "color"'),
      );
      expect(
        () => _tap(Do.push(target, params: {'id': const .literal(1)})).toJson(),
        _authorError('expects "string"'),
      );
    });

    test('a computed value in params is not checked in the DSL', () {
      expect(
        _tapJson(
          _tap(Do.push(target, params: {'id': counter})),
        ),
        [
          {
            'do': 'push',
            'screen': 'test/target',
            'params': {'id': _x('counter')},
          },
        ],
      );
    });
  });

  group('whenComplete on any step', () {
    test('set, if, emit and host action get finally', () {
      expect(
        _tapJson(
          _tap(
            Do.all([
              counter
                  .set(const .literal(1))
                  .whenComplete(quantity.set(const .literal(1))),
              If(const .literal(true), then: Emit('a')).whenComplete(Emit('b')),
            ]),
          ),
        ),
        [
          {
            'do': 'set',
            'path': 'counter',
            'value': 1,
            'finally': [
              {'do': 'set', 'path': 'quantity', 'value': 1},
            ],
          },
          {
            'do': 'if',
            'when': true,
            'then': [
              {'do': 'emit', 'name': 'a'},
            ],
            'finally': [
              {'do': 'emit', 'name': 'b'},
            ],
          },
        ],
      );
    });

    test('finally does not see the step result', () {
      final r = local<Object?>('r');
      expect(
        () => _tap(
          fetch(
            _api,
            path: '/a',
            result: r,
          ).whenComplete(counter.set(r.cast())),
        ).toJson(),
        _authorError('result "r" only exists'),
      );
    });

    test('two whenComplete on the same step is an error', () {
      expect(
        () => _tap(
          fetch(
            _api,
            path: '/a',
            whenComplete: counter.set(const .literal(1)),
          ).whenComplete(counter.set(const .literal(2))),
        ).toJson(),
        _authorError('already has whenComplete'),
      );
    });
  });

  group('Handler', () {
    test('policy and debounce become the object form; a plain list stays', () {
      final search = state('search', '');
      final json = _roundTrip(
        InlineScreen(
          id: 'test/search',
          build: () => Column(
            children: [
              TextField(
                bind: search,
                onChanged: Handler(
                  counter.set(search.length),
                  policy: .restart,
                  debounce: const Duration(milliseconds: 300),
                ),
                onSubmitted: Handler(
                  counter.set(const .literal(0)),
                  policy: .queue,
                ),
              ),
              FilledButton(
                onPressed: Handler(counter.set(const .literal(1))),
                child: const Text('x'),
              ),
            ],
          ),
        ),
      );
      final children = (json['root']! as Map)['children'] as List;
      expect((children[0] as Map)['on'], {
        'changed': {
          'do': [
            {'do': 'set', 'path': 'counter', 'value': _x('len(search)')},
          ],
          'policy': 'restart',
          'debounce': 300,
        },
        'submitted': {
          'do': [
            {'do': 'set', 'path': 'counter', 'value': 0},
          ],
          'policy': 'queue',
        },
      });
      expect((children[1] as Map)['on'], {
        'pressed': [
          {'do': 'set', 'path': 'counter', 'value': 1},
        ],
      });
    });

    test(
      'keeps the action and the policy and refuses a non-positive debounce',
      () {
        final handler = Handler(Emit('a'), policy: .restart);
        expect(handler.action, isA<Emit>());
        expect(handler.eventPolicy, EventPolicy.restart);
        expect(handler.debounceDelay, isNull);
        expect(
          () => Handler(Do.nothing, debounce: Duration.zero),
          _authorError('positive duration'),
        );
      },
    );
  });

  group('Screen: params, on, canPop and onPopRequest', () {
    test('full form', () {
      final id = param<String>('id');
      final page = param<int?>('page');
      final color = param<String?>('color', type: PropType.color);
      final filters = param<Map<String, Object?>>('filters');
      final tags = param<List<Object?>?>('tags');
      final active = param<bool>('active');
      final amount = param<num?>('amount');
      final anything = param<Object?>('anything');
      final dirty = state('dirty', false);
      final ok = local<bool?>('ok');
      final json = _roundTrip(
        InlineScreen(
          id: 'test/form',
          params: [id, page, color, filters, tags, active, amount, anything],
          canPop: dirty.not(),
          onPopRequest: Do.all([
            Do.push(const .id('test/confirm'), into: ok),
            Return(ok.eq(const .literal(true))),
          ]),
          onInit: counter.set(page.orElse(const .literal(1))),
          on: {
            'dispose': Emit('left'),
            'reload': Handler(
              counter.set(event['page'].cast()),
              policy: .restart,
            ),
          },
          build: () => Text('Item $id ${filters['order']}'),
        ),
      );
      expect(json['params'], {
        'id': {'required': true, 'type': 'string'},
        'page': {'type': 'integer'},
        'color': {'type': 'color'},
        'filters': {'required': true, 'type': 'map'},
        'tags': {'type': 'list'},
        'active': {'required': true, 'type': 'boolean'},
        'amount': {'type': 'number'},
        'anything': {'type': 'any'},
      });
      expect(json['canPop'], _x('!dirty'));
      expect(json['on'], {
        'init': [
          {'do': 'set', 'path': 'counter', 'value': _x('params.page ?? 1')},
        ],
        'dispose': [
          {'do': 'emit', 'name': 'left'},
        ],
        'reload': {
          'do': [
            {'do': 'set', 'path': 'counter', 'value': _x('event.page')},
          ],
          'policy': 'restart',
        },
        'popRequest': [
          {'do': 'push', 'screen': 'test/confirm', 'as': 'ok'},
          {'do': 'return', 'value': _x('ok == true')},
        ],
      });
      expect(
        (json['root']! as Map)['data'],
        _x(r"'Item ${params.id} ${params.filters.order}'"),
      );
    });

    test('constant canPop', () {
      expect(
        _roundTrip(
          InlineScreen(
            id: 'test/a',
            canPop: const .literal(false),
            build: () => const Text('x'),
          ),
        )['canPop'],
        false,
      );
    });

    test('Screen errors: the id in the constructor, the rest in toJson', () {
      expect(
        () => InlineScreen(id: 'Test/a', build: () => const Text('x')),
        _authorError('invalid screen id "Test/a"'),
      );
      final id = param<String>('id');
      expect(
        () => InlineScreen(
          id: 'test/a',
          params: [id, param<String>('id')],
          build: () => const Text('x'),
        ).toJson(),
        _authorError('declares the parameter "id" twice'),
      );
      expect(
        () => InlineScreen(
          id: 'test/a',
          on: {
            'popRequest': Emit('x'),
          },
          build: () => const Text('x'),
        ).toJson(),
        _authorError('use Screen.onPopRequest'),
      );
      expect(
        () => InlineScreen(
          id: 'test/a',
          onInit: Emit('a'),
          on: {
            'init': Emit('b'),
          },
          build: () => const Text('x'),
        ).toJson(),
        _authorError('use only one'),
      );
      expect(
        () => InlineScreen(id: 'test/a', build: () => Text('$id')).toJson(),
        _authorError('is not declared by the screen "test/a"'),
      );
      expect(
        () => InlineScreen(
          id: 'test/a',
          params: [param<int>('id')],
          build: () => Text('$id'),
        ).toJson(),
        _authorError('with another type'),
      );
      expect(
        () => InlineScreen(
          id: 'test/a',
          on: {
            'init': Emit('a'),
          },
          build: () => Text('$event'),
        ).toJson(),
        _authorError('"event" only exists'),
      );
      expect(() => param<String>('params'), _authorError('invalid'));
    });

    test('event does not exist in the document init and dispose', () {
      expect(
        () => InlineScreen(
          id: 'test/a',
          on: {
            'dispose': counter.set(event.cast()),
          },
          build: () => const Text('x'),
        ).toJson(),
        _authorError('"event" only exists'),
      );
    });

    test('the same name and type in another param(...) is accepted', () {
      final a = param<String>('id');
      final b = param<String>('id');
      expect(
        _roundTrip(
          InlineScreen(id: 'test/a', params: [a], build: () => Text('$b')),
        )['root'],
        {'type': 'text', 'data': _x(r"'${params.id}'")},
      );
    });
  });

  group('AuthoringContext', () {
    test('exists only during generation', () {
      expect(AuthoringContext.current, isNull);
      AuthoringContext? seen;
      InlineScreen(
        id: 'test/context',
        build: () {
          seen = AuthoringContext.current;
          return const Text('x');
        },
      ).toJson();
      expect(seen, isNotNull);
      expect(seen!.screen, 'test/context');
      expect(AuthoringContext.current, isNull);
    });

    test('the shared table does not grow between generations', () {
      final items = state<List<Object?>>('items', [1, 2]);
      Screen makeScreen() => InlineScreen(
        id: 'test/leak',
        build: () => Column(
          children: [
            Text('Total: ${label(counter * const .literal(2))}'),
            Text('${items.where((x) => x.eq(counter)).length} equal'),
            ForEach(items, (item) => Text('Item $item of ${items.length}')),
          ],
        ),
      );
      final first = jsonEncode(makeScreen().toJson());
      final after = AuthoringContext.sharedMarkerCount;
      for (var i = 0; i < 50; i++) {
        expect(jsonEncode(makeScreen().toJson()), first);
      }
      expect(AuthoringContext.sharedMarkerCount, after);
    });

    test('item markers stay in the context and go away with it', () {
      final items = state<List<Object?>>('items', [1]);
      int? locals;
      final before = AuthoringContext.sharedMarkerCount;
      InlineScreen(
        id: 'test/locals',
        build: () => Column(
          children: [
            ForEach(items, (item) {
              final text = Text('Item $item');
              locals = AuthoringContext.current!.markerCount;
              return text;
            }),
          ],
        ),
      ).toJson();
      expect(locals, 1);
      expect(AuthoringContext.sharedMarkerCount, before);
    });

    test(
      'a top-level text created during generation works in the next one',
      () {
        final greeting = _Lazy(
          () => 'Hello, ${counter + const .literal(1)}',
        );
        final screen = InlineScreen(
          id: 'test/top',
          build: () => Text(greeting.value),
        );
        final a = jsonEncode(screen.toJson());
        final b = jsonEncode(screen.toJson());
        expect(a, b);
        expect(a, contains(r"'Hello, ${counter + 1}'"));
      },
    );

    test(
      'a text with an item kept for another generation is a clear error',
      () {
        final items = state<List<Object?>>('items', [1]);
        String? stored;
        InlineScreen(
          id: 'test/stored',
          build: () => Column(
            children: [
              ForEach(items, (item) {
                stored ??= 'Item $item';
                return const Text('x');
              }),
            ],
          ),
        ).toJson();
        expect(
          () => InlineScreen(
            id: 'test/other',
            build: () => Text(stored!),
          ).toJson(),
          _authorError('only exists inside another generation'),
        );
      },
    );

    test('Expr.source outside a screen prints params without checking', () {
      expect(param<String>('id').source, 'params.id');
      expect(label(const .literal(3)).source, 'label(3)');
    });
  });
}

final class _Lazy {
  _Lazy(this._create);

  final String Function() _create;
  late final String value = _create();
}
