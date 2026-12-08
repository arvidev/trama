import 'dart:convert';
import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:trama_core/export.dart' show sha256;
import 'package:trama_core/trama.dart';

/// A [TramaStorage] whose writes can be made to fail.
final class _FlakyStorage implements TramaStorage {
  final MemoryStorage inner = MemoryStorage();
  bool failWrites = false;
  bool failDeletes = false;

  @override
  Future<List<int>?> read(String key) => inner.read(key);

  @override
  Future<void> write(String key, List<int> value) async {
    if (failWrites) throw StateError('disk full');
    await inner.write(key, value);
  }

  @override
  Future<void> delete(String key) async {
    if (failDeletes) throw StateError('read-only disk');
    await inner.delete(key);
  }

  @override
  Future<List<String>> keys({String prefix = ''}) => inner.keys(prefix: prefix);
}

Uint8List _key(int seed) =>
    Uint8List.fromList([for (var i = 0; i < 32; i++) (seed + i) % 256]);

List<int> _json(Object? value) => utf8.encode(jsonEncode(value));

/// Whether [needle] appears anywhere in [haystack].
bool _contains(List<int> haystack, List<int> needle) {
  outer:
  for (var i = 0; i + needle.length <= haystack.length; i++) {
    for (var j = 0; j < needle.length; j++) {
      if (haystack[i + j] != needle[j]) continue outer;
    }
    return true;
  }
  return false;
}

