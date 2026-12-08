import 'dart:async';
import 'dart:convert';

import 'package:trama_core/export.dart' show sha256;
import 'package:trama_core/trama.dart' show Manifest, TramaFormatException;

import 'names.dart';
import 'storage/storage.dart';

/// Why a publish request is refused, with the HTTP [status] it answers.
final class PublishException implements Exception {
  /// A refusal.
  const PublishException(this.status, this.code, this.message, [this.details]);

  /// The HTTP status: 400, 404, 409 or 422.
  final int status;

  /// A stable code for scripts (`hash-mismatch`, `missing-files`...).
  final String code;

  /// What happened, for people.
  final String message;

  /// More, such as the missing files.
  final Object? details;

  /// The JSON body of the answer.
  Map<String, Object?> toJson() => {
    'error': code,
    'message': message,
    if (details != null) 'details': details,
  };

  @override
  String toString() => 'PublishException($status $code: $message)';
}

/// What an upload did.
enum UploadResult {
  /// The file was written.
  created,

  /// The same file was there already.
  unchanged,
}

/// A manifest kept for rollback, and whether it is the live one.
typedef HistoryEntry = ({String id, bool live});

/// The publish operations of one storage, the same as
/// `scripts/trama_publish.sh` does on a bucket:
///
/// - [upload] writes an immutable screen file after checking that its
///   content has the hash of its name;
/// - [commit] checks a manifest (it parses, it is of the namespace, every
///   file it lists is there with its hash and size), keeps a copy in
///   `manifests/<id>.json`, lists it in `manifests/index.txt`, replaces
///   `manifest.json` at once and deletes the copies past [keep];
/// - [rollback] writes a kept copy back to `manifest.json`;
/// - [history] lists the kept copies and which one is live.
///
/// Files are never deleted: older app versions may still open older
/// candidates. Operations on one namespace run one at a time in this
/// process; run a single instance of the server per storage.
final class Publisher {
  /// A publisher on [storage].
  Publisher(this.storage, {this.keep = 10, DateTime Function()? now})
    : _now = now ?? DateTime.now;

  /// Where the screens are.
  final ScreenStorage storage;

  /// How many manifests are kept for rollback.
  final int keep;

  final DateTime Function() _now;
  final Map<String, Future<void>> _locks = {};

  Future<T> _locked<T>(String namespace, Future<T> Function() body) {
    final previous = _locks[namespace] ?? Future<void>.value();
    final result = previous.then((_) => body());
    final done = result.then<void>((_) {}, onError: (Object _) {});
    _locks[namespace] = done;
    unawaited(
      done.then((_) {
        if (identical(_locks[namespace], done)) _locks.remove(namespace);
      }),
    );
    return result;
  }

  /// Writes the screen [file] (`files/home.5713e4190c7c.json`) of
  /// [namespace].
  Future<UploadResult> upload(
    String namespace,
    String file,
    List<int> bytes,
  ) async {
    final hash = Names.fileHash(file);
    if (hash == null) {
      throw PublishException(
        400,
        Names.isSourceMap(file) ? 'source-map' : 'bad-name',
        Names.isSourceMap(file)
            ? 'source maps are not published; skip files/**/*.map.json'
            : 'not a screen file name: files/<name>.<12 hex>.json',
      );
    }
    final actual = sha256(bytes);
    if (!actual.startsWith(hash)) {
      throw PublishException(
        422,
        'hash-mismatch',
        'the content does not have the hash of its name',
        {'expected': hash, 'actual': actual.substring(0, 12)},
      );
    }
    try {
      if (jsonDecode(utf8.decode(bytes)) is! Map) throw const FormatException();
    } on FormatException {
      throw const PublishException(
        422,
        'bad-json',
        'a screen file is a JSON object',
      );
    }
    final key = '$namespace/$file';
    return _locked(namespace, () async {
      final existing = await storage.read(key);
      if (existing != null) {
        if (sha256(existing) == actual) return UploadResult.unchanged;
        throw const PublishException(
          409,
          'conflict',
          'another file with this name is there; files never change',
        );
      }
      await storage.put(key, bytes);
      return UploadResult.created;
    });
  }

  /// Whether [file] of [namespace] is there.
  Future<bool> hasFile(String namespace, String file) async {
    if (Names.fileHash(file) == null) return false;
    return storage.exists('$namespace/$file');
  }

