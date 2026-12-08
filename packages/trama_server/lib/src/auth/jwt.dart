import 'dart:convert';
import 'dart:typed_data';

import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';

/// Why a token was refused. The [reason] goes to the server log, never to
/// the client, and never contains the token.
final class TokenRejected implements Exception {
  /// A refusal for [reason].
  const TokenRejected(this.reason);

  /// A short description, such as `expired` or `unknown kid`.
  final String reason;

  @override
  String toString() => 'TokenRejected: $reason';
}

/// The claims of a token whose signature and claims were checked.
final class VerifiedToken {
  /// A token with [claims].
  const VerifiedToken(this.claims);

  /// The payload of the token.
  final Map<String, Object?> claims;
}

/// Finds the key that checks a token signed with [alg] by the key [kid].
abstract interface class KeyResolver {
  /// The key, or a [TokenRejected] when there is none that fits.
  Future<JWTKey> resolve({required String alg, String? kid});
}

/// Checks a JWS compact token (a JWT): its header, its signature with the
/// key of a [KeyResolver] and its claims.
///
/// The checks, all required:
///
/// - three base64url parts, at most [maxLength] characters;
/// - `alg` in [algorithms] (`none` never), no `crit` header, a `typ` (when
///   there is one) of `JWT` or `at+jwt`;
/// - a valid signature with a key of a type that fits `alg`;
/// - `exp` present and not past, `nbf` and `iat` not in the future, all
///   within [clockSkew];
/// - `iss` equal to [issuer] and the audience claim ([audienceClaim])
///   holding one of [audiences], when they are set.
///
/// Headers that point to keys (`jku`, `x5u`, `jwk`, `x5c`) are ignored:
/// keys only come from the [KeyResolver].
final class JwtVerifier {
  /// A verifier.
  JwtVerifier({
    required this.keys,
    required Set<String> algorithms,
    this.issuer,
    this.audiences = const {},
    this.audienceClaim = 'aud',
    this.clockSkew = const Duration(seconds: 60),
    DateTime Function()? now,
  }) : algorithms = {
         for (final alg in algorithms)
           if (alg.toLowerCase() != 'none') alg,
       },
       _now = now ?? DateTime.now;

  /// The largest token accepted, in characters.
  static const maxLength = 8192;

  static final _compact = RegExp(
    r'^[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+$',
  );

  /// Where the keys come from.
  final KeyResolver keys;

  /// The accepted `alg` values.
  final Set<String> algorithms;

  /// The expected `iss`, when set.
  final String? issuer;

  /// The accepted audiences, when not empty.
  final Set<String> audiences;

  /// The claim checked against [audiences].
  final String audienceClaim;

  /// How far the clocks may be off.
  final Duration clockSkew;

  final DateTime Function() _now;

  /// Checks [token]; a [TokenRejected] tells why it is refused.
  Future<VerifiedToken> verify(String token) async {
    if (token.length > maxLength) throw const TokenRejected('too long');
    if (!_compact.hasMatch(token)) throw const TokenRejected('malformed');
    final parts = token.split('.');
    final header = _json(parts[0], 'header');
    final alg = header['alg'];
    if (alg is! String) throw const TokenRejected('no alg');
    if (alg.toLowerCase() == 'none' || !algorithms.contains(alg)) {
      throw TokenRejected('alg $alg not accepted');
    }
    if (header.containsKey('crit')) {
      throw const TokenRejected('crit header not supported');
    }
    final typ = header['typ'];
    if (typ != null) {
      final type = typ is String
          ? typ.toLowerCase().replaceFirst('application/', '')
          : null;
      if (type != 'jwt' && type != 'at+jwt') {
        throw const TokenRejected('typ not accepted');
      }
    }
    final kid = header['kid'];
    if (kid != null && kid is! String) throw const TokenRejected('bad kid');
    final key = await keys.resolve(alg: alg, kid: kid as String?);
    final algorithm = _algorithm(alg);
    final signature = _bytes(parts[2]);
    final expected = _signatureLength(alg);
    if (expected != null && signature.length != expected) {
      throw const TokenRejected('bad signature');
    }
    bool valid;
    try {
      valid = algorithm.verify(
        key,
        Uint8List.fromList(utf8.encode('${parts[0]}.${parts[1]}')),
        signature,
      );
    } on Object {
      valid = false;
    }
    if (!valid) throw const TokenRejected('bad signature');
    final claims = _json(parts[1], 'payload');
    _checkClaims(claims);
    return VerifiedToken(claims);
  }

  void _checkClaims(Map<String, Object?> claims) {
    final now = _now().toUtc().millisecondsSinceEpoch / 1000;
    final skew = clockSkew.inMilliseconds / 1000;
    final exp = claims['exp'];
    if (exp is! num) throw const TokenRejected('no exp');
    if (now > exp + skew) throw const TokenRejected('expired');
    final nbf = claims['nbf'];
    if (nbf != null) {
      if (nbf is! num) throw const TokenRejected('bad nbf');
      if (now + skew < nbf) throw const TokenRejected('not yet valid');
    }
    final iat = claims['iat'];
    if (iat != null) {
      if (iat is! num) throw const TokenRejected('bad iat');
      if (now + skew < iat) throw const TokenRejected('issued in the future');
    }
    final issuer = this.issuer;
    if (issuer != null && claims['iss'] != issuer) {
      throw const TokenRejected('wrong issuer');
    }
    if (audiences.isNotEmpty) {
      final aud = claims[audienceClaim];
      final values = switch (aud) {
        final String one => [one],
        final List<Object?> many => many,
        _ => const <Object?>[],
      };
      if (!values.any(audiences.contains)) {
        throw const TokenRejected('wrong audience');
      }
    }
  }

  static Map<String, Object?> _json(String part, String what) {
    try {
      final value = jsonDecode(utf8.decode(_bytes(part)));
      if (value is Map<String, Object?>) return value;
    } on FormatException {
      // Falls through.
    }
    throw TokenRejected('bad $what');
  }

  static Uint8List _bytes(String part) {
    try {
      return base64Url.decode(base64Url.normalize(part));
    } on FormatException {
      throw const TokenRejected('bad base64url');
    }
  }

  static int? _signatureLength(String alg) => switch (alg) {
    'ES256' => 64,
    'ES384' => 96,
    'ES512' => 132,
    'EdDSA' => 64,
    'HS256' => 32,
    _ => null,
  };

  static JWTAlgorithm _algorithm(String alg) => switch (alg) {
    'HS256' => JWTAlgorithm.HS256,
    'RS256' => JWTAlgorithm.RS256,
    'RS384' => JWTAlgorithm.RS384,
    'RS512' => JWTAlgorithm.RS512,
    'PS256' => JWTAlgorithm.PS256,
    'PS384' => JWTAlgorithm.PS384,
    'PS512' => JWTAlgorithm.PS512,
    'ES256' => JWTAlgorithm.ES256,
    'ES384' => JWTAlgorithm.ES384,
    'ES512' => JWTAlgorithm.ES512,
    'EdDSA' => JWTAlgorithm.EdDSA,
    _ => throw TokenRejected('alg $alg not supported'),
  };
}

/// The key of the hs256 mode: one shared secret, for local testing.
final class SecretKeyResolver implements KeyResolver {
  /// A resolver that answers [secret] for `HS256`.
  SecretKeyResolver(String secret) : _key = SecretKey(secret);

  final SecretKey _key;

  @override
  Future<JWTKey> resolve({required String alg, String? kid}) async {
    if (alg != 'HS256') throw TokenRejected('alg $alg not accepted');
    return _key;
  }
}
