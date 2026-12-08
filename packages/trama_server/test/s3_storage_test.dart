import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:trama_server/trama_server.dart';

import 'support.dart';

/// An S3-compatible server in this process: path-style objects of one
/// bucket, every request checked against its Signature Version 4.
final class FakeS3 {
  FakeS3._(this._server, this.signer, this.bucket);

  static Future<FakeS3> start({
    String bucket = 'screens',
    String accessKey = 'test-access-key',
    String secretKey = 'test-secret-key',
  }) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final fake = FakeS3._(
      server,
      S3Signer(accessKey: accessKey, secretKey: secretKey, region: 'us-east-1'),
      bucket,
    );
    server.listen((request) => unawaited(fake._serve(request)));
    return fake;
  }

  final HttpServer _server;
  final S3Signer signer;
  final String bucket;

  /// The objects, by key (without the bucket).
  final Map<String, List<int>> objects = {};

  /// `METHOD key` of every request.
  final List<String> requests = [];

  /// When set, every request answers this status with an S3 error body.
  int? failWith;

  Uri get endpoint => Uri.parse('http://127.0.0.1:${_server.port}');

  Future<void> close() => _server.close(force: true);

  Future<void> _serve(HttpRequest request) async {
    final body = <int>[];
    await request.forEach(body.addAll);
    final response = request.response;
    final segments = request.uri.pathSegments;
    final key = segments.skip(1).join('/');
    requests.add('${request.method} $key');
    if (failWith case final int status) {
      response
        ..statusCode = status
        ..write(
          '<Error><Code>SlowDown</Code><Message>secret</Message></Error>',
        );
      await response.close();
      return;
    }
    if (segments.isEmpty || segments.first != bucket || !_signed(request)) {
      response
        ..statusCode = 403
        ..write('<Error><Code>SignatureDoesNotMatch</Code></Error>');
      await response.close();
      return;
    }
    if (request.headers.value('x-amz-content-sha256') !=
        S3Signer.hashHex(body)) {
      response.statusCode = 400;
      await response.close();
      return;
    }
    switch (request.method) {
      case 'GET' || 'HEAD':
        final bytes = objects[key];
        response.statusCode = bytes == null ? 404 : 200;
        if (bytes != null && request.method == 'GET') response.add(bytes);
      case 'PUT':
        objects[key] = body;
      case 'DELETE':
        objects.remove(key);
        response.statusCode = 204;
      default:
        response.statusCode = 405;
    }
    await response.close();
  }

  bool _signed(HttpRequest request) {
    final authorization = request.headers.value('authorization') ?? '';
    final names = RegExp(
      'SignedHeaders=([^,]+)',
    ).firstMatch(authorization)?.group(1)?.split(';');
    final date = request.headers.value('x-amz-date');
    if (names == null || date == null) return false;
    final headers = {
      for (final name in names)
        if (!const {
          'host',
          'x-amz-date',
          'x-amz-content-sha256',
        }.contains(name))
          name: request.headers.value(name) ?? '',
    };
    final expected = signer.sign(
      method: request.method,
      uri: request.requestedUri,
      payloadHash: request.headers.value('x-amz-content-sha256') ?? '',
      now: _parseAmzDate(date),
      headers: headers,
    );
    return expected['authorization'] == authorization;
  }

  static DateTime _parseAmzDate(String value) => DateTime.parse(
    '${value.substring(0, 8)}T${value.substring(9, 15)}Z',
  );
}