  /// Publishes the manifest [bytes] of [namespace]; answers its id.
  Future<String> commit(String namespace, List<int> bytes) =>
      _locked(namespace, () async {
        final Manifest manifest;
        try {
          manifest = Manifest.parse(utf8.decode(bytes));
        } on FormatException catch (error) {
          throw PublishException(400, 'bad-manifest', error.message);
        } on TramaFormatException catch (error) {
          throw PublishException(400, 'bad-manifest', error.toString());
        }
        if (manifest.namespace != namespace) {
          throw PublishException(
            422,
            'wrong-namespace',
            'the manifest is of namespace "${manifest.namespace}"',
          );
        }
        await _checkFiles(namespace, manifest, verifyHashes: true);
        final id = Names.manifestId(_now(), sha256(bytes));
        final index = await _index(namespace);
        if (!index.contains(id)) index.add(id);
        await storage.put('$namespace/manifests/$id.json', bytes);
        await _writeIndex(namespace, index);
        await storage.put('$namespace/manifest.json', bytes);
        if (index.length > keep) {
          final dropped = index.sublist(0, index.length - keep);
          await _writeIndex(namespace, index.sublist(index.length - keep));
          for (final old in dropped) {
            await storage.delete('$namespace/manifests/$old.json');
          }
        }
        return id;
      });

  /// Writes the kept manifest [id] (by default the one before the live
  /// one) back to `manifest.json`; answers the id now live.
  Future<String> rollback(String namespace, {String? id}) =>
      _locked(namespace, () async {
        final index = await _index(namespace);
        var target = id;
        if (target == null) {
          final live = await _liveId(namespace, index);
          if (live == null) {
            throw const PublishException(
              409,
              'unknown-live',
              'the live manifest is not among the kept ones; pass the id',
            );
          }
          final at = index.lastIndexOf(live);
          if (at == 0) {
            throw PublishException(
              409,
              'oldest',
              '$live is the oldest manifest kept; nothing to roll back to',
            );
          }
          target = index[at - 1];
        }
        if (!Names.isManifestId(target) || !index.contains(target)) {
          throw PublishException(
            404,
            'unknown-id',
            '"$target" is not a kept manifest (see history)',
          );
        }
        final bytes = await storage.read('$namespace/manifests/$target.json');
        if (bytes == null) {
          throw PublishException(
            409,
            'missing-copy',
            'manifests/$target.json is gone',
          );
        }
        final Manifest manifest;
        try {
          manifest = Manifest.parse(utf8.decode(bytes));
        } on Object {
          throw PublishException(
            409,
            'bad-copy',
            'manifests/$target.json is not a valid manifest',
          );
        }
        await _checkFiles(namespace, manifest, verifyHashes: false);
        await storage.put('$namespace/manifest.json', bytes);
        return target;
      });

  /// The kept manifests, oldest first, and which one is live.
  Future<List<HistoryEntry>> history(String namespace) async {
    final index = await _index(namespace);
    final live = await _liveId(namespace, index);
    return [for (final id in index) (id: id, live: id == live)];
  }

  /// The live manifest, or `null`.
  Future<List<int>?> current(String namespace) =>
      storage.read('$namespace/manifest.json');

  Future<void> _checkFiles(
    String namespace,
    Manifest manifest, {
    required bool verifyHashes,
  }) async {
    final missing = <String>[];
    final mismatched = <String>[];
    final seen = <String>{};
    for (final screen in manifest.screens) {
      for (final candidate in screen.candidates) {
        final file = candidate.file;
        if (!seen.add(file)) continue;
        final hash = Names.fileHash(file);
        if (hash == null || !candidate.hash.startsWith(hash)) {
          throw PublishException(
            422,
            'bad-file',
            '${screen.id} lists "$file", which is not a screen file name '
                'with its hash',
          );
        }
        final key = '$namespace/$file';
        if (!verifyHashes) {
          if (!await storage.exists(key)) missing.add(file);
          continue;
        }
        final stored = await storage.read(key);
        if (stored == null) {
          missing.add(file);
        } else if (stored.length != candidate.bytes ||
            sha256(stored) != candidate.hash) {
          mismatched.add(file);
        }
      }
    }
    if (missing.isNotEmpty || mismatched.isNotEmpty) {
      throw PublishException(
        422,
        'missing-files',
        'upload every file the manifest lists before committing it',
        {'missing': missing, 'mismatched': mismatched},
      );
    }
  }

  Future<List<String>> _index(String namespace) async {
    final bytes = await storage.read('$namespace/manifests/index.txt');
    if (bytes == null) return [];
    return [
      for (final line in utf8.decode(bytes).split('\n'))
        if (Names.isManifestId(line.trim())) line.trim(),
    ];
  }

  Future<void> _writeIndex(String namespace, List<String> ids) => storage.put(
    '$namespace/manifests/index.txt',
    utf8.encode(ids.map((id) => '$id\n').join()),
  );

  Future<String?> _liveId(String namespace, List<String> index) async {
    final live = await storage.read('$namespace/manifest.json');
    if (live == null) return null;
    final hash = sha256(live).substring(0, 12);
    for (final id in index.reversed) {
      if (id.endsWith('-$hash')) return id;
    }
    return null;
  }
}
