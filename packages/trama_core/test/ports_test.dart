import 'dart:convert';

import 'package:test/test.dart';
import 'package:trama_core/renderer.dart';
import 'package:trama_core/testing.dart';

const _servico = ServiceSpec('beneficios');
const _outro = ServiceSpec('cartoes');

final class _SemTextoFixo implements TramaValidator {
  @override
  List<TramaIssue> validate(TramaDocument document, TramaCatalog catalog) => [
    for (final node in document.root.children)
      if (node.props['text'] case TramaConstant(:final String value))
        TramaIssue('fixed-text', 'root', 'texto fixo "$value"'),
  ];
}

final class _Inverte implements TramaCodec {
  @override
  List<int> encode(Object? value) =>
      utf8.encode(jsonEncode(value)).reversed.toList();

  @override
  Object? decode(List<int> bytes) =>
      jsonDecode(utf8.decode(bytes.reversed.toList()));
}

ServiceMiddleware _header(String name, String value, [List<String>? log]) =>
    ServiceMiddleware.of((request, next) {
      log?.add(name);
      return next(request.copyWith(headers: {...request.headers, name: value}));
    });

Map<String, Object?> _doc(Map<String, Object?> root) => {
  'sdui': 1,
  'root': {
    'type': 'box',
    'children': [root],
  },
};

