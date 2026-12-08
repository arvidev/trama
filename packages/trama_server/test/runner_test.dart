import 'dart:convert';
import 'dart:io';

import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart' show SecretKey;
import 'package:path/path.dart' as p;
import 'package:test/test.dart';
import 'package:trama_server/trama_server.dart';

import 'support.dart';

void main() {
  late Directory temp;

  setUp(() => temp = Directory.systemTemp.createTempSync('trama_runner'));
  tearDown(() => temp.deleteSync(recursive: true));

  test('serves over HTTP with the files of a data folder', () async {
    const secret = 'a-local-test-secret-of-32-chars!';
    final data = p.join(temp.path, 'data');
    await seed(DiskStorage(data));
    final access = File(p.join(temp.path, 'access.yaml'))
      ..writeAsStringSync('namespaces:\n  shop:\n    allow: authenticated\n');
    final caps = Directory(p.join(temp.path, 'caps'))..createSync();
    File(
      p.join(caps.path, 'app-1.json'),
    ).writeAsStringSync(jsonEncode(app1.toJson()));
    final config = ServerConfig(
      auth: const AuthConfig(
        mode: AuthMode.hs256,
        hs256Secret: secret,
        algorithms: {'HS256'},
      ),
      bind: '127.0.0.1',
      port: 0,
      dataDir: data,
      accessFile: access.path,
      capabilitiesDir: caps.path,
      publishKey: publishKey,
    );
    final messages = <String>[];
    final lines = <String>[];
    final server = buildServer(config, accessLog: lines.add, log: messages.add);
    expect(server.capabilities.keys, [app1.hash]);
    expect(messages.join(), contains('hs256'));
    final running = await listen(server, config);
    final client = HttpClient();
    addTearDown(() => client.close(force: true));
    Future<HttpClientResponse> get(
      String path, {
      String method = 'GET',
      Map<String, String> headers = const {},
    }) async {
      final request = await client.open(
        method,
        '127.0.0.1',
        running.port,
        path,
      );
      headers.forEach(request.headers.set);
      return request.close();
    }

    final health = await get('/healthz');
    expect(health.statusCode, 200);
    expect(health.headers.value('x-powered-by'), isNull);
    expect(health.headers.value('server'), isNull);
    await health.drain<void>();

    final anonymous = await get('/trama/shop/manifest.json');
    expect(anonymous.statusCode, 401);
    await anonymous.drain<void>();

    final token = sign(
      (private: SecretKey(secret), jwk: const {}, alg: 'HS256'),
      claims({
        'iat': seconds(DateTime.now()),
        'exp': seconds(DateTime.now()) + 60,
      }),
      header: {'alg': 'HS256', 'typ': 'JWT'},
    );
    final file = shopExport().files.first;
    final head = await get(
      '/trama/shop/${file.file}',
      method: 'HEAD',
      headers: {'authorization': 'Bearer $token'},
    );
    expect(head.statusCode, 200);
    expect(head.headers.contentLength, file.bytes.length);
    expect(await head.fold<int>(0, (n, chunk) => n + chunk.length), 0);

    final body = await get(
      '/trama/shop/${file.file}',
      headers: {'authorization': 'Bearer $token'},
    );
    expect(body.statusCode, 200);
    expect(body.headers.value('x-content-type-options'), 'nosniff');
    expect(
      await body.fold<List<int>>([], (all, c) => all..addAll(c)),
      file.bytes,
    );

    await running.close();
    expect(lines, hasLength(4));
  });

  test('refuses a missing access file or capabilities folder', () {
    ServerConfig config({String? access, String? caps}) => ServerConfig(
      auth: const AuthConfig(mode: AuthMode.none),
      dataDir: p.join(temp.path, 'data'),
      accessFile: access,
      capabilitiesDir: caps,
    );
    expect(
      () => buildServer(config(access: p.join(temp.path, 'nope.yaml'))),
      throwsA(isA<ConfigException>()),
    );
    expect(
      () => buildServer(config(caps: p.join(temp.path, 'nope'))),
      throwsA(isA<ConfigException>()),
    );
    File(p.join(temp.path, 'bad.yaml')).writeAsStringSync('default: maybe');
    expect(
      () => buildServer(config(access: p.join(temp.path, 'bad.yaml'))),
      throwsA(isA<ConfigException>()),
    );
    final messages = <String>[];
    buildServer(config(), log: messages.add);
    expect(messages.join('\n'), contains('Authentication is OFF'));
  });
}
