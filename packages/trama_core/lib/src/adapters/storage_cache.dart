import 'dart:convert';

import '../application/ports/cache.dart';
import '../application/ports/storage.dart';

/// [TramaCache] over a [TramaStorage]: manifests under
/// `<prefix>manifest/<namespace>`, their `ETag` under
/// `<prefix>etag/<namespace>` ([ManifestEtagCache]) and files under
/// `<prefix>file/<hash>`.
///
/// Bytes are stored as given, so any [TramaStorage] works, whatever codec
/// the documents use. With the default [prefix], the keys are
/// `trama.cache/manifest/shop` and `trama.cache/file/<sha256>`.
///
/// ```dart
/// final repository = TramaRepository(
///   registry: snapshot,
///   remote: cdn,
///   cache: StorageCache(MyDiskStorage()),
/// );
/// ```
///
/// The repository writes a manifest after every good remote read and a file
/// after every good remote download, and deletes a cached file whose hash
/// does not match. [manifests] and [files] list what is cached, so
/// `TramaRepository.prune` can delete the files no manifest selects any
/// more.
final class StorageCache implements ManifestEtagCache {
  /// Creates the cache over [storage], with keys starting with [prefix].
  const StorageCache(this.storage, {this.prefix = 'trama.cache/'});

  /// Where the bytes go.
  final TramaStorage storage;

  /// The start of every key this cache writes.
  final String prefix;

  String get _manifests => '${prefix}manifest/';

  String get _files => '${prefix}file/';

  String get _etags => '${prefix}etag/';

  @override
  Future<List<int>?> readManifest(String namespace) =>
      storage.read('$_manifests$namespace');

  @override
  Future<void> writeManifest(String namespace, List<int> bytes) =>
      storage.write('$_manifests$namespace', bytes);

  @override
  Future<String?> readManifestEtag(String namespace) async {
    final bytes = await storage.read('$_etags$namespace');
    return bytes == null ? null : utf8.decode(bytes);
  }

  @override
  Future<void> writeManifestEtag(String namespace, String? etag) => etag == null
      ? storage.delete('$_etags$namespace')
      : storage.write('$_etags$namespace', utf8.encode(etag));

  @override
  Future<List<int>?> readFile(String hash) => storage.read('$_files$hash');

  @override
  Future<void> writeFile(String hash, List<int> bytes) =>
      storage.write('$_files$hash', bytes);

  @override
  Future<void> deleteFile(String hash) => storage.delete('$_files$hash');

  @override
  Future<List<String>> files() async => [
    for (final key in await storage.keys(prefix: _files))
      key.substring(_files.length),
  ];

  @override
  Future<List<String>> manifests() async => [
    for (final key in await storage.keys(prefix: _manifests))
      key.substring(_manifests.length),
  ];
}
