import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:test/test.dart';
import 'package:trama_core/trama.dart';

import 'support/legacy_catalog.dart';

import 'package:trama_core/renderer.dart';
import 'package:trama_core/testing.dart';

import 'support/screen.dart';

const _cartoes = ServiceSpec('cartoes', version: 2);

Map<String, Object?> _expr(String source) => {r'$': source};

Map<String, Object?> _fetch({
  String service = 'cartoes',
  Object? path,
  Map<String, Object?> extra = const {},
  bool onError = true,
}) => {
  'do': 'fetch',
  'service': service,
  'path': path ?? _expr(r"'/faturas/${id}'"),
  ...extra,
  'as': 'res',
  if (onError)
    'onError': [
      {'do': 'set', 'path': 'erro', 'value': _expr('error')},
    ],
  'finally': [
    {'do': 'set', 'path': 'fim', 'value': _expr('fim + 1')},
  ],
};

Map<String, Object?> _doc({
  Map<String, Object?>? step,
  Map<String, Object?> on = const {},
}) => {
  'id': 'ns/faturas',
  'state': {'id': 7, 'erro': null, 'r': null, 'fim': 0},
  'actions': {
    'buscar': [
      step ?? _fetch(),
      {'do': 'set', 'path': 'r', 'value': _expr('res')},
      {'do': 'return', 'value': _expr('res')},
    ],
  },
  'on': on,
};

TestScreen _screen(
  FakeService service, {
  Map<String, Object?>? doc,
  ServiceSpec spec = _cartoes,
  void Function(TramaRegistry<void> registry)? setup,
}) => TestScreen(
  doc ?? _doc(),
  setup: (r) {
    r
      ..use(sdkActions)
      ..service(spec, service);
    setup?.call(r);
  },
);

