// The ETag of a cached manifest makes the first read of a new run
// conditional: a `304` keeps the cached manifest without downloading it.
import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:trama_core/export.dart' show sha256;
import 'package:trama_core/io.dart';
import 'package:trama_core/trama.dart';

/// The key of every encrypted cache of these tests.
final _cacheKey = EncryptedStorage.newKey();

List<int> _bytes(Object? json) => utf8.encode(jsonEncode(json));

final _home = _bytes({
  'sdui': 1,
  'id': 'shop/home',
  'state': <String, Object?>{},
  'root': {'type': 'text', 'text': 'home'},
});

final _manifest = _bytes({
  'manifest': 1,
  'namespace': 'shop',
  'package': 'shop_screens',
  'screens': [
    {
      'candidates': [
        {
          'bytes': _home.length,
          'file': 'files/home.json',
          'hash': sha256(_home),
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
      'source': 'lib/home.dart',
    },
  ],
});

/// A CDN that answers `304` to `If-None-Match: "m1"`.
final class _Cdn implements TramaSource {
  final List<SourceRequest> reads = [];

  @override
  Future<SourceResponse> read(SourceRequest request) async {
    reads.add(request);
    if (request.path == 'shop/manifest.json') {
      if (request.metadata['if-none-match'] == '"m1"') {
        return const SourceResponse(
          <int>[],
          metadata: {'etag': '"m1"', 'cached': 'true'},
        );
      }
      return SourceResponse(_manifest, metadata: const {'etag': '"m1"'});
    }
    if (request.path == 'shop/files/home.json') return SourceResponse(_home);
    throw SourceNotFound(request.path);
  }
}

TramaRepository _repository(TramaSource remote, TramaCache cache) =>
    TramaRepository(
      registry: TramaRegistry<Object?>().freeze(),
      remote: remote,
      cache: cache,
    );

void main() {
  test('StorageCache keeps and forgets the ETag of a manifest', () async {
    final cache = StorageCache(MemoryStorage(), key: _cacheKey);
    expect(await cache.readManifestEtag('shop'), isNull);
    await cache.writeManifestEtag('shop', '"m1"');
    expect(await cache.readManifestEtag('shop'), '"m1"');
    await cache.writeManifestEtag('shop', null);
    expect(await cache.readManifestEtag('shop'), isNull);
  });

  test(
    'a new run sends the cached ETag and keeps the manifest on a 304',
    () async {
      final cache = StorageCache(MemoryStorage(), key: _cacheKey);
      final cdn = _Cdn();

      await _repository(cdn, cache).load(ScreenId.parse('shop/home'));
      expect(cdn.reads.first.metadata, isNot(contains('if-none-match')));
      expect(await cache.readManifestEtag('shop'), '"m1"');

      cdn.reads.clear();
      final again = await _repository(
        cdn,
        cache,
      ).load(ScreenId.parse('shop/home'));
      expect(cdn.reads.first.metadata['if-none-match'], '"m1"');
      expect(again.manifestOrigin, ScreenOrigin.remote);
      expect(again.origin, ScreenOrigin.cache);
      expect(await cache.readManifest('shop'), _manifest);
    },
  );

  test('HttpTramaSource answers a 304 for a validator it does not hold with '
      'no bytes', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((request) async {
      final sent = request.headers.value(HttpHeaders.ifNoneMatchHeader);
      request.response
        ..statusCode = sent == '"m1"' ? 304 : 200
        ..headers.set(HttpHeaders.etagHeader, '"m1"');
      if (sent != '"m1"') request.response.add(_manifest);
      await request.response.close();
    });
    final source = HttpTramaSource(
      Uri.parse('http://127.0.0.1:${server.port}/'),
    );
    addTearDown(source.close);

    final fresh = await source.read(
      const SourceRequest(
        'shop/manifest.json',
        metadata: {'if-none-match': '"m1"'},
      ),
    );
    expect(fresh.notModified, isTrue);
    expect(fresh.bytes, isEmpty);

    final full = await source.read(
      const SourceRequest(
        'shop/manifest.json',
        metadata: {'if-none-match': '"old"'},
      ),
    );
    expect(full.bytes, _manifest);
    final known = await source.read(const SourceRequest('shop/manifest.json'));
    expect(known.notModified, isTrue);
    expect(known.bytes, _manifest);
  });
}
