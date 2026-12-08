import 'dart:convert';

import 'package:shelf/shelf.dart';
import 'package:test/test.dart';
import 'package:trama_core/trama.dart' show Manifest;
import 'package:trama_server/trama_server.dart';

import 'support.dart';

void main() {
  late TestKey key;
  late MemoryStorage storage;
  late List<String> log;
  late String customer;
  late String visitor;

  setUpAll(() => key = ecKey('ec-1'));

  setUp(() async {
    storage = MemoryStorage();
    await seed(storage);
    await storage.put(
      'login/manifest.json',
      utf8.encode(
        '{"manifest":1,"namespace":"login","package":"l","screens":[]}',
      ),
    );
    log = [];
    customer = sign(key, claims({'role': 'customer'}));
    visitor = sign(key, claims({'role': 'visitor'}));
  });

  TramaServer server({
    int rateLimit = 600,
    int failures = 30,
    Set<String> cors = const {},
  }) => TramaServer(
    storage: storage,
    verifier: JwtVerifier(
      keys: JwksKeyResolver(fetch: FakeJwks([key]).fetch),
      algorithms: {'ES256'},
      issuer: issuer,
      audiences: {audience},
      now: () => testNow,
    ),
    rules: testRules,
    capabilities: [app1, app2],
    publisher: Publisher(storage),
    publishKey: publishKey,
    corsOrigins: cors,
    rateLimitPerMinute: rateLimit,
    authFailuresPerMinute: failures,
    accessLog: log.add,
    now: () => testNow,
  );

  Map<String, String> bearer(String token) => {
    'authorization': 'Bearer $token',
  };

  Manifest manifestOf(String body) => Manifest.parse(body);

  group('authentication', () {
    test('a protected namespace needs a token', () async {
      final handler = server().handler;
      final response = await call(handler, 'GET', '/trama/open/manifest.json');
      expect(response.statusCode, 401);
      expect(response.headers['www-authenticate'], 'Bearer realm="trama"');
      expect(response.headers['cache-control'], 'no-store');
    });

    test('a valid token with the right claims reads it', () async {
      final response = await call(
        server().handler,
        'GET',
        '/trama/shop/manifest.json',
        headers: bearer(customer),
      );
      expect(response.statusCode, 200);
      expect(
        response.headers['content-type'],
        'application/json; charset=utf-8',
      );
      expect(manifestOf(await response.readAsString()).screens, hasLength(2));
    });

    test('an invalid token is 401 with invalid_token', () async {
      for (final token in [
        sign(key, claims({'exp': seconds(testNow) - 600})),
        sign(key, claims({'aud': 'other'})),
        unsigned(claims()),
        'garbage',
      ]) {
        final response = await call(
          server().handler,
          'GET',
          '/trama/shop/manifest.json',
          headers: bearer(token),
        );
        expect(response.statusCode, 401, reason: token);
        expect(response.headers['www-authenticate'], contains('invalid_token'));
      }
      final basic = await call(
        server().handler,
        'GET',
        '/trama/shop/manifest.json',
        headers: {'authorization': 'Basic dXNlcjpwYXNz'},
      );
      expect(basic.statusCode, 401);
    });

    test('a valid token without the claims is 403', () async {
      final response = await call(
        server().handler,
        'GET',
        '/trama/secret/manifest.json',
        headers: bearer(customer),
      );
      expect(response.statusCode, 403);
    });

    test('a public namespace is read without a token', () async {
      final response = await call(
        server().handler,
        'GET',
        '/trama/login/manifest.json',
      );
      expect(response.statusCode, 200);
      expect(response.headers['cache-control'], 'public, no-cache');
    });
  });

  group('public screens', () {
    test('without a token the manifest lists only them', () async {
      final response = await call(
        server().handler,
        'GET',
        '/trama/shop/manifest.json',
      );
      expect(response.statusCode, 200);
      final manifest = manifestOf(await response.readAsString());
      expect([for (final s in manifest.screens) s.id], ['shop/welcome']);
    });

    test('a token without the claims gets them too', () async {
      final response = await call(
        server().handler,
        'GET',
        '/trama/shop/manifest.json',
        headers: bearer(visitor),
      );
      final manifest = manifestOf(await response.readAsString());
      expect([for (final s in manifest.screens) s.id], ['shop/welcome']);
    });

    test('only their files are served without a token', () async {
      final export = shopExport();
      final welcome = export.files.last;
      final home = export.files.first;
      final handler = server().handler;
      final open = await call(handler, 'GET', '/trama/shop/${welcome.file}');
      expect(open.statusCode, 200);
      expect(await open.bytes(), welcome.bytes);
      final closed = await call(handler, 'GET', '/trama/shop/${home.file}');
      expect(closed.statusCode, 401);
      final denied = await call(
        handler,
        'GET',
        '/trama/shop/${home.file}',
        headers: bearer(visitor),
      );
      expect(denied.statusCode, 403);
      final granted = await call(
        handler,
        'GET',
        '/trama/shop/${home.file}',
        headers: bearer(customer),
      );
      expect(granted.statusCode, 200);
    });
  });

  group('negotiation', () {
    test('x-trama-capabilities keeps the candidate the app opens', () async {
      final handler = server().handler;
      Future<String> homeFor(String? hash) async {
        final response = await call(
          handler,
          'GET',
          '/trama/shop/manifest.json',
          headers: {...bearer(customer), 'x-trama-capabilities': ?hash},
        );
        expect(response.headers['vary'], contains('x-trama-capabilities'));
        final home = manifestOf(await response.readAsString()).entry(
          'shop/home',
        )!;
        return [for (final c in home.candidates) c.file].join(',');
      }

      final export = shopExport();
      expect(await homeFor(app1.hash), export.files[1].file);
      expect(await homeFor(app2.hash), export.files[0].file);
      expect(await homeFor('f' * 64), contains(','));
      expect(await homeFor(null), contains(','));
      expect(await homeFor('not a hash'), contains(','));
    });
  });

  group('caching', () {
    test('ETag and 304 on the manifest', () async {
      final handler = server().handler;
      final first = await call(
        handler,
        'GET',
        '/trama/shop/manifest.json',
        headers: bearer(customer),
      );
      final etag = first.headers['etag']!;
      expect(first.headers['cache-control'], 'private, no-cache');
      expect(first.headers['vary'], contains('authorization'));
      final second = await call(
        handler,
        'GET',
        '/trama/shop/manifest.json',
        headers: {...bearer(customer), 'if-none-match': etag},
      );
      expect(second.statusCode, 304);
      expect(await second.readAsString(), isEmpty);
      expect(second.headers['etag'], etag);
      final weak = await call(
        handler,
        'GET',
        '/trama/shop/manifest.json',
        headers: {...bearer(customer), 'if-none-match': '"x", W/$etag'},
      );
      expect(weak.statusCode, 304);
      // A 304 still needs the token.
      final anonymous = await call(
        handler,
        'GET',
        '/trama/open/manifest.json',
        headers: {'if-none-match': etag},
      );
      expect(anonymous.statusCode, 401);
    });

    test('files are immutable and private', () async {
      final file = shopExport().files.first;
      final handler = server().handler;
      final response = await call(
        handler,
        'GET',
        '/trama/shop/${file.file}',
        headers: bearer(customer),
      );
      expect(response.statusCode, 200);
      expect(
        response.headers['cache-control'],
        'private, max-age=31536000, immutable',
      );
      expect(response.headers['etag'], '"${file.hash.substring(0, 12)}"');
      final again = await call(
        handler,
        'GET',
        '/trama/shop/${file.file}',
        headers: {
          ...bearer(customer),
          'if-none-match': response.headers['etag']!,
        },
      );
      expect(again.statusCode, 304);
      final head = await call(
        handler,
        'HEAD',
        '/trama/shop/${file.file}',
        headers: bearer(customer),
      );
      expect(head.statusCode, 200);
      expect(await head.readAsString(), isEmpty);
      expect(head.headers['content-length'], '${file.bytes.length}');
    });
  });

  group('paths', () {
    test('traversal and unexpected names are 404', () async {
      await storage.put('secret.json', utf8.encode('{"secret":true}'));
      await storage.put('shop/manifests/index.txt', utf8.encode('x'));
      final handler = server().handler;
      for (final path in [
        '/trama/shop/../secret.json',
        '/trama/shop/%2e%2e/secret.json',
        '/trama/shop/files/..%2F..%2Fsecret.json',
        '/trama/shop/files/%2e%2e/%2e%2e/secret.json',
        '/trama/shop/manifests/index.txt',
        '/trama/shop/files/home.json',
        '/trama/shop/files/HOME.5713e4190c7c.json',
        '/trama/shop/files/home.5713e4190c7c.map.json',
        r'/trama/shop/files\..\..\secret.json',
        '/trama/Shop/manifest.json',
        '/trama/../manifest.json',
        '/trama//shop/manifest.json',
        '/trama/shop',
        '/trama/shop/',
        '/secret.json',
        '/',
      ]) {
        final response = await call(
          handler,
          'GET',
          path,
          headers: bearer(customer),
        );
        expect(response.statusCode, 404, reason: path);
        expect(await response.readAsString(), isNot(contains('secret')));
      }
    });

    test('only GET and HEAD read', () async {
      final response = await call(
        server().handler,
        'DELETE',
        '/trama/shop/manifest.json',
        headers: bearer(customer),
      );
      expect(response.statusCode, 405);
      expect(response.headers['allow'], 'GET, HEAD');
    });
  });

  group('hardening', () {
    test('security headers on every answer', () async {
      final handler = server().handler;
      for (final response in [
        await call(handler, 'GET', '/healthz'),
        await call(handler, 'GET', '/trama/open/manifest.json'),
        await call(handler, 'GET', '/nothing'),
      ]) {
        expect(response.headers['x-content-type-options'], 'nosniff');
        expect(response.headers['x-frame-options'], 'DENY');
        expect(response.headers['referrer-policy'], 'no-referrer');
        expect(
          response.headers['content-security-policy'],
          contains("default-src 'none'"),
        );
      }
    });

    test('healthz answers ok', () async {
      final response = await call(server().handler, 'GET', '/healthz');
      expect(response.statusCode, 200);
      expect(await json(response), {'status': 'ok'});
    });

    test('rate limit per client address', () async {
      final handler = server(rateLimit: 3).handler;
      final statuses = [
        for (var i = 0; i < 5; i++)
          (await call(handler, 'GET', '/trama/login/manifest.json')).statusCode,
      ];
      expect(statuses, [200, 200, 200, 429, 429]);
      final limited = await call(handler, 'GET', '/trama/login/manifest.json');
      expect(limited.headers['retry-after'], isNotNull);
    });

    test('failed authentications block the address', () async {
      final handler = server(failures: 2).handler;
      Future<int> attempt(String token) async => (await call(
        handler,
        'GET',
        '/trama/shop/manifest.json',
        headers: bearer(token),
      )).statusCode;
      expect(await attempt('bad'), 401);
      expect(await attempt('bad'), 401);
      expect(await attempt('bad'), 429);
      expect(await attempt(customer), 429);
    });

    test('CORS only for the allowed origins', () async {
      final handler = server(cors: {'https://app.example.com'}).handler;
      final preflight = await call(
        handler,
        'OPTIONS',
        '/trama/shop/manifest.json',
        headers: {'origin': 'https://app.example.com'},
      );
      expect(preflight.statusCode, 204);
      expect(
        preflight.headers['access-control-allow-headers'],
        contains('authorization'),
      );
      final allowed = await call(
        handler,
        'GET',
        '/trama/login/manifest.json',
        headers: {'origin': 'https://app.example.com'},
      );
      expect(
        allowed.headers['access-control-allow-origin'],
        'https://app.example.com',
      );
      expect(allowed.headers['access-control-expose-headers'], 'etag');
      final other = await call(
        handler,
        'GET',
        '/trama/login/manifest.json',
        headers: {'origin': 'https://evil.example.com'},
      );
      expect(other.headers['access-control-allow-origin'], isNull);
      final otherPreflight = await call(
        handler,
        'OPTIONS',
        '/trama/shop/manifest.json',
        headers: {'origin': 'https://evil.example.com'},
      );
      expect(otherPreflight.statusCode, 403);
    });

    test('the access log never holds tokens, keys nor queries', () async {
      final handler = server().handler;
      await call(
        handler,
        'GET',
        '/trama/shop/manifest.json?access_token=$customer',
        headers: bearer(customer),
      );
      await call(
        handler,
        'GET',
        '/trama/shop/manifest.json',
        headers: bearer('x.y.z'),
      );
      await call(
        handler,
        'GET',
        '/publish/shop/history',
        headers: bearer(publishKey),
      );
      await call(
        handler,
        'GET',
        '/publish/shop/history',
        headers: bearer('wrong-key-$publishKey'),
      );
      expect(log, hasLength(4));
      final all = log.join('\n');
      expect(all, isNot(contains(customer.substring(20))));
      expect(all, isNot(contains(publishKey)));
      expect(all, isNot(contains('access_token')));
      final first = jsonDecode(log.first) as Map<String, Object?>;
      expect(first, containsPair('status', 200));
      expect(first, containsPair('auth', 'jwt'));
      expect(first, containsPair('path', '/trama/shop/manifest.json'));
      expect(jsonDecode(log[1]), containsPair('reason', 'bad base64url'));
    });

    test('a server without authentication serves everything', () async {
      final open = TramaServer(storage: storage).handler;
      final response = await call(open, 'GET', '/trama/shop/manifest.json');
      expect(response.statusCode, 200);
      expect(manifestOf(await response.readAsString()).screens, hasLength(2));
    });

    test('an unexpected error is a generic 500', () async {
      final broken = TramaServer(
        storage: _Broken(),
        errorLog: (_) {},
      ).handler;
      final response = await call(broken, 'GET', '/trama/shop/manifest.json');
      expect(response.statusCode, 500);
      expect(await response.readAsString(), isNot(contains('disk')));
    });
  });
}

final class _Broken implements ScreenStorage {
  @override
  Future<List<int>?> read(String key) => throw StateError('disk on fire');

  @override
  Future<bool> exists(String key) => throw StateError('disk on fire');

  @override
  Future<void> put(String key, List<int> bytes) =>
      throw StateError('disk on fire');

  @override
  Future<void> delete(String key) => throw StateError('disk on fire');
}

extension on Response {
  Future<List<int>> bytes() async => [
    for (final chunk in await read().toList()) ...chunk,
  ];
}