void main() {
  group('EncryptedStorage', () {
    test('round-trips values and never stores them in plain text', () async {
      final raw = MemoryStorage();
      final storage = EncryptedStorage(raw, key: _key(1));
      final secret = utf8.encode('{"user":"ada@example.com"}');
      await storage.write('a', secret);

      expect(await storage.read('a'), secret);
      expect(await storage.keys(), ['a']);
      final stored = raw.entries['a']!;
      expect(_contains(stored, utf8.encode('ada@example.com')), isFalse);
      // version + nonce + ciphertext + tag.
      expect(stored.length, 1 + 12 + secret.length + 16);
      expect(stored.first, 1);
      expect(await storage.read('missing'), isNull);

      await storage.delete('a');
      expect(raw.entries, isEmpty);
    });

    test('uses a fresh nonce on every write', () async {
      final raw = MemoryStorage();
      final storage = EncryptedStorage(raw, key: _key(1));
      await storage.write('a', [1, 2, 3]);
      final first = raw.entries['a']!;
      await storage.write('a', [1, 2, 3]);
      final second = raw.entries['a']!;
      expect(first.sublist(1, 13), isNot(second.sublist(1, 13)));
      expect(first, isNot(second));
    });

    test('an entry moved to another key does not decrypt', () async {
      final raw = MemoryStorage();
      final storage = EncryptedStorage(raw, key: _key(1));
      await storage.write('trama.cache/file/aaa', [1, 2, 3]);
      await storage.write('trama.cache/file/bbb', [4, 5, 6]);
      await raw.write(
        'trama.cache/file/bbb',
        raw.entries['trama.cache/file/aaa']!,
      );

      expect(await storage.read('trama.cache/file/bbb'), isNull);
      // The swapped entry is dropped; the original is intact.
      expect(raw.entries.keys, ['trama.cache/file/aaa']);
      expect(await storage.read('trama.cache/file/aaa'), [1, 2, 3]);
    });

    test('a wrong key, tampered bytes, a plain text or a short value are '
        'misses that are deleted', () async {
      final raw = MemoryStorage();
      await EncryptedStorage(raw, key: _key(1)).write('wrong', [1, 2, 3]);
      await EncryptedStorage(raw, key: _key(2)).write('tampered', [1, 2, 3]);
      final tampered = [...raw.entries['tampered']!];
      tampered[tampered.length - 20] ^= 1;
      await raw.write('tampered', tampered);
      await raw.write('plain', _json({'namespace': 'shop'}));
      await raw.write('short', [1, 2, 3]);
      await raw.write('empty', const []);

      final storage = EncryptedStorage(raw, key: _key(2));
      for (final key in ['wrong', 'tampered', 'plain', 'short', 'empty']) {
        expect(await storage.read(key), isNull, reason: key);
      }
      expect(raw.entries, isEmpty);
    });

    test('a miss that cannot be deleted is still a miss', () async {
      final raw = _FlakyStorage();
      await raw.inner.write('plain', [1, 2, 3]);
      raw.failDeletes = true;
      final storage = EncryptedStorage(raw, key: _key(1));
      expect(await storage.read('plain'), isNull);
    });

    test('rotation: previous keys are read and the value moves to the '
        'current key', () async {
      final raw = MemoryStorage();
      await EncryptedStorage(raw, key: _key(1)).write('a', [1, 2, 3]);
      final before = raw.entries['a']!;

      final rotated = EncryptedStorage(
        raw,
        key: _key(2),
        previousKeys: [_key(9), _key(1)],
      );
      expect(await rotated.read('a'), [1, 2, 3]);
      expect(raw.entries['a'], isNot(before));
      // Now only the current key is needed.
      expect(await EncryptedStorage(raw, key: _key(2)).read('a'), [1, 2, 3]);
      // Writes use the current key.
      await rotated.write('b', [4]);
      expect(await EncryptedStorage(raw, key: _key(2)).read('b'), [4]);
      expect(await EncryptedStorage(raw, key: _key(1)).read('b'), isNull);
    });

    test('rotation: a failed re-write still returns the value', () async {
      final raw = _FlakyStorage();
      await EncryptedStorage(raw, key: _key(1)).write('a', [1, 2, 3]);
      raw.failWrites = true;
      final rotated = EncryptedStorage(
        raw,
        key: _key(2),
        previousKeys: [_key(1)],
      );
      expect(await rotated.read('a'), [1, 2, 3]);
      // Still under the old key, so the old key opens it next time.
      expect(await rotated.read('a'), [1, 2, 3]);
    });

    test('keys must have 32 bytes, and the error never shows them', () {
      final short = List<int>.filled(16, 0xAB);
      expect(
        () => EncryptedStorage(MemoryStorage(), key: short),
        throwsA(
          isA<ArgumentError>()
              .having((e) => e.name, 'name', 'key')
              .having((e) => '$e', 'text', contains('32 bytes'))
              .having((e) => '$e', 'text', isNot(contains('171'))),
        ),
      );
      expect(
        () => EncryptedStorage(
          MemoryStorage(),
          key: _key(1),
          previousKeys: [_key(2), short],
        ),
        throwsA(
          isA<ArgumentError>().having(
            (e) => e.name,
            'name',
            'previousKeys[1]',
          ),
        ),
      );
      expect(
        () => EncryptedStorage(
          MemoryStorage(),
          key: List<int>.filled(32, 256),
        ),
        throwsArgumentError,
      );
    });

    test(
      'the key is copied: changing the list later changes nothing',
      () async {
        final raw = MemoryStorage();
        final key = _key(1);
        final storage = EncryptedStorage(raw, key: key);
        key.fillRange(0, 32, 0);
        await storage.write('a', [1]);
        expect(await EncryptedStorage(raw, key: _key(1)).read('a'), [1]);
      },
    );

    test('newKey gives 32 random bytes', () {
      final a = EncryptedStorage.newKey();
      final b = EncryptedStorage.newKey();
      expect(a, hasLength(EncryptedStorage.keyLength));
      expect(a, isNot(b));
    });
  });

  group('StorageCache encryption', () {
    test('encrypts by default with the key', () async {
      final raw = MemoryStorage();
      final cache = StorageCache(raw, key: _key(1));
      expect(cache.encrypt, isTrue);
      await cache.writeManifest('shop', _json({'namespace': 'shop'}));
      await cache.writeManifestEtag('shop', '"etag-1"');
      await cache.writeFile('abc', _json({'sdui': 1}));

      expect(
        raw.entries.keys,
        unorderedEquals([
          'trama.cache/manifest/shop',
          'trama.cache/etag/shop',
          'trama.cache/file/abc',
        ]),
      );
      for (final value in raw.entries.values) {
        expect(_contains(value, utf8.encode('shop')), isFalse);
        expect(_contains(value, utf8.encode('etag-1')), isFalse);
        expect(_contains(value, utf8.encode('sdui')), isFalse);
      }
      expect(await cache.readManifest('shop'), _json({'namespace': 'shop'}));
      expect(await cache.readManifestEtag('shop'), '"etag-1"');
      expect(await cache.readFile('abc'), _json({'sdui': 1}));
      expect(await cache.files(), ['abc']);
      expect(await cache.manifests(), ['shop']);
    });

    test('without a key it fails fast and says how to provide one', () {
      expect(
        () => StorageCache(MemoryStorage()),
        throwsA(
          isA<ArgumentError>().having(
            (e) => e.message,
            'message',
            allOf(
              contains('key:'),
              contains('EncryptedStorage.newKey()'),
              contains('keystore'),
              contains('encrypt: false'),
            ),
          ),
        ),
      );
      expect(
        () => StorageCache(MemoryStorage(), key: [1, 2, 3]),
        throwsArgumentError,
      );
    });

    test('encrypt: false keeps the bytes as given and refuses a key', () async {
      final raw = MemoryStorage();
      final cache = StorageCache(raw, encrypt: false);
      await cache.writeFile('abc', [1, 2, 3]);
      expect(raw.entries['trama.cache/file/abc'], [1, 2, 3]);
      expect(
        () => StorageCache(raw, encrypt: false, key: _key(1)),
        throwsArgumentError,
      );
      expect(
        () => StorageCache(raw, encrypt: false, previousKeys: [_key(1)]),
        throwsArgumentError,
      );
    });

    test('a plain text cache of 0.0.2 is dropped on upgrade', () async {
      final raw = MemoryStorage({
        'trama.cache/manifest/shop': _json({'namespace': 'shop'}),
        'trama.cache/etag/shop': utf8.encode('"m1"'),
        'trama.cache/file/abc': _json({'sdui': 1}),
        'other/key': [1],
      });
      final cache = StorageCache(raw, key: _key(1));
      expect(await cache.readManifestEtag('shop'), isNull);
      expect(await cache.readManifest('shop'), isNull);
      expect(await cache.readFile('abc'), isNull);
      expect(raw.entries.keys, ['other/key']);
    });

    test('clear deletes everything under the prefix, and only that', () async {
      final raw = MemoryStorage({
        'other/key': [1],
      });
      final cache = StorageCache(raw, key: _key(1));
      await cache.writeManifest('shop', [1]);
      await cache.writeManifestEtag('shop', '"m1"');
      await cache.writeFile('abc', [2]);
      await cache.clear();
      expect(raw.entries.keys, ['other/key']);
      expect(await cache.files(), isEmpty);
      expect(await cache.manifests(), isEmpty);
    });

    test('the repository still checks the SHA-256 of the decrypted file, '
        'and reads the remote source after a wrong key', () async {
      final home = _json({
        'sdui': 1,
        'id': 'shop/home',
        'root': {'type': 'column'},
      });
      final hash = sha256(home);
      final manifest = _json({
        'manifest': 1,
        'namespace': 'shop',
        'package': 'shop_screens',
        'screens': [
          {
            'candidates': [
              {
                'bytes': home.length,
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
      });
      final remote = MapSource({
        'shop/manifest.json': manifest,
        'shop/files/home.0.json': home,
      });
      final raw = MemoryStorage();
      final registry = TramaRegistry<Object?>().freeze();

      final first = TramaRepository(
        registry: registry,
        remote: remote,
        cache: StorageCache(raw, key: _key(1)),
      );
      await first.load(ScreenId.parse('shop/home'));
      expect(raw.entries.keys, contains('trama.cache/file/$hash'));

      // The same key: the file comes from the cache.
      final again = await TramaRepository(
        registry: registry,
        remote: remote,
        cache: StorageCache(raw, key: _key(1)),
      ).load(ScreenId.parse('shop/home'));
      expect(again.origin, ScreenOrigin.cache);

      // A file that decrypts but whose hash does not match is dropped.
      await StorageCache(raw, key: _key(1)).writeFile(hash, _json({'x': 1}));
      final tampered = await TramaRepository(
        registry: registry,
        remote: remote,
        cache: StorageCache(raw, key: _key(1)),
      ).load(ScreenId.parse('shop/home'));
      expect(tampered.origin, ScreenOrigin.remote);
      expect(tampered.attempts.single.error, isA<HashMismatch>());

      // Another key: a miss, so the remote source answers.
      final other = await TramaRepository(
        registry: registry,
        remote: remote,
        cache: StorageCache(raw, key: _key(2)),
      ).load(ScreenId.parse('shop/home'));
      expect(other.origin, ScreenOrigin.remote);
      expect(other.attempts, isEmpty);
    });
  });
}
