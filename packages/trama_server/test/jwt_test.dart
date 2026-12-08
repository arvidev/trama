import 'dart:convert';
import 'dart:io';

import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart' show SecretKey;
import 'package:test/test.dart';
import 'package:trama_server/trama_server.dart';

import 'support.dart';

void main() {
  late TestKey rsa;
  late TestKey ec;
  late FakeJwks provider;
  late DateTime now;

  setUpAll(() {
    rsa = rsaKey('rsa-1');
    ec = ecKey('ec-1');
  });

  setUp(() {
    provider = FakeJwks([rsa, ec]);
    now = testNow;
  });

  JwtVerifier verifier({
    Set<String> algorithms = const {'RS256', 'ES256'},
    Set<String> audiences = const {audience},
    String audienceClaim = 'aud',
  }) => JwtVerifier(
    keys: JwksKeyResolver(fetch: provider.fetch, now: () => now),
    algorithms: algorithms,
    issuer: issuer,
    audiences: audiences,
    audienceClaim: audienceClaim,
    now: () => now,
  );

  Future<String> reason(JwtVerifier v, String token) async {
    try {
      await v.verify(token);
    } on TokenRejected catch (error) {
      return error.reason;
    }
    fail('the token was accepted');
  }

  group('accepts', () {
    test('an RS256 token of the JWKS', () async {
      final token = await verifier().verify(sign(rsa, claims()));
      expect(token.claims['sub'], 'user-1');
    });

    test('an ES256 token of the JWKS', () async {
      final token = await verifier().verify(sign(ec, claims()));
      expect(token.claims['sub'], 'user-1');
    });

    test('tokens signed by OpenSSL (interoperability)', () async {
      final fixture = jsonDecode(
        File('test/fixtures/openssl_tokens.json').readAsStringSync(),
      ) as Map<String, Object?>;
      final es = fixture['es256']! as Map<String, Object?>;
      final rs = fixture['rs256']! as Map<String, Object?>;
      provider.body = jsonEncode({
        'keys': [es['jwk'], rs['jwk']],
      });
      final v = verifier();
      expect(
        (await v.verify(es['token']! as String)).claims['sub'],
        'openssl-user',
      );
      expect(
        (await v.verify(rs['token']! as String)).claims['sub'],
        'openssl-user',
      );
    });

    test('an expired token within the clock skew', () async {
      final token = sign(rsa, claims({'exp': seconds(testNow) - 30}));
      await verifier().verify(token);
    });

    test('an audience among a list', () async {
      final token = sign(
        rsa,
        claims({
          'aud': ['other', audience],
        }),
      );
      await verifier().verify(token);
    });

    test('the audience of another claim (Cognito client_id)', () async {
      final payload = claims({'client_id': 'abc'})..remove('aud');
      await verifier(
        audiences: {'abc'},
        audienceClaim: 'client_id',
      ).verify(sign(rsa, payload));
    });

    test('a token without kid when one key fits', () async {
      provider.body = jwks([rsa]);
      await verifier().verify(
        sign(rsa, claims(), header: {'alg': 'RS256', 'typ': 'JWT'}),
      );
    });
  });

  group('rejects', () {
    test('an expired token', () async {
      final token = sign(rsa, claims({'exp': seconds(testNow) - 120}));
      expect(await reason(verifier(), token), 'expired');
    });

    test('a token without exp', () async {
      final token = sign(rsa, claims()..remove('exp'));
      expect(await reason(verifier(), token), 'no exp');
    });

    test('a token not valid yet (nbf)', () async {
      final token = sign(rsa, claims({'nbf': seconds(testNow) + 600}));
      expect(await reason(verifier(), token), 'not yet valid');
    });

    test('a token issued in the future (iat)', () async {
      final token = sign(rsa, claims({'iat': seconds(testNow) + 600}));
      expect(await reason(verifier(), token), 'issued in the future');
    });

    test('the wrong issuer', () async {
      final token = sign(rsa, claims({'iss': 'https://evil.example.com/'}));
      expect(await reason(verifier(), token), 'wrong issuer');
    });

    test('the wrong audience', () async {
      final token = sign(rsa, claims({'aud': 'another-app'}));
      expect(await reason(verifier(), token), 'wrong audience');
    });

    test('alg none', () async {
      expect(await reason(verifier(), unsigned(claims())), 'malformed');
      // Even with something in the signature part and none "allowed".
      final token = '${unsigned(claims())}AAAA';
      expect(
        await reason(verifier(algorithms: {'none', 'RS256'}), token),
        'alg none not accepted',
      );
    });

    test('an algorithm that is not allowed', () async {
      final token = sign(ec, claims());
      expect(
        await reason(verifier(algorithms: {'RS256'}), token),
        'alg ES256 not accepted',
      );
    });

    test(
      'HS256 signed with the RSA public key (algorithm confusion)',
      () async {
        final key = (
          private: SecretKey(jsonEncode(rsa.jwk)),
          jwk: rsa.jwk,
          alg: 'HS256',
        );
        final token = sign(key, claims());
        expect(await reason(verifier(), token), 'alg HS256 not accepted');
      },
    );

    test('an ES256 header on an RSA kid', () async {
      final token = sign(
        ec,
        claims(),
        header: {'alg': 'ES256', 'typ': 'JWT', 'kid': 'rsa-1'},
      );
      expect(await reason(verifier(), token), 'unknown kid or wrong key type');
    });

    test('a tampered payload', () async {
      final token = sign(rsa, claims()).split('.');
      final forged = base64Url
          .encode(utf8.encode(jsonEncode(claims({'sub': 'admin'}))))
          .replaceAll('=', '');
      expect(
        await reason(verifier(), '${token[0]}.$forged.${token[2]}'),
        'bad signature',
      );
    });

    test('a token signed by a key that is not in the JWKS', () async {
      final stranger = rsaKey('rsa-1');
      expect(
        await reason(verifier(), sign(stranger, claims())),
        'bad signature',
      );
    });

    test('a crit header', () async {
      final token = sign(
        rsa,
        claims(),
        header: {
          'alg': 'RS256',
          'kid': 'rsa-1',
          'crit': ['exp'],
        },
      );
      expect(await reason(verifier(), token), 'crit header not supported');
    });

    test('another typ', () async {
      final token = sign(
        rsa,
        claims(),
        header: {'alg': 'RS256', 'kid': 'rsa-1', 'typ': 'logout+jwt'},
      );
      expect(await reason(verifier(), token), 'typ not accepted');
    });

    test('garbage and oversized tokens', () async {
      expect(await reason(verifier(), 'not a token'), 'malformed');
      expect(await reason(verifier(), 'a.b'), 'malformed');
      expect(await reason(verifier(), 'x' * 9000), 'too long');
    });
  });

  group('the JWKS', () {
    test('reads the keys again for an unknown kid (rotation)', () async {
      final v = verifier();
      await v.verify(sign(rsa, claims()));
      expect(provider.reads, 1);
      final rotated = rsaKey('rsa-2');
      provider.body = jwks([rotated]);
      // Within the minimum interval the JWKS is not read again.
      expect(
        await reason(v, sign(rotated, claims())),
        'unknown kid or wrong key type',
      );
      expect(provider.reads, 1);
      now = now.add(const Duration(seconds: 31));
      final token = await v.verify(
        sign(rotated, claims({'exp': seconds(now) + 60})),
      );
      expect(token.claims['sub'], 'user-1');
      expect(provider.reads, 2);
    });

    test('made-up kids do not hammer the provider', () async {
      final v = verifier();
      for (var i = 0; i < 20; i++) {
        await reason(
          v,
          sign(
            rsa,
            claims(),
            header: {'alg': 'RS256', 'kid': 'made-up-$i'},
          ),
        );
      }
      expect(provider.reads, 1);
    });

    test('keeps the previous keys while the provider is down', () async {
      final v = verifier();
      await v.verify(sign(rsa, claims()));
      provider.down = true;
      now = now.add(const Duration(minutes: 11));
      await v.verify(sign(rsa, claims({'exp': seconds(now) + 60})));
      expect(provider.reads, 2);
    });

    test('skips keys that are not for signatures or too short', () async {
      final short = rsaKey('short', bits: 1024);
      provider.body = jsonEncode({
        'keys': [
          {...rsa.jwk, 'use': 'enc'},
          short.jwk,
          {'kty': 'oct', 'k': 'c2VjcmV0', 'kid': 'oct'},
        ],
      });
      expect(
        await reason(verifier(), sign(rsa, claims())),
        'unknown kid or wrong key type',
      );
      expect(
        await reason(verifier(), sign(short, claims())),
        'unknown kid or wrong key type',
      );
    });
  });

  group('hs256 (local testing)', () {
    const secret = 'a-local-test-secret-of-32-chars!';
    final key = (
      private: SecretKey(secret),
      jwk: const <String, Object?>{},
      alg: 'HS256',
    );

    JwtVerifier hs() => JwtVerifier(
      keys: SecretKeyResolver(secret),
      algorithms: {'HS256'},
      issuer: issuer,
      audiences: {audience},
      now: () => now,
    );

    test('accepts a token of the secret', () async {
      await hs().verify(
        sign(key, claims(), header: {'alg': 'HS256', 'typ': 'JWT'}),
      );
    });

    test('rejects another secret and other algorithms', () async {
      final other = (
        private: SecretKey('another-secret-of-thirty-two-chr'),
        jwk: const <String, Object?>{},
        alg: 'HS256',
      );
      expect(
        await reason(hs(), sign(other, claims(), header: {'alg': 'HS256'})),
        'bad signature',
      );
      expect(await reason(hs(), sign(rsa, claims())), 'alg RS256 not accepted');
    });
  });
}
