import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:market_server/http.dart';
import 'package:market_server/market_server.dart';
import 'package:test/test.dart';
import 'package:trama_server/trama_server.dart'
    show JwtVerifier, SecretKeyResolver;

/// The bundled export of the app: the same files trama_server publishes.
Map<String, List<int>> exported() {
  final root = Directory('../app/assets/trama').absolute;
  return {
    for (final file in root.listSync(recursive: true).whereType<File>())
      if (!file.path.endsWith('.DS_Store'))
        file.path.substring(root.path.length + 1).replaceAll(r'\', '/'): file
            .readAsBytesSync(),
  };
}

ApiResponse login(MarketBackend backend, String email, String password) =>
    backend.handle(
      ApiRequest(
        'POST',
        '/auth/login',
        body: {'email': email, 'password': password},
      ),
    );

void main() {
  group('MarketBackend', () {
    late MarketBackend backend;
    late Map<String, String> auth;

    setUp(() {
      backend = MarketBackend(today: () => DateTime(2026, 12, 6));
      final answer = login(backend, 'ada@tramarket.test', 'correct-horse-42');
      auth = {'authorization': 'Bearer ${(answer.body! as Map)['token']}'};
    });

    test('login answers 422 with an error per field', () {
      final answer = login(backend, 'ada', 'short');
      expect(answer.status, 422);
      expect((answer.body! as Map)['errors'], {
        'email': 'Enter a valid e-mail',
        'password': 'At least 8 characters',
      });
      expect(login(backend, 'ada@tramarket.test', 'wrong-pass').status, 422);
    });

    test('the token is a JWT and every route needs it', () {
      expect(auth['authorization'], startsWith('Bearer eyJ'));
      expect(backend.handle(const ApiRequest('GET', '/cart')).status, 401);
    });

    test('products page with a cursor until next is null', () {
      final seen = <Object?>[];
      String? cursor;
      do {
        final answer = backend.handle(
          ApiRequest(
            'GET',
            '/products',
            query: {'limit': '25', 'cursor': ?cursor},
            headers: auth,
          ),
        );
        final body = answer.body! as Map;
        seen.addAll(body['items']! as List);
        cursor = body['next'] as String?;
      } while (cursor != null);
      expect(seen, hasLength(60));
      expect(seen.toSet(), hasLength(60));
    });

    test('an order needs a house number and a day from today on', () {
      backend.handle(
        ApiRequest(
          'POST',
          '/cart/items',
          body: {'productId': 'p01'},
          headers: auth,
        ),
      );
      final refused = backend.handle(
        ApiRequest(
          'POST',
          '/orders',
          body: {
            'address': 'Elm Street',
            'deliveryDate': '2026-12-04',
            'slot': 'morning',
            'payment': 'card',
          },
          headers: auth,
        ),
      );
      expect(refused.status, 422);
      expect((refused.body! as Map)['errors'], {
        'address': 'Add the house number',
        'deliveryDate': 'Pick a day from today on',
      });
      final placed = backend.handle(
        ApiRequest(
          'POST',
          '/orders',
          body: {
            'address': '12 Elm Street',
            'deliveryDate': '2026-12-06',
            'slot': 'morning',
            'payment': 'card',
          },
          headers: auth,
        ),
      );
      expect(placed.status, 201);
      expect(backend.carts, isEmpty);
    });
  });

  group('ScreenStore', () {
    test('release 2 publishes a new home file with its SHA-256', () {
      final store = ScreenStore(exported())..release = 2;
      final manifest = jsonDecode(
        utf8.decode(store.read('market/manifest.json')!),
      ) as Map<String, Object?>;
      final home = (manifest['screens']! as List)
          .cast<Map<String, Object?>>()
          .firstWhere((s) => s['id'] == 'market/home');
      final candidate = (home['candidates']! as List).first as Map;
      final bytes = store.read('market/${candidate['file']}')!;
      expect(sha256.convert(bytes).toString(), candidate['hash']);
      expect(utf8.decode(bytes), contains(homeMarkerV2));
    });

    test('a corrupted screen no longer matches its hash', () {
      final store = ScreenStore(exported())..corrupt.add('market/login');
      final manifest = jsonDecode(
        utf8.decode(store.read('market/manifest.json')!),
      ) as Map<String, Object?>;
      final login = (manifest['screens']! as List)
          .cast<Map<String, Object?>>()
          .firstWhere((s) => s['id'] == 'market/login');
      final candidate = (login['candidates']! as List).first as Map;
      final bytes = store.read('market/${candidate['file']}')!;
      expect(sha256.convert(bytes).toString(), isNot(candidate['hash']));
    });
  });

  group('tokens', () {
    test('trama_server accepts the token of the sign-in', () async {
      final backend = MarketBackend();
      final answer = login(backend, 'ada@tramarket.test', 'correct-horse-42');
      final token = (answer.body! as Map)['token']! as String;
      final verifier = JwtVerifier(
        keys: SecretKeyResolver(MarketBackend.devJwtSecret),
        algorithms: const {'HS256'},
        issuer: MarketBackend.devJwtIssuer,
        audiences: const {MarketBackend.devJwtAudience},
      );
      final verified = await verifier.verify(token);
      expect(verified.claims['sub'], 'ada@tramarket.test');
    });

    test('an expired, signed out or forged token is refused', () {
      var now = DateTime(2026, 12, 6, 10);
      final backend = MarketBackend(now: () => now);
      final token =
          (login(backend, 'ada@tramarket.test', 'correct-horse-42').body!
                  as Map)['token']!
              as String;
      ApiResponse me(String token) => backend.handle(
        ApiRequest('GET', '/me', headers: {'authorization': 'Bearer $token'}),
      );
      expect(me(token).status, 200);

      final parts = token.split('.');
      final forged = '${parts[0]}.${parts[1]}.${parts[2].substring(1)}x';
      expect(me(forged).status, 401);

      now = now.add(const Duration(hours: 13));
      expect(me(token).status, 401);

      now = DateTime(2026, 12, 6, 10);
      backend.handle(
        ApiRequest(
          'POST',
          '/auth/logout',
          headers: {'authorization': 'Bearer $token'},
        ),
      );
      expect(me(token).status, 401);
    });
  });

  group('Gateway', () {
    late MarketApiServer api;
    late HttpServer trama;
    late Gateway gateway;
    late HttpClient client;
    late Uri base;
    final tramaRequests = <HttpHeaders>[];

    setUp(() async {
      tramaRequests.clear();
      api = MarketApiServer(quiet: true);
      final apiPort = await api.listen(
        port: 0,
        address: InternetAddress.loopbackIPv4,
      );
      // A stand-in for trama_server: one manifest and one file.
      trama = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      trama.listen((request) async {
        tramaRequests.add(request.headers);
        final response = request.response
          ..headers.set('x-frame-options', 'DENY');
        switch (request.uri.path) {
          case '/trama/market/manifest.json':
            response
              ..headers.set('etag', '"m1"')
              ..write('{"manifest":1}');
          case '/trama/market/files/login.abc.json':
            response.write('{"login":true}');
          default:
            response.statusCode = 404;
        }
        await response.close();
      });
      gateway = Gateway(
        trama: Uri.parse('http://127.0.0.1:${trama.port}'),
        market: Uri.parse('http://127.0.0.1:$apiPort'),
        quiet: true,
      );
      final port = await gateway.listen(
        port: 0,
        address: InternetAddress.loopbackIPv4,
      );
      base = Uri.parse('http://127.0.0.1:$port/');
      client = HttpClient();
    });

    tearDown(() async {
      client.close(force: true);
      await gateway.close();
      await api.close();
      await trama.close(force: true);
    });

    Future<(int, String, HttpHeaders)> send(
      String method,
      String path, {
      Map<String, String> headers = const {},
      Object? body,
    }) async {
      final request = await client.openUrl(method, base.resolve(path));
      headers.forEach(request.headers.set);
      if (body != null) request.write(jsonEncode(body));
      final response = await request.close();
      return (
        response.statusCode,
        await utf8.decodeStream(response),
        response.headers,
      );
    }

    test('forwards /trama to trama_server and /api to the API', () async {
      final (status, body, headers) = await send(
        'GET',
        'trama/market/manifest.json',
      );
      expect((status, body), (200, '{"manifest":1}'));
      expect(headers.value('etag'), '"m1"');

      final (apiStatus, _, _) = await send('GET', 'api/categories');
      expect(apiStatus, 401);
      final (loginStatus, loginBody, _) = await send(
        'POST',
        'api/auth/login',
        body: {'email': 'ada@tramarket.test', 'password': 'correct-horse-42'},
      );
      expect(loginStatus, 200);
      expect(loginBody, contains('"token"'));
      expect(gateway.log.map((e) => (e.path, e.status)), [
        ('/trama/market/manifest.json', 200),
        ('/api/categories', 401),
        ('/api/auth/login', 200),
      ]);
    });

    test(
      'the headers of the services are not repeated across requests',
      () async {
        for (var i = 0; i < 3; i++) {
          await send('GET', 'trama/market/manifest.json');
          await send('GET', 'api/categories');
        }
        for (final path in [
          'trama/market/manifest.json',
          'api/categories',
          'healthz',
        ]) {
          final (_, _, headers) = await send('GET', path);
          for (final name in [
            'x-frame-options',
            'x-content-type-options',
            'x-xss-protection',
          ]) {
            expect(
              headers.value(name) ?? '',
              isNot(contains(',')),
              reason: '$name of $path',
            );
          }
        }
      },
    );

    test('x-test-status answers without asking the service', () async {
      final (status, _, _) = await send(
        'GET',
        'trama/market/manifest.json',
        headers: const TestFaults(status: 503).toHeaders(),
      );
      expect(status, 503);
      expect(tramaRequests, isEmpty);
    });

    test('x-test-path limits the faults to its paths', () async {
      final faults = const TestFaults(
        status: 500,
        path: '/api/products',
      ).toHeaders();
      final (manifest, _, _) = await send(
        'GET',
        'trama/market/manifest.json',
        headers: faults,
      );
      final (products, _, _) = await send(
        'GET',
        'api/products',
        headers: faults,
      );
      expect((manifest, products), (200, 500));
    });

    test('x-test-latency-ms waits before answering', () async {
      final watch = Stopwatch()..start();
      await send(
        'GET',
        'trama/market/manifest.json',
        headers: const TestFaults(
          latency: Duration(milliseconds: 300),
        ).toHeaders(),
      );
      expect(watch.elapsedMilliseconds, greaterThanOrEqualTo(300));
    });

    test('x-test-offline closes the connection without an answer', () async {
      await expectLater(
        send(
          'GET',
          'trama/market/manifest.json',
          headers: const TestFaults(offline: true).toHeaders(),
        ),
        throwsA(isA<IOException>()),
      );
      expect(gateway.log.single.status, 0);
    });

    test('x-test-corrupt alters screen files only', () async {
      final corrupt = const TestFaults(corrupt: true).toHeaders();
      final (_, file, _) = await send(
        'GET',
        'trama/market/files/login.abc.json',
        headers: corrupt,
      );
      final (_, manifest, _) = await send(
        'GET',
        'trama/market/manifest.json',
        headers: corrupt,
      );
      expect(file, '{"login":true}\n');
      expect(manifest, '{"manifest":1}');
    });

    test('the x-test headers never reach the services', () async {
      await send(
        'GET',
        'trama/market/manifest.json',
        headers: {
          'authorization': 'Bearer t',
          ...const TestFaults(corrupt: true).toHeaders(),
        },
      );
      final headers = tramaRequests.single;
      expect(headers.value('authorization'), 'Bearer t');
      expect(headers.value(TestFaults.corruptHeader), isNull);
      expect(headers.value('x-forwarded-for'), '127.0.0.1');
    });

    test('reset clears the log and the data of the API', () async {
      final (_, body, _) = await send(
        'POST',
        'api/auth/login',
        body: {'email': 'ada@tramarket.test', 'password': 'correct-horse-42'},
      );
      final token = (jsonDecode(body) as Map)['token'];
      final auth = {'authorization': 'Bearer $token'};
      expect((await send('GET', 'api/me', headers: auth)).$1, 200);

      final (status, _, _) = await send('POST', '__test/reset');
      expect(status, 200);
      expect(gateway.log, isEmpty);
      expect((await send('GET', 'api/me', headers: auth)).$1, 401);

      final (_, log, _) = await send('GET', '__test/log');
      expect(jsonDecode(log), [
        {
          'method': 'GET',
          'path': '/api/me',
          'status': 401,
          'ifNoneMatch': null,
          'capabilities': null,
        },
      ]);
    });
  });
}
