import 'dart:io';
import 'dart:math';

import 'package:path/path.dart' as p;

import 'storage.dart';

/// A [ScreenStorage] on a local folder (the Docker volume).
///
/// [put] writes a temporary file next to the target and renames it over
/// the target, which replaces it at once on the same file system. Reads
/// resolve symbolic links and refuse anything outside [root].
final class DiskStorage implements ScreenStorage {
  /// A storage in [root], created when missing.
  DiskStorage(String root)
    : root = p.normalize(p.absolute(root)),
      _random = Random.secure() {
    Directory(this.root).createSync(recursive: true);
    _realRoot = Directory(this.root).resolveSymbolicLinksSync();
  }

  /// The folder.
  final String root;

  late final String _realRoot;
  final Random _random;

  String _path(String key) {
    checkKey(key);
    return p.joinAll([root, ...key.split('/')]);
  }

  Future<bool> _inside(String path) async {
    try {
      final real = await File(path).resolveSymbolicLinks();
      return p.isWithin(_realRoot, real);
    } on FileSystemException {
      return false;
    }
  }

  @override
  Future<List<int>?> read(String key) async {
    final path = _path(key);
    if (!await _inside(path)) return null;
    try {
      return await File(path).readAsBytes();
    } on FileSystemException {
      return null;
    }
  }

  @override
  Future<bool> exists(String key) async {
    final path = _path(key);
    return await _inside(path) && await File(path).exists();
  }

  @override
  Future<void> put(String key, List<int> bytes) async {
    final path = _path(key);
    final folder = Directory(p.dirname(path));
    await folder.create(recursive: true);
    if (!p.isWithin(_realRoot, await folder.resolveSymbolicLinks())) {
      throw FileSystemException('outside of the storage', path);
    }
    final suffix = _random.nextInt(1 << 32).toRadixString(16);
    final temp = File(p.join(folder.path, '.${p.basename(path)}.$suffix.tmp'));
    try {
      await temp.writeAsBytes(bytes, flush: true);
      await temp.rename(path);
    } on Object {
      if (await temp.exists()) await temp.delete();
      rethrow;
    }
  }

  @override
  Future<void> delete(String key) async {
    final path = _path(key);
    if (!await _inside(path)) return;
    try {
      await File(path).delete();
    } on FileSystemException {
      // Already gone.
    }
  }
}

/// A [ScreenStorage] in memory, for tests.
final class MemoryStorage implements ScreenStorage {
  /// The objects, by key.
  final Map<String, List<int>> objects = {};

  @override
  Future<List<int>?> read(String key) async {
    checkKey(key);
    return objects[key];
  }

  @override
  Future<bool> exists(String key) async {
    checkKey(key);
    return objects.containsKey(key);
  }

  @override
  Future<void> put(String key, List<int> bytes) async {
    checkKey(key);
    objects[key] = List.unmodifiable(bytes);
  }

  @override
  Future<void> delete(String key) async {
    checkKey(key);
    objects.remove(key);
  }
}
