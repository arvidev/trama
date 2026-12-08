import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:trama_core/io.dart';
import 'package:trama_core/trama.dart';

/// The key of every encrypted cache of these tests.
final _cacheKey = EncryptedStorage.newKey();

void main() {
  group('FileStorage', () {
    late Directory temp;
    late FileStorage storage;

    setUp(() async {
      temp = await Directory.systemTemp.createTemp('trama_file_storage_');
      storage = FileStorage(Directory('${temp.path}/store'));
    });

    tearDown(() async {
      if (temp.existsSync()) await temp.delete(recursive: true);
    });

    test(
      'read returns null and keys returns empty for missing directory',
      () async {
        expect(await storage.read('missing'), isNull);
        expect(await storage.keys(), isEmpty);
        await storage.delete('missing');
      },
    );

    test(
      'write, read, overwrite, keys and delete work with special keys',
      () async {
        const keys = [
          'trama.cache/manifest/shop',
          'trama.cache/file/abc123',
          '.',
          '..',
          'space & unicode/ação:1',
        ];
        for (var i = 0; i < keys.length; i++) {
          await storage.write(keys[i], utf8.encode('value-$i'));
        }

        for (var i = 0; i < keys.length; i++) {
          expect(utf8.decode((await storage.read(keys[i]))!), 'value-$i');
        }

        await storage.write(keys.first, utf8.encode('updated'));
        expect(utf8.decode((await storage.read(keys.first))!), 'updated');

        expect(await storage.keys(), [...keys]..sort());
        expect(await storage.keys(prefix: 'trama.cache/'), [
          'trama.cache/file/abc123',
          'trama.cache/manifest/shop',
        ]);

        await storage.delete(keys.first);
        expect(await storage.read(keys.first), isNull);
        expect(await storage.keys(prefix: 'trama.cache/'), [
          'trama.cache/file/abc123',
        ]);
      },
    );

    test('integrates cleanly with StorageCache', () async {
      final cache = StorageCache(storage, key: _cacheKey);
      await cache.writeManifest('shop', utf8.encode('{"namespace":"shop"}'));
      await cache.writeFile('deadbeef', utf8.encode('{"sdui":1}'));

      expect(
        utf8.decode((await cache.readManifest('shop'))!),
        '{"namespace":"shop"}',
      );
      expect(await cache.files(), ['deadbeef']);
      await cache.deleteFile('deadbeef');
      expect(await cache.files(), isEmpty);
    });
  });

  group('HttpTramaSource', () {
    late HttpServer server;
    late Uri base;
    var manifestHits = 0;
    String? lastHeader;

    setUp(() async {
      manifestHits = 0;
      lastHeader = null;
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      base = Uri.parse('http://${server.address.host}:${server.port}/trama');
      server.listen((request) async {
        lastHeader = request.headers.value('x-custom');
        switch (request.uri.path) {
          case '/trama/shop/manifest.json':
            manifestHits++;
            if (request.headers.value(HttpHeaders.ifNoneMatchHeader) ==
                '"v1"') {
              request.response
                ..statusCode = HttpStatus.notModified
                ..headers.set(HttpHeaders.etagHeader, '"v1"');
              await request.response.close();
              return;
            }
            request.response
              ..statusCode = HttpStatus.ok
              ..headers.set(HttpHeaders.etagHeader, '"v1"')
              ..headers.contentType = ContentType.json
              ..write('{"version":1}');
            await request.response.close();
          case '/trama/shop/error.json':
            request.response.statusCode = HttpStatus.internalServerError;
            await request.response.close();
          case '/trama/shop/slow.json':
            await Future<void>.delayed(const Duration(milliseconds: 250));
            request.response
              ..statusCode = HttpStatus.ok
              ..write('{}');
            await request.response.close();
          default:
            request.response.statusCode = HttpStatus.notFound;
            await request.response.close();
        }
      });
    });

    tearDown(() async {
      await server.close(force: true);
    });

    test('reads bytes, sends headers and reuses body on 304 ETag', () async {
      final source = HttpTramaSource(base, headers: const {'x-custom': 'one'});
      addTearDown(source.close);

      final first = await source.read(
        const SourceRequest('shop/manifest.json'),
      );
      expect(utf8.decode(first.bytes), '{"version":1}');
      expect(first.metadata['etag'], '"v1"');
      expect(lastHeader, 'one');
      expect(manifestHits, 1);

      final second = await source.read(
        const SourceRequest(
          'shop/manifest.json',
          metadata: {'x-custom': 'two'},
        ),
      );
      expect(utf8.decode(second.bytes), '{"version":1}');
      expect(second.metadata['cached'], 'true');
      expect(lastHeader, 'two');
      expect(manifestHits, 2);
    });

    test('maps 404 to SourceNotFound and 500 to HttpException', () async {
      final source = HttpTramaSource(base);
      addTearDown(source.close);

      await expectLater(
        source.read(const SourceRequest('shop/missing.json')),
        throwsA(isA<SourceNotFound>()),
      );
      await expectLater(
        source.read(const SourceRequest('shop/error.json')),
        throwsA(isA<HttpException>()),
      );
    });

    test('enforces request timeout', () async {
      final source = HttpTramaSource(
        base,
        timeout: const Duration(milliseconds: 40),
      );
      addTearDown(() => source.close(force: true));

      await expectLater(
        source.read(const SourceRequest('shop/slow.json')),
        throwsA(isA<TimeoutException>()),
      );
    });
  });

  group('HttpTramaService', () {
    late HttpServer server;
    late Uri base;

    setUp(() async {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      base = Uri.parse('http://${server.address.host}:${server.port}/api/v1');
      server.listen((request) async {
        final rawBody = await utf8.decoder.bind(request).join();
        switch (request.uri.path) {
          case '/api/v1/orders':
            request.response
              ..statusCode = request.method == 'POST'
                  ? HttpStatus.created
                  : HttpStatus.ok
              ..headers.contentType = ContentType.json
              ..write(
                jsonEncode({
                  'method': request.method,
                  'query': request.uri.queryParameters,
                  'auth': request.headers.value('authorization'),
                  'body': rawBody.isEmpty ? null : jsonDecode(rawBody),
                }),
              );
            await request.response.close();
          case '/api/v1/empty':
            request.response.statusCode = HttpStatus.noContent;
            await request.response.close();
          case '/api/v1/text':
            request.response
              ..statusCode = HttpStatus.ok
              ..headers.contentType = ContentType.text
              ..write('plain ok');
            await request.response.close();
          case '/api/v1/fail':
            request.response
              ..statusCode = HttpStatus.serviceUnavailable
              ..headers.contentType = ContentType.json
              ..write('{"error":"down"}');
            await request.response.close();
          case '/api/v1/slow':
            await Future<void>.delayed(const Duration(seconds: 2));
            try {
              request.response
                ..statusCode = HttpStatus.ok
                ..write('{}');
              await request.response.close();
            } catch (_) {
              // Client aborted as expected.
            }
          default:
            request.response.statusCode = HttpStatus.notFound;
            await request.response.close();
        }
      });
    });

    tearDown(() async {
      await server.close(force: true);
    });

    test('sends GET/POST with query, headers and JSON body', () async {
      final service = HttpTramaService(
        base,
        headers: const {'authorization': 'Bearer default'},
      );
      addTearDown(service.close);

      final getRes = await service.send(
        const TramaRequest(
          method: 'GET',
          path: '/orders',
          query: {'page': '2'},
        ),
      );
      expect(getRes.status, 200);
      expect(getRes.body, {
        'method': 'GET',
        'query': {'page': '2'},
        'auth': 'Bearer default',
        'body': null,
      });

      final postRes = await service.send(
        const TramaRequest(
          method: 'POST',
          path: '/orders',
          headers: {'authorization': 'Bearer override'},
          body: {'sku': 'coffee', 'qty': 2},
        ),
      );
      expect(postRes.status, 201);
      // `authorization` of the app is protected: the request cannot
      // replace it (see io_security_test.dart).
      expect((postRes.body! as Map)['auth'], 'Bearer default');
      expect((postRes.body! as Map)['body'], {'sku': 'coffee', 'qty': 2});
    });

    test('handles 204 empty, plain text and non-2xx responses', () async {
      final service = HttpTramaService(base);
      addTearDown(service.close);

      final empty = await service.send(
        const TramaRequest(method: 'DELETE', path: '/empty'),
      );
      expect(empty.status, 204);
      expect(empty.body, isNull);

      final text = await service.send(
        const TramaRequest(method: 'GET', path: '/text'),
      );
      expect(text.status, 200);
      expect(text.body, 'plain ok');

      final fail = await service.send(
        const TramaRequest(method: 'GET', path: '/fail'),
      );
      expect(fail.status, 503);
      expect(fail.isSuccess, isFalse);
      expect(fail.body, {'error': 'down'});
    });

    test('aborts in-flight request when CancelSignal fires', () async {
      final service = HttpTramaService(base);
      addTearDown(() => service.close(force: true));

      final token = CancelToken();
      final stopwatch = Stopwatch()..start();
      final future = service.send(
        TramaRequest(
          method: 'GET',
          path: '/slow',
          cancellation: token,
        ),
      );
      Future<void>.delayed(const Duration(milliseconds: 50), token.cancel);

      await expectLater(future, throwsA(isA<Object>()));
      expect(stopwatch.elapsedMilliseconds, lessThan(1000));
    });

    test('rejects an already-cancelled request immediately', () async {
      final service = HttpTramaService(base);
      addTearDown(service.close);

      final token = CancelToken()..cancel();
      await expectLater(
        service.send(
          TramaRequest(
            method: 'GET',
            path: '/orders',
            cancellation: token,
          ),
        ),
        throwsA(isA<HttpException>()),
      );
    });
  });
}
