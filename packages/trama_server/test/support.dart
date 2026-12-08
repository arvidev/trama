import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';
import 'package:pointycastle/export.dart' as pc;
import 'package:shelf/shelf.dart';
import 'package:trama_core/export.dart' show sha256;
import 'package:trama_core/trama.dart' show Capabilities;
import 'package:trama_server/trama_server.dart';

/// The issuer and audience of the test tokens.
const issuer = 'https://id.example.com/';
const audience = 'trama-app';

/// The publish key of the tests (64 hex characters, as
/// `openssl rand -hex 32` writes).
const publishKey =
    '0f1e2d3c4b5a69788796a5b4c3d2e1f00f1e2d3c4b5a69788796a5b4c3d2e1f0';

/// A fixed clock for the tests.
final testNow = DateTime.utc(2026, 12, 8, 12);

int seconds(DateTime time) => time.millisecondsSinceEpoch ~/ 1000;

pc.SecureRandom _random() {
  final seed = Random.secure();
  return pc.FortunaRandom()..seed(
    pc.KeyParameter(
      Uint8List.fromList([for (var i = 0; i < 32; i++) seed.nextInt(256)]),
    ),
  );
}

/// A signing key and its public JWK.
typedef TestKey = ({JWTKey private, Map<String, Object?> jwk, String alg});

/// A new RSA key ([bits]) for RS256, with [kid].
TestKey rsaKey(String kid, {int bits = 2048}) {
  final generator = pc.RSAKeyGenerator()
    ..init(
      pc.ParametersWithRandom(
        pc.RSAKeyGeneratorParameters(BigInt.from(65537), bits, 64),
        _random(),
      ),
    );
  final pair = generator.generateKeyPair();
  final public = pair.publicKey;
  return (
    private: RSAPrivateKey.raw(pair.privateKey),
    jwk: {
      ...RSAPublicKey.raw(public).toJWK(keyID: kid).cast<String, Object?>(),
      'use': 'sig',
    },
    alg: 'RS256',
  );
}

/// A new P-256 key for ES256, with [kid].
TestKey ecKey(String kid) {
  final generator = pc.ECKeyGenerator()
    ..init(
      pc.ParametersWithRandom(
        pc.ECKeyGeneratorParameters(pc.ECCurve_secp256r1()),
        _random(),
      ),
    );
  final pair = generator.generateKeyPair();
  return (
    private: ECPrivateKey.raw(pair.privateKey),
    jwk: ECPublicKey.raw(
      pair.publicKey,
    ).toJWK(keyID: kid).cast<String, Object?>(),
    alg: 'ES256',
  );
}

String _b64(List<int> bytes) => base64Url.encode(bytes).replaceAll('=', '');

String _part(Object json) => _b64(utf8.encode(jsonEncode(json)));

/// The claims of a valid token at [testNow].
Map<String, Object?> claims([Map<String, Object?> extra = const {}]) => {
  'iss': issuer,
  'aud': audience,
  'sub': 'user-1',
  'iat': seconds(testNow) - 60,
  'exp': seconds(testNow) + 3600,
  ...extra,
};

/// A token signed by [key] (its `alg` and `kid` unless [header] changes
/// them) with [payload].
String sign(
  TestKey key,
  Map<String, Object?> payload, {
  Map<String, Object?>? header,
}) {
  final head = header ?? {'alg': key.alg, 'typ': 'JWT', 'kid': key.jwk['kid']};
  final input = '${_part(head)}.${_part(payload)}';
  final algorithm = switch (head['alg']) {
    'ES256' => JWTAlgorithm.ES256,
    'HS256' => JWTAlgorithm.HS256,
    _ => JWTAlgorithm.RS256,
  };
  final signature = algorithm.sign(
    key.private,
    Uint8List.fromList(utf8.encode(input)),
  );
  return '$input.${_b64(signature)}';
}