void main() {
  group('fetch', () {
    test('sucesso: as recebe {status, body, headers}', () async {
      final service = FakeService()
        ..replyJson('GET', '/faturas/7', 200, {'total': 10.5}, {'etag': 'x'});
      final tela = _screen(service);
      final result = await tela.run('buscar');
      expect(result, {
        'status': 200,
        'body': {'total': 10.5},
        'headers': {'etag': 'x'},
      });
      expect(tela.read('r.body.total'), 10.5);
      expect(tela.read('erro'), isNull);
      expect(tela.read('fim'), 1);
      final request = service.requests.single;
      expect(request.method, 'GET');
      expect(request.path, '/faturas/7');
      expect(request.service, 'cartoes');
      expect(request.body, isNull);
      expect(tela.errors, isEmpty);
    });

    test('método, query, headers e body vão no TramaRequest', () async {
      final service = FakeService()..replyJson('POST', '/pagar', 201, 'ok');
      final tela = _screen(
        service,
        doc: _doc(
          step: _fetch(
            path: '/pagar',
            extra: {
              'method': 'post',
              'query': {'pagina': _expr('id'), 'vazio': null, 'ativo': true},
              'headers': {'x-id': _expr('id')},
              'body': {'valor': _expr('id * 2')},
            },
          ),
        ),
      );
      expect(await tela.run('buscar'), containsPair('status', 201));
      final request = service.requests.single;
      expect(request.method, 'POST');
      expect(request.query, {'pagina': '7', 'ativo': 'true'});
      expect(request.headers, {'x-id': '7'});
      expect(request.body, {'valor': 14});
    });

    for (final status in [404, 500]) {
      test('$status vai ao onError com error.type http e error.data', () async {
        final service = FakeService()
          ..replyJson('GET', '/faturas/7', status, {'motivo': 'x'});
        final tela = _screen(service);
        await tela.run('buscar');
        expect(tela.read('erro.type'), 'http');
        expect(tela.read('erro.data.status'), status);
        expect(tela.read('erro.data.body.motivo'), 'x');
        expect(tela.read('erro.message'), contains('$status'));
        expect(tela.read('fim'), 1);
        expect(tela.errors, isEmpty);
      });
    }

    test('sem onError, o erro http é relatado e a sequência para', () async {
      final service = FakeService()..replyJson('GET', '/faturas/7', 503);
      final tela = _screen(service, doc: _doc(step: _fetch(onError: false)));
      expect(await tela.run('buscar'), isNull);
      expect(tela.read('r'), isNull);
      expect(tela.read('fim'), 1);
      expect(tela.errors.single.kind, ErrorKind.action);
      expect(tela.errors.single.message, contains('503'));
    });

    test('exceção do serviço vira error.type network', () async {
      final service = FakeService()
        ..fail('GET', '/faturas/7', StateError('sem rede'));
      final tela = _screen(service);
      await tela.run('buscar');
      expect(tela.read('erro.type'), 'network');
      expect(tela.read('erro.message'), contains('sem rede'));
      expect(tela.read('fim'), 1);
    });

    test('ActionException do serviço passa como está', () async {
      final service = FakeService()
        ..fail(
          'GET',
          '/faturas/7',
          ActionException('sessão expirada', type: 'auth', data: 401),
        );
      final tela = _screen(service);
      await tela.run('buscar');
      expect(tela.read('erro.type'), 'auth');
      expect(tela.read('erro.data'), 401);
    });

    test('timeout do ServiceSpec: erro timeout e o serviço vê o '
        'cancelamento', () {
      fakeAsync((async) {
        final service = FakeService()
          ..replyJson(
            'GET',
            '/faturas/7',
            200,
            null,
            const {},
            const Duration(seconds: 5),
          );
        final tela = _screen(
          service,
          spec: const ServiceSpec(
            'cartoes',
            timeout: Duration(milliseconds: 300),
          ),
        );
        unawaited(tela.run('buscar'));
        async.elapse(const Duration(milliseconds: 299));
        expect(tela.read('erro'), isNull);
        async.elapse(const Duration(milliseconds: 1));
        async.flushMicrotasks();
        expect(tela.read('erro.type'), 'timeout');
        expect(tela.read('fim'), 1);
        expect(service.cancelled, hasLength(1));
        expect(service.requests.single.isCancelled, isTrue);
      });
    });

    test('dispose cancela: o serviço vê, o resultado é descartado e o '
        'finally roda', () {
      fakeAsync((async) {
        final service = FakeService()
          ..replyJson(
            'GET',
            '/faturas/7',
            200,
            'tarde',
            const {},
            const Duration(seconds: 1),
          );
        final tela = _screen(service);
        Object? result = 'pendente';
        unawaited(tela.run('buscar').then((value) => result = value));
        async.elapse(const Duration(milliseconds: 100));
        tela.session.dispose();
        async.elapse(const Duration(seconds: 2));
        expect(service.requests.single.isCancelled, isTrue);
        expect(service.cancelled, hasLength(1));
        expect(result, isNull);
        expect(tela.read('r'), isNull);
        expect(tela.read('erro'), isNull);
        expect(tela.read('fim'), 1);
        expect(tela.errors, isEmpty);
      });
    });

    test('restart cancela a requisição anterior e vale a última', () {
      fakeAsync((async) {
        final service = FakeService()
          ..answer('GET', '/faturas/7', (request) async {
            await Future<void>.delayed(const Duration(seconds: 1));
            return TramaResponse(200, body: request.query['n']);
          });
        final tela = _screen(
          service,
          doc: {
            ..._doc(),
            'on': {
              'buscar': {
                'policy': 'restart',
                'do': [
                  _fetch(
                    extra: {
                      'query': {'n': _expr('event')},
                    },
                  ),
                  {'do': 'set', 'path': 'r', 'value': _expr('res.body')},
                ],
              },
            },
          },
        );
        unawaited(tela.session.dispatch('buscar', 1));
        async.elapse(const Duration(milliseconds: 200));
        unawaited(tela.session.dispatch('buscar', 2));
        async.elapse(const Duration(seconds: 2));
        expect(service.requests, hasLength(2));
        expect(service.requests.first.isCancelled, isTrue);
        expect(service.requests.last.isCancelled, isFalse);
        expect(tela.read('r'), '2');
        expect(tela.read('fim'), 2);
        expect(tela.errors, isEmpty);
      });
    });

    test('serviço não registrado falha com mensagem clara', () async {
      final tela = TestScreen(_doc(), setup: (r) => r.use(sdkActions));
      await tela.run('buscar');
      expect(tela.read('erro.type'), 'action');
      expect(tela.read('erro.message'), contains('not registered'));
    });

    test('path absoluto ou com host é recusado', () async {
      final service = FakeService();
      final tela = _screen(
        service,
        doc: _doc(step: _fetch(path: 'https://outro.host/x')),
      );
      await tela.run('buscar');
      expect(tela.read('erro.message'), contains('relative'));
      expect(service.requests, isEmpty);
    });

    test('sem sdkActions, fetch é ação não registrada', () async {
      final tela = TestScreen(
        _doc(),
        setup: (r) => r.service(_cartoes, FakeService()),
      );
      await tela.run('buscar');
      expect(tela.read('erro.message'), contains('not registered'));
    });
  });

  group('ServiceMiddleware no fetch', () {
    test(
      'global e por serviço: header de auth, na ordem de registro',
      () async {
        final log = <String>[];
        final service = FakeService()..replyJson('GET', '/faturas/7', 200);
        final tela = _screen(
          service,
          setup: (r) => r
            ..serviceMiddleware(
              ServiceMiddleware.of((request, next) {
                log.add('global ${request.service}');
                return next(
                  request.copyWith(
                    headers: {...request.headers, 'authorization': 'Bearer t1'},
                  ),
                );
              }),
            )
            ..serviceMiddleware(
              ServiceMiddleware.of((request, next) {
                log.add('cartoes');
                return next(
                  request.copyWith(headers: {...request.headers, 'x-app': '1'}),
                );
              }),
              service: 'cartoes',
            ),
        );
        await tela.run('buscar');
        expect(log, ['global cartoes', 'cartoes']);
        expect(service.requests.single.headers, {
          'authorization': 'Bearer t1',
          'x-app': '1',
        });
      },
    );

    test('refresh do token com retentativa', () async {
      var token = 'velho';
      final service = FakeService()
        ..replyJson('GET', '/faturas/7', 401)
        ..replyJson('GET', '/faturas/7', 200, 'ok');
      final tela = _screen(
        service,
        setup: (r) => r.serviceMiddleware(
          ServiceMiddleware.of((request, next) async {
            TramaRequest signed() =>
                request.copyWith(headers: {'authorization': token});
            final first = await next(signed());
            if (first.status != 401) return first;
            token = 'novo';
            return next(signed());
          }),
          service: 'cartoes',
        ),
      );
      expect(await tela.run('buscar'), containsPair('body', 'ok'));
      expect(
        [
          for (final request in service.requests)
            request.headers['authorization'],
        ],
        ['velho', 'novo'],
      );
      expect(tela.read('erro'), isNull);
    });

    test('mock por curto-circuito não chega ao serviço', () async {
      final service = FakeService();
      final tela = _screen(
        service,
        setup: (r) => r.serviceMiddleware(
          ServiceMiddleware.of(
            (request, next) async =>
                const TramaResponse(200, body: {'mock': true}),
          ),
        ),
      );
      expect(await tela.run('buscar'), containsPair('body', {'mock': true}));
      expect(service.requests, isEmpty);
    });

    test('retentativa vê o timeout e tenta de novo com prazo novo', () {
      fakeAsync((async) {
        var attempts = 0;
        final service = FakeService()
          ..replyJson(
            'GET',
            '/faturas/7',
            200,
            'lento',
            const {},
            const Duration(seconds: 1),
          )
          ..replyJson('GET', '/faturas/7', 200, 'rápido');
        final tela = _screen(
          service,
          spec: const ServiceSpec(
            'cartoes',
            timeout: Duration(milliseconds: 500),
          ),
          setup: (r) => r.serviceMiddleware(
            ServiceMiddleware.of((request, next) async {
              attempts++;
              try {
                return await next(request);
              } on ActionException catch (error) {
                if (error.type != 'timeout') rethrow;
                attempts++;
                return next(request);
              }
            }),
          ),
        );
        unawaited(tela.run('buscar'));
        async.elapse(const Duration(seconds: 2));
        expect(attempts, 2);
        expect(tela.read('r.body'), 'rápido');
        expect(service.cancelled, hasLength(1));
      });
    });
  });

  group('observadores', () {
    test('requisição e resposta observadas com o serviço', () async {
      final observer = RecordingObserver();
      final service = FakeService()
        ..replyJson('GET', '/faturas/7', 200, 'ok', {'etag': 'x'});
      final tela = _screen(service, setup: (r) => r.observer(observer));
      await tela.run('buscar');
      final requested = observer.of<ServiceRequested>().single;
      expect(requested.service, 'cartoes');
      expect(requested.sensitive, isFalse);
      final responded = observer.of<ServiceResponded>().single;
      expect(responded.response!.body, 'ok');
      expect(observer.of<ActionStarted>().single.args, isNotNull);
    });

    test('serviço sensível: só método, caminho e status', () async {
      final observer = RecordingObserver();
      final service = FakeService()
        ..replyJson('POST', '/pix', 200, {'chave': 'segredo'}, {'k': 'v'});
      final tela = _screen(
        service,
        spec: const ServiceSpec('cartoes', sensitive: true),
        doc: _doc(
          step: _fetch(
            path: '/pix',
            extra: {
              'method': 'POST',
              'headers': {'authorization': 'x'},
              'query': {'cpf': '1'},
              'body': {'senha': '123'},
            },
          ),
        ),
        setup: (r) => r.observer(observer),
      );
      await tela.run('buscar');
      final requested = observer.of<ServiceRequested>().single;
      expect(requested.sensitive, isTrue);
      expect(requested.request.method, 'POST');
      expect(requested.request.path, '/pix');
      expect(requested.request.headers, isEmpty);
      expect(requested.request.query, isEmpty);
      expect(requested.request.body, isNull);
      final responded = observer.of<ServiceResponded>().single;
      expect(responded.response!.status, 200);
      expect(responded.response!.body, isNull);
      expect(responded.response!.headers, isEmpty);
      final started = observer.of<ActionStarted>().single;
      expect(started.sensitive, isTrue);
      expect(started.args, isNull);
      expect(observer.of<ActionCompleted>().single.result, isNull);
      expect(tela.read('r.body.chave'), 'segredo');
    });

    test(
      'serviço sensível que falha: sem erro no evento nem no relato',
      () async {
        final observer = RecordingObserver();
        final service = FakeService()
          ..fail('GET', '/faturas/7', StateError('token abc'));
        final tela = _screen(
          service,
          spec: const ServiceSpec('cartoes', sensitive: true),
          doc: _doc(step: _fetch(onError: false)),
          setup: (r) => r.observer(observer),
        );
        await tela.run('buscar');
        final responded = observer.of<ServiceResponded>().single;
        expect(responded.failed, isTrue);
        expect(responded.error, isNull);
        expect(observer.of<ActionFailed>().single.error, isNull);
        expect(observer.of<ActionFailed>().single.errorType, 'network');
        expect(tela.errors.single.cause, isNull);
        expect(tela.errors.single.message, isNot(contains('token abc')));
      },
    );
  });

  group('validação', () {
    final catalog = TramaCatalog.merge([
      legacyCatalog,
      TramaCatalog(services: const [_cartoes]),
    ]);

    List<(String, String)> issues(Map<String, Object?> step) => [
      for (final issue in tramaValidate(
        TramaDocument.parse({
          'sdui': 1,
          'state': {'id': 1, 'nome': 'cartoes'},
          'root': {
            'type': 'button',
            'on': {
              'tap': [step],
            },
          },
        }),
        catalog,
      ))
        (issue.code, issue.path),
    ];

    test('fetch válido não tem problema', () {
      expect(
        issues({
          'do': 'fetch',
          'service': 'cartoes',
          'path': _expr(r"'/faturas/${id}'"),
          'method': 'PUT',
        }),
        isEmpty,
      );
    });

    test('service em expressão é erro', () {
      expect(issues({'do': 'fetch', 'service': _expr('nome'), 'path': '/x'}), [
        ('service-not-constant', 'root.on.tap[0].service'),
      ]);
    });

    test('serviço fora do catálogo é erro', () {
      expect(issues({'do': 'fetch', 'service': 'boletos', 'path': '/x'}), [
        ('unknown-service', 'root.on.tap[0].service'),
      ]);
    });

    test('path sem barra ou com host é erro', () {
      expect(issues({'do': 'fetch', 'service': 'cartoes', 'path': 'x'}), [
        ('fetch-path', 'root.on.tap[0].path'),
      ]);
      expect(
        issues({'do': 'fetch', 'service': 'cartoes', 'path': '//host/x'}),
        [('fetch-path', 'root.on.tap[0].path')],
      );
    });

    test('sem service, sem path e método inválido', () {
      expect(
        issues({'do': 'fetch', 'method': 'TRACE'}),
        unorderedEquals([
          ('missing-arg', 'root.on.tap[0]'),
          ('missing-arg', 'root.on.tap[0]'),
          ('arg-type', 'root.on.tap[0].method'),
        ]),
      );
    });
  });

  group('requisitos', () {
    final catalog = TramaCatalog.merge([
      legacyCatalog,
      TramaCatalog(
        services: const [_cartoes, ServiceSpec('boletos', version: 3)],
      ),
    ]);
    final document = TramaDocument.parse({
      'sdui': 1,
      'state': {'id': 1},
      'on': {
        'init': [
          {'do': 'fetch', 'service': 'cartoes', 'path': '/a'},
          {
            'do': 'fetch',
            'service': 'boletos',
            'path': '/b',
            'onError': [
              {'do': 'fetch', 'service': 'cartoes', 'path': '/c'},
            ],
          },
        ],
      },
      'root': {'type': 'box'},
    });

    test('requires.services lista cada serviço com a versão do spec', () {
      final requires = requirementsOf(document, catalog);
      expect(requires.services, {'boletos': 3, 'cartoes': 2});
      expect(requires.actions, {'fetch': 1});
      expect(requires.toJson()['services'], {'boletos': 3, 'cartoes': 2});
    });

    test('select recusa o app sem o serviço e aceita o candidato antigo', () {
      final requires = requirementsOf(document, catalog);
      final entry = ManifestEntry(
        id: 'ns/x',
        source: 'lib/x.dart',
        candidates: [
          ManifestCandidate(
            file: 'files/novo.json',
            hash: 'novo',
            bytes: 1,
            requires: requires,
          ),
          ManifestCandidate(
            file: 'files/velho.json',
            hash: 'velho',
            bytes: 1,
            requires: Requirements(sdui: 1, expr: 1),
          ),
        ],
      );
      final semBoletos = Capabilities.of(
        TramaCatalog.merge([
          legacyCatalog,
          TramaCatalog(services: const [_cartoes]),
        ]),
      );
      expect(requires.missingFrom(semBoletos), ['service boletos v3']);
      expect(entry.select(semBoletos)!.hash, 'velho');
      expect(entry.select(Capabilities.of(catalog))!.hash, 'novo');
      final boletosAntigo = Capabilities.of(
        TramaCatalog.merge([
          legacyCatalog,
          TramaCatalog(
            services: const [_cartoes, ServiceSpec('boletos', version: 2)],
          ),
        ]),
      );
      expect(entry.select(boletosAntigo)!.hash, 'velho');
    });
  });

  group('FakeService', () {
    test('requestsTo, atraso e cancelamento observado', () {
      fakeAsync((async) {
        final service = FakeService()
          ..reply(
            'GET',
            '/x',
            const TramaResponse(200),
            delay: const Duration(seconds: 1),
          );
        final token = CancelToken();
        Object? failure;
        unawaited(
          service
              .send(
                TramaRequest(method: 'GET', path: '/x', cancellation: token),
              )
              .then<void>((_) {}, onError: (Object error) => failure = error),
        );
        async.elapse(const Duration(milliseconds: 10));
        token.cancel();
        async.flushMicrotasks();
        expect(failure, isA<ActionException>());
        expect((failure! as ActionException).type, 'cancelled');
        expect(service.cancelled, hasLength(1));
        expect(service.requestsTo('get', '/x'), hasLength(1));
      });
    });

    test('inFlight sobe e desce com delay', () {
      fakeAsync((async) {
        final service = FakeService()
          ..replyJson('GET', '/a', 200, 'a', {}, const Duration(seconds: 1))
          ..replyJson('GET', '/b', 200, 'b', {}, const Duration(seconds: 3));
        final bodies = <Object?>[];
        void send(String path) => unawaited(
          service
              .send(TramaRequest(method: 'GET', path: path))
              .then((response) => bodies.add(response.body)),
        );
        expect(service.inFlight, 0);
        send('/a');
        send('/b');
        expect(service.inFlight, 2);
        async.elapse(const Duration(milliseconds: 999));
        expect(service.inFlight, 2);
        async.elapse(const Duration(milliseconds: 1));
        expect(service.inFlight, 1);
        expect(bodies, ['a']);
        async.elapse(const Duration(seconds: 2));
        expect(service.inFlight, 0);
        expect(bodies, ['a', 'b']);
      });
    });

    test('inFlight desce em falha, cancelamento, fallback e handler '
        'assíncrono', () {
      fakeAsync((async) {
        final gate = Completer<TramaResponse>();
        final service = FakeService()
          ..fail('GET', '/erro', Exception('offline'))
          ..reply(
            'GET',
            '/lenta',
            const TramaResponse(200),
            delay: const Duration(seconds: 5),
          )
          ..answer('GET', '/porta', (_) => gate.future);
        final failures = <Object>[];
        Future<void> send(String path, [CancelSignal? token]) => service
            .send(
              TramaRequest(
                method: 'GET',
                path: path,
                cancellation: token ?? CancelSignal.never,
              ),
            )
            .then<void>((_) {}, onError: failures.add);

        unawaited(send('/erro'));
        expect(service.inFlight, 1);
        async.flushMicrotasks();
        expect(service.inFlight, 0);
        expect(failures.single, isA<Exception>());

        final token = CancelToken();
        unawaited(send('/lenta', token));
        async.elapse(const Duration(seconds: 1));
        expect(service.inFlight, 1);
        token.cancel();
        async.flushMicrotasks();
        expect(service.inFlight, 0);
        expect(service.cancelled, hasLength(1));

        unawaited(send('/nada'));
        async.flushMicrotasks();
        expect(service.inFlight, 0);

        unawaited(send('/porta'));
        async.flushMicrotasks();
        expect(service.inFlight, 1);
        gate.complete(const TramaResponse(204));
        async.flushMicrotasks();
        expect(service.inFlight, 0);
        expect(failures, hasLength(2));
      });
    });

    test('inFlight numa tela: fetch com delay sobe e desce', () {
      fakeAsync((async) {
        final service = FakeService()
          ..replyJson(
            'GET',
            '/faturas/7',
            200,
            {'total': 1},
            {},
            const Duration(milliseconds: 300),
          );
        final tela = _screen(service);
        unawaited(tela.run('buscar'));
        async.flushMicrotasks();
        expect(service.inFlight, 1);
        expect(tela.read('r'), isNull);
        async.elapse(const Duration(milliseconds: 300));
        expect(service.inFlight, 0);
        expect(tela.read('r.body.total'), 1);
      });
    });
  });
}
