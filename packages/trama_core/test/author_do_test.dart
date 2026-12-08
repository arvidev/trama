// These tests check the JSON of each request step, so most requests have no
// onError on purpose.
// ignore_for_file: trama_lint/unhandled_request_error

import 'dart:convert';

import 'package:test/test.dart';
import 'package:trama/trama.dart' show basicCatalog;
import 'package:trama_core/renderer.dart'
    show
        ActionCall,
        CallStep,
        IfStep,
        RunStep,
        SetStep,
        TramaDocument,
        TramaError,
        TramaActionHandler,
        TramaActionHandlers,
        TramaEvent,
        TramaRegistry,
        TramaSession,
        sdkActions,
        tramaValidate;
import 'package:trama_core/testing.dart';
import 'package:trama/widgets.dart';

import 'support/core_functions.dart';
import 'support/inline_screen.dart';

const _api = ServiceSpec('test.api');

/// The `test.toast` app action.
final class _Toast extends TramaAction {
  _Toast(this.message);

  factory _Toast.fromJson(ArgsReader r) => _Toast(r.requireText('message'));

  final String message;

  @override
  String get name => 'test.toast';

  @override
  void encode(ArgsWriter w) => w.text('message', message);
}

/// The `test.scan` app action, without arguments.
final class _Scan extends TramaAction {
  _Scan();

  factory _Scan.fromJson(ArgsReader r) => _Scan();

  @override
  String get name => 'test.scan';

  @override
  void encode(ArgsWriter w) {}
}

/// The `show*` action of a design system: the content arguments plus an
/// option of its own.
final class _SideSheet extends TramaAction {
  _SideSheet({this.child, this.routeName, this.arguments, this.width});

  factory _SideSheet.fromJson(ArgsReader r) => _SideSheet(
    child: r.node('child'),
    routeName: r.config.string('route'),
    arguments: r.any('arguments'),
    width: r.config.number('width'),
  );

  final Widget? child;
  final String? routeName;
  final Value<Object?>? arguments;
  final double? width;

  @override
  String get name => 'test.showSideSheet';

  @override
  void encode(ArgsWriter w) => w
    ..node('child', child)
    ..config('route', routeName)
    ..value('arguments', arguments)
    ..config('width', width);
}

final _catalog = TramaCatalog.merge([
  basicCatalog,
  TramaCatalog(
    services: const [_api],
    actions: [
      actionSpecOf(_Toast.fromJson),
      actionSpecOf(_Scan.fromJson),
      actionSpecOf(_SideSheet.fromJson),
    ],
  ),
]);

final _loading = state('loading', false);
final _failure = state<Object?>('failure', null);
final _details = state<Object?>('details', null);
final _done = state('done', false);
final _count = state('count', 0);
final _item = state<Object?>('item', null);
final _log = state<List<Object?>>('log', []);

final _load = NamedAction<Object?>(
  'load',
  params: ['id'],
  build: (p) {
    final response = local<HttpResult>('response');
    return Do.get(
      _api,
      '/items/${p('id')}',
      into: response,
    ).then(Do.returns(response.body));
  },
);

final _choice = InlineScreen(
  id: 'test/choice',
  params: [param<int>('max')],
  build: () => const Text('choice'),
);

Matcher _authorError(String fragment) => throwsA(
  isA<AuthorException>().having(
    (e) => e.message,
    'message',
    contains(fragment),
  ),
);

Map<String, Object?> _x(String source) => {r'$': source};

Screen _screen(Action action) => InlineScreen(
  id: 'test/do',
  on: {'go': action},
  build: () => const Text('x'),
);

Map<String, Object?> _document(Screen screen) {
  final json = jsonDecode(jsonEncode(screen.toJson())) as Map<String, Object?>;
  final document = TramaDocument.parse(json);
  expect(
    tramaValidate(
      document,
      _catalog,
      screens: {
        _choice.id: TramaDocument.parse(_choice.toJson()).params,
      },
    ),
    isEmpty,
  );
  return json;
}

Object? _go(Action action) =>
    (_document(_screen(action))['on'] as Map<String, Object?>?)?['go'];

String _wire(Action action) => jsonEncode(_go(action));

final class _Run {
  _Run(Action action, {Map<String, Object?> results = const {}})
    : service = FakeService(),
      navigator = FakeNavigator(results) {
    final registry = TramaRegistry<void>()
      ..use(sdkActions)
      ..service(_api, service)
      ..handler(_Toast.fromJson, _ToastHandler(toasts))
      ..handler(_Scan.fromJson, const _ScanHandler());
    final snapshot = registry.freeze();
    session = TramaSession(
      document: TramaDocument.parse(_document(_screen(action))),
      functions: coreFunctionMap,
      actions: snapshot.actions,
      extensions: snapshot.extensions,
      onError: errors.add,
      onEvent: events.add,
    );
  }