void main() {
  group('TramaCodec', () {
    test('JsonTramaCodec vai e volta em UTF-8', () {
      const codec = JsonTramaCodec();
      final bytes = codec.encode({'nome': 'ação', 'n': 1});
      expect(utf8.decode(bytes), '{"nome":"ação","n":1}');
      expect(codec.decode(bytes), {'nome': 'ação', 'n': 1});
    });

    test('o registro usa o JSON por padrão e aceita um codec só', () {
      final registry = TramaRegistry<void>();
      expect(registry.freeze().codec, isA<JsonTramaCodec>());
      final codec = _Inverte();
      registry.codec(codec);
      expect(registry.freeze().codec, same(codec));
      expect(() => registry.codec(_Inverte()), throwsStateError);
      registry.codec(const JsonTramaCodec(), override: true);
      expect(registry.freeze().codec, isA<JsonTramaCodec>());
    });
  });

  group('MemoryStorage', () {
    test('read, write, delete e keys por prefixo', () async {
      final storage = MemoryStorage({
        'a/1': [1],
      });
      expect(await storage.read('a/1'), [1]);
      expect(await storage.read('nada'), isNull);
      await storage.write('a/2', [2]);
      await storage.write('b/1', [3]);
      expect(await storage.keys(prefix: 'a/'), ['a/1', 'a/2']);
      expect(await storage.keys(), hasLength(3));
      await storage.delete('a/1');
      await storage.delete('nada');
      expect(await storage.keys(prefix: 'a/'), ['a/2']);
    });

    test('guarda uma cópia imutável', () async {
      final storage = MemoryStorage();
      final bytes = [1, 2];
      await storage.write('k', bytes);
      bytes.add(3);
      expect(await storage.read('k'), [1, 2]);
      expect(() => storage.entries['k']!.add(4), throwsUnsupportedError);
    });
  });

  group('StorageCache', () {
    test(
      'manifesto por namespace e arquivo por hash sobre o storage',
      () async {
        final storage = MemoryStorage();
        final cache = StorageCache(storage);
        const codec = JsonTramaCodec();
        await cache.writeManifest('exemplo', codec.encode({'format': 1}));
        await cache.writeFile('abc', [1, 2, 3]);
        await cache.writeFile('def', [4]);
        expect(codec.decode((await cache.readManifest('exemplo'))!), {
          'format': 1,
        });
        expect(await cache.readManifest('outro'), isNull);
        expect(await cache.readFile('abc'), [1, 2, 3]);
        expect(await cache.files(), unorderedEquals(['abc', 'def']));
        await cache.deleteFile('abc');
        expect(await cache.readFile('abc'), isNull);
        expect(await cache.files(), ['def']);
        expect(
          storage.entries.keys,
          unorderedEquals([
            'trama.cache/manifest/exemplo',
            'trama.cache/file/def',
          ]),
        );
      },
    );

    test('dois caches com prefixos diferentes não se misturam', () async {
      final storage = MemoryStorage();
      final a = StorageCache(storage, prefix: 'a/');
      final b = StorageCache(storage, prefix: 'b/');
      await a.writeFile('h', [1]);
      expect(await b.readFile('h'), isNull);
      expect(await b.files(), isEmpty);
    });
  });

  group('MapSource', () {
    test('bytes, texto e JSON; registra as leituras', () async {
      final source = MapSource.json({
        'ns/home.json': {'sdui': 1},
      });
      final response = await source.read(const SourceRequest('ns/home.json'));
      expect(const JsonTramaCodec().decode(response.bytes), {'sdui': 1});
      expect(source.reads.single.path, 'ns/home.json');
      final text = MapSource.text({'a.txt': 'olá'});
      expect(
        utf8.decode((await text.read(const SourceRequest('a.txt'))).bytes),
        'olá',
      );
      text
        ..put('b', [1])
        ..remove('a.txt');
      expect((await text.read(const SourceRequest('b'))).bytes, [1]);
    });

    test('caminho inexistente lança SourceNotFound', () async {
      final source = MapSource(const {});
      await expectLater(
        source.read(const SourceRequest('nada')),
        throwsA(isA<SourceNotFound>().having((e) => e.path, 'path', 'nada')),
      );
    });
  });

  group('pipeline de fonte', () {
    test('ordem, metadados que chegam à fonte e saída alterada', () async {
      final log = <String>[];
      final source = MapSource.text({'m.json': '{}', 'espelho/m.json': '[]'});
      final registry = TramaRegistry<void>()
        ..sourceMiddleware(
          SourceMiddleware.of((request, next) async {
            log.add('cdn');
            final response = await next(
              request.copyWith(metadata: {'x-cdn': '1'}),
            );
            return response.copyWith(metadata: {'from': 'cdn'});
          }),
        )
        ..sourceMiddleware(
          SourceMiddleware.of((request, next) {
            log.add('espelho');
            return next(request.copyWith(path: 'espelho/${request.path}'));
          }),
        );
      final pipeline = registry.freeze().source(source);
      final response = await pipeline(const SourceRequest('m.json'));
      expect(utf8.decode(response.bytes), '[]');
      expect(response.metadata, {'from': 'cdn'});
      expect(log, ['cdn', 'espelho']);
      expect(source.reads.single.metadata, {'x-cdn': '1'});
      expect(source.reads.single.path, 'espelho/m.json');
    });

    test('curto-circuito (mock), retentativa e exceção', () async {
      final source = MapSource.text({'b': 'x'});
      var tries = 0;
      final mocked =
          (TramaRegistry<void>()..sourceMiddleware(
                SourceMiddleware.of(
                  (request, next) async => const SourceResponse([9]),
                ),
              ))
              .freeze()
              .source(source);
      expect((await mocked(const SourceRequest('a'))).bytes, [9]);
      expect(source.reads, isEmpty);

      final retry =
          (TramaRegistry<void>()..sourceMiddleware(
                SourceMiddleware.of((request, next) async {
                  tries++;
                  try {
                    return await next(request);
                  } on SourceNotFound {
                    return next(request.copyWith(path: 'b'));
                  }
                }),
              ))
              .freeze()
              .source(source);
      expect(utf8.decode((await retry(const SourceRequest('a'))).bytes), 'x');
      expect(tries, 1);
      expect(source.reads.map((r) => r.path), ['a', 'b']);

      final plain = TramaRegistry<void>().freeze().source(source);
      expect(plain.isEmpty, isTrue);
      await expectLater(
        plain(const SourceRequest('nada')),
        throwsA(isA<SourceNotFound>()),
      );
    });
  });

  group('pipeline de documento', () {
    final bytes = const JsonTramaCodec().encode({
      'sdui': 1,
      'id': 'ns/a',
      'root': {'type': 'box'},
    });

    test('sem middleware decodifica com o codec do registro', () async {
      final snapshot = TramaRegistry<void>().freeze();
      expect(snapshot.documents.isEmpty, isTrue);
      final document = await snapshot.documents(
        DocumentRequest('ns/a.json', bytes: bytes),
      );
      expect(document.id, 'ns/a');
      final inverted = (TramaRegistry<void>()..codec(_Inverte())).freeze();
      final other = await inverted.documents(
        DocumentRequest(
          'x',
          bytes: _Inverte().encode({
            'sdui': 1,
            'id': 'ns/b',
            'root': {'type': 'box'},
          }),
        ),
      );
      expect(other.id, 'ns/b');
    });

    test('altera bytes, injeta JSON migrado e altera o documento', () async {
      final log = <String>[];
      final snapshot =
          (TramaRegistry<void>()
                ..documentMiddleware(
                  DocumentMiddleware.of((request, next) async {
                    log.add('assinatura');
                    final document = await next(request);
                    return document.id == 'ns/a' ? document : document;
                  }),
                )
                ..documentMiddleware(
                  DocumentMiddleware.of((request, next) {
                    log.add('decifra');
                    return next(
                      request.withBytes(request.bytes.reversed.toList()),
                    );
                  }),
                )
                ..documentMiddleware(
                  DocumentMiddleware.of((request, next) {
                    log.add('migra');
                    final json =
                        const JsonTramaCodec().decode(request.bytes)!
                            as Map<String, Object?>;
                    return next(
                      request.withJson({...json, 'id': 'ns/migrado'}),
                    );
                  }),
                ))
              .freeze();
      final document = await snapshot.documents(
        DocumentRequest('a', bytes: bytes.reversed.toList()),
      );
      expect(document.id, 'ns/migrado');
      expect(log, ['assinatura', 'decifra', 'migra']);
    });

    test('rejeição por exceção e documento vazio', () async {
      final snapshot =
          (TramaRegistry<void>()..documentMiddleware(
                DocumentMiddleware.of(
                  (request, next) =>
                      throw const FormatException('assinatura inválida'),
                ),
              ))
              .freeze();
      await expectLater(
        snapshot.documents(DocumentRequest('a', bytes: bytes)),
        throwsFormatException,
      );
      await expectLater(
        TramaRegistry<void>().freeze().documents(
          DocumentRequest('vazio', bytes: utf8.encode('null')),
        ),
        throwsA(isA<TramaFormatException>()),
      );
    });

    test('curto-circuito: documento empacotado sem decodificar', () async {
      final fallback = TramaDocument.parse({
        'sdui': 1,
        'id': 'ns/padrao',
        'root': {'type': 'box'},
      });
      final snapshot =
          (TramaRegistry<void>()..documentMiddleware(
                DocumentMiddleware.of((request, next) async => fallback),
              ))
              .freeze();
      expect(
        await snapshot.documents(const DocumentRequest('a')),
        same(fallback),
      );
    });
  });

  group('pipeline de serviço', () {
    test('sem middleware nem observador o serviço é o mesmo (fora das '
        'ferramentas, que observam em debug e profile)', () {
      final service = FakeService();
      final snapshot = (TramaRegistry<void>()..service(_servico, service))
          .freeze();
      expect(
        snapshot.services['beneficios'],
        TramaTools.available ? isNot(same(service)) : same(service),
      );
    });

    test(
      'globais por fora, depois os do serviço; service preenchido',
      () async {
        final log = <String>[];
        final beneficios = FakeService()
          ..replyJson('GET', '/saldo', 200, {'valor': 1});
        final cartoes = FakeService();
        final snapshot =
            (TramaRegistry<void>()
                  ..service(_servico, beneficios)
                  ..service(_outro, cartoes)
                  ..serviceMiddleware(
                    _header('x-token', 'abc', log),
                    service: 'beneficios',
                  )
                  ..serviceMiddleware(_header('x-app', '1', log)))
                .freeze();
        final response = await snapshot.services['beneficios']!.send(
          const TramaRequest(method: 'GET', path: '/saldo'),
        );
        expect(response.body, {'valor': 1});
        expect(log, ['x-app', 'x-token']);
        final sent = beneficios.requests.single;
        expect(sent.service, 'beneficios');
        expect(sent.headers, {'x-app': '1', 'x-token': 'abc'});
        await snapshot.services['cartoes']!.send(
          const TramaRequest(method: 'GET', path: '/x'),
        );
        expect(cartoes.requests.single.headers, {'x-app': '1'});
        expect(cartoes.requests.single.service, 'cartoes');
      },
    );

    test('retentativa com refresh de token e saída alterada', () async {
      final service = FakeService()
        ..replyJson('GET', '/a', 401)
        ..replyJson('GET', '/a', 200, 'ok');
      final snapshot =
          (TramaRegistry<void>()
                ..service(_servico, service)
                ..serviceMiddleware(
                  ServiceMiddleware.of((request, next) async {
                    final first = await next(request);
                    if (first.status != 401) return first;
                    final again = await next(
                      request.copyWith(headers: {'authorization': 'novo'}),
                    );
                    return again.copyWith(headers: {'x-refreshed': 'sim'});
                  }),
                  service: 'beneficios',
                ))
              .freeze();
      final response = await snapshot.services['beneficios']!.send(
        const TramaRequest(method: 'GET', path: '/a'),
      );
      expect(response.status, 200);
      expect(response.isSuccess, isTrue);
      expect(response.headers, {'x-refreshed': 'sim'});
      expect(service.requests, hasLength(2));
      expect(service.requests.last.headers, {'authorization': 'novo'});
    });

    test('mock por curto-circuito e exceção de rede', () async {
      final service = FakeService()
        ..fail('GET', '/rede', StateError('sem rede'));
      final snapshot =
          (TramaRegistry<void>()
                ..service(_servico, service)
                ..serviceMiddleware(
                  ServiceMiddleware.of(
                    (request, next) async => request.path == '/mock'
                        ? const TramaResponse(200, body: 'falso')
                        : next(request),
                  ),
                ))
              .freeze();
      final beneficios = snapshot.services['beneficios']!;
      expect(
        (await beneficios.send(
          const TramaRequest(method: 'GET', path: '/mock'),
        )).body,
        'falso',
      );
      await expectLater(
        beneficios.send(const TramaRequest(method: 'GET', path: '/rede')),
        throwsStateError,
      );
      expect(
        (await beneficios.send(
          const TramaRequest(method: 'GET', path: '/outra'),
        )).status,
        404,
      );
      expect(service.requests.map((r) => r.path), ['/rede', '/outra']);
    });

    test('middleware para serviço não registrado falha no freeze', () {
      final registry = TramaRegistry<void>()
        ..serviceMiddleware(_header('a', 'b'), service: 'fantasma');
      expect(
        registry.freeze,
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('fantasma'),
          ),
        ),
      );
    });

    test('observadores veem pedido e resposta, inclusive a falha', () async {
      final recorder = RecordingObserver();
      final service = FakeService()
        ..replyJson('POST', '/a', 201)
        ..fail('GET', '/b', StateError('x'));
      final snapshot =
          (TramaRegistry<void>()
                ..service(_servico, service)
                ..observer(recorder))
              .freeze();
      final beneficios = snapshot.services['beneficios']!;
      await beneficios.send(
        const TramaRequest(method: 'POST', path: '/a', body: {'v': 1}),
      );
      await expectLater(
        beneficios.send(const TramaRequest(method: 'GET', path: '/b')),
        throwsStateError,
      );
      expect(recorder.events.map((e) => e.runtimeType), [
        ServiceRequested,
        ServiceResponded,
        ServiceRequested,
        ServiceResponded,
      ]);
      final responded = recorder.of<ServiceResponded>();
      expect(responded.first.response!.status, 201);
      expect(responded.first.request.service, 'beneficios');
      expect(responded.last.error, isA<StateError>());
    });

    test('TramaRequest.copyWith e withoutBody', () {
      const request = TramaRequest(
        method: 'POST',
        path: '/a',
        query: {'q': '1'},
        body: {'v': 1},
      );
      final changed = request.copyWith(path: '/b');
      expect((changed.method, changed.path), ('POST', '/b'));
      expect(changed.query, {'q': '1'});
      expect(changed.body, {'v': 1});
      expect(request.withoutBody().body, isNull);
      expect(const TramaResponse(404).isSuccess, isFalse);
    });
  });

  group('pipeline de navegação', () {
    test('abre tela e rota, fecha, com resultados programados', () async {
      final navigator = FakeNavigator({'ns/detalhe': 'ok', '/perfil': 2});
      final pipeline = TramaRegistry<void>().freeze().navigation(navigator);
      expect(pipeline.isEmpty, !TramaTools.available);
      expect(
        await pipeline(Push(ScreenTarget(ScreenId.parse('ns/detalhe')))),
        'ok',
      );
      expect(
        await pipeline(const Push(RouteTarget('/perfil', arguments: 1))),
        2,
      );
      expect(await pipeline(const Pop('fim')), isNull);
      expect(navigator.requests, hasLength(3));
      expect(navigator.popped, ['fim']);
    });

    test('guarda de rota, reescrita de deep link, ordem e resultado', () async {
      final log = <String>[];
      final navigator = FakeNavigator({'ns/novo': 'novo'});
      final pipeline =
          (TramaRegistry<void>()
                ..navigationMiddleware(
                  NavigationMiddleware.of((request, next) async {
                    log.add('analytics');
                    return {'resultado': await next(request)};
                  }),
                )
                ..navigationMiddleware(
                  NavigationMiddleware.of((request, next) {
                    log.add('guarda');
                    if (request case Push(
                      target: RouteTarget(name: '/admin'),
                    )) {
                      return Future.value('bloqueado');
                    }
                    return next(request);
                  }),
                )
                ..navigationMiddleware(
                  NavigationMiddleware.of((request, next) {
                    log.add('reescreve');
                    return next(switch (request) {
                      Push(target: ScreenTarget(:final id))
                          when id.value == 'ns/velho' =>
                        request.copyWith(
                          target: ScreenTarget(ScreenId.parse('ns/novo')),
                        ),
                      _ => request,
                    });
                  }),
                ))
              .freeze()
              .navigation(navigator);
      expect(await pipeline(Push(ScreenTarget(ScreenId.parse('ns/velho')))), {
        'resultado': 'novo',
      });
      expect(await pipeline(const Push(RouteTarget('/admin'))), {
        'resultado': 'bloqueado',
      });
      expect(log, ['analytics', 'guarda', 'reescreve', 'analytics', 'guarda']);
      expect(navigator.requests.single, isA<Push>());
    });

    test('observadores veem Navigated com resultado e falha', () async {
      final recorder = RecordingObserver();
      final pipeline =
          (TramaRegistry<void>()
                ..observer(recorder)
                ..navigationMiddleware(
                  NavigationMiddleware.of(
                    (request, next) => request is Pop
                        ? throw StateError('não pode fechar')
                        : next(request),
                  ),
                ))
              .freeze()
              .navigation(FakeNavigator({'/a': 1}));
      await pipeline(const Push(RouteTarget('/a')));
      await expectLater(pipeline(const Pop()), throwsStateError);
      final navigated = recorder.of<Navigated>();
      expect(navigated.first.result, 1);
      expect(navigated.last.error, isA<StateError>());
    });
  });

  group('validadores', () {
    final document = TramaDocument.parse(_doc({'type': 'text', 'text': 'Olá'}));

    test('somam aos problemas do protocolo, na ordem', () {
      final registry = TramaRegistry<void>()
        ..use(coreFunctions)
        ..validator(_SemTextoFixo());
      final issues = registry.freeze().validate(document);
      expect(issues.map((i) => i.code), contains('fixed-text'));
      expect(issues.last.code, 'fixed-text');
      expect(
        tramaValidate(
          document,
          registry.catalog,
          validators: [_SemTextoFixo(), _SemTextoFixo()],
        ).where((i) => i.code == 'fixed-text'),
        hasLength(2),
      );
    });

    test('sem validador extra, igual ao tramaValidate', () {
      final snapshot = TramaRegistry<void>().freeze();
      expect(
        snapshot.validate(document).map((i) => i.code),
        tramaValidate(document, snapshot.catalog).map((i) => i.code),
      );
    });
  });

  group('FakeService', () {
    test('respostas em ordem, a última se repete, fallback próprio', () async {
      final service =
          FakeService(fallback: (request) => const TramaResponse(500))
            ..replyJson('get', '/a', 200, 1)
            ..replyJson('GET', '/a', 200, 2)
            ..answer('POST', '/eco', (r) => TramaResponse(200, body: r.body));
      Future<Object?> get() async =>
          (await service.send(const TramaRequest(method: 'GET', path: '/a')))
              .body;
      expect([await get(), await get(), await get()], [1, 2, 2]);
      expect(
        (await service.send(
          const TramaRequest(method: 'POST', path: '/eco', body: 'x'),
        )).body,
        'x',
      );
      expect(
        (await service.send(const TramaRequest(method: 'GET', path: '/nada')))
            .status,
        500,
      );
      expect(service.requests, hasLength(5));
    });
  });

  group('sessões filhas', () {
    test(
      'dispose do pai descarta as filhas e roda o on.dispose delas',
      () async {
        final events = <TramaEvent>[];
        final parent = TramaSession(
          document: TramaDocument.parse({
            'sdui': 1,
            'root': {'type': 'box'},
          }),
          onEvent: events.add,
        );
        final child = parent.child(
          TramaDocument.parse({
            'sdui': 1,
            'root': {'type': 'box'},
            'on': {
              'dispose': {'do': 'emit', 'name': 'filho.saiu'},
            },
          }),
          source: 'ns/parte',
        );
        final grandchild = child.child(
          TramaDocument.parse({
            'sdui': 1,
            'root': {'type': 'box'},
          }),
        );
        parent.dispose();
        await Future<void>.delayed(Duration.zero);
        expect(child.isDisposed, isTrue);
        expect(grandchild.isDisposed, isTrue);
        expect(events.single.name, 'filho.saiu');
      },
    );

    test('filha descartada antes sai da lista do pai', () {
      final parent = TramaSession(
        document: TramaDocument.parse({
          'sdui': 1,
          'root': {'type': 'box'},
        }),
      );
      final first = parent.child(parent.document);
      first.dispose();
      final second = parent.child(parent.document);
      parent.dispose();
      expect(second.isDisposed, isTrue);
      expect(parent.subscriptionCount, 0);
    });
  });
}
