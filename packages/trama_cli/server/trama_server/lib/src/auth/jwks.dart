import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';

import 'jwt.dart';

/// Reads the body of a JWKS URL; throws when it cannot.
typedef JwksFetcher = Future<String> Function();

/// One public key of a JWKS, with what it may verify.
final class _Jwk {
  _Jwk(this.kid, this.kty, this.alg, this.crv, this.key);

  final String? kid;
  final String kty;
  final String? alg;
  final String? crv;
  final JWTKey key;

  bool fits(String algorithm) {
    if (alg != null && alg != algorithm) return false;
    return switch (algorithm) {
      'RS256' || 'RS384' || 'RS512' => kty == 'RSA',
      'PS256' || 'PS384' || 'PS512' => kty == 'RSA',
      'ES256' => kty == 'EC' && crv == 'P-256',
      'ES384' => kty == 'EC' && crv == 'P-384',
      'ES512' => kty == 'EC' && crv == 'P-521',
      'EdDSA' => kty == 'OKP' && crv == 'Ed25519',
      _ => false,
    };
  }
}

/// The public keys of an identity provider, read from its JWKS URL.
///
/// The keys are kept for [ttl]. A token signed by a `kid` that is not
/// among them reads the JWKS again (the provider rotated its keys), at
/// most once every [minRefreshInterval], so tokens with made-up `kid`s
/// cannot make the server hammer the provider. When the provider cannot
/// be read, the keys read before stay in use.
///
/// Keys that are not for signatures (`use` other than `sig`), private or
/// symmetric keys, and RSA keys under 2048 bits are skipped.
final class JwksKeyResolver implements KeyResolver {
  /// A resolver over what [fetch] reads.
  JwksKeyResolver({
    required this.fetch,
    this.ttl = const Duration(minutes: 10),
    this.minRefreshInterval = const Duration(seconds: 30),
    DateTime Function()? now,
    void Function(String message)? log,
  }) : _now = now ?? DateTime.now,
       _log = log ?? ((_) {});

  /// Reads the JWKS.
  final JwksFetcher fetch;

  /// How long the keys are used before being read again.
  final Duration ttl;

  /// The shortest time between two reads.
  final Duration minRefreshInterval;

  final DateTime Function() _now;
  final void Function(String) _log;

  List<_Jwk> _keys = const [];
  DateTime? _fetchedAt;
  DateTime? _attemptedAt;
  Future<void>? _inFlight;

  /// How many times the JWKS was read (for the tests).
  int fetches = 0;

  @override
  Future<JWTKey> resolve({required String alg, String? kid}) async {
    final fetchedAt = _fetchedAt;
    if (fetchedAt == null || _now().difference(fetchedAt) >= ttl) {
      await _refresh();
    }
    var key = _find(alg, kid);
    if (key == null && kid != null && !_keys.any((k) => k.kid == kid)) {
      await _refresh();
      key = _find(alg, kid);
    }
    if (key == null) {
      throw TokenRejected(
        kid == null ? 'no key for $alg' : 'unknown kid or wrong key type',
      );
    }
    return key;
  }

  /// Reads the JWKS now, unless it was tried less than
  /// [minRefreshInterval] ago; concurrent callers share one read.
  Future<void> refresh() => _refresh();

  JWTKey? _find(String alg, String? kid) {
    final fitting = [
      for (final key in _keys)
        if ((kid == null || key.kid == kid) && key.fits(alg)) key,
    ];
    if (kid == null && fitting.length != 1) return null;
    return fitting.isEmpty ? null : fitting.first.key;
  }

  Future<void> _refresh() {
    final inFlight = _inFlight;
    if (inFlight != null) return inFlight;
    final attempted = _attemptedAt;
    if (attempted != null &&
        _now().difference(attempted) < minRefreshInterval) {
      return Future.value();
    }
    _attemptedAt = _now();
    final future = _inFlight = _read().whenComplete(() => _inFlight = null);
    return future;
  }

  Future<void> _read() async {
    fetches++;
    try {
      final keys = _parse(await fetch());
      if (keys.isEmpty) {
        _log('the JWKS has no usable signing key; keeping the previous keys');
        return;
      }
      _keys = keys;
      _fetchedAt = _now();
    } on Object catch (error) {
      _log(
        'could not read the JWKS (${_describe(error)}); '
        '${_keys.isEmpty ? 'no keys yet' : 'keeping the previous keys'}',
      );
    }
  }

  static String _describe(Object error) => switch (error) {
    final HttpException e => e.message,
    final SocketException e => e.message,
    final TimeoutException _ => 'timeout',
    final FormatException _ => 'invalid JSON',
    _ => error.runtimeType.toString(),
  };

  /// The usable keys of the JWKS [body].
  static List<_Jwk> _parse(String body) {
    final json = jsonDecode(body);
    if (json is! Map || json['keys'] is! List) {
      throw const FormatException('a JWKS has a "keys" list');
    }
    return [
      for (final entry in json['keys'] as List)
        if (_jwk(entry) case final key?) key,
    ];
  }

  static _Jwk? _jwk(Object? entry) {
    if (entry is! Map<String, Object?>) return null;
    final kty = entry['kty'];
    if (kty is! String || !const {'RSA', 'EC', 'OKP'}.contains(kty)) {
      return null;
    }
    final use = entry['use'];
    if (use != null && use != 'sig') return null;
    final ops = entry['key_ops'];
    if (ops != null && (ops is! List || !ops.contains('verify'))) return null;
    // A JWKS is public: a private member means something is wrong with it.
    if (entry.containsKey('d')) return null;
    final kid = entry['kid'];
    final alg = entry['alg'];
    final crv = entry['crv'];
    if (kty == 'RSA') {
      final n = entry['n'];
      if (n is! String) return null;
      try {
        final modulus = base64Url.decode(base64Url.normalize(n));
        final leading = modulus.indexWhere((byte) => byte != 0);
        if (leading < 0 || (modulus.length - leading) * 8 < 2048) return null;
      } on FormatException {
        return null;
      }
    }
    try {
      return _Jwk(
        kid is String ? kid : null,
        kty,
        alg is String ? alg : null,
        crv is String ? crv : null,
        JWTKey.fromJWK(entry),
      );
    } on Object {
      return null;
    }
  }
}

/// Reads [url] with a timeout and a size limit, for [JwksKeyResolver].
JwksFetcher httpJwksFetcher(
  Uri url, {
  Duration timeout = const Duration(seconds: 5),
  int maxBytes = 512 * 1024,
}) => () async {
  final client = HttpClient()..connectionTimeout = timeout;
  try {
    final request = await client.getUrl(url).timeout(timeout);
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    final response = await request.close().timeout(timeout);
    if (response.statusCode != 200) {
      await response.drain<void>();
      throw HttpException('status ${response.statusCode}');
    }
    final bytes = <int>[];
    await for (final chunk in response.timeout(timeout)) {
      bytes.addAll(chunk);
      if (bytes.length > maxBytes) throw const HttpException('too large');
    }
    return utf8.decode(bytes);
  } finally {
    client.close(force: true);
  }
};
