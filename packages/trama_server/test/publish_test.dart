import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';
import 'package:trama_core/export.dart' show sha256;
import 'package:trama_server/trama_server.dart';

import 'support.dart';

void main() {
  late Directory temp;
  late DiskStorage storage;
  late DateTime now;

  setUp(() {
    temp = Directory.systemTemp.createTempSync('trama_server');
    storage = DiskStorage(p.join(temp.path, 'data'));
    now = testNow;
  });
  tearDown(() => temp.deleteSync(recursive: true));

  TramaServer server({int keep = 3, int maxFileBytes = 1024 * 1024}) =>
      TramaServer(
        storage: storage,
        publisher: Publisher(storage, keep: keep, now: () => now),
        publishKey: publishKey,
        maxFileBytes: maxFileBytes,
        now: () => now,
      );

  const auth = {'authorization': 'Bearer $publishKey'};

  Future<int> upload(TramaServer s, ScreenFile file) async => (await call(
    s.handler,
    'PUT',
    '/publish/shop/${file.file}',
    headers: auth,
    body: file.bytes,
  )).statusCode;

  Future<Map<String, Object?>> commit(TramaServer s, List<int> manifest) async {
    final response = await call(
      s.handler,
      'POST',
      '/publish/shop/manifest',
      headers: auth,
      body: manifest,
    );
    return {...await json(response), 'http': response.statusCode};
  }

  Future<String> history(TramaServer s) async => (await call(
    s.handler,
    'GET',
    '/publish/shop/history',
    headers: auth,
  )).readAsString();

  Future<String> live(TramaServer s) async => utf8.decode(
    (await storage.read('shop/manifest.json'))!,
  );

  Future<String> publish(TramaServer s, int version) async {
    final export = shopExport(version: version);
    for (final file in export.files) {
      expect(await upload(s, file), anyOf(200, 201));
    }
    final result = await commit(s, export.manifest);
    expect(result['http'], 201, reason: '$result');
    now = now.add(const Duration(minutes: 1));
    return result['id']! as String;
  }

  group('upload', () {
    test('writes a file once; the same file again is fine', () async {
      final s = server();
      final file = shopExport().files.first;
      expect(await upload(s, file), 201);
      expect(await upload(s, file), 200);
      expect(await storage.read('shop/${file.file}'), file.bytes);
      final head = await call(
        s.handler,
        'HEAD',
        '/publish/shop/${file.file}',
        headers: auth,
      );
      expect(head.statusCode, 200);
      final missing = await call(
        s.handler,
        'HEAD',
        '/publish/shop/files/other.000000000000.json',
        headers: auth,
      );
      expect(missing.statusCode, 404);
    });

    test('refuses content that does not have the hash of its name', () async {
      final file = shopExport().files.first;
      final response = await call(
        server().handler,
        'PUT',
        '/publish/shop/${file.file}',
        headers: auth,
        body: utf8.encode('{"sdui":1,"text":"tampered"}'),
      );
      expect(response.statusCode, 422);
      expect((await json(response))['error'], 'hash-mismatch');
      expect(await storage.exists('shop/${file.file}'), isFalse);
    });

    test('refuses source maps, bad names and non-JSON', () async {
      final s = server();
      Future<(int, Object?)> put(String file, List<int> body) async {
        final response = await call(
          s.handler,
          'PUT',
          '/publish/shop/$file',
          headers: auth,
          body: body,
        );
        return (response.statusCode, (await json(response))['error']);
      }

      expect(await put('files/home.5713e4190c7c.map.json', [123, 125]), (
        400,
        'source-map',
      ));
      expect(await put('files/home.json', [123, 125]), (400, 'bad-name'));
      final text = utf8.encode('not json');
      final name = 'files/home.${sha256(text).substring(0, 12)}.json';
      expect(await put(name, text), (422, 'bad-json'));
    });

    test('refuses bodies over the limit', () async {
      final file = shopExport().files.first;
      final small = server(maxFileBytes: 16);
      expect(await upload(small, file), 413);
    });
  });

  group('the publish key', () {
    test('is required, compared exactly, and failures are limited', () async {
      final s = TramaServer(
        storage: storage,
        publisher: Publisher(storage),
        publishKey: publishKey,
        authFailuresPerMinute: 3,
      );
      Future<int> history(Map<String, String> headers) async => (await call(
        s.handler,
        'GET',
        '/publish/shop/history',
        headers: headers,
      )).statusCode;
      expect(await history({}), 401);
      expect(
        await history({'authorization': 'Bearer ${publishKey}0'}),
        401,
      );
      expect(
        await history({
          'authorization': 'Bearer ${publishKey.substring(1)}',
        }),
        401,
      );
      expect(await history(auth), 429);
    });

    test('a JWT does not open the publish API', () async {
      final key = ecKey('ec-1');
      final response = await call(
        server().handler,
        'GET',
        '/publish/shop/history',
        headers: {'authorization': 'Bearer ${sign(key, claims())}'},
      );
      expect(response.statusCode, 401);
    });

    test('without a key the publish API is off', () async {
      final s = TramaServer(storage: storage);
      final response = await call(
        s.handler,
        'GET',
        '/publish/shop/history',
        headers: auth,
      );
      expect(response.statusCode, 403);
    });
  });

  group('commit', () {
    test('refuses a manifest whose files are missing or differ', () async {
      final s = server();
      final export = shopExport();
      await upload(s, export.files.first);
      final missing = await commit(s, export.manifest);
      expect(missing['http'], 422);
      expect(missing['error'], 'missing-files');
      expect(
        (missing['details']! as Map)['missing'],
        unorderedEquals([export.files[1].file, export.files[2].file]),
      );
      expect(await storage.exists('shop/manifest.json'), isFalse);
    });

    test('refuses invalid manifests and other namespaces', () async {
      final s = server();
      expect((await commit(s, utf8.encode('{')))['error'], 'bad-manifest');
      expect(
        (await commit(s, utf8.encode('{"manifest": 9}')))['error'],
        'bad-manifest',
      );
      final other = utf8.encode(
        '{"manifest":1,"namespace":"other","package":"p","screens":[]}',
      );
      expect((await commit(s, other))['error'], 'wrong-namespace');
    });

    test('publishes, keeps a history and replaces manifest.json', () async {
      final s = server();
      final first = await publish(s, 1);
      expect(first, startsWith('20261208T120000Z-'));
      expect(
        first,
        endsWith(sha256(shopExport().manifest).substring(0, 12)),
      );
      expect(await live(s), utf8.decode(shopExport().manifest));
      expect(await history(s), '* $first\n');
      final current = await call(
        s.handler,
        'GET',
        '/publish/shop/current',
        headers: auth,
      );
      expect(await current.readAsString(), utf8.decode(shopExport().manifest));
      expect(
        await storage.read('shop/manifests/$first.json'),
        shopExport().manifest,
      );
    });
  });

  group('rollback', () {
    test('goes back to the previous manifest, then to an id', () async {
      final s = server();
      final first = await publish(s, 1);
      final second = await publish(s, 2);
      final third = await publish(s, 3);
      expect(await history(s), '  $first\n  $second\n* $third\n');

      final back = await call(
        s.handler,
        'POST',
        '/publish/shop/rollback',
        headers: auth,
      );
      expect(back.statusCode, 200);
      expect((await json(back))['id'], second);
      expect(await live(s), utf8.decode(shopExport(version: 2).manifest));
      expect(await history(s), '  $first\n* $second\n  $third\n');

      final toThird = await call(
        s.handler,
        'POST',
        '/publish/shop/rollback?id=$third',
        headers: auth,
      );
      expect((await json(toThird))['id'], third);
      expect(await live(s), utf8.decode(shopExport(version: 3).manifest));

      // The files of every version are still there.
      for (final version in [1, 2, 3]) {
        for (final file in shopExport(version: version).files) {
          expect(await storage.exists('shop/${file.file}'), isTrue);
        }
      }
    });

    test('refuses unknown ids and the oldest manifest', () async {
      final s = server();
      final first = await publish(s, 1);
      Future<(int, Object?)> rollback([String query = '']) async {
        final response = await call(
          s.handler,
          'POST',
          '/publish/shop/rollback$query',
          headers: auth,
        );
        return (response.statusCode, (await json(response))['error']);
      }

      expect(await rollback(), (409, 'oldest'));
      expect(await rollback('?id=20990101T000000Z-000000000000'), (
        404,
        'unknown-id',
      ));
      expect(await rollback('?id=../../etc/passwd'), (404, 'unknown-id'));
      expect(await live(s), utf8.decode(shopExport().manifest));
      expect(first, isNotEmpty);
    });

    test('keeps only the last manifests; never deletes files', () async {
      final s = server(keep: 2);
      final ids = [for (var v = 1; v <= 4; v++) await publish(s, v)];
      expect(await history(s), '  ${ids[2]}\n* ${ids[3]}\n');
      expect(await storage.exists('shop/manifests/${ids[0]}.json'), isFalse);
      expect(await storage.exists('shop/manifests/${ids[1]}.json'), isFalse);
      expect(
        await storage.exists('shop/${shopExport(version: 1).files.first.file}'),
        isTrue,
      );
      final json = await call(
        s.handler,
        'GET',
        '/publish/shop/history',
        headers: {...auth, 'accept': 'application/json'},
      );
      expect(jsonDecode(await json.readAsString()), {
        'manifests': [ids[2], ids[3]],
        'live': ids[3],
      });
    });

    test('the published screens are served by the read API', () async {
      final s = server();
      await publish(s, 1);
      final reader = TramaServer(storage: storage).handler;
      final response = await call(reader, 'GET', '/trama/shop/manifest.json');
      expect(await response.readAsString(), utf8.decode(shopExport().manifest));
    });
  });

  group('disk storage', () {
    test('refuses keys that leave the folder', () async {
      for (final key in [
        '../outside',
        'shop/../../outside',
        '/etc/passwd',
        'shop//x',
        '.hidden',
        r'shop\..\x',
      ]) {
        expect(() => storage.read(key), throwsArgumentError, reason: key);
        expect(() => storage.put(key, [1]), throwsArgumentError, reason: key);
      }
    });

    test('does not follow links out of the folder', () async {
      final outside = File(p.join(temp.path, 'outside.json'))
        ..writeAsStringSync('{"secret":true}');
      Directory(p.join(storage.root, 'shop')).createSync(recursive: true);
      Link(p.join(storage.root, 'shop', 'manifest.json')).createSync(
        outside.path,
      );
      expect(await storage.read('shop/manifest.json'), isNull);
      expect(await storage.exists('shop/manifest.json'), isFalse);
    });

    test('replaces a file at once and leaves no temporary file', () async {
      await storage.put('shop/manifest.json', [1, 2, 3]);
      await storage.put('shop/manifest.json', [4, 5]);
      expect(await storage.read('shop/manifest.json'), [4, 5]);
      expect(
        Directory(p.join(storage.root, 'shop')).listSync().map(
          (e) => p.basename(e.path),
        ),
        ['manifest.json'],
      );
    });
  });
}
