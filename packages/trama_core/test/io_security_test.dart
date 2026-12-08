import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:trama_core/io.dart';
import 'package:trama_core/trama.dart';

/// A server on the loopback that answers each path with [handle].
Future<HttpServer> _serve(
  Future<void> Function(HttpRequest request) handle,
) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  server.listen(handle);
  addTearDown(() => server.close(force: true));
  return server;
}

Uri _base(HttpServer server, String path) =>
    Uri.parse('http://${server.address.host}:${server.port}$path');

void main() {
  group('HttpTramaSource', () {
    test('refuses a path that leaves the base before any request', () async {
      var hits = 0;
      final server = await _serve((request) async {
        hits++;
        request.response.write('{}');
        await request.response.close();
      });
      final source = HttpTramaSource(_base(server, '/trama'));
      addTearDown(source.close);

      for (final path in [
        '../secret.json',
        'shop/../../secret.json',
        'shop/%2e%2e/%2E%2E/secret.json',
        r'shop\..\secret.json',
        '//evil.example/x.json',
        'https://evil.example/x.json',
        'shop/manifest.json?x=1',
        'shop/manifest.json#x',
      ]) {
        await expectLater(
          source.read(SourceRequest(path)),
          throwsA(
            isA<HttpException>().having(
              (e) => e.message,
              'message',
              contains('refused to read'),
            ),
          ),
          reason: path,
        );
      }
      expect(hits, 0);

      final ok = await source.read(const SourceRequest('/shop/manifest.json'));
      expect(utf8.decode(ok.bytes), '{}');
      expect(hits, 1);
    });

    test('fails a body over maxResponseBytes, by Content-Length or while '
        'streaming', () async {
      final server = await _serve((request) async {
        switch (request.uri.path) {
          case '/t/declared.json':
            request.response
              ..contentLength = 2048
              ..add(List.filled(2048, 0x20));
          case '/t/chunked.json':
            // No Content-Length: the size is only known while reading.
            request.response.headers.chunkedTransferEncoding = true;
            for (var i = 0; i < 8; i++) {
              request.response.add(List.filled(512, 0x20));
              await request.response.flush();
            }
          case '/t/small.json':
            request.response.write('{"ok":true}');
        }
        try {
          await request.response.close();
        } on Object {
          // The client dropped the connection, as expected.
        }
      });
      final source = HttpTramaSource(
        _base(server, '/t'),
        maxResponseBytes: 1024,
      );
      addTearDown(() => source.close(force: true));

      for (final path in ['declared.json', 'chunked.json']) {
        await expectLater(
          source.read(SourceRequest(path)),
          throwsA(
            isA<HttpException>().having(
              (e) => e.message,
              'message',
              contains('maxResponseBytes'),
            ),
          ),
          reason: path,
        );
      }
      final small = await source.read(const SourceRequest('small.json'));
      expect(utf8.decode(small.bytes), '{"ok":true}');
      expect(HttpTramaSource.defaultMaxResponseBytes, 4 * 1024 * 1024);
      expect(
        HttpTramaSource(Uri.parse('https://cdn')).maxResponseBytes,
        HttpTramaSource.defaultMaxResponseBytes,
      );
    });

    test('follows a same-origin redirect and refuses another origin, too '
        'many hops and a redirect without Location', () async {
      final other = await _serve((request) async {
        request.response.write('{"from":"other"}');
        await request.response.close();
      });
      final seen = <String, String?>{};
      final server = await _serve((request) async {
        seen[request.uri.path] = request.headers.value('authorization');
        final response = request.response;
        switch (request.uri.path) {
          case '/t/moved.json':
            await response.redirect(Uri.parse('/t/real.json'));
            return;
          case '/t/away.json':
            await response.redirect(_base(other, '/x.json'));
            return;
          case '/t/loop1.json':
            await response.redirect(Uri.parse('/t/loop2.json'));
            return;
          case '/t/loop2.json':
            await response.redirect(Uri.parse('/t/loop3.json'));
            return;
          case '/t/loop3.json':
            await response.redirect(Uri.parse('/t/real.json'));
            return;
          case '/t/nowhere.json':
            response.statusCode = HttpStatus.found;
          case '/t/real.json':
            response.write('{"from":"real"}');
        }
        await response.close();
      });
      final base = _base(server, '/t');
      final source = HttpTramaSource(
        base,
        headers: const {'authorization': 'Bearer t'},
        maxRedirects: 2,
      );
      addTearDown(source.close);

      final moved = await source.read(const SourceRequest('moved.json'));
      expect(utf8.decode(moved.bytes), '{"from":"real"}');
      expect(seen['/t/real.json'], 'Bearer t');

      Matcher refused(String reason) => throwsA(
        isA<HttpException>().having(
          (e) => e.message,
          'message',
          contains(reason),
        ),
      );
      await expectLater(
        source.read(const SourceRequest('away.json')),
        refused('another origin'),
      );
      await expectLater(
        source.read(const SourceRequest('loop1.json')),
        refused('maxRedirects'),
      );
      await expectLater(
        source.read(const SourceRequest('nowhere.json')),
        refused('no Location'),
      );

      final none = HttpTramaSource(base, maxRedirects: 0);
      addTearDown(none.close);
      await expectLater(
        none.read(const SourceRequest('moved.json')),
        refused('maxRedirects'),
      );
    });

    test('allowCrossOriginRedirects follows another origin without the '
        'credentials', () async {
      String? auth = 'unset';
      String? custom;
      final other = await _serve((request) async {
        auth = request.headers.value('authorization');
        custom = request.headers.value('x-custom');
        request.response.write('{"from":"other"}');
        await request.response.close();
      });
      final server = await _serve((request) async {
        await request.response.redirect(_base(other, '/x.json'));
      });
      final source = HttpTramaSource(
        _base(server, '/t'),
        headers: const {'authorization': 'Bearer t', 'x-custom': 'one'},
        allowCrossOriginRedirects: true,
      );
      addTearDown(source.close);

      final response = await source.read(
        const SourceRequest('away.json', metadata: {'cookie': 'sid=1'}),
      );
      expect(utf8.decode(response.bytes), '{"from":"other"}');
      expect(auth, isNull);
      expect(custom, 'one');
    });

    test('clearEtags forgets the validators kept in memory', () async {
      final validators = <String?>[];
      final server = await _serve((request) async {
        final sent = request.headers.value(HttpHeaders.ifNoneMatchHeader);
        validators.add(sent);
        if (sent == '"v1"') {
          request.response.statusCode = HttpStatus.notModified;
        } else {
          request.response
            ..headers.set(HttpHeaders.etagHeader, '"v1"')
            ..write('{"user":"a"}');
        }
        await request.response.close();
      });
      final source = HttpTramaSource(_base(server, '/t'));
      addTearDown(source.close);

      await source.read(const SourceRequest('shop/manifest.json'));
      final again = await source.read(
        const SourceRequest('shop/manifest.json'),
      );
      expect(again.notModified, isTrue);

      source.clearEtags();
      final fresh = await source.read(
        const SourceRequest('shop/manifest.json'),
      );
      expect(fresh.notModified, isFalse);
      expect(utf8.decode(fresh.bytes), '{"user":"a"}');
      expect(validators, [null, '"v1"', null]);
    });
  });

  group('HttpTramaService', () {
    late Uri base;
    final received = <String, String?>{};

    setUp(() async {
      received.clear();
      final server = await _serve((request) async {
        await request.drain<void>();
        for (final name in ['authorization', 'cookie', 'x-trace']) {
          received[name] = request.headers.value(name);
        }
        final response = request.response;
        switch (request.uri.path) {
          case '/api/login':
            response.headers
              ..contentType = ContentType.json
              ..set('set-cookie', 'sid=secret; HttpOnly')
              ..set('x-request-id', 'r1');
            response.write('{"ok":true}');
          case '/api/big':
            response.headers.contentType = ContentType.json;
            response.write('[${List.filled(600, '1').join(',')}]');
          default:
            response.write('{}');
        }
        try {
          await response.close();
        } on Object {
          // The client dropped the connection, as expected.
        }
      });
      base = _base(server, '/api');
    });

    test('a request does not replace a protected default header', () async {
      final service = HttpTramaService(
        base,
        headers: const {'Authorization': 'Bearer app', 'cookie': 'sid=app'},
      );
      addTearDown(service.close);

      await service.send(
        const TramaRequest(
          method: 'GET',
          path: '/me',
          headers: {
            'authorization': 'Bearer screen',
            'COOKIE': 'sid=screen',
            'x-trace': 't1',
          },
        ),
      );
      expect(received['authorization'], 'Bearer app');
      expect(received['cookie'], 'sid=app');
      expect(received['x-trace'], 't1');
    });

    test('a request may send a protected header the app did not set', () async {
      final service = HttpTramaService(base);
      addTearDown(service.close);

      await service.send(
        const TramaRequest(
          method: 'GET',
          path: '/me',
          headers: {'authorization': 'Bearer screen'},
        ),
      );
      expect(received['authorization'], 'Bearer screen');
    });

    test('protectedHeaders: const {} lets the request override', () async {
      final service = HttpTramaService(
        base,
        headers: const {'authorization': 'Bearer app'},
        protectedHeaders: const {},
      );
      addTearDown(service.close);

      await service.send(
        const TramaRequest(
          method: 'GET',
          path: '/me',
          headers: {'authorization': 'Bearer screen'},
        ),
      );
      expect(received['authorization'], 'Bearer screen');
      expect(
        HttpTramaService.defaultProtectedHeaders,
        {'authorization', 'cookie', 'proxy-authorization'},
      );
    });

    test(
      'set-cookie stays out of the response unless forwardSetCookie',
      () async {
        final service = HttpTramaService(base);
        addTearDown(service.close);
        final hidden = await service.send(
          const TramaRequest(method: 'POST', path: '/login'),
        );
        expect(hidden.headers.containsKey('set-cookie'), isFalse);
        expect(hidden.headers['x-request-id'], 'r1');

        final forwarding = HttpTramaService(base, forwardSetCookie: true);
        addTearDown(forwarding.close);
        final shown = await forwarding.send(
          const TramaRequest(method: 'POST', path: '/login'),
        );
        expect(shown.headers['set-cookie'], 'sid=secret; HttpOnly');
      },
    );

    test('fails a body over maxResponseBytes', () async {
      final service = HttpTramaService(base, maxResponseBytes: 256);
      addTearDown(() => service.close(force: true));

      await expectLater(
        service.send(const TramaRequest(method: 'GET', path: '/big')),
        throwsA(
          isA<HttpException>().having(
            (e) => e.message,
            'message',
            contains('maxResponseBytes'),
          ),
        ),
      );
      final ok = await service.send(
        const TramaRequest(method: 'GET', path: '/login'),
      );
      expect(ok.body, {'ok': true});
      expect(HttpTramaService.defaultMaxResponseBytes, 8 * 1024 * 1024);
    });
  });
}
