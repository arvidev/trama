import 'dart:io';

import 'package:test/test.dart';
import 'package:trama_server/trama_server.dart';

import 'support.dart';

void main() {
  group('access rules', () {
    test('a public namespace is read without a token', () {
      expect(testRules.decide('login', null), Access.full);
      expect(testRules.decide('login', {'sub': 'x'}), Access.full);
    });

    test('a namespace with public screens gives only them without a token', () {
      expect(testRules.decide('shop', null), Access.publicScreens);
    });

    test('claims grant a namespace: any grant, every condition', () {
      expect(testRules.decide('shop', {'role': 'customer'}), Access.full);
      expect(
        testRules.decide('shop', {
          'app_metadata': {
            'roles': ['viewer', 'editor'],
          },
        }),
        Access.full,
      );
      expect(
        testRules.decide('shop', {'role': 'visitor'}),
        Access.publicScreens,
      );
    });

    test('allow: authenticated takes any valid token', () {
      expect(testRules.decide('open', {'sub': 'x'}), Access.full);
      expect(testRules.decide('open', null), Access.needsToken);
    });

    test('a namespace not listed is denied by default', () {
      expect(testRules.decide('secret', null), Access.needsToken);
      expect(testRules.decide('secret', {'role': 'customer'}), Access.denied);
    });

    test('default: authenticated, and no file at all', () {
      final rules = AccessRules.parse('default: authenticated');
      expect(rules.decide('any', {'sub': 'x'}), Access.full);
      expect(rules.decide('any', null), Access.needsToken);
      expect(AccessRules.authenticated.decide('any', {}), Access.full);
      expect(AccessRules.authenticated.decide('any', null), Access.needsToken);
    });

    test('every condition of a grant must hold', () {
      final rules = AccessRules.parse('''
namespaces:
  admin:
    allow:
      - role: admin
        email_verified: true
''');
      expect(rules.decide('admin', {'role': 'admin'}), Access.denied);
      expect(
        rules.decide('admin', {'role': 'admin', 'email_verified': true}),
        Access.full,
      );
    });

    test('claims with dots in their name and OAuth scopes', () {
      final rules = AccessRules.parse('''
namespaces:
  a:
    allow:
      - "https://example.com/roles": reader
  b:
    allow:
      - scope: screens.read
''');
      expect(
        rules.decide('a', {
          'https://example.com/roles': ['reader'],
        }),
        Access.full,
      );
      expect(
        rules.decide('b', {'scope': 'openid screens.read'}),
        Access.full,
      );
      expect(rules.decide('b', {'scope': 'openid'}), Access.denied);
    });

    test('the example file of the package is valid', () {
      final rules = AccessRules.parse(
        File('config/access.example.yaml').readAsStringSync(),
      );
      expect(rules.decide('login', null), Access.full);
      expect(rules.decide('shop', {'sub': 'x'}), Access.full);
      expect(rules.decide('backoffice', {'role': 'admin'}), Access.full);
      expect(rules.decide('backoffice', {'sub': 'x'}), Access.denied);
      expect(rules.decide('other', {'sub': 'x'}), Access.denied);
    });

    test('refuses invalid files', () {
      for (final source in [
        'namespaces: [shop]',
        'default: everyone',
        'namespaces: {Shop: {public: true}}',
        'namespaces: {shop: {public: yes please}}',
        'namespaces: {shop: {public_screens: [other/home]}}',
        'namespaces: {shop: {allow: everyone}}',
        'namespaces: {shop: {allow: [{}]}}',
        'namespaces: {shop: {allow: [{role: {a: 1}}]}}',
        'namespaces: {shop: {publik: true}}',
        'unknown: 1',
        '{',
      ]) {
        expect(
          () => AccessRules.parse(source),
          throwsA(isA<AccessRulesException>()),
          reason: source,
        );
      }
    });
  });

  group('configuration', () {
    const base = {
      'TRAMA_AUTH_MODE': 'jwks',
      'TRAMA_JWKS_URL': 'https://id.example.com/.well-known/jwks.json',
      'TRAMA_JWT_ISSUER': issuer,
      'TRAMA_JWT_AUDIENCE': audience,
    };

    List<String> problems(Map<String, String> env) {
      try {
        ServerConfig.fromEnvironment(env);
      } on ConfigException catch (error) {
        return error.problems;
      }
      return const [];
    }

    test('refuses to start without an authentication mode', () {
      expect(problems({}), [contains('TRAMA_AUTH_MODE is not set')]);
      expect(problems({'TRAMA_AUTH_MODE': 'magic'}), hasLength(1));
    });

    test('jwks needs an https URL, the issuer and the audience', () {
      expect(problems(base), isEmpty);
      expect(problems({'TRAMA_AUTH_MODE': 'jwks'}), hasLength(3));
      expect(
        problems({...base, 'TRAMA_JWKS_URL': 'http://id.example.com/jwks'}),
        [contains('https')],
      );
      expect(
        problems({...base, 'TRAMA_JWKS_URL': 'http://localhost:9999/jwks'}),
        isEmpty,
      );
    });

    test('jwks never accepts none nor HMAC', () {
      expect(problems({...base, 'TRAMA_JWT_ALGORITHMS': 'none'}), hasLength(1));
      expect(
        problems({...base, 'TRAMA_JWT_ALGORITHMS': 'HS256,RS256'}),
        hasLength(1),
      );
      final config = ServerConfig.fromEnvironment({
        ...base,
        'TRAMA_JWT_ALGORITHMS': 'ES256, EdDSA',
      });
      expect(config.auth.algorithms, {'ES256', 'EdDSA'});
    });

    test('hs256 needs a long secret; none needs nothing else', () {
      expect(
        problems({'TRAMA_AUTH_MODE': 'hs256', 'TRAMA_JWT_HS256_SECRET': 'x'}),
        hasLength(1),
      );
      expect(problems({'TRAMA_AUTH_MODE': 'none'}), isEmpty);
    });

    test('the publish key, numbers and origins are checked', () {
      expect(problems({...base, 'TRAMA_PUBLISH_KEY': 'short'}), hasLength(1));
      expect(problems({...base, 'PORT': 'eighty'}), hasLength(1));
      expect(problems({...base, 'TRAMA_KEEP': '0'}), hasLength(1));
      expect(
        problems({...base, 'TRAMA_CORS_ORIGINS': 'app.example.com'}),
        hasLength(1),
      );
      final config = ServerConfig.fromEnvironment({
        ...base,
        'TRAMA_PUBLISH_KEY': publishKey,
        'TRAMA_CORS_ORIGINS': 'https://app.example.com/, http://localhost:5000',
        'TRAMA_TRUST_PROXY': 'true',
      });
      expect(config.corsOrigins, {
        'https://app.example.com',
        'http://localhost:5000',
      });
      expect(config.trustProxy, isTrue);
      expect(config.keep, 10);
    });
  });
}
