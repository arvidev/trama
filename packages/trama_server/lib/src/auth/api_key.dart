import 'dart:convert';

import 'package:trama_core/export.dart' show sha256;

/// Checks the key of the publish API in constant time: both sides are
/// hashed first, so the comparison neither stops at the first different
/// character nor reveals the length of the key.
final class ApiKey {
  /// A checker for [key].
  ApiKey(String key) : _digest = _hash(key);

  final List<int> _digest;

  static List<int> _hash(String value) =>
      utf8.encode(sha256(utf8.encode(value)));

  /// Whether [candidate] is the key.
  bool matches(String? candidate) {
    if (candidate == null) return false;
    final digest = _hash(candidate);
    var difference = 0;
    for (var i = 0; i < _digest.length; i++) {
      difference |= _digest[i] ^ digest[i];
    }
    return difference == 0;
  }
}

/// The token of an `Authorization: Bearer <token>` header, or `null`.
String? bearerToken(String? header) {
  if (header == null) return null;
  final space = header.indexOf(' ');
  if (space < 0) return null;
  if (header.substring(0, space).toLowerCase() != 'bearer') return null;
  final token = header.substring(space + 1).trim();
  return token.isEmpty ? null : token;
}
