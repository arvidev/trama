import 'dart:convert';

import 'package:crypto/crypto.dart';

/// Server negotiation, written from the rule of the compatibility guide
/// without the trama packages, as a back end in another language would:
/// the app sends the SHA-256 of its capabilities in `x-trama-capabilities`,
/// and the server answers a manifest where each screen keeps the first
/// candidate whose `requires` that app satisfies (or only the newest one,
/// when none fits).
final class Negotiator {
  /// Indexes the capabilities files of the released app versions.
  Negotiator(Iterable<Map<String, Object?>> released)
    : _byHash = {for (final caps in released) hashOf(caps): caps};

  final Map<String, Map<String, Object?>> _byHash;

  /// The hashes of the known app versions.
  Iterable<String> get hashes => _byHash.keys;

  /// The SHA-256 of [capabilities] as JSON with sorted keys and no spaces.
  static String hashOf(Map<String, Object?> capabilities) =>
      sha256.convert(utf8.encode(jsonEncode(_sorted(capabilities)))).toString();

  static Object? _sorted(Object? value) => switch (value) {
    final Map<Object?, Object?> map => {
      for (final key in map.keys.map((k) => '$k').toList()..sort())
        key: _sorted(map[key]),
    },
    final List<Object?> list => [for (final item in list) _sorted(item)],
    _ => value,
  };

  /// The manifest [bytes] for the app whose capabilities hash is [hash];
  /// the same bytes when the hash is unknown.
  List<int> manifestFor(List<int> bytes, String? hash) {
    final capabilities = hash == null ? null : _byHash[hash];
    if (capabilities == null) return bytes;
    final manifest = jsonDecode(utf8.decode(bytes)) as Map<String, Object?>;
    final screens = (manifest['screens']! as List).cast<Map<String, Object?>>();
    for (final screen in screens) {
      final candidates = (screen['candidates']! as List)
          .cast<Map<String, Object?>>();
      final chosen = candidates.firstWhere(
        (c) => fits(c['requires'], capabilities),
        orElse: () => candidates.first,
      );
      screen['candidates'] = [chosen];
    }
    return utf8.encode(jsonEncode(manifest));
  }

  /// Whether an app with [capabilities] opens a candidate that [requires].
  /// A category the server does not know fails closed.
  static bool fits(Object? requires, Map<String, Object?> capabilities) {
    if (requires is! Map) return false;
    for (final MapEntry(:key, :value) in requires.entries) {
      switch (key) {
        case 'sdui':
          final range = capabilities['sdui'];
          if (range is! List || value is! int) return false;
          if (value < (range.first as int) || value > (range.last as int)) {
            return false;
          }
        case 'expr':
          final grammar = capabilities['expr'];
          if (value is! int || grammar is! int || value > grammar) return false;
        case 'components' || 'actions' || 'functions' || 'services':
          final available = capabilities[key];
          if (value is! Map || available is! Map) return false;
          for (final MapEntry(key: name, value: version) in value.entries) {
            final has = available[name];
            if (has is! int || version is! int || has < version) return false;
          }
        default:
          return false;
      }
    }
    return true;
  }
}