/// An unsigned token (`alg: none`).
String unsigned(Map<String, Object?> payload) =>
    '${_part({'alg': 'none', 'typ': 'JWT'})}.${_part(payload)}.';

/// A JWKS body with [keys].
String jwks(List<TestKey> keys) => jsonEncode({
  'keys': [for (final key in keys) key.jwk],
});

/// What a JWKS URL answers, changeable by the tests.
final class FakeJwks {
  FakeJwks(List<TestKey> keys) : body = jwks(keys);

  String body;
  int reads = 0;
  bool down = false;

  Future<String> fetch() async {
    reads++;
    if (down) throw const FormatException('down');
    return body;
  }
}

/// The capabilities of app 1.0 (component `card` v1) and app 2.0 (v2).
final app1 = Capabilities(components: {'card': 1});
final app2 = Capabilities(components: {'card': 2});

Map<String, Object?> _requires(int card) => {
  'actions': <String, Object?>{},
  'components': {'card': card},
  'expr': Capabilities().grammar,
  'functions': <String, Object?>{},
  'sdui': Capabilities().protocol.min,
};

/// A screen file: its name and bytes.
typedef ScreenFile = ({String file, List<int> bytes, String hash});

/// A screen file of [name] whose text is [text].
ScreenFile screenFile(String name, String text) {
  final bytes = utf8.encode(jsonEncode({'sdui': 1, 'text': text}));
  final hash = sha256(bytes);
  return (
    file: 'files/$name.${hash.substring(0, 12)}.json',
    bytes: bytes,
    hash: hash,
  );
}

/// An export of namespace `shop`: `shop/home` with a candidate for app 2
/// and one for app 1, and `shop/welcome` (public in the rules of the
/// tests). [version] changes the text of the newest home.
({List<int> manifest, List<ScreenFile> files}) shopExport({int version = 1}) {
  final home2 = screenFile('home', 'home for card v2, version $version');
  final home1 = screenFile('home', 'home for card v1');
  final welcome = screenFile('welcome', 'welcome');
  Map<String, Object?> candidate(ScreenFile f, int card) => {
    'bytes': f.bytes.length,
    'file': f.file,
    'hash': f.hash,
    'requires': _requires(card),
  };
  final manifest = {
    'manifest': 1,
    'namespace': 'shop',
    'package': 'shop_screens',
    'screens': [
      {
        'candidates': [candidate(home2, 2), candidate(home1, 1)],
        'id': 'shop/home',
        'source': 'lib/home.dart',
      },
      {
        'candidates': [candidate(welcome, 1)],
        'id': 'shop/welcome',
        'source': 'lib/welcome.dart',
      },
    ],
  };
  return (
    manifest: utf8.encode(const JsonEncoder.withIndent('  ').convert(manifest)),
    files: [home2, home1, welcome],
  );
}

/// Writes [export] of `shop` straight into [storage], as copying the
/// folder of `trama export` into the volume does.
Future<void> seed(
  ScreenStorage storage, [
  ({List<int> manifest, List<ScreenFile> files})? export,
]) async {
  final value = export ?? shopExport();
  for (final file in value.files) {
    await storage.put('shop/${file.file}', file.bytes);
  }
  await storage.put('shop/manifest.json', value.manifest);
}

/// The rules of the tests.
final testRules = AccessRules.parse('''
namespaces:
  login:
    public: true
  shop:
    public_screens: [shop/welcome]
    allow:
      - role: customer
      - app_metadata.roles: [admin, editor]
  open:
    allow: authenticated
''');

/// Sends a request to [handler].
Future<Response> call(
  Handler handler,
  String method,
  String path, {
  Map<String, String> headers = const {},
  Object? body,
}) async => handler(
  Request(
    method,
    Uri.parse('http://localhost$path'),
    headers: headers,
    body: body,
  ),
);

/// The JSON body of [response].
Future<Map<String, Object?>> json(Response response) async =>
    jsonDecode(await response.readAsString()) as Map<String, Object?>;