void main() {
  group('S3Signer', () {
    test('signs the GET object example of the AWS documentation', () {
      // https://docs.aws.amazon.com/AmazonS3/latest/API/sig-v4-header-based-auth.html
      const signer = S3Signer(
        accessKey: 'AKIAIOSFODNN7EXAMPLE',
        secretKey: 'wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY',
        region: 'us-east-1',
      );
      final headers = signer.sign(
        method: 'GET',
        uri: Uri.parse('https://examplebucket.s3.amazonaws.com/test.txt'),
        payloadHash: S3Signer.emptyHash,
        now: DateTime.utc(2013, 5, 24),
        headers: {'Range': 'bytes=0-9'},
      );
      expect(
        headers['authorization'],
        'AWS4-HMAC-SHA256 '
        'Credential=AKIAIOSFODNN7EXAMPLE/20130524/us-east-1/s3/aws4_request, '
        'SignedHeaders=host;range;x-amz-content-sha256;x-amz-date, '
        'Signature='
        'f0e8bdb87c964420e857bd35b5d6ed310bd44f0170aba48dd91039c6036bdb41',
      );
      expect(headers['x-amz-date'], '20130524T000000Z');
      expect(headers['host'], 'examplebucket.s3.amazonaws.com');
    });

    test('encodes everything but the unreserved characters', () {
      expect(
        S3Signer.encode('home.5713e4190c7c.json'),
        'home.5713e4190c7c.json',
      );
      expect(S3Signer.encode('a b/c~'), 'a%20b%2Fc~');
      expect(S3Signer.encode('é'), '%C3%A9');
    });
  });

  group('S3Storage', () {
    late FakeS3 fake;
    late S3Storage storage;

    setUp(() async {
      fake = await FakeS3.start();
      storage = S3Storage(
        endpoint: fake.endpoint,
        bucket: fake.bucket,
        accessKey: 'test-access-key',
        secretKey: 'test-secret-key',
        prefix: 'trama/',
      );
    });

    tearDown(() async {
      storage.close(force: true);
      await fake.close();
    });

    test('puts, reads, checks and deletes objects under the prefix', () async {
      expect(await storage.read('shop/manifest.json'), isNull);
      expect(await storage.exists('shop/manifest.json'), isFalse);

      await storage.put('shop/manifest.json', utf8.encode('{"a":1}'));
      expect(fake.objects.keys, ['trama/shop/manifest.json']);
      expect(
        utf8.decode((await storage.read('shop/manifest.json'))!),
        '{"a":1}',
      );
      expect(await storage.exists('shop/manifest.json'), isTrue);

      await storage.put('shop/manifest.json', utf8.encode('{"a":2}'));
      expect(
        utf8.decode((await storage.read('shop/manifest.json'))!),
        '{"a":2}',
      );

      await storage.delete('shop/manifest.json');
      await storage.delete('shop/manifest.json');
      expect(await storage.exists('shop/manifest.json'), isFalse);
    });

    test('refuses keys that are not storage keys before any request', () async {
      expect(() => storage.read('../etc/passwd'), throwsArgumentError);
      expect(() => storage.put('shop/.hidden', const []), throwsArgumentError);
      expect(fake.requests, isEmpty);
    });

    test(
      'a failed request says the status and the S3 code, nothing else',
      () async {
        fake.failWith = 503;
        final error = await storage
            .read('shop/manifest.json')
            .then<Object?>((_) => null, onError: (Object e) => e);
        expect(error, isA<S3Exception>());
        final s3 = error! as S3Exception;
        expect(s3.status, 503);
        expect(s3.code, 'SlowDown');
        expect('$s3', isNot(contains('secret')));
        expect('$s3', isNot(contains('test-secret-key')));
      },
    );

    test('a wrong secret is refused by the storage', () async {
      final wrong = S3Storage(
        endpoint: fake.endpoint,
        bucket: fake.bucket,
        accessKey: 'test-access-key',
        secretKey: 'not-the-secret',
      );
      addTearDown(() => wrong.close(force: true));
      await expectLater(
        wrong.read('shop/manifest.json'),
        throwsA(
          isA<S3Exception>()
              .having((e) => e.status, 'status', 403)
              .having((e) => e.code, 'code', 'SignatureDoesNotMatch'),
        ),
      );
    });

    test('builds path-style and virtual-hosted URLs', () {
      expect(
        '${storage.objectUri('shop/files/home.abc.json')}',
        '${fake.endpoint}/screens/trama/shop/files/home.abc.json',
      );
      final virtual = S3Storage(
        endpoint: Uri.parse('https://s3.eu-west-1.amazonaws.com'),
        bucket: 'screens',
        accessKey: 'a',
        secretKey: 'b',
        region: 'eu-west-1',
        pathStyle: false,
      );
      addTearDown(virtual.close);
      expect(
        '${virtual.objectUri('shop/manifest.json')}',
        'https://screens.s3.eu-west-1.amazonaws.com/shop/manifest.json',
      );
    });

    test('the server publishes to and reads from the bucket', () async {
      final server = TramaServer(
        storage: storage,
        verifier: null,
        rules: AccessRules.authenticated,
        publisher: Publisher(storage),
        publishKey: publishKey,
        accessLog: (_) {},
        errorLog: (_) {},
      );
      final export = shopExport();
      final auth = {'authorization': 'Bearer $publishKey'};
      for (final file in export.files) {
        final uploaded = await call(
          server.handler,
          'PUT',
          '/publish/shop/${file.file}',
          headers: auth,
          body: file.bytes,
        );
        expect(uploaded.statusCode, 201);
      }
      final committed = await call(
        server.handler,
        'POST',
        '/publish/shop/manifest',
        headers: auth,
        body: export.manifest,
      );
      expect(committed.statusCode, 201);
      expect(fake.objects.keys, contains('trama/shop/manifest.json'));
      expect(
        fake.objects.keys.where((k) => k.startsWith('trama/shop/files/')),
        hasLength(export.files.length),
      );

      final manifest = await call(
        server.handler,
        'GET',
        '/trama/shop/manifest.json',
      );
      expect(manifest.statusCode, 200);
      final file = await call(
        server.handler,
        'GET',
        '/trama/shop/${export.files.first.file}',
      );
      expect(
        await file.read().expand((b) => b).toList(),
        export.files.first.bytes,
      );
    });
  });

  group('S3Storage on a real object storage', () {
    // Runs only when TRAMA_S3_TEST_ENDPOINT points to an S3-compatible
    // server (SeaweedFS, MinIO...), with TRAMA_S3_TEST_BUCKET,
    // TRAMA_S3_TEST_ACCESS_KEY_ID and TRAMA_S3_TEST_SECRET_ACCESS_KEY.
    final env = Platform.environment;
    final endpoint = env['TRAMA_S3_TEST_ENDPOINT'];

    test(
      'puts, reads, checks and deletes an object',
      () async {
        final storage = S3Storage(
          endpoint: Uri.parse(endpoint!),
          bucket: env['TRAMA_S3_TEST_BUCKET']!,
          accessKey: env['TRAMA_S3_TEST_ACCESS_KEY_ID']!,
          secretKey: env['TRAMA_S3_TEST_SECRET_ACCESS_KEY']!,
          prefix: 'trama-test/',
        );
        addTearDown(() => storage.close(force: true));
        const key = 'shop/files/home.0123456789ab.json';
        await storage.delete(key);
        expect(await storage.read(key), isNull);
        await storage.put(key, utf8.encode('{"real":true}'));
        expect(await storage.exists(key), isTrue);
        expect(utf8.decode((await storage.read(key))!), '{"real":true}');
        await storage.delete(key);
        expect(await storage.exists(key), isFalse);
      },
      skip: endpoint == null ? 'no TRAMA_S3_TEST_ENDPOINT' : false,
    );
  });

  group('ServerConfig', () {
    test('reads the s3 storage', () {
      final config = ServerConfig.fromEnvironment({
        'TRAMA_AUTH_MODE': 'none',
        'TRAMA_STORAGE': 's3',
        'TRAMA_S3_ENDPOINT': 'http://minio:9000',
        'TRAMA_S3_BUCKET': 'screens',
        'TRAMA_S3_ACCESS_KEY_ID': 'key',
        'TRAMA_S3_SECRET_ACCESS_KEY': 'secret',
        'TRAMA_S3_PREFIX': 'trama/',
        'TRAMA_S3_PATH_STYLE': 'true',
      });
      expect(config.storage, StorageKind.s3);
      expect(config.s3!.endpoint, Uri.parse('http://minio:9000'));
      expect(config.s3!.bucket, 'screens');
      expect(config.s3!.prefix, 'trama/');
      expect(config.s3!.pathStyle, isTrue);
      expect(config.s3!.region, 'us-east-1');
    });

    test('lists what an s3 storage misses', () {
      expect(
        () => ServerConfig.fromEnvironment({
          'TRAMA_AUTH_MODE': 'none',
          'TRAMA_STORAGE': 's3',
          'TRAMA_S3_PREFIX': 'trama',
        }),
        throwsA(
          isA<ConfigException>().having(
            (e) => e.problems.join('\n'),
            'problems',
            allOf(
              contains('TRAMA_S3_ENDPOINT'),
              contains('TRAMA_S3_BUCKET'),
              contains('TRAMA_S3_ACCESS_KEY_ID'),
              contains('TRAMA_S3_SECRET_ACCESS_KEY'),
              contains('TRAMA_S3_PREFIX'),
            ),
          ),
        ),
      );
    });

    test('refuses an unknown storage, defaults to disk', () {
      expect(
        ServerConfig.fromEnvironment({'TRAMA_AUTH_MODE': 'none'}).storage,
        StorageKind.disk,
      );
      expect(
        () => ServerConfig.fromEnvironment({
          'TRAMA_AUTH_MODE': 'none',
          'TRAMA_STORAGE': 'ftp',
        }),
        throwsA(isA<ConfigException>()),
      );
    });
  });
}
