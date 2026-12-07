import 'dart:io';

import '../application/ports/storage.dart';

/// Disk-backed [TramaStorage] that keeps each key as a file under [directory].
///
/// Keys are percent-encoded with a fixed prefix so arbitrary namespaces,
/// hashes and slashes map safely to file names without colliding with `.` or
/// `..`. Writes go through a sibling temporary file and atomic `rename`, so a
/// crash mid-write never leaves a partial manifest or screen file behind.
///
/// ```dart
/// import 'dart:io';
/// import 'package:trama_core/io.dart';
/// import 'package:trama_core/trama.dart';
///
/// final storage = FileStorage(Directory('/path/to/app/cache/trama'));
/// final cache = StorageCache(storage);
/// ```
final class FileStorage implements TramaStorage {
  /// Creates a storage rooted at [directory] (created lazily on first write).
  FileStorage(this.directory);

  /// Directory where entries are stored.
  final Directory directory;

  static const _entryPrefix = 'k_';
  static var _tempCounter = 0;

  File _fileFor(String key) => File(
    '${directory.path}${Platform.pathSeparator}'
    '$_entryPrefix${Uri.encodeComponent(key)}',
  );

  @override
  Future<List<int>?> read(String key) async {
    final file = _fileFor(key);
    try {
      return await file.readAsBytes();
    } on PathNotFoundException {
      return null;
    } on FileSystemException {
      if (!file.existsSync()) return null;
      rethrow;
    }
  }

  @override
  Future<void> write(String key, List<int> value) async {
    await directory.create(recursive: true);
    final target = _fileFor(key);
    final temp = File(
      '${directory.path}${Platform.pathSeparator}'
      '.tmp_${pid}_${_tempCounter++}',
    );
    try {
      await temp.writeAsBytes(value, flush: true);
      await temp.rename(target.path);
    } catch (_) {
      try {
        if (temp.existsSync()) await temp.delete();
      } on FileSystemException {
        // Best-effort cleanup of the temporary file.
      }
      rethrow;
    }
  }

  @override
  Future<void> delete(String key) async {
    final file = _fileFor(key);
    try {
      await file.delete();
    } on PathNotFoundException {
      // Removing a missing key is a no-op.
    } on FileSystemException {
      if (!file.existsSync()) return;
      rethrow;
    }
  }

  @override
  Future<List<String>> keys({String prefix = ''}) async {
    if (!directory.existsSync()) return const [];
    final result = <String>[];
    await for (final entity in directory.list(followLinks: false)) {
      if (entity is! File) continue;
      final name = _basename(entity.path);
      if (!name.startsWith(_entryPrefix)) continue;
      final decoded = Uri.decodeComponent(name.substring(_entryPrefix.length));
      if (decoded.startsWith(prefix)) result.add(decoded);
    }
    result.sort();
    return result;
  }

  static String _basename(String path) {
    final sep = path.lastIndexOf(Platform.pathSeparator);
    final slash = path.lastIndexOf('/');
    final index = sep > slash ? sep : slash;
    return index < 0 ? path : path.substring(index + 1);
  }
}
