import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:market_server/http.dart';
import 'package:market_server/market_server.dart';
import 'package:test/test.dart';

/// The bundled export of the app: the same files the CDN serves.
Map<String, List<int>> exported() => readTree(Directory('../app/assets/trama'));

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

    test('the token looks like a JWT and every route needs it', () {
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

  group('Negotiator', () {
    Map<String, Object?> caps(String version) => jsonDecode(
      File('../app/capabilities/app-$version.json').readAsStringSync(),
    ) as Map<String, Object?>;

    test('each app version gets the candidate it opens', () {
      final negotiator = Negotiator([caps('1.0'), caps('2.0')]);
      final base = {
        'sdui': 1,
        'expr': 1,
        'components': {'text': 1},
      };
      final manifest = utf8.encode(
        jsonEncode({
          'manifest': 1,
          'namespace': 'market',
          'screens': [
            {
              'id': 'market/product',
              'candidates': [
                {
                  'file': 'files/product.new.json',
                  'requires': {
                    ...base,
                    'components': {'text': 1, 'market.deliveryEta': 1},
                  },
                },
                {'file': 'files/product.old.json', 'requires': base},
              ],
            },
          ],
        }),
      );
      String chosen(String version) {
        final json = jsonDecode(
          utf8.decode(
            negotiator.manifestFor(
              manifest,
              Negotiator.hashOf(caps(version)),
            ),
          ),
        ) as Map<String, Object?>;
        final screen = (json['screens']! as List).single as Map;
        return ((screen['candidates']! as List).single as Map)['file']!
            as String;
      }

      expect(chosen('1.0'), 'files/product.old.json');
      expect(chosen('2.0'), 'files/product.new.json');
      expect(negotiator.manifestFor(manifest, 'unknown'), manifest);
    });
  });

  group('MarketServer', () {
    late MarketServer server;
    late HttpClient client;
    late Uri base;

    setUp(() async {
      server = MarketServer(loadScreens: exported, quiet: true);
      final port = await server.listen(
        port: 0,
        address: InternetAddress.loopbackIPv4,
      );
      base = Uri.parse('http://127.0.0.1:$port/');
      client = HttpClient();
    });

    tearDown(() async {
      client.close(force: true);
      await server.close();
    });

    Future<HttpClientResponse> get(String path, [String? etag]) async {
      final request = await client.getUrl(base.resolve(path));
      if (etag != null) request.headers.set('if-none-match', etag);
      return request.close();
    }

    test('the manifest has an ETag and answers 304 to it', () async {
      final first = await get('trama/market/manifest.json');
      await first.drain<void>();
      final etag = first.headers.value('etag')!;
      final second = await get('trama/market/manifest.json', etag);
      await second.drain<void>();
      expect(second.statusCode, 304);
      expect(server.log.map((e) => e.status), [200, 304]);
    });

    test('the controls inject an API error and reset it', () async {
      final control = await client.postUrl(base.resolve('__control'));
      control.write(jsonEncode({'apiStatus': 500}));
      await (await control.close()).drain<void>();
      final failed = await get('api/categories');
      await failed.drain<void>();
      expect(failed.statusCode, 500);

      final reset = await client.postUrl(base.resolve('__control/reset'));
      await (await reset.close()).drain<void>();
      final unauthorized = await get('api/categories');
      await unauthorized.drain<void>();
      expect(unauthorized.statusCode, 401);
    });
  });
}
