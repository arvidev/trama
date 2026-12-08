import 'dart:convert';

import 'package:crypto/crypto.dart';

/// The text of `market/home` that release 2 of the screens changes.
const homeMarkerV1 = 'What do you need today?';

/// What release 2 shows instead of [homeMarkerV1].
const homeMarkerV2 = 'Fresh picks for today';

/// The exported screens in memory, for the tests that run without Docker
/// (the widget tests of the app): the files of `trama export`, by their
/// path (`market/manifest.json`, `market/files/home.<hash>.json`). The
/// Docker setup publishes the same files to trama_server instead.
///
/// Release 2 is derived from release 1 the way a deploy would publish it: a
/// new file for `market/home` (one text changed, so a new hash and a new
/// name) and a manifest that points to it instead of the old one.
final class ScreenStore {
  /// A store over the exported [files].
  ScreenStore(Map<String, List<int>> files) : _v1 = Map.unmodifiable(files) {
    _v2 = Map.unmodifiable(release2(_v1));
  }

  final Map<String, List<int>> _v1;
  late final Map<String, List<int>> _v2;

  /// The release served: 1 or 2.
  int release = 1;

  /// Screens whose files are served with bytes that do not match the
  /// SHA-256 of the manifest.
  final Set<String> corrupt = {};

  /// Every path of the release served.
  Iterable<String> get paths => (release == 2 ? _v2 : _v1).keys;

  /// The bytes of [path] in the release served, or `null`.
  List<int>? read(String path) {
    final files = release == 2 ? _v2 : _v1;
    final bytes = files[path];
    if (bytes == null) return null;
    if (corrupt.isNotEmpty && _corruptFiles(files).contains(path)) {
      return [...bytes, ...utf8.encode('\n')];
    }
    return bytes;
  }

  /// The ETag of [bytes]: a quoted prefix of their SHA-256.
  static String etagOf(List<int> bytes) =>
      '"${sha256.convert(bytes).toString().substring(0, 20)}"';

  Set<String> _corruptFiles(Map<String, List<int>> files) {
    final result = <String>{};
    for (final id in corrupt) {
      final namespace = id.split('/').first;
      final manifest = files['$namespace/manifest.json'];
      if (manifest == null) continue;
      for (final entry in _screens(manifest)) {
        if (entry['id'] != id) continue;
        for (final candidate in _candidates(entry)) {
          result.add('$namespace/${candidate['file']}');
        }
      }
    }
    return result;
  }

  static List<Map<String, Object?>> _screens(List<int> manifest) {
    final json = jsonDecode(utf8.decode(manifest)) as Map<String, Object?>;
    return (json['screens']! as List).cast<Map<String, Object?>>();
  }

  static List<Map<String, Object?>> _candidates(Map<String, Object?> entry) =>
      (entry['candidates']! as List).cast<Map<String, Object?>>();

  /// Release 1 with the newest candidate of `market/home` changed: the
  /// files of [v1] (`market/manifest.json` and the screen files, by path)
  /// plus a new home file, and a manifest that points to it. The tests in
  /// memory serve it; the integration tests publish it to trama_server
  /// through the publish API, the way a deploy would.
  static Map<String, List<int>> release2(Map<String, List<int>> v1) {
    final manifestBytes = v1['market/manifest.json'];
    if (manifestBytes == null) return v1;
    final manifest =
        jsonDecode(utf8.decode(manifestBytes)) as Map<String, Object?>;
    final screens = (manifest['screens']! as List).cast<Map<String, Object?>>();
    final result = {...v1};
    for (final entry in screens) {
      if (entry['id'] != 'market/home') continue;
      final candidates = _candidates(entry);
      final newest = candidates.first;
      final oldPath = 'market/${newest['file']}';
      final text = utf8.decode(v1[oldPath]!);
      if (!text.contains(homeMarkerV1)) {
        throw StateError('market/home does not show "$homeMarkerV1"');
      }
      final bytes = utf8.encode(text.replaceAll(homeMarkerV1, homeMarkerV2));
      final hash = sha256.convert(bytes).toString();
      final file = 'files/home.${hash.substring(0, 12)}.json';
      candidates[0] = {
        ...newest,
        'file': file,
        'hash': hash,
        'bytes': bytes.length,
      };
      result['market/$file'] = bytes;
    }
    result['market/manifest.json'] = utf8.encode(
      const JsonEncoder.withIndent('  ').convert(manifest),
    );
    return result;
  }
}
