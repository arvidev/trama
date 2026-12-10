import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';
import 'package:trama_cli/src/commands/server.dart';

void main() {
  test('a new .env has the port and distinct secrets of 43 characters', () {
    final env = parseEnv(newEnv(7400, random: Random(1)));
    expect(env['TRAMA_LOCAL_PORT'], '7400');
    final secrets = [
      env['TRAMA_JWT_HS256_SECRET']!,
      env['TRAMA_PUBLISH_KEY']!,
      env['TRAMA_S3_SECRET_ACCESS_KEY']!,
    ];
    expect(secrets.map((s) => s.length), everyElement(43));
    expect(secrets.toSet(), hasLength(3));
    expect(env['TRAMA_JWT_ISSUER'], 'trama-local');
  });

  test('parseEnv skips comments and blank lines', () {
    expect(parseEnv('# a\n\nA=1\n B = two=2 \n'), {'A': '1', 'B': 'two=2'});
  });

  test('signHs256 signs as an independent HMAC-SHA256 does', () {
    // The signature computed by Python's hmac module for the same header,
    // claims (compact JSON) and secret.
    final token = signHs256({
      'sub': '1234567890',
      'name': 'John Doe',
      'iat': 1516239022,
    }, 'a-string-secret-at-least-256-bits-long');
    final parts = token.split('.');
    expect(
      jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(parts[0])))),
      {'alg': 'HS256', 'typ': 'JWT'},
    );
    expect(parts[2], 'xTauSR2dlM1bJuIiwlRHy0Sj-66g5_7qL2RKWT2u5J4');
  });

  test('copyServer leaves out build output', () {
    final from = Directory.systemTemp.createTempSync('from');
    final to = p.join(
      Directory.systemTemp.createTempSync('to').path,
      'local_server',
    );
    File(p.join(from.path, 'gateway/bin/gateway.dart'))
        .createSync(recursive: true);
    File(p.join(from.path, 'gateway/.dart_tool/x')).createSync(recursive: true);
    File(p.join(from.path, 'gateway/pubspec.lock')).createSync(recursive: true);
    copyServer(from.path, to);
    expect(File(p.join(to, 'gateway/bin/gateway.dart')).existsSync(), isTrue);
    expect(Directory(p.join(to, 'gateway/.dart_tool')).existsSync(), isFalse);
    expect(File(p.join(to, 'gateway/pubspec.lock')).existsSync(), isFalse);
  });
}
