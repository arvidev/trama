// These tests check the JSON of each request step, so most requests have no
// onError on purpose.
// ignore_for_file: trama_lint/unhandled_request_error

import 'dart:convert';

import 'package:test/test.dart';
import 'package:trama/trama.dart' show basicCatalog;
import 'package:trama_core/renderer.dart'
    show
        ActionDefinition,
        CallStep,
        IfStep,
        RunStep,
        SetStep,
        TramaDocument,
        TramaError,
        TramaEvent,
        TramaRegistry,
        TramaSession,
        sdkActions,
        tramaValidate;
import 'package:trama_core/testing.dart';
import 'package:trama_core/trama.dart' show SdkActionSpecs;
import 'package:trama/widgets.dart';

import 'support/core_functions.dart';

const _api = ServiceSpec('teste.api');
const _toast = ActionSpec(
  'teste.toast',
  args: {'message': Prop(PropType.string, required: true)},
);
const _scan = ActionSpec('teste.scan');

final _catalog = TramaCatalog.merge([
  basicCatalog,
  TramaCatalog(
    services: const [_api],
    actions: const [_toast, _scan, _sideSheet],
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

final _choice = Screen(
  id: 'teste/escolha',
  params: [param<int>('max')],
  build: () => const Text('escolha'),
);

Matcher _authorError(String fragment) => throwsA(
  isA<AuthorException>().having(
    (e) => e.message,
    'message',
    contains(fragment),
  ),
);

Map<String, Object?> _x(String source) => {r'$': source};

Screen _screen(Action action) =>
    Screen(id: 'teste/do', on: {'go': action}, build: () => const Text('x'));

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
      ..action(ActionDefinition(_toast, (call) => toasts.add(call['message'])))
      ..action(ActionDefinition(_scan, (_) => 'CODE-7'));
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

const _sideSheet = ActionSpec(
  'teste.showSideSheet',
  args: {...SdkActionSpecs.contentArgs, 'width': Prop(PropType.number)},
);

extension on DoActions {
  Action showSideSheet({Widget? child}) => present(_sideSheet, child: child);
}

void main() {
  group('os exemplos do pedido', () {
    test('Do.run(load, {"id": 1}, r) gera o run com as', () {
      final r = local<Object?>('r');
      final steps = _go(Do.run(_load, {'id': 1}, r)) as List<Object?>;
      expect(
        jsonEncode(steps.single),
        '{"do":"run","name":"load","args":{"id":1},"as":"r"}',
      );
    });

    test('fetch com onError e finally escrito em cadeia', () {
      final order = local<HttpResult>('order');
      final action = Do.set(_loading, true)
          .then(Do.get(_api, '/orders/1', into: order))
          .onError((e) => Do.set(_failure, when(e.isHttp, e.status, e.message)))
          .whenComplete(Do.set(_loading, false))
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
            'service': 'teste.api',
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
            _loading.set(true),
            fetch(
              _api,
              path: '/orders/1',
              result: classic,
              onError: _failure.set(
                when(
                  error['type'].eq('http'),
                  error['data']['status'],
                  error['message'],
                ),
              ),
              whenComplete: _loading.set(false),
            ),
            _details.set(classic['body']),
          ]),
        ),
      );
    });
  });

  group('Do: cada construção gera o JSON do protocolo', () {
    final r = local<HttpResult>('r');
    final out = local<Object?>('out');

    final cases = <String, (Action, Object?)>{
      'set': (
        Do.set(_count, _count + 1),
        [
          {'do': 'set', 'path': 'count', 'value': _x('count + 1')},
        ],
      ),
      'all': (
        Do.all([Do.set(_count, 1), Do.emit('a')]),
        [
          {'do': 'set', 'path': 'count', 'value': 1},
          {'do': 'emit', 'name': 'a'},
        ],
      ),
      'when sem senão': (
        Do.when(_count > 1, then: Do.set(_done, true)),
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
      'when com senão': (
        Do.when(
          true,
          then: Do.emit('sim'),
          orElse: Do.all([Do.emit('nao'), Do.set(_done, false)]),
        ),
        [
          {
            'do': 'if',
            'when': true,
            'then': [
              {'do': 'emit', 'name': 'sim'},
            ],
            'else': [
              {'do': 'emit', 'name': 'nao'},
              {'do': 'set', 'path': 'done', 'value': false},
            ],
          },
        ],
      ),
      'get': (
        Do.get(_api, '/items', query: {'q': 'a'}, headers: {'x-a': '1'}),
        [
          {
            'do': 'fetch',
            'service': 'teste.api',
            'path': '/items',
            'query': {'q': 'a'},
            'headers': {'x-a': '1'},
          },
        ],
      ),
      'post': (
        Do.post(_api, '/items', body: {'n': _count}, into: r),
        [
          {
            'do': 'fetch',
            'service': 'teste.api',
            'method': 'POST',
            'path': '/items',
            'body': {'n': _x('count')},
            'as': 'r',
          },
        ],
      ),
      'put': (
        Do.put(_api, '/items/1', body: true),
        [
          {
            'do': 'fetch',
            'service': 'teste.api',
            'method': 'PUT',
            'path': '/items/1',
            'body': true,
          },
        ],
      ),
      'patch': (
        Do.patch(_api, '/items/1', body: {'done': true}),
        [
          {
            'do': 'fetch',
            'service': 'teste.api',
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
            'service': 'teste.api',
            'method': 'DELETE',
            'path': '/items/1',
          },
        ],
      ),
      'fetch genérico': (
        Do.fetch(_api, '/items', method: .head),
        [
          {
            'do': 'fetch',
            'service': 'teste.api',
            'method': 'HEAD',
            'path': '/items',
          },
        ],
      ),
      'push com Screen, params e into': (
        Do.push(_choice, params: {'max': 3}, into: out),
        [
          {
            'do': 'push',
            'screen': 'teste/escolha',
            'params': {'max': 3},
            'as': 'out',
          },
        ],
      ),
      'pushReplacement por id': (
        Do.pushReplacement('teste/escolha', params: {'max': 1}, result: 0),
        [
          {
            'do': 'pushReplacement',
            'screen': 'teste/escolha',
            'params': {'max': 1},
            'result': 0,
          },
        ],
      ),
      'pushNamed': (
        Do.pushNamed('/profile', arguments: {'tab': 2}, into: out),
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
      'pushAndRemoveUntil com RouteMatch.first': (
        Do.pushAndRemoveUntil(
          'teste/escolha',
          const RouteMatch.first(),
          params: {'max': 1},
        ),
        [
          {
            'do': 'pushAndRemoveUntil',
            'screen': 'teste/escolha',
            'params': {'max': 1},
            'until': 'first',
          },
        ],
      ),
      'pushNamedAndRemoveUntil com Screen': (
        Do.pushNamedAndRemoveUntil('/login', _choice),
        [
          {
            'do': 'pushAndRemoveUntil',
            'route': '/login',
            'until': 'teste/escolha',
          },
        ],
      ),
      'popAndPush e popAndPushNamed': (
        Do.popAndPush(
          'teste/escolha',
          params: {'max': 1},
        ).then(Do.popAndPushNamed('/x', arguments: 1, result: true)),
        [
          {
            'do': 'popAndPush',
            'screen': 'teste/escolha',
            'params': {'max': 1},
          },
          {'do': 'popAndPush', 'route': '/x', 'arguments': 1, 'result': true},
        ],
      ),
      'pop': (
        Do.pop({'n': _count}),
        [
          {
            'do': 'pop',
            'result': {'n': _x('count')},
          },
        ],
      ),
      'maybePop, popUntil e canPop': (
        Do.maybePop(1)
            .into(out)
            .then(Do.popUntil('/home'))
            .then(Do.canPop(local('back'))),
        [
          {'do': 'maybePop', 'result': 1, 'as': 'out'},
          {'do': 'popUntil', 'until': '/home'},
          {'do': 'canPop', 'as': 'back'},
        ],
      ),
      'showGeneralDialog com child': (
        Do.showGeneralDialog(
          child: const Text('Oi'),
          barrierDismissible: true,
          barrierLabel: 'Fechar',
          transitionDuration: const Duration(milliseconds: 150),
          into: out,
        ),
        [
          {
            'do': 'showGeneralDialog',
            'child': {'type': 'text', 'data': 'Oi'},
            'barrierDismissible': true,
            'barrierLabel': 'Fechar',
            'transitionDuration': 150,
            'as': 'out',
          },
        ],
      ),
      'showGeneralDialog com screen': (
        Do.showGeneralDialog(screen: _choice, params: {'max': 2}),
        [
          {
            'do': 'showGeneralDialog',
            'screen': 'teste/escolha',
            'params': {'max': 2},
          },
        ],
      ),
      'present: o show* de um design system': (
        Do.present(
          _sideSheet,
          routeName: '/filters',
          arguments: {'q': 'a'},
          options: {'width': 320},
          into: out,
        ),
        [
          {
            'do': 'teste.showSideSheet',
            'route': '/filters',
            'arguments': {'q': 'a'},
            'width': 320,
            'as': 'out',
          },
        ],
      ),
      'extensão em DoActions': (
        Do.showSideSheet(child: const Text('Oi')),
        [
          {
            'do': 'teste.showSideSheet',
            'child': {'type': 'text', 'data': 'Oi'},
          },
        ],
      ),
      'emit': (
        Do.emit('viewed', {'n': 1}),
        [
          {
            'do': 'emit',
            'name': 'viewed',
            'data': {'n': 1},
          },
        ],
      ),
      'call': (
        Do.call(_toast, {'message': 'oi'}, out),
        [
          {'do': 'teste.toast', 'message': 'oi', 'as': 'out'},
        ],
      ),
      'nothing': (Do.nothing, null),
    };

    cases.forEach((name, value) {
      test(name, () => expect(_go(value.$1), value.$2));
    });

    test('returns dentro de NamedAction e run sem args', () {
      final pronto = NamedAction<bool>(
        'pronto',
        build: (_) => Do.returns(true),
      );
      final ok = local<bool?>('ok');
      final json = _document(
        _screen(Do.run(pronto).into(ok).then(Do.set(_done, ok))),
      );
      expect(json['actions'], {
        'pronto': [
          {'do': 'return', 'value': true},
        ],
      });
      expect(json['on'], {
        'go': [
          {'do': 'run', 'name': 'pronto', 'as': 'ok'},
          {'do': 'set', 'path': 'done', 'value': _x('ok')},
        ],
      });
    });

    test('returns fora de NamedAction é erro', () {
      expect(() => _go(Do.returns(1)), _authorError('Return only works'));
    });

    test('caminho com interpolação e push por Expr', () {
      final id = state('id', 'a');
      expect(_go(Do.get(_api, '/items/$id')), [
        {
          'do': 'fetch',
          'service': 'teste.api',
          'path': _x(r"'/items/${id}'"),
        },
      ]);
      expect(_go(Do.push(id.cast<String>())), [
        {'do': 'push', 'screen': _x('id')},
      ]);
    });

    test('push confere os params da Screen', () {
      expect(
        () => _go(Do.push(_choice)),
        _authorError('requires the parameter "max"'),
      );
    });

    test('alvos de navegação conferidos na geração', () {
      expect(
        () => _go(Do.push('semnamespace')),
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
        () => _go(Do.pop(1).into(local('x'))),
        _authorError('"pop" has none'),
      );
      expect(
        () => _go(Do.present(_sideSheet, options: {'width': 'wide'})),
        _authorError('and only one of them'),
      );
      expect(
        () => _go(
          Do.present(_sideSheet, screen: _choice, options: {'width': 'wide'}),
        ),
        throwsA(isA<AuthorException>()),
      );
    });
  });

  group('encadeamento', () {
    test('then é plano e associa da esquerda para a direita', () {
      final a = Do.set(_count, 1);
      final b = Do.set(_count, 2);
      final c = Do.set(_count, 3);
      final flat = _wire(a.then(b).then(c));
      expect(_wire(a.then(b.then(c))), flat);
      expect(_wire(Do.all([a, b, c])), flat);
    });

    test('onError, whenComplete e into vão no último passo da cadeia', () {
      final r = local<HttpResult>('r');
      expect(
        _go(
          Do.set(_count, 1)
              .then(Do.get(_api, '/a'))
              .into(r)
              .onErrorDo(Do.nothing)
              .whenComplete(Do.emit('fim')),
        ),
        [
          {'do': 'set', 'path': 'count', 'value': 1},
          {
            'do': 'fetch',
            'service': 'teste.api',
            'path': '/a',
            'as': 'r',
            'onError': <Object?>[],
            'finally': [
              {'do': 'emit', 'name': 'fim'},
            ],
          },
        ],
      );
    });

    test('a ordem das chaves não depende da ordem das chamadas', () {
      Action base() => Do.get(_api, '/a');
      final r = local<HttpResult>('r');
      final expected = _wire(
        base()
            .into(r)
            .onError((e) => Do.set(_failure, e.message))
            .whenComplete(Do.emit('fim')),
      );
      expect(
        _wire(
          base()
              .whenComplete(Do.emit('fim'))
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
            whenComplete: Do.emit('fim'),
          ),
        ),
        expected,
      );
    });

    test('Do.all com onError e whenComplete protege o grupo inteiro', () {
      final action = Do.all([
        Do.get(_api, '/a'),
        Do.set(_done, true),
      ]).onError((e) => Do.set(_failure, e.type)).whenComplete(Do.emit('fim'));
      expect(_go(action), [
        {
          'do': 'if',
          'when': true,
          'then': [
            {'do': 'fetch', 'service': 'teste.api', 'path': '/a'},
            {'do': 'set', 'path': 'done', 'value': true},
          ],
          'onError': [
            {'do': 'set', 'path': 'failure', 'value': _x('error.type')},
          ],
          'finally': [
            {'do': 'emit', 'name': 'fim'},
          ],
        },
      ]);
    });

    test('Do.all de um passo recebe o onError no próprio passo', () {
      expect(
        _wire(Do.all([Do.get(_api, '/a')]).onErrorDo(Do.nothing)),
        _wire(Do.get(_api, '/a').onErrorDo(Do.nothing)),
      );
    });

    test('then dentro de onError, then e senão', () {
      expect(
        _go(
          Do.get(_api, '/a').onError(
            (e) => Do.set(_failure, e.message).then(Do.emit('falhou')),
          ),
        ),
        [
          {
            'do': 'fetch',
            'service': 'teste.api',
            'path': '/a',
            'onError': [
              {'do': 'set', 'path': 'failure', 'value': _x('error.message')},
              {'do': 'emit', 'name': 'falhou'},
            ],
          },
        ],
      );
    });

    test('policy e debounce vão no evento inteiro', () {
      final search = Do.get(_api, '/s').then(Do.emit('ok'));
      final steps = [
        {'do': 'fetch', 'service': 'teste.api', 'path': '/s'},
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

    test('policy dentro de uma sequência é erro', () {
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

  group('erros de autoria', () {
    test('into só em passo com resultado', () {
      expect(
        () => _go(Do.set(_count, 1).into(local('x'))),
        _authorError('into: goes on a step with a result'),
      );
      expect(
        () => _go(Do.all([Do.emit('a'), Do.emit('b')]).into(local('x'))),
        _authorError('Do.all([...]) with several steps'),
      );
    });

    test('onError, whenComplete e into repetidos', () {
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

    test('ActionError fora do onError é erro', () {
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

    test('ação vazia com onError é erro', () {
      expect(
        () => _go(Do.nothing.onErrorDo(Do.emit('x'))),
        _authorError('the action is empty'),
      );
    });

    test('local de dentro de Do.all protegido não vaza', () {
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

  group('ActionError e HttpResult viram expressões', () {
    test('membros de ActionError', () {
      final steps = _go(
        Do.get(_api, '/a').onError(
          (e) => Do.all([
            Do.set(_log, [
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

    test('campos de HttpResult', () {
      final r = local<HttpResult>('r');
      final steps = _go(
        Do.get(
          _api,
          '/a',
          into: r,
        ).then(Do.set(_log, [r.status, r.body, r.headers, r.ok])),
      ) as List<Object?>;
      expect((steps.last as Map<String, Object?>)['value'], [
        _x('r.status'),
        _x('r.body'),
        _x('r.headers'),
        _x('r != null'),
      ]);
    });
  });

  group('equivale às formas clássicas', () {
    final r = local<HttpResult>('r');
    final pairs = <String, (Action, Action)>{
      'set': (Do.set(_count, 2), _count.set(2)),
      'when': (
        Do.when(_done, then: Do.emit('a'), orElse: Do.emit('b')),
        If(_done, then: Emit('a'), orElse: Emit('b')),
      ),
      'run': (
        Do.run(_load, {'id': 1}, local('x')),
        _load({'id': 1}, result: local('x')),
      ),
      'get': (
        Do.get(_api, '/a', into: r),
        fetch(_api, path: '/a', result: r),
      ),
      'post': (
        Do.post(_api, '/a', body: 1),
        fetch(_api, method: .post, path: '/a', body: 1),
      ),
      'emit': (Do.emit('a', 1), Emit('a', 1)),
      'call': (
        Do.call(_toast, {'message': 'm'}).onErrorDo(Do.nothing),
        HostAction(_toast, args: const {'message': 'm'}, onError: Do.nothing),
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

  group('roda numa TramaSession', () {
    Action loadOrder() {
      final order = local<HttpResult>('order');
      return Do.set(_loading, true)
          .then(Do.get(_api, '/orders/1', into: order))
          .onError(
            (e) => Do.set(
              _failure,
              when(e.isHttp, 'HTTP ${e.status}', 'Falhou: ${e.type}'),
            ),
          )
          .whenComplete(Do.set(_loading, false))
          // Unguarded on purpose: the HTTP error test checks that the
          // sequence goes on with the local null.
          // ignore: trama_lint/result_after_on_error
          .then(Do.set(_details, order.body))
          .then(Do.set(_done, true));
    }

    test('sucesso: into, then e whenComplete', () async {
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
      'erro HTTP: e.isHttp e e.status no onError, finally e segue',
      () async {
        final run = _Run(loadOrder());
        run.service.replyJson('GET', '/orders/1', 503, {'erro': 'x'});
        await run.go();
        expect(run['failure'], 'HTTP 503');
        expect(run['details'], isNull);
        expect(run['loading'], isFalse);
        expect(run['done'], isTrue);
        expect(run.errors, isEmpty);
      },
    );

    test('erro de rede: e.isHttp falso', () async {
      final run = _Run(loadOrder());
      run.service.fail('GET', '/orders/1', StateError('offline'));
      await run.go();
      expect(run['failure'], 'Falhou: network');
      expect(run['loading'], isFalse);
    });

    test('sem onError o finally roda e a sequência para', () async {
      final run = _Run(
        Do.set(_loading, true)
            .then(Do.get(_api, '/x'))
            .whenComplete(Do.set(_loading, false))
            .then(Do.set(_done, true)),
      );
      run.service.replyJson('GET', '/x', 500, null);
      await run.go();
      expect(run['loading'], isFalse);
      expect(run['done'], isFalse);
      expect(run.errors, hasLength(1));
    });

    test('then encadeado roda em ordem', () async {
      final run = _Run(
        Do.set(
          _count,
          1,
        ).then(Do.set(_count, _count * 10)).then(Do.set(_count, _count + 2)),
      );
      await run.go();
      expect(run['count'], 12);
    });

    test('run com into recebe o returns', () async {
      final r = local<Object?>('r');
      final run = _Run(Do.run(_load, {'id': 1}, r).then(Do.set(_item, r)));
      run.service.replyJson('GET', '/items/1', 200, {'nome': 'Café'});
      await run.go();
      expect(run.service.requests.single.path, '/items/1');
      expect(run['item'], {'nome': 'Café'});
    });

    test('when com senão', () async {
      Action pick() => Do.when(
        _count > 5,
        then: Do.set(_item, 'grande'),
        orElse: Do.set(_item, 'pequeno'),
      );
      final run = _Run(pick());
      await run.go();
      expect(run['item'], 'pequeno');
      run.session.write('count', 9);
      await run.go();
      expect(run['item'], 'grande');
    });

    test('push com resultado e pushNamed', () async {
      final choice = local<Map<String, Object?>?>('choice');
      final back = local<Object?>('back');
      final run = _Run(
        Do.push(_choice, params: {'max': 3}, into: choice)
            .then(Do.set(_item, choice['qty']))
            .then(Do.pushNamed('/help', into: back))
            .then(Do.set(_details, back)),
        results: {
          'teste/escolha': {'qty': 2},
          '/help': 'lido',
        },
      );
      await run.go();
      expect(run.navigator.pushed, ['teste/escolha', '/help']);
      expect(run['item'], 2);
      expect(run['details'], 'lido');
    });

    test('Do.all protegido captura a falha do segundo passo', () async {
      final run = _Run(
        Do.all([
          Do.set(_count, 1),
          Do.get(_api, '/x'),
          Do.set(_count, 2),
        ]).onError((e) => Do.set(_failure, e.status)).then(Do.set(_done, true)),
      );
      run.service.replyJson('GET', '/x', 404, null);
      await run.go();
      expect(run['count'], 1);
      expect(run['failure'], 404);
      expect(run['done'], isTrue);
      expect(run.errors, isEmpty);
    });

    test('call com into, emit e onErrorDo(Do.nothing)', () async {
      final code = local<String?>('code');
      final run = _Run(
        Do.call(_scan, const {}, code)
            .then(Do.call(_toast, {'message': 'lido $code'}))
            .then(Do.emit('scanned', {'code': code}))
            .then(Do.get(_api, '/falha').onErrorDo(Do.nothing))
            .then(Do.set(_done, true)),
      );
      run.service.replyJson('GET', '/falha', 500, null);
      await run.go();
      expect(run.toasts, ['lido CODE-7']);
      expect(run.events.single.name, 'scanned');
      expect(run.events.single.data, {'code': 'CODE-7'});
      expect(run['done'], isTrue);
      expect(run.errors, isEmpty);
    });

    test('o documento lê os mesmos passos que o codec conhece', () {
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
        _document(_screen(Do.run(_load, {'id': 1}, local('r')))),
      ).on['go']!.steps.single;
      expect(run, isA<RunStep>().having((s) => s.resultName, 'as', 'r'));
    });
  });
}
