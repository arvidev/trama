import 'dart:convert';

import '../application/ports/cache.dart';
import '../application/ports/storage.dart';
import 'encrypted_storage.dart';

/// [TramaCache] over a [TramaStorage]: manifests under
/// `<prefix>manifest/<namespace>`, their `ETag` under
/// `<prefix>etag/<namespace>` ([ManifestEtagCache]) and files under
/// `<prefix>file/<hash>`.
///
/// **Encrypted by default.** Every value goes through an
/// [EncryptedStorage] (AES-256-GCM, a random nonce per write, the storage
/// key bound as associated data), so manifests, screen files and `ETag`s
/// are never kept in plain text. Pass the 32-byte [key] the app keeps in
/// the platform keystore, never in its source code; `encrypt: false`
/// stores the bytes as given (tests, or a storage that already encrypts).
///
/// ```dart
/// // The key comes from the platform keystore (flutter_secure_storage);
/// // generate it once with EncryptedStorage.newKey().
/// final repository = TramaRepository(
///   registry: snapshot,
///   remote: cdn,
///   cache: StorageCache(FileStorage(dir), key: cacheKey),
/// );
/// ```
///
/// A value that does not decrypt (another key, tampered bytes, a cache
/// written in plain text by trama 0.0.2) is a miss: it is deleted and the
/// repository reads the remote source again. To rotate the key, pass the
/// new one as [key] and the old ones in [previousKeys]: what they open is
/// read and written again with [key]. The repository still checks the
/// SHA-256 of every file on the decrypted bytes.
///
/// The repository writes a manifest after every good remote read and a file
/// after every good remote download, and deletes a cached file whose hash
/// does not match. [manifests] and [files] list what is cached, so
/// `TramaRepository.prune` can delete the files no manifest selects any
/// more; [clear] deletes everything, as on logout. With the default
/// [prefix], the keys are `trama.cache/manifest/shop` and
/// `trama.cache/file/<sha256>`.
final class StorageCache implements ManifestEtagCache {
  /// Creates the cache over [storage], with keys starting with [prefix].
  ///
  /// With [encrypt] (the default), [key] is required: 32 bytes, kept by
  /// the app in the platform keystore; [previousKeys] are only read, to
  /// rotate the key. Throws an [ArgumentError] when [encrypt] is `true` and
  /// there is no [key], when a key does not have 32 bytes, and when
  /// [encrypt] is `false` and a key is given anyway.
  StorageCache(
    this.storage, {
    List<int>? key,
    List<List<int>> previousKeys = const [],
    this.encrypt = true,
    this.prefix = 'trama.cache/',
  }) : _bytes = _bytesOf(storage, key, previousKeys, encrypt: encrypt);

  /// Where the bytes go: encrypted when [encrypt] is `true`.
  final TramaStorage storage;

  /// Whether the values are encrypted before they reach [storage].
  final bool encrypt;

  /// The start of every key this cache writes.
  final String prefix;

  /// [storage], behind an [EncryptedStorage] when [encrypt] is `true`.
  final TramaStorage _bytes;

  static TramaStorage _bytesOf(
    TramaStorage storage,
    List<int>? key,
    List<List<int>> previousKeys, {
    required bool encrypt,
  }) {
    if (!encrypt) {
      if (key != null || previousKeys.isNotEmpty) {
        throw ArgumentError(
          'a key was given with encrypt: false. Drop the key, or drop '
              'encrypt: false to encrypt the cache with it.',
          'key',
        );
      }
      return storage;
    }
    if (key == null) {
      throw ArgumentError(
        'StorageCache encrypts the cache by default and needs a key: pass '
            'key: with ${EncryptedStorage.keyLength} bytes the app generates '
            'once with EncryptedStorage.newKey() and keeps in the platform '
            'keystore (never in the source code), or pass encrypt: false to '
            'keep the cache in plain text.',
        'key',
      );
    }
    return EncryptedStorage(storage, key: key, previousKeys: previousKeys);
  }

  String get _manifests => '${prefix}manifest/';

  String get _files => '${prefix}file/';

  String get _etags => '${prefix}etag/';

  @override
  Future<List<int>?> readManifest(String namespace) =>
      _bytes.read('$_manifests$namespace');

  @override
  Future<void> writeManifest(String namespace, List<int> bytes) =>
      _bytes.write('$_manifests$namespace', bytes);

  @override
  Future<String?> readManifestEtag(String namespace) async {
    final bytes = await _bytes.read('$_etags$namespace');
    return bytes == null ? null : utf8.decode(bytes);
  }

  @override
  Future<void> writeManifestEtag(String namespace, String? etag) => etag == null
      ? _bytes.delete('$_etags$namespace')
      : _bytes.write('$_etags$namespace', utf8.encode(etag));

  @override
  Future<List<int>?> readFile(String hash) => _bytes.read('$_files$hash');

  @override
  Future<void> writeFile(String hash, List<int> bytes) =>
      _bytes.write('$_files$hash', bytes);

  @override
  Future<void> deleteFile(String hash) => _bytes.delete('$_files$hash');

  @override
  Future<List<String>> files() async => [
    for (final key in await _bytes.keys(prefix: _files))
      key.substring(_files.length),
  ];

  @override
  Future<List<String>> manifests() async => [
    for (final key in await _bytes.keys(prefix: _manifests))
      key.substring(_manifests.length),
  ];

  /// Deletes everything this cache holds (every key under [prefix]): the
  /// manifests, their `ETag`s and the files, as on logout. Call
  /// `TramaRepository.expire` too, so the manifests kept in memory are read
  /// again.
  Future<void> clear() async {
    for (final key in await _bytes.keys(prefix: prefix)) {
      await _bytes.delete(key);
    }
  }
}