  final FakeService service;
  final FakeNavigator navigator;
  late final TramaSession session;
  final List<TramaError> errors = [];
  final List<TramaEvent> events = [];
  final List<Object?> toasts = [];

  Future<void> go() => session.dispatch('go', null, navigator.context);

  Object? operator [](String path) => session.read(path);
}

final class _ToastHandler extends TramaActionHandler<_Toast> {
  const _ToastHandler(this.toasts);

  final List<Object?> toasts;

  @override
  Object? handle(_Toast action, ActionCall call) {
    toasts.add(action.message);
    return null;
  }
}

final class _ScanHandler extends TramaActionHandler<_Scan> {
  const _ScanHandler();

  @override
  Object? handle(_Scan action, ActionCall call) => 'CODE-7';
}

extension on DoActions {
  Action showSideSheet({Widget? child}) => _SideSheet(child: child);
}

void main() {
  group('the examples of the request', () {
    test('Do.run(load, {"id": 1}, r) generates the run with as', () {
      final r = local<Object?>('r');
      final steps =
          _go(Do.run(_load, {'id': const .literal(1)}, r)) as List<Object?>;
      expect(
        jsonEncode(steps.single),
        '{"do":"run","name":"load","args":{"id":1},"as":"r"}',
      );
    });

    test('fetch with onError and finally written as a chain', () {
      final order = local<HttpResult>('order');
      final action = Do.set(_loading, const .literal(true))
          .then(Do.get(_api, '/orders/1', into: order))
          .onError((e) => Do.set(_failure, when(e.isHttp, e.status, e.message)))
          .whenComplete(Do.set(_loading, const .literal(false)))
          // The chain of the documentation of `Action`, as written there:
          // this test checks its JSON.
          // ignore: trama_lint/result_after_on_error
          .then(Do.set(_details, order.body));
      expect(
        _wire(action),
        jsonEncode([
          {'do': 'set', 'path': 'loading', 'value': true},
          {
            'do': 'fetch',
            'service': 'test.api',
            'path': '/orders/1',
            'as': 'order',
            'onError': [
              {
                'do': 'set',
                'path': 'failure',
                'value': _x(
                  "error.type == 'http' ? error.data.status : error.message",
                ),
              },
            ],
            'finally': [
              {'do': 'set', 'path': 'loading', 'value': false},
            ],
          },
          {'do': 'set', 'path': 'details', 'value': _x('order.body')},
        ]),
      );
      final classic = local<Map<String, Object?>>('order');
      expect(
        _wire(action),
        _wire(
          Do.all([
            _loading.set(const .literal(true)),
            fetch(
              _api,
              path: '/orders/1',
              result: classic,
              onError: _failure.set(
                when(
                  error['type'].eq(const .literal('http')),
                  error['data']['status'],
                  error['message'],
                ),
              ),
              whenComplete: _loading.set(const .literal(false)),
            ),
            _details.set(classic['body']),
          ]),
        ),
      );
    });
  });

  group('Do: each construct generates the protocol JSON', () {
    final r = local<HttpResult>('r');
    final out = local<Object?>('out');

    final cases = <String, (Action, Object?)>{
      'set': (
        Do.set(_count, _count + const .literal(1)),
        [
          {'do': 'set', 'path': 'count', 'value': _x('count + 1')},
        ],
      ),
      'all': (
        Do.all([Do.set(_count, const .literal(1)), Do.emit('a')]),
        [
          {'do': 'set', 'path': 'count', 'value': 1},
          {'do': 'emit', 'name': 'a'},
        ],
      ),
      'when without else': (
        Do.when(
          _count > const .literal(1),
          then: Do.set(_done, const .literal(true)),
        ),
        [
          {
            'do': 'if',
            'when': 'count > 1',
            'then': [
              {'do': 'set', 'path': 'done', 'value': true},
            ],
          },
        ],
      ),
      'when with else': (
        Do.when(
          const .literal(true),
          then: Do.emit('yes'),
          orElse: Do.all([
            Do.emit('no'),
            Do.set(_done, const .literal(false)),
          ]),
        ),
        [
          {
            'do': 'if',
            'when': true,
            'then': [
              {'do': 'emit', 'name': 'yes'},
            ],
            'else': [
              {'do': 'emit', 'name': 'no'},
              {'do': 'set', 'path': 'done', 'value': false},
            ],
          },
        ],
      ),
      'get': (
        Do.get(
          _api,
          '/items',
          query: {'q': const .literal('a')},
          headers: {'x-a': const .literal('1')},
        ),
        [
          {
            'do': 'fetch',
            'service': 'test.api',
            'path': '/items',
            'query': {'q': 'a'},
            'headers': {'x-a': '1'},
          },
        ],
      ),
      'post': (
        Do.post(_api, '/items', body: .literal({'n': _count}), into: r),
        [
          {
            'do': 'fetch',
            'service': 'test.api',
            'method': 'POST',
            'path': '/items',
            'body': {'n': _x('count')},
            'as': 'r',
          },
        ],
      ),
      'put': (
        Do.put(_api, '/items/1', body: const .literal(true)),
        [
          {
            'do': 'fetch',
            'service': 'test.api',
            'method': 'PUT',
            'path': '/items/1',
            'body': true,
          },
        ],
      ),
      'patch': (
        Do.patch(_api, '/items/1', body: const .literal({'done': true})),
        [
          {
            'do': 'fetch',
            'service': 'test.api',
            'method': 'PATCH',
            'path': '/items/1',
            'body': {'done': true},
          },
        ],
      ),
      'delete': (
        Do.delete(_api, '/items/1'),
        [
          {
            'do': 'fetch',
            'service': 'test.api',
            'method': 'DELETE',
            'path': '/items/1',
          },
        ],
      ),
      'generic fetch': (
        Do.fetch(_api, '/items', method: .head),
        [
          {
            'do': 'fetch',
            'service': 'test.api',
            'method': 'HEAD',
            'path': '/items',
          },
        ],
      ),
      'push with Screen, params and into': (
        Do.push(_choice, params: {'max': const .literal(3)}, into: out),
        [
          {
            'do': 'push',
            'screen': 'test/choice',
            'params': {'max': 3},
            'as': 'out',
          },
        ],
      ),
      'pushReplacement by id': (
        Do.pushReplacement(
          const .id('test/choice'),
          params: {'max': const .literal(1)},
          result: const .literal(0),
        ),
        [
          {
            'do': 'pushReplacement',
            'screen': 'test/choice',
            'params': {'max': 1},
            'result': 0,
          },
        ],
      ),
      'pushNamed': (
        Do.pushNamed(
          '/profile',
          arguments: const .literal({'tab': 2}),
          into: out,
        ),
        [
          {
            'do': 'push',
            'route': '/profile',
            'arguments': {'tab': 2},
            'as': 'out',
          },
        ],
      ),
      'pushReplacementNamed': (
        Do.pushReplacementNamed('/home'),
        [
          {'do': 'pushReplacement', 'route': '/home'},
        ],
      ),
      'pushAndRemoveUntil with RouteMatch.first': (
        Do.pushAndRemoveUntil(
          const .id('test/choice'),
          const RouteMatch.first(),
          params: {'max': const .literal(1)},
        ),
        [
          {
            'do': 'pushAndRemoveUntil',
            'screen': 'test/choice',
            'params': {'max': 1},
            'until': 'first',
          },
        ],
      ),
      'pushNamedAndRemoveUntil with Screen': (
        Do.pushNamedAndRemoveUntil('/login', .named(_choice.id)),
        [
          {
            'do': 'pushAndRemoveUntil',
            'route': '/login',
            'until': 'test/choice',
          },
        ],
      ),
      'popAndPush and popAndPushNamed': (
        Do.popAndPush(
          const .id('test/choice'),
          params: {'max': const .literal(1)},
        ).then(
          Do.popAndPushNamed(
            '/x',
            arguments: const .literal(1),
            result: const .literal(true),
          ),
        ),
        [
          {
            'do': 'popAndPush',
            'screen': 'test/choice',
            'params': {'max': 1},
          },
          {'do': 'popAndPush', 'route': '/x', 'arguments': 1, 'result': true},
        ],
      ),
      'pop': (
        Do.pop(.literal({'n': _count})),
        [
          {
            'do': 'pop',
            'result': {'n': _x('count')},
          },
        ],
      ),
      'maybePop, popUntil and canPop': (
        Do.maybePop(const .literal(1))
            .into(out)
            .then(Do.popUntil(const .named('/home')))
            .then(Do.canPop(local('back'))),
        [
          {'do': 'maybePop', 'result': 1, 'as': 'out'},
          {'do': 'popUntil', 'until': '/home'},
          {'do': 'canPop', 'as': 'back'},
        ],
      ),
      'showGeneralDialog with child': (
        Do.showGeneralDialog(
          child: const Text('Hi'),
          barrierDismissible: true,
          barrierLabel: 'Close',
          transitionDuration: const Duration(milliseconds: 150),
          into: out,
        ),
        [
          {
            'do': 'showGeneralDialog',
            'child': {'type': 'text', 'data': 'Hi'},
            'barrierDismissible': true,
            'barrierLabel': 'Close',
            'transitionDuration': 150,
            'as': 'out',
          },
        ],
      ),
      'showGeneralDialog with screen': (
        Do.showGeneralDialog(
          screen: _choice,
          params: {'max': const .literal(2)},
        ),
        [
          {
            'do': 'showGeneralDialog',
            'screen': 'test/choice',
            'params': {'max': 2},
          },
        ],
      ),
      'the show* action of a design system': (
        _SideSheet(
          routeName: '/filters',
          arguments: const .literal({'q': 'a'}),
          width: 320,
        ).into(out),
        [
          {
            'do': 'test.showSideSheet',
            'route': '/filters',
            'arguments': {'q': 'a'},
            'width': 320,
            'as': 'out',
          },
        ],
      ),
      'extension on DoActions': (
        Do.showSideSheet(child: const Text('Hi')),
        [
          {
            'do': 'test.showSideSheet',
            'child': {'type': 'text', 'data': 'Hi'},
          },
        ],
      ),
      'emit': (
        Do.emit('viewed', const .literal({'n': 1})),
        [
          {
            'do': 'emit',
            'name': 'viewed',
            'data': {'n': 1},
          },
        ],
      ),
      'an app action': (
        _Toast('hi').into(out),
        [
          {'do': 'test.toast', 'message': 'hi', 'as': 'out'},
        ],
      ),
      'nothing': (Do.nothing, null),
    };

    cases.forEach((name, value) {
      test(name, () => expect(_go(value.$1), value.$2));
    });

    test('returns inside a NamedAction and run without args', () {
      final ready = NamedAction<bool>(
        'ready',
        build: (_) => Do.returns(const .literal(true)),
      );
      final ok = local<bool?>('ok');
      final json = _document(
        _screen(Do.run(ready).into(ok).then(Do.set(_done, ok))),
      );
      expect(json['actions'], {
        'ready': [
          {'do': 'return', 'value': true},
        ],
      });
      expect(json['on'], {
        'go': [
          {'do': 'run', 'name': 'ready', 'as': 'ok'},
          {'do': 'set', 'path': 'done', 'value': _x('ok')},
        ],
      });
    });

    test('returns outside a NamedAction is an error', () {
      expect(
        () => _go(Do.returns(const .literal(1))),
        _authorError('Return only works'),
      );
    });

    test('path with interpolation and push by Expr', () {
      final id = state('id', 'a');
      expect(_go(Do.get(_api, '/items/$id')), [
        {
          'do': 'fetch',
          'service': 'test.api',
          'path': _x(r"'/items/${id}'"),
        },
      ]);
      expect(_go(Do.push(.id(id.asText))), [
        {'do': 'push', 'screen': _x('id')},
      ]);
    });

    test('push checks the params of the Screen', () {
      expect(
        () => _go(Do.push(_choice)),
        _authorError('requires the parameter "max"'),
      );
    });

    test('navigation targets checked at generation', () {
      expect(
        () => _go(Do.push(const .id('nonamespace'))),
        _authorError('is not a screen id'),
      );
      expect(
        () => _go(Do.showGeneralDialog()),
        _authorError('and only one of them'),
      );
      expect(
        () =>
            _go(Do.showGeneralDialog(child: const Text('a'), screen: _choice)),
        _authorError('and only one of them'),
      );
      expect(
        () => _go(Do.pop(const .literal(1)).into(local('x'))),
        _authorError('"pop" has none'),
      );
    });
  });

  group('chaining', () {
    test('then is flat and associates left to right', () {
      final a = Do.set(_count, const .literal(1));
      final b = Do.set(_count, const .literal(2));
      final c = Do.set(_count, const .literal(3));
      final flat = _wire(a.then(b).then(c));
      expect(_wire(a.then(b.then(c))), flat);
      expect(_wire(Do.all([a, b, c])), flat);
    });

    test('onError, whenComplete and into go on the last step of the chain', () {
      final r = local<HttpResult>('r');
      expect(
        _go(
          Do.set(_count, const .literal(1))
              .then(Do.get(_api, '/a'))
              .into(r)
              .onErrorDo(Do.nothing)
              .whenComplete(Do.emit('end')),
        ),
        [
          {'do': 'set', 'path': 'count', 'value': 1},
          {
            'do': 'fetch',
            'service': 'test.api',
            'path': '/a',
            'as': 'r',
            'onError': <Object?>[],
            'finally': [
              {'do': 'emit', 'name': 'end'},
            ],
          },
        ],
      );
    });

    test('the key order does not depend on the call order', () {
      Action base() => Do.get(_api, '/a');
      final r = local<HttpResult>('r');
      final expected = _wire(
        base()
            .into(r)
            .onError((e) => Do.set(_failure, e.message))
            .whenComplete(Do.emit('end')),
      );
      expect(
        _wire(
          base()
              .whenComplete(Do.emit('end'))
              .onError((e) => Do.set(_failure, e.message))
              .into(r),
        ),
        expected,
      );
      expect(
        _wire(
          fetch(
            _api,
            path: '/a',
            result: r,
            onError: _failure.set(error['message']),
            whenComplete: Do.emit('end'),
          ),
        ),
        expected,
      );
    });

    test('Do.all with onError and whenComplete protects the whole group', () {
      final action = Do.all([
        Do.get(_api, '/a'),
        Do.set(_done, const .literal(true)),
      ]).onError((e) => Do.set(_failure, e.type)).whenComplete(Do.emit('end'));
      expect(_go(action), [
        {
          'do': 'if',
          'when': true,
          'then': [
            {'do': 'fetch', 'service': 'test.api', 'path': '/a'},
            {'do': 'set', 'path': 'done', 'value': true},
          ],
          'onError': [
            {'do': 'set', 'path': 'failure', 'value': _x('error.type')},
          ],
          'finally': [
            {'do': 'emit', 'name': 'end'},
          ],
        },
      ]);
    });

    test('a one-step Do.all gets the onError on the step itself', () {
      expect(
        _wire(Do.all([Do.get(_api, '/a')]).onErrorDo(Do.nothing)),
        _wire(Do.get(_api, '/a').onErrorDo(Do.nothing)),
      );
    });

    test('then inside onError, then and else', () {
      expect(
        _go(
          Do.get(_api, '/a').onError(
            (e) => Do.set(_failure, e.message).then(Do.emit('failed')),
          ),
        ),
        [
          {
            'do': 'fetch',
            'service': 'test.api',
            'path': '/a',
            'onError': [
              {'do': 'set', 'path': 'failure', 'value': _x('error.message')},
              {'do': 'emit', 'name': 'failed'},
            ],
          },
        ],
      );
    });

    test('policy and debounce go on the whole event', () {
      final search = Do.get(_api, '/s').then(Do.emit('ok'));
      final steps = [
        {'do': 'fetch', 'service': 'test.api', 'path': '/s'},
        {'do': 'emit', 'name': 'ok'},
      ];
      expect(_go(search.policy(.restart)), {
        'do': steps,
        'policy': 'restart',
      });
      expect(
        _go(
          search.debounce(const Duration(milliseconds: 300), policy: .queue),
        ),
        {'do': steps, 'policy': 'queue', 'debounce': 300},
      );
      expect(
        _go(
          Do.get(
                _api,
                '/s',
              )
              .policy(.restart)
              .then(Do.emit('ok'))
              .debounce(
                const Duration(milliseconds: 300),
              ),
        ),
        {'do': steps, 'policy': 'restart', 'debounce': 300},
      );
      expect(
        _wire(Handler(search, policy: .restart)),
        _wire(search.policy(.restart)),
      );
      expect(_go(search.policy(.drop)), steps);
    });

    test('policy inside a sequence is an error', () {
      expect(
        () => _go(Do.all([Do.emit('a').policy(.restart)])),
        _authorError('whole action of an event'),
      );
      expect(
        () => _go(Do.emit('a').then(Do.emit('b').policy(.queue))),
        _authorError('whole action of an event'),
      );
    });
  });

  group('authoring errors', () {
    test('into only on a step with a result', () {
      expect(
        () => _go(Do.set(_count, const .literal(1)).into(local('x'))),
        _authorError('into: goes on a step with a result'),
      );
      expect(
        () => _go(Do.all([Do.emit('a'), Do.emit('b')]).into(local('x'))),
        _authorError('Do.all([...]) with several steps'),
      );
    });

    test('repeated onError, whenComplete and into', () {
      final step = Do.get(_api, '/a');
      expect(
        () => _go(step.onErrorDo(Do.nothing).onErrorDo(Do.nothing)),
        _authorError('onError was given twice'),
      );
      expect(
        () => _go(
          fetch(
            _api,
            path: '/a',
            whenComplete: Do.nothing,
          ).whenComplete(Do.nothing),
        ),
        _authorError('already has whenComplete'),
      );
      expect(
        () => _go(step.into(local('a')).into(local('b'))),
        _authorError('into: was given twice'),
      );
    });

    test('ActionError outside onError is an error', () {
      late ActionError leaked;
      final action = Do.get(_api, '/a')
          .onError((e) {
            leaked = e;
            return Do.nothing;
          })
          .then(Do.emit('x'));
      _go(action);
      expect(
        () => _go(Do.set(_failure, leaked.message)),
        _authorError('"error" only exists in the actions of onError'),
      );
    });

    test('an empty action with onError is an error', () {
      expect(
        () => _go(Do.nothing.onErrorDo(Do.emit('x'))),
        _authorError('the action is empty'),
      );
    });

    test('a local inside a protected Do.all does not leak', () {
      final r = local<HttpResult>('r');
      expect(
        () => _go(
          Do.all([
            Do.get(_api, '/a', into: r),
            Do.emit('a'),
          ]).onErrorDo(Do.nothing).then(Do.set(_details, r.body)),
        ),
        _authorError('result "r" only exists'),
      );
    });
  });

  group('ActionError and HttpResult become expressions', () {
    test('ActionError members', () {
      final steps = _go(
        Do.get(_api, '/a').onError(
          (e) => Do.all([
            Do.set(
              _log,
              .literal([
                e.type,
                e.message,
                e.data,
                e.status,
                e.body,
                e.headers,
                e.isHttp,
                e.isNetwork,
                e.isTimeout,
                e.isType('payment'),
                e.value,
              ]),
            ),
          ]),
        ),
      );
      final set =
          ((steps as List<Object?>).single as Map<String, Object?>)['onError']
              as List<Object?>;
      expect((set.single as Map<String, Object?>)['value'], [
        _x('error.type'),
        _x('error.message'),
        _x('error.data'),
        _x('error.data.status'),
        _x('error.data.body'),
        _x('error.data.headers'),
        _x("error.type == 'http'"),
        _x("error.type == 'network'"),
        _x("error.type == 'timeout'"),
        _x("error.type == 'payment'"),
        _x('error'),
      ]);
    });

    test('HttpResult fields', () {
      final r = local<HttpResult>('r');
      final steps = _go(
        Do.get(
          _api,
          '/a',
          into: r,
        ).then(Do.set(_log, .literal([r.status, r.body, r.headers, r.ok]))),
      ) as List<Object?>;
      expect((steps.last as Map<String, Object?>)['value'], [
        _x('r.status'),
        _x('r.body'),
        _x('r.headers'),
        _x('r != null'),
      ]);
    });
  });

  group('equals the classic forms', () {
    final r = local<HttpResult>('r');
    final pairs = <String, (Action, Action)>{
      'set': (Do.set(_count, const .literal(2)), _count.set(const .literal(2))),
      'when': (
        Do.when(_done, then: Do.emit('a'), orElse: Do.emit('b')),
        If(_done, then: Emit('a'), orElse: Emit('b')),
      ),
      'run': (
        Do.run(_load, {'id': const .literal(1)}, local('x')),
        _load({'id': const .literal(1)}, result: local('x')),
      ),
      'get': (
        Do.get(_api, '/a', into: r),
        fetch(_api, path: '/a', result: r),
      ),
      'post': (
        Do.post(_api, '/a', body: const .literal(1)),
        fetch(_api, method: .post, path: '/a', body: const .literal(1)),
      ),
      'emit': (Do.emit('a', const .literal(1)), Emit('a', const .literal(1))),
      'an app action': (
        _Toast('m').onErrorDo(Do.nothing),
        _Toast('m').onError((_) => Do.nothing),
      ),
      'whenComplete': (
        Do.get(_api, '/a').whenComplete(Do.emit('f')),
        fetch(_api, path: '/a').whenComplete(Emit('f')),
      ),
    };
    pairs.forEach((name, pair) {
      test(name, () => expect(_wire(pair.$1), _wire(pair.$2)));
    });
  });

  group('runs in a TramaSession', () {
    Action loadOrder() {
      final order = local<HttpResult>('order');
      return Do.set(_loading, const .literal(true))
          .then(Do.get(_api, '/orders/1', into: order))
          .onError(
            (e) => Do.set(
              _failure,
              when(
                e.isHttp,
                .literal('HTTP ${e.status}'),
                .literal('Failed: ${e.type}'),
              ),
            ),
          )
          .whenComplete(Do.set(_loading, const .literal(false)))
          // Unguarded on purpose: the HTTP error test checks that the
          // sequence goes on with the local null.
          // ignore: trama_lint/result_after_on_error
          .then(Do.set(_details, order.body))
          .then(Do.set(_done, const .literal(true)));
    }

    test('success: into, then and whenComplete', () async {
      final run = _Run(loadOrder());
      run.service.replyJson('GET', '/orders/1', 200, {'id': 1});
      await run.go();
      expect(run['details'], {'id': 1});
      expect(run['failure'], isNull);
      expect(run['loading'], isFalse);
      expect(run['done'], isTrue);
      expect(run.errors, isEmpty);
    });

    test(
      'HTTP error: e.isHttp and e.status in onError, finally, and it goes on',
      () async {
        final run = _Run(loadOrder());
        run.service.replyJson('GET', '/orders/1', 503, {'error': 'x'});
        await run.go();
        expect(run['failure'], 'HTTP 503');
        expect(run['details'], isNull);
        expect(run['loading'], isFalse);
        expect(run['done'], isTrue);
        expect(run.errors, isEmpty);
      },
    );

    test('network error: e.isHttp is false', () async {
      final run = _Run(loadOrder());
      run.service.fail('GET', '/orders/1', StateError('offline'));
      await run.go();
      expect(run['failure'], 'Failed: network');
      expect(run['loading'], isFalse);
    });

    test('without onError the finally runs and the sequence stops', () async {
      final run = _Run(
        Do.set(_loading, const .literal(true))
            .then(Do.get(_api, '/x'))
            .whenComplete(Do.set(_loading, const .literal(false)))
            .then(Do.set(_done, const .literal(true))),
      );
      run.service.replyJson('GET', '/x', 500, null);
      await run.go();
      expect(run['loading'], isFalse);
      expect(run['done'], isFalse);
      expect(run.errors, hasLength(1));
    });

    test('a chained then runs in order', () async {
      final run = _Run(
        Do.set(
              _count,
              const .literal(1),
            )
            .then(Do.set(_count, _count * const .literal(10)))
            .then(Do.set(_count, _count + const .literal(2))),
      );
      await run.go();
      expect(run['count'], 12);
    });

    test('run with into receives the returns', () async {
      final r = local<Object?>('r');
      final run = _Run(
        Do.run(_load, {'id': const .literal(1)}, r).then(Do.set(_item, r)),
      );
      run.service.replyJson('GET', '/items/1', 200, {'name': 'Coffee'});
      await run.go();
      expect(run.service.requests.single.path, '/items/1');
      expect(run['item'], {'name': 'Coffee'});
    });

    test('when with else', () async {
      Action pick() => Do.when(
        _count > const .literal(5),
        then: Do.set(_item, const .literal('big')),
        orElse: Do.set(_item, const .literal('small')),
      );
      final run = _Run(pick());
      await run.go();
      expect(run['item'], 'small');
      run.session.write('count', 9);
      await run.go();
      expect(run['item'], 'big');
    });

    test('push with a result and pushNamed', () async {
      final choice = local<Map<String, Object?>?>('choice');
      final back = local<Object?>('back');
      final run = _Run(
        Do.push(_choice, params: {'max': const .literal(3)}, into: choice)
            .then(Do.set(_item, choice['qty']))
            .then(Do.pushNamed('/help', into: back))
            .then(Do.set(_details, back)),
        results: {
          'test/choice': {'qty': 2},
          '/help': 'read',
        },
      );
      await run.go();
      expect(run.navigator.pushed, ['test/choice', '/help']);
      expect(run['item'], 2);
      expect(run['details'], 'read');
    });

    test('a protected Do.all catches the failure of the second step', () async {
      final run = _Run(
        Do.all([
              Do.set(_count, const .literal(1)),
              Do.get(_api, '/x'),
              Do.set(_count, const .literal(2)),
            ])
            .onError((e) => Do.set(_failure, e.status))
            .then(Do.set(_done, const .literal(true))),
      );
      run.service.replyJson('GET', '/x', 404, null);
      await run.go();
      expect(run['count'], 1);
      expect(run['failure'], 404);
      expect(run['done'], isTrue);
      expect(run.errors, isEmpty);
    });

    test('call with into, emit and onErrorDo(Do.nothing)', () async {
      final code = local<String?>('code');
      final run = _Run(
        _Scan()
            .into(code)
            .then(_Toast('read $code'))
            .then(Do.emit('scanned', .literal({'code': code})))
            .then(Do.get(_api, '/fail').onErrorDo(Do.nothing))
            .then(Do.set(_done, const .literal(true))),
      );
      run.service.replyJson('GET', '/fail', 500, null);
      await run.go();
      expect(run.toasts, ['read CODE-7']);
      expect(run.events.single.name, 'scanned');
      expect(run.events.single.data, {'code': 'CODE-7'});
      expect(run['done'], isTrue);
      expect(run.errors, isEmpty);
    });

    test('the document reads the same steps the codec knows', () {
      final json = _document(_screen(loadOrder()));
      final steps = TramaDocument.parse(json).on['go']!.steps;
      expect(steps[0], isA<SetStep>());
      final fetchStep = steps[1] as CallStep;
      expect(fetchStep.name, 'fetch');
      expect(fetchStep.resultName, 'order');
      expect(fetchStep.onError, hasLength(1));
      expect(fetchStep.finallySteps, hasLength(1));
      final guarded = TramaDocument.parse(
        _document(
          _screen(Do.all([Do.emit('a'), Do.emit('b')]).onErrorDo(Do.nothing)),
        ),
      ).on['go']!.steps.single;
      expect(guarded, isA<IfStep>());
      final run = TramaDocument.parse(
        _document(
          _screen(Do.run(_load, {'id': const .literal(1)}, local('r'))),
        ),
      ).on['go']!.steps.single;
      expect(run, isA<RunStep>().having((s) => s.resultName, 'as', 'r'));
    });
  });

  group('parallel and unawaited', () {
    test('parallel writes its branches; a chain is one branch', () {
      expect(
        _go(
          Do.parallel([
            _Toast('a').then(_Toast('b')),
            _Toast('c'),
          ]),
        ),
        [
          {
            'do': 'parallel',
            'branches': [
              [
                {'do': 'test.toast', 'message': 'a'},
                {'do': 'test.toast', 'message': 'b'},
              ],
              [
                {'do': 'test.toast', 'message': 'c'},
              ],
            ],
          },
        ],
      );
    });

    test('the results of the branches are readable after the group', () {
      final a = local<String?>('a');
      final b = local<String?>('b');
      expect(
        _go(
          Do.all([
            Do.parallel([_Scan().into(a), _Scan().into(b)]),
            Do.set(_item, a),
            Do.set(_details, b),
          ]),
        ),
        [
          {
            'do': 'parallel',
            'branches': [
              [
                {'do': 'test.scan', 'as': 'a'},
              ],
              [
                {'do': 'test.scan', 'as': 'b'},
              ],
            ],
          },
          {'do': 'set', 'path': 'item', 'value': _x('a')},
          {'do': 'set', 'path': 'details', 'value': _x('b')},
        ],
      );
    });

    test('a branch cannot read the result of another one', () {
      final a = local<String?>('a');
      expect(
        () => _go(Do.parallel([_Scan().into(a), Do.set(_item, a)])),
        throwsA(isA<AuthorException>()),
      );
    });

    test('two branches with the same local is an error', () {
      final a = local<String?>('a');
      expect(
        () => _go(Do.parallel([_Scan().into(a), _Scan().into(a)])),
        _authorError('two branches of Do.parallel set the local "a"'),
      );
    });

    test('onError and whenComplete go on the whole group', () {
      expect(
        _go(
          Do.parallel([
                _Toast('a'),
                _Toast('b'),
              ])
              .onErrorDo(_Toast('failed'))
              .whenComplete(Do.set(_done, const .literal(true))),
        ),
        [
          {
            'do': 'parallel',
            'branches': [
              [
                {'do': 'test.toast', 'message': 'a'},
              ],
              [
                {'do': 'test.toast', 'message': 'b'},
              ],
            ],
            'onError': [
              {'do': 'test.toast', 'message': 'failed'},
            ],
            'finally': [
              {'do': 'set', 'path': 'done', 'value': true},
            ],
          },
        ],
      );
    });

    test('unawaited keeps its steps, onError and whenComplete', () {
      final code = local<String?>('code');
      expect(
        _go(
          Do.all([
            Do.unawaited(
              _Scan().into(code).then(Do.set(_item, code)),
            ).onErrorDo(Do.nothing),
            _Toast('next'),
          ]),
        ),
        [
          {
            'do': 'unawaited',
            'steps': [
              {'do': 'test.scan', 'as': 'code'},
              {'do': 'set', 'path': 'item', 'value': _x('code')},
            ],
            'onError': <Object?>[],
          },
          {'do': 'test.toast', 'message': 'next'},
        ],
      );
    });

    test('the result of unawaited is not readable after it', () {
      final code = local<String?>('code');
      expect(
        () => _go(
          Do.all([Do.unawaited(_Scan().into(code)), Do.set(_item, code)]),
        ),
        throwsA(isA<AuthorException>()),
      );
    });

    test('into on parallel or unawaited is an error', () {
      final out = local<Object?>('out');
      expect(
        () => _go(Do.parallel([_Toast('a')]).into(out)),
        _authorError('into: goes on a step with a result'),
      );
      expect(
        () => _go(Do.unawaited(_Toast('a')).into(out)),
        _authorError('into: goes on a step with a result'),
      );
    });

    test('Return inside parallel or unawaited is an error', () {
      for (final wrap in <Action Function(Action)>[
        (step) => Do.parallel([step]),
        Do.unawaited,
        (step) => Do.unawaited(_Toast('a')).onErrorDo(step),
      ]) {
        final action = NamedAction<int>(
          'n',
          build: (_) => wrap(Do.returns(const .literal(1))),
        );
        expect(
          () => _go(Do.run(action)),
          _authorError('Return only works'),
        );
      }
    });

    test('runs: branches at once, unawaited on its own', () async {
      final run = _Run(
        Do.all([
          Do.unawaited(_Toast('background')),
          Do.parallel([
            Do.get(_api, '/a').onErrorDo(Do.nothing),
            Do.get(_api, '/b').onErrorDo(Do.nothing),
          ]),
          Do.set(_done, const .literal(true)),
        ]),
      );
      await run.go();
      expect(run.service.requests.map((r) => r.path), ['/a', '/b']);
      expect(run.toasts, ['background']);
      expect(run['done'], true);
      expect(run.errors, isEmpty);
    });
  });
}
