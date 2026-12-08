import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:trama_core/export.dart' show sha256;
import 'package:trama_core/io.dart';
import 'package:trama_core/testing.dart';
import 'package:trama_core/trama.dart';

/// A source that answers `401` unless the request carries one of [valid].
final class _Server implements TramaSource {
  _Server(this.valid, {this.header = 'authorization'});

  Set<String> valid;
  final String header;
  final List<SourceRequest> reads = [];

  @override
  Future<SourceResponse> read(SourceRequest request) async {
    reads.add(request);
    if (!valid.contains(request.metadata[header])) {
      throw SourceUnauthorized(request.path);
    }
    return SourceResponse(utf8.encode('ok ${request.path}'));
  }
}

/// Hands out tokens and counts the refreshes.
final class _Tokens {
  _Tokens(this.current);

  String? current;
  int refreshes = 0;
  int asked = 0;

  String? token() {
    asked++;
    return current;
  }

  Future<void> refresh() async {
    refreshes++;
    await Future<void>.delayed(Duration.zero);
    current = 'fresh-$refreshes';
  }
}

final _capabilities = TramaRegistry<Object?>().freeze().capabilities;

void main() {
  group('BearerAuthSource', () {
    test('adds the token of the provider to every read', () async {
      final server = _Server({'Bearer t1'});
      final tokens = _Tokens('t1');
      final source = BearerAuthSource(server, token: tokens.token);

      await source.read(const SourceRequest('shop/manifest.json'));
      await source.read(const SourceRequest('shop/files/home.0.json'));
      expect(server.reads.map((r) => r.metadata['authorization']), [
        'Bearer t1',
        'Bearer t1',
      ]);
      expect(tokens.asked, 2);
    });

    test('keeps the other metadata and replaces a stale authorization in '
        'any case', () async {
      final server = _Server({'Bearer t1'});
      final source = BearerAuthSource(server, token: () async => 't1');
      await source.read(
        const SourceRequest(
          'shop/manifest.json',
          metadata: {'if-none-match': '"m1"', 'Authorization': 'Bearer old'},
        ),
      );
      expect(server.reads.single.metadata, {
        'if-none-match': '"m1"',
        'authorization': 'Bearer t1',
      });
    });

    test('without a token, sends no header', () async {
      final server = _Server({});
      for (final token in [null, '']) {
        final source = BearerAuthSource(server, token: () => token);
        await expectLater(
          source.read(const SourceRequest('a')),
          throwsA(isA<SourceUnauthorized>()),
        );
      }
      expect(
        server.reads.map((r) => r.metadata),
        everyElement(isNot(contains('authorization'))),
      );
    });

    test('custom header name and scheme', () async {
      final server = _Server({'Token abc'}, header: 'x-api-auth');
      final source = BearerAuthSource(
        server,
        token: () => 'abc',
        header: 'x-api-auth',
        scheme: 'Token',
      );
      await source.read(const SourceRequest('a'));
      expect(server.reads.single.metadata, {'x-api-auth': 'Token abc'});

      final bare = _Server({'abc'});
      await BearerAuthSource(
        bare,
        token: () => 'abc',
        scheme: '',
      ).read(const SourceRequest('a'));
      expect(bare.reads.single.metadata, {'authorization': 'abc'});
    });

    test('a 401 refreshes once and retries once with the new token', () async {
      final server = _Server({'Bearer fresh-1'});
      final tokens = _Tokens('expired');
      final source = BearerAuthSource(
        server,
        token: tokens.token,
        onUnauthorized: tokens.refresh,
      );
      final response = await source.read(const SourceRequest('a'));
      expect(utf8.decode(response.bytes), 'ok a');
      expect(tokens.refreshes, 1);
      expect(server.reads.map((r) => r.metadata['authorization']), [
        'Bearer expired',
        'Bearer fresh-1',
      ]);
    });

    test('a second 401 surfaces as the error of the read', () async {
      final server = _Server({});
      final tokens = _Tokens('expired');
      final source = BearerAuthSource(
        server,
        token: tokens.token,
        onUnauthorized: tokens.refresh,
      );
      await expectLater(
        source.read(const SourceRequest('a')),
        throwsA(
          isA<SourceUnauthorized>().having((e) => e.path, 'path', 'a'),
        ),
      );
      expect(tokens.refreshes, 1);
      expect(server.reads, hasLength(2));
    });

    test('without onUnauthorized, asks the provider again and retries '
        'once', () async {
      final server = _Server({'Bearer t2'});
      final tokens = ['t1', 't2'];
      final source = BearerAuthSource(server, token: () => tokens.removeAt(0));
      await source.read(const SourceRequest('a'));
      expect(server.reads, hasLength(2));
    });

    test('a refresh that throws fails the read with the 401', () async {
      final server = _Server({});
      final source = BearerAuthSource(
        server,
        token: () => 't1',
        onUnauthorized: () => throw StateError('signed out'),
      );
      await expectLater(
        source.read(const SourceRequest('a')),
        throwsA(isA<SourceUnauthorized>()),
      );
      expect(server.reads, hasLength(1));
    });

    test('other errors pass through without a refresh', () async {
      final tokens = _Tokens('t1');
      final source = BearerAuthSource(
        MapSource(const {}),
        token: tokens.token,
        onUnauthorized: tokens.refresh,
      );
      await expectLater(
        source.read(const SourceRequest('missing')),
        throwsA(isA<SourceNotFound>()),
      );
      expect(tokens.refreshes, 0);
    });

    test('isUnauthorized recognizes the errors of other sources', () async {
      var calls = 0;
      final source = BearerAuthSource(
        _Throwing(() => calls++ == 0 ? const _Status(401) : null),
        token: () => 't1',
        isUnauthorized: (error) => error is _Status && error.code == 401,
      );
      await source.read(const SourceRequest('a'));
      expect(calls, 2);
    });

    test('concurrent 401s share one refresh', () async {
      final server = _Server({'Bearer fresh-1'});
      final tokens = _Tokens('expired');
      final source = BearerAuthSource(
        server,
        token: tokens.token,
        onUnauthorized: tokens.refresh,
      );
      await Future.wait([
        for (var i = 0; i < 3; i++) source.read(SourceRequest('f$i')),
      ]);
      expect(tokens.refreshes, 1);
    });

    test('composes with CapabilitiesHeader in either order', () async {
      final server = _Server({'Bearer t1'});
      final inner = BearerAuthSource(
        CapabilitiesHeader(server, _capabilities),
        token: () => 't1',
      );
      final outer = CapabilitiesHeader(
        BearerAuthSource(server, token: () => 't1'),
        _capabilities,
      );
      for (final source in [inner, outer]) {
        server.reads.clear();
        await source.read(const SourceRequest('shop/manifest.json'));
        expect(server.reads.single.metadata, {
          'authorization': 'Bearer t1',
          CapabilitiesHeader.defaultHeader: _capabilities.hash,
        });
      }
    });
  });

  group('BearerAuthSource over HttpTramaSource', () {
    late HttpServer server;
    late HttpTramaSource http;
    final seen = <String?>[];
    var valid = 'fresh';

    setUp(() async {
      seen.clear();
      valid = 'fresh';
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        final auth = request.headers.value('authorization');
        seen.add(auth);
        if (auth != 'Bearer $valid') {
          request.response.statusCode = HttpStatus.unauthorized;
        } else {
          request.response
            ..statusCode = HttpStatus.ok
            ..headers.set('etag', '"e1"')
            ..add(utf8.encode('{"ok":true}'));
        }
        await request.response.close();
      });
      http = HttpTramaSource(
        Uri.parse('http://127.0.0.1:${server.port}/trama/'),
      );
    });

    tearDown(() async {
      http.close(force: true);
      await server.close(force: true);
    });

    test('maps 401 to SourceUnauthorized without the token', () async {
      Object? error;
      try {
        await http.read(
          const SourceRequest(
            'shop/manifest.json',
            metadata: {'authorization': 'Bearer secret-token'},
          ),
        );
      } catch (e) {
        error = e;
      }
      expect(error, isA<SourceUnauthorized>());
      expect('$error', isNot(contains('secret-token')));
      expect('$error', contains('401'));
    });

    test('refreshes on a 401 and sends the header to the server', () async {
      var token = 'stale-token';
      final source = BearerAuthSource(
        http,
        token: () => token,
        onUnauthorized: () => token = 'fresh',
      );
      final response = await source.read(
        const SourceRequest('shop/manifest.json'),
      );
      expect(utf8.decode(response.bytes), '{"ok":true}');
      expect(seen, ['Bearer stale-token', 'Bearer fresh']);
      // The response metadata (what a cache may keep) has no token.
      expect(response.metadata.values.join(' '), isNot(contains('fresh')));
    });

    test('the repository surfaces a second 401 as a failed attempt, and the '
        'token reaches no observer, error or cache', () async {
      valid = 'never';
      final observer = RecordingObserver();
      final registry = (TramaRegistry<Object?>()..observer(observer)).freeze();
      final storage = MemoryStorage();
      final bundledHome = utf8.encode(
        jsonEncode({
          'sdui': 1,
          'id': 'shop/home',
          'state': <String, Object?>{},
          'root': {'type': 'text', 'text': 'bundled'},
        }),
      );
      final hash = sha256(bundledHome);
      final bundled = MapSource({
        'shop/manifest.json': utf8.encode(
          jsonEncode({
            'manifest': 1,
            'namespace': 'shop',
            'package': 'shop_screens',
            'screens': [
              {
                'candidates': [
                  {
                    'bytes': bundledHome.length,
                    'file': 'files/home.0.json',
                    'hash': hash,
                    'requires': {
                      'actions': <String, Object?>{},
                      'components': <String, Object?>{},
                      'expr': 1,
                      'functions': <String, Object?>{},
                      'sdui': 1,
                      'services': <String, Object?>{},
                    },
                  },
                ],
                'id': 'shop/home',
                'source': 'lib/shop/home.dart',
              },
            ],
          }),
        ),
        'shop/files/home.0.json': bundledHome,
      });
      var refreshes = 0;
      final repository = TramaRepository(
        registry: registry,
        remote: BearerAuthSource(
          http,
          token: () => 'token-$refreshes-secret',
          onUnauthorized: () => refreshes++,
        ),
        bundled: bundled,
        cache: StorageCache(storage, key: EncryptedStorage.newKey()),
      );
      final loaded = await repository.load(ScreenId.parse('shop/home'));
      expect(loaded.origin, ScreenOrigin.bundled);
      expect(refreshes, 1);
      expect(seen, ['Bearer token-0-secret', 'Bearer token-1-secret']);
      final remote = loaded.attempts.firstWhere(
        (a) => a.origin == ScreenOrigin.remote,
      );
      expect(remote.error, isA<SourceUnauthorized>());

      final everything = [
        for (final event in observer.events) '$event',
        for (final attempt in loaded.attempts) '$attempt',
        for (final value in storage.entries.values)
          utf8.decode(value, allowMalformed: true),
        ...storage.entries.keys,
      ].join('\n');
      expect(everything, isNot(contains('secret')));
    });
  });
}

final class _Status implements Exception {
  const _Status(this.code);

  final int code;
}

final class _Throwing implements TramaSource {
  _Throwing(this.error);

  final Object? Function() error;

  @override
  Future<SourceResponse> read(SourceRequest request) async {
    if (error() case final thrown?) throw thrown;
    return const SourceResponse([1]);
  }
}
