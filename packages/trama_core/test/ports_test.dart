import 'dart:convert';

import 'package:test/test.dart';
import 'package:trama_core/renderer.dart';
import 'package:trama_core/testing.dart';

/// The key of every encrypted cache of these tests.
final _cacheKey = EncryptedStorage.newKey();

const _service = ServiceSpec('benefits');
const _other = ServiceSpec('cards');

final class _NoFixedText implements TramaValidator {
  @override
  List<TramaIssue> validate(TramaDocument document, TramaCatalog catalog) => [
    for (final node in document.root.children)
      if (node.props['text'] case TramaConstant(:final String value))
        TramaIssue('fixed-text', 'root', 'fixed text "$value"'),
  ];
}

final class _Reverses implements TramaCodec {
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
    test('JsonTramaCodec round trips in UTF-8', () {
      const codec = JsonTramaCodec();
      final bytes = codec.encode({'name': 'ação', 'n': 1});
      expect(utf8.decode(bytes), '{"name":"ação","n":1}');
      expect(codec.decode(bytes), {'name': 'ação', 'n': 1});
    });

    test('the registry uses JSON by default and accepts only one codec', () {
      final registry = TramaRegistry<void>();
      expect(registry.freeze().codec, isA<JsonTramaCodec>());
      final codec = _Reverses();
      registry.codec(codec);
      expect(registry.freeze().codec, same(codec));
      expect(() => registry.codec(_Reverses()), throwsStateError);
      registry.codec(const JsonTramaCodec(), override: true);
      expect(registry.freeze().codec, isA<JsonTramaCodec>());
    });
  });

  group('MemoryStorage', () {
    test('read, write, delete and keys by prefix', () async {
      final storage = MemoryStorage({
        'a/1': [1],
      });
      expect(await storage.read('a/1'), [1]);
      expect(await storage.read('nothing'), isNull);
      await storage.write('a/2', [2]);
      await storage.write('b/1', [3]);
      expect(await storage.keys(prefix: 'a/'), ['a/1', 'a/2']);
      expect(await storage.keys(), hasLength(3));
      await storage.delete('a/1');
      await storage.delete('nothing');
      expect(await storage.keys(prefix: 'a/'), ['a/2']);
    });

    test('keeps an immutable copy', () async {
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
      'manifest by namespace and file by hash on top of the storage',
      () async {
        final storage = MemoryStorage();
        final cache = StorageCache(storage, key: _cacheKey);
        const codec = JsonTramaCodec();
        await cache.writeManifest('example', codec.encode({'format': 1}));
        await cache.writeFile('abc', [1, 2, 3]);
        await cache.writeFile('def', [4]);
        expect(codec.decode((await cache.readManifest('example'))!), {
          'format': 1,
        });
        expect(await cache.readManifest('other'), isNull);
        expect(await cache.readFile('abc'), [1, 2, 3]);
        expect(await cache.files(), unorderedEquals(['abc', 'def']));
        await cache.deleteFile('abc');
        expect(await cache.readFile('abc'), isNull);
        expect(await cache.files(), ['def']);
        expect(
          storage.entries.keys,
          unorderedEquals([
            'trama.cache/manifest/example',
            'trama.cache/file/def',
          ]),
        );
      },
    );

    test('two caches with different prefixes do not mix', () async {
      final storage = MemoryStorage();
      final a = StorageCache(storage, key: _cacheKey, prefix: 'a/');
      final b = StorageCache(storage, key: _cacheKey, prefix: 'b/');
      await a.writeFile('h', [1]);
      expect(await b.readFile('h'), isNull);
      expect(await b.files(), isEmpty);
    });
  });

  group('MapSource', () {
    test('bytes, text and JSON; records the reads', () async {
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

    test('a nonexistent path throws SourceNotFound', () async {
      final source = MapSource(const {});
      await expectLater(
        source.read(const SourceRequest('nothing')),
        throwsA(isA<SourceNotFound>().having((e) => e.path, 'path', 'nothing')),
      );
    });
  });

  group('source pipeline', () {
    test(
      'order, metadata that reaches the source and a changed output',
      () async {
        final log = <String>[];
        final source = MapSource.text({'m.json': '{}', 'mirror/m.json': '[]'});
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
              log.add('mirror');
              return next(request.copyWith(path: 'mirror/${request.path}'));
            }),
          );
        final pipeline = registry.freeze().source(source);
        final response = await pipeline(const SourceRequest('m.json'));
        expect(utf8.decode(response.bytes), '[]');
        expect(response.metadata, {'from': 'cdn'});
        expect(log, ['cdn', 'mirror']);
        expect(source.reads.single.metadata, {'x-cdn': '1'});
        expect(source.reads.single.path, 'mirror/m.json');
      },
    );

    test('short circuit (mock), retry and exception', () async {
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
        plain(const SourceRequest('nothing')),
        throwsA(isA<SourceNotFound>()),
      );
    });
  });

  group('document pipeline', () {
    final bytes = const JsonTramaCodec().encode({
      'sdui': 1,
      'id': 'ns/a',
      'root': {'type': 'box'},
    });

    test(
      'without middleware it decodes with the codec of the registry',
      () async {
        final snapshot = TramaRegistry<void>().freeze();
        expect(snapshot.documents.isEmpty, isTrue);
        final document = await snapshot.documents(
          DocumentRequest('ns/a.json', bytes: bytes),
        );
        expect(document.id, 'ns/a');
        final inverted = (TramaRegistry<void>()..codec(_Reverses())).freeze();
        final other = await inverted.documents(
          DocumentRequest(
            'x',
            bytes: _Reverses().encode({
              'sdui': 1,
              'id': 'ns/b',
              'root': {'type': 'box'},
            }),
          ),
        );
        expect(other.id, 'ns/b');
      },
    );

    test(
      'changes bytes, injects migrated JSON and changes the document',
      () async {
        final log = <String>[];
        final snapshot =
            (TramaRegistry<void>()
                  ..documentMiddleware(
                    DocumentMiddleware.of((request, next) async {
                      log.add('signature');
                      final document = await next(request);
                      return document.id == 'ns/a' ? document : document;
                    }),
                  )
                  ..documentMiddleware(
                    DocumentMiddleware.of((request, next) {
                      log.add('decrypts');
                      return next(
                        request.withBytes(request.bytes.reversed.toList()),
                      );
                    }),
                  )
                  ..documentMiddleware(
                    DocumentMiddleware.of((request, next) {
                      log.add('migrates');
                      final json =
                          const JsonTramaCodec().decode(request.bytes)!
                              as Map<String, Object?>;
                      return next(
                        request.withJson({...json, 'id': 'ns/migrated'}),
                      );
                    }),
                  ))
                .freeze();
        final document = await snapshot.documents(
          DocumentRequest('a', bytes: bytes.reversed.toList()),
        );
        expect(document.id, 'ns/migrated');
        expect(log, ['signature', 'decrypts', 'migrates']);
      },
    );

    test('rejection by exception and an empty document', () async {
      final snapshot =
          (TramaRegistry<void>()..documentMiddleware(
                DocumentMiddleware.of(
                  (request, next) =>
                      throw const FormatException('invalid signature'),
                ),
              ))
              .freeze();
      await expectLater(
        snapshot.documents(DocumentRequest('a', bytes: bytes)),
        throwsFormatException,
      );
      await expectLater(
        TramaRegistry<void>().freeze().documents(
          DocumentRequest('empty', bytes: utf8.encode('null')),
        ),
        throwsA(isA<TramaFormatException>()),
      );
    });

    test('short circuit: a bundled document without decoding', () async {
      final fallback = TramaDocument.parse({
        'sdui': 1,
        'id': 'ns/default',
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

  group('service pipeline', () {
    test('without middleware or observer the service is the same (outside the '
        'tools, which observe in debug and profile)', () {
      final service = FakeService();
      final snapshot = (TramaRegistry<void>()..service(_service, service))
          .freeze();
      expect(
        snapshot.services['benefits'],
        TramaTools.available ? isNot(same(service)) : same(service),
      );
    });

    test(
      'globals outside, then those of the service; service filled in',
      () async {
        final log = <String>[];
        final benefits = FakeService()
          ..replyJson('GET', '/balance', 200, {'value': 1});
        final cards = FakeService();
        final snapshot =
            (TramaRegistry<void>()
                  ..service(_service, benefits)
                  ..service(_other, cards)
                  ..serviceMiddleware(
                    _header('x-token', 'abc', log),
                    service: 'benefits',
                  )
                  ..serviceMiddleware(_header('x-app', '1', log)))
                .freeze();
        final response = await snapshot.services['benefits']!.send(
          const TramaRequest(method: 'GET', path: '/balance'),
        );
        expect(response.body, {'value': 1});
        expect(log, ['x-app', 'x-token']);
        final sent = benefits.requests.single;
        expect(sent.service, 'benefits');
        expect(sent.headers, {'x-app': '1', 'x-token': 'abc'});
        await snapshot.services['cards']!.send(
          const TramaRequest(method: 'GET', path: '/x'),
        );
        expect(cards.requests.single.headers, {'x-app': '1'});
        expect(cards.requests.single.service, 'cards');
      },
    );

    test('retry with a token refresh and a changed output', () async {
      final service = FakeService()
        ..replyJson('GET', '/a', 401)
        ..replyJson('GET', '/a', 200, 'ok');
      final snapshot =
          (TramaRegistry<void>()
                ..service(_service, service)
                ..serviceMiddleware(
                  ServiceMiddleware.of((request, next) async {
                    final first = await next(request);
                    if (first.status != 401) return first;
                    final again = await next(
                      request.copyWith(headers: {'authorization': 'new'}),
                    );
                    return again.copyWith(headers: {'x-refreshed': 'sim'});
                  }),
                  service: 'benefits',
                ))
              .freeze();
      final response = await snapshot.services['benefits']!.send(
        const TramaRequest(method: 'GET', path: '/a'),
      );
      expect(response.status, 200);
      expect(response.isSuccess, isTrue);
      expect(response.headers, {'x-refreshed': 'sim'});
      expect(service.requests, hasLength(2));
      expect(service.requests.last.headers, {'authorization': 'new'});
    });

    test('mock by short circuit and a network exception', () async {
      final service = FakeService()
        ..fail('GET', '/network', StateError('no network'));
      final snapshot =
          (TramaRegistry<void>()
                ..service(_service, service)
                ..serviceMiddleware(
                  ServiceMiddleware.of(
                    (request, next) async => request.path == '/mock'
                        ? const TramaResponse(200, body: 'fake')
                        : next(request),
                  ),
                ))
              .freeze();
      final benefits = snapshot.services['benefits']!;
      expect(
        (await benefits.send(
          const TramaRequest(method: 'GET', path: '/mock'),
        )).body,
        'fake',
      );
      await expectLater(
        benefits.send(const TramaRequest(method: 'GET', path: '/network')),
        throwsStateError,
      );
      expect(
        (await benefits.send(
          const TramaRequest(method: 'GET', path: '/other'),
        )).status,
        404,
      );
      expect(service.requests.map((r) => r.path), ['/network', '/other']);
    });

    test('middleware for an unregistered service fails at freeze', () {
      final registry = TramaRegistry<void>()
        ..serviceMiddleware(_header('a', 'b'), service: 'ghost');
      expect(
        registry.freeze,
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('ghost'),
          ),
        ),
      );
    });

    test('observers see request and response, including the failure', () async {
      final recorder = RecordingObserver();
      final service = FakeService()
        ..replyJson('POST', '/a', 201)
        ..fail('GET', '/b', StateError('x'));
      final snapshot =
          (TramaRegistry<void>()
                ..service(_service, service)
                ..observer(recorder))
              .freeze();
      final benefits = snapshot.services['benefits']!;
      await benefits.send(
        const TramaRequest(method: 'POST', path: '/a', body: {'v': 1}),
      );
      await expectLater(
        benefits.send(const TramaRequest(method: 'GET', path: '/b')),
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
      expect(responded.first.request.service, 'benefits');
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

  group('navigation pipeline', () {
    test(
      'opens a screen and a route, closes, with programmed results',
      () async {
        final navigator = FakeNavigator({'ns/detail': 'ok', '/profile': 2});
        final pipeline = TramaRegistry<void>().freeze().navigation(navigator);
        expect(pipeline.isEmpty, !TramaTools.available);
        expect(
          await pipeline(Push(ScreenTarget(ScreenId.parse('ns/detail')))),
          'ok',
        );
        expect(
          await pipeline(const Push(RouteTarget('/profile', arguments: 1))),
          2,
        );
        expect(await pipeline(const Pop('end')), isNull);
        expect(navigator.requests, hasLength(3));
        expect(navigator.popped, ['end']);
      },
    );

    test('route guard, deep link rewrite, order and result', () async {
      final log = <String>[];
      final navigator = FakeNavigator({'ns/novo': 'new'});
      final pipeline =
          (TramaRegistry<void>()
                ..navigationMiddleware(
                  NavigationMiddleware.of((request, next) async {
                    log.add('analytics');
                    return {'result': await next(request)};
                  }),
                )
                ..navigationMiddleware(
                  NavigationMiddleware.of((request, next) {
                    log.add('guard');
                    if (request case Push(
                      target: RouteTarget(name: '/admin'),
                    )) {
                      return Future.value('blocked');
                    }
                    return next(request);
                  }),
                )
                ..navigationMiddleware(
                  NavigationMiddleware.of((request, next) {
                    log.add('rewrites');
                    return next(switch (request) {
                      Push(target: ScreenTarget(:final id))
                          when id.value == 'ns/old' =>
                        request.copyWith(
                          target: ScreenTarget(ScreenId.parse('ns/novo')),
                        ),
                      _ => request,
                    });
                  }),
                ))
              .freeze()
              .navigation(navigator);
      expect(await pipeline(Push(ScreenTarget(ScreenId.parse('ns/old')))), {
        'result': 'new',
      });
      expect(await pipeline(const Push(RouteTarget('/admin'))), {
        'result': 'blocked',
      });
      expect(log, ['analytics', 'guard', 'rewrites', 'analytics', 'guard']);
      expect(navigator.requests.single, isA<Push>());
    });

    test('observers see Navigated with result and failure', () async {
      final recorder = RecordingObserver();
      final pipeline =
          (TramaRegistry<void>()
                ..observer(recorder)
                ..navigationMiddleware(
                  NavigationMiddleware.of(
                    (request, next) => request is Pop
                        ? throw StateError('cannot close')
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

  group('validators', () {
    final document = TramaDocument.parse(
      _doc({'type': 'text', 'text': 'Hello'}),
    );

    test('add to the protocol issues, in order', () {
      final registry = TramaRegistry<void>()
        ..use(coreFunctions)
        ..validator(_NoFixedText());
      final issues = registry.freeze().validate(document);
      expect(issues.map((i) => i.code), contains('fixed-text'));
      expect(issues.last.code, 'fixed-text');
      expect(
        tramaValidate(
          document,
          registry.catalog,
          validators: [_NoFixedText(), _NoFixedText()],
        ).where((i) => i.code == 'fixed-text'),
        hasLength(2),
      );
    });

    test('without an extra validator, the same as tramaValidate', () {
      final snapshot = TramaRegistry<void>().freeze();
      expect(
        snapshot.validate(document).map((i) => i.code),
        tramaValidate(document, snapshot.catalog).map((i) => i.code),
      );
    });
  });

  group('FakeService', () {
    test('answers in order, the last one repeats, own fallback', () async {
      final service =
          FakeService(fallback: (request) => const TramaResponse(500))
            ..replyJson('get', '/a', 200, 1)
            ..replyJson('GET', '/a', 200, 2)
            ..answer('POST', '/echo', (r) => TramaResponse(200, body: r.body));
      Future<Object?> get() async =>
          (await service.send(const TramaRequest(method: 'GET', path: '/a')))
              .body;
      expect([await get(), await get(), await get()], [1, 2, 2]);
      expect(
        (await service.send(
          const TramaRequest(method: 'POST', path: '/echo', body: 'x'),
        )).body,
        'x',
      );
      expect(
        (await service.send(
          const TramaRequest(method: 'GET', path: '/nothing'),
        )).status,
        500,
      );
      expect(service.requests, hasLength(5));
    });
  });

  group('child sessions', () {
    test(
      'dispose of the parent disposes the children and runs their on.dispose',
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
              'dispose': {'do': 'emit', 'name': 'child.left'},
            },
          }),
          source: 'ns/part',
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
        expect(events.single.name, 'child.left');
      },
    );

    test('a child disposed earlier leaves the list of its parent', () {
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
