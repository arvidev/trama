import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart' as crypto;

import 'storage.dart';

/// A [ScreenStorage] on a bucket of an S3-compatible object storage
/// (Amazon S3, MinIO, Cloudflare R2, Backblaze B2, Google Cloud Storage
/// in interoperability mode...), spoken to with plain HTTP requests signed
/// with AWS Signature Version 4.
///
/// Each key is the object `<prefix><key>` of [bucket]. [put] is one
/// `PutObject`, which replaces an object at once: a reader sees the old
/// bytes or the new ones, never a part.
///
/// With [pathStyle] the objects are at `<endpoint>/<bucket>/<key>` (MinIO
/// and most local servers); without it at `<bucket>.<endpoint host>/<key>`
/// (the virtual-hosted style of Amazon S3).
final class S3Storage implements ScreenStorage {
  /// A storage on [bucket] at [endpoint], with the keys [accessKey] and
  /// [secretKey] of [region].
  S3Storage({
    required this.endpoint,
    required this.bucket,
    required String accessKey,
    required String secretKey,
    this.region = 'us-east-1',
    this.prefix = '',
    this.pathStyle = true,
    this.timeout = const Duration(seconds: 30),
    HttpClient? client,
    DateTime Function()? now,
  }) : _signer = S3Signer(
         accessKey: accessKey,
         secretKey: secretKey,
         region: region,
       ),
       _client = client ?? HttpClient(),
       _now = now ?? DateTime.now {
    if (!endpoint.hasScheme || endpoint.host.isEmpty) {
      throw ArgumentError.value(endpoint, 'endpoint', 'not an absolute URL');
    }
    if (prefix.isNotEmpty && !prefix.endsWith('/')) {
      throw ArgumentError.value(prefix, 'prefix', 'must end with /');
    }
  }

  /// The URL of the storage service, as `http://minio:9000` or
  /// `https://s3.us-east-1.amazonaws.com`.
  final Uri endpoint;

  /// The bucket.
  final String bucket;

  /// The region the requests are signed for.
  final String region;

  /// A folder above the keys, ending with `/` (empty for none).
  final String prefix;

  /// Whether the bucket goes in the path instead of the host name.
  final bool pathStyle;

  /// How long one request may take.
  final Duration timeout;

  final S3Signer _signer;
  final HttpClient _client;
  final DateTime Function() _now;

  /// The URL of the object of [key].
  Uri objectUri(String key) {
    checkKey(key);
    final segments = [...'$prefix$key'.split('/')];
    final base = endpoint.path.endsWith('/')
        ? endpoint.path.substring(0, endpoint.path.length - 1)
        : endpoint.path;
    if (pathStyle) {
      return endpoint.replace(
        path: '$base/${[bucket, ...segments].map(S3Signer.encode).join('/')}',
        query: null,
      );
    }
    return endpoint.replace(
      host: '$bucket.${endpoint.host}',
      path: '$base/${segments.map(S3Signer.encode).join('/')}',
      query: null,
    );
  }

  @override
  Future<List<int>?> read(String key) async {
    final response = await _send('GET', key);
    if (response.status == 404) return null;
    _expect(response, 'GET', key, const {200});
    return response.body;
  }

  @override
  Future<bool> exists(String key) async {
    final response = await _send('HEAD', key);
    if (response.status == 404) return false;
    _expect(response, 'HEAD', key, const {200});
    return true;
  }

  @override
  Future<void> put(String key, List<int> bytes) async {
    final response = await _send('PUT', key, body: bytes);
    _expect(response, 'PUT', key, const {200});
  }

  @override
  Future<void> delete(String key) async {
    final response = await _send('DELETE', key);
    _expect(response, 'DELETE', key, const {200, 204, 404});
  }

  /// Closes the HTTP client.
  void close({bool force = false}) => _client.close(force: force);

  void _expect(
    ({int status, List<int> body}) response,
    String method,
    String key,
    Set<int> accepted,
  ) {
    if (accepted.contains(response.status)) return;
    throw S3Exception(method, key, response.status, _code(response.body));
  }

  /// The `<Code>` of an S3 error body, never the rest of it.
  static String? _code(List<int> body) {
    final match = RegExp(
      '<Code>([A-Za-z]{1,64})</Code>',
    ).firstMatch(utf8.decode(body, allowMalformed: true));
    return match?.group(1);
  }

  Future<({int status, List<int> body})> _send(
    String method,
    String key, {
    List<int>? body,
  }) async {
    final uri = objectUri(key);
    final payload = body ?? const <int>[];
    final headers = _signer.sign(
      method: method,
      uri: uri,
      headers: {
        if (body != null) 'content-type': _contentType(key),
      },
      payloadHash: S3Signer.hashHex(payload),
      now: _now(),
    );
    Future<({int status, List<int> body})> run() async {
      final request = await _client.openUrl(method, uri);
      request.followRedirects = false;
      headers.forEach((name, value) {
        if (name != 'host') request.headers.set(name, value);
      });
      if (body != null) {
        request
          ..contentLength = payload.length
          ..add(payload);
      }
      final response = await request.close();
      final bytes = <int>[];
      await response.forEach(bytes.addAll);
      return (status: response.statusCode, body: bytes);
    }

    try {
      return await run().timeout(timeout);
    } on TimeoutException {
      throw S3Exception(method, key, 0, 'Timeout');
    } on IOException catch (error) {
      throw S3Exception(method, key, 0, error.runtimeType.toString());
    }
  }

  static String _contentType(String key) => key.endsWith('.json')
      ? 'application/json'
      : key.endsWith('.txt')
      ? 'text/plain; charset=utf-8'
      : 'application/octet-stream';
}

/// A request to the object storage that failed: its [method], the [key],
/// the HTTP [status] (0 when there was no answer) and the S3 error [code].
/// It never holds the keys nor the signature.
final class S3Exception implements Exception {
  /// A failed request.
  const S3Exception(this.method, this.key, this.status, this.code);

  /// The HTTP method.
  final String method;

  /// The storage key.
  final String key;

  /// The HTTP status, or 0 without an answer.
  final int status;

  /// The `<Code>` of the answer (`AccessDenied`, `NoSuchBucket`), or what
  /// failed without an answer.
  final String? code;

  @override
  String toString() =>
      'S3Exception($method $key: ${status == 0 ? 'no answer' : status}'
      '${code == null ? '' : ' $code'})';
}

/// Signs requests with AWS Signature Version 4, for the `s3` service.
final class S3Signer {
  /// A signer with the keys [accessKey] and [secretKey] of [region].
  const S3Signer({
    required this.accessKey,
    required this.secretKey,
    required this.region,
    this.service = 's3',
  });

  /// The access key id.
  final String accessKey;

  /// The secret access key.
  final String secretKey;

  /// The region, as `us-east-1`.
  final String region;

  /// The service, `s3`.
  final String service;

  /// The SHA-256 of an empty body.
  static const emptyHash =
      'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855';

  /// The lowercase hex SHA-256 of [bytes].
  static String hashHex(List<int> bytes) =>
      crypto.sha256.convert(bytes).toString();

  /// [segment] percent-encoded the way Signature Version 4 wants it:
  /// everything but `A-Z a-z 0-9 - . _ ~`.
  static String encode(String segment) {
    final out = StringBuffer();
    for (final byte in utf8.encode(segment)) {
      final unreserved =
          (byte >= 0x41 && byte <= 0x5a) ||
          (byte >= 0x61 && byte <= 0x7a) ||
          (byte >= 0x30 && byte <= 0x39) ||
          byte == 0x2d ||
          byte == 0x2e ||
          byte == 0x5f ||
          byte == 0x7e;
      if (unreserved) {
        out.writeCharCode(byte);
      } else {
        out.write('%${byte.toRadixString(16).toUpperCase().padLeft(2, '0')}');
      }
    }
    return out.toString();
  }

  /// The headers to send with a request of [method] to [uri] (already
  /// encoded) whose body has the SHA-256 [payloadHash]: [headers] plus
  /// `host`, `x-amz-date`, `x-amz-content-sha256` and `authorization`.
  /// Every header given is signed.
  Map<String, String> sign({
    required String method,
    required Uri uri,
    required String payloadHash,
    required DateTime now,
    Map<String, String> headers = const {},
  }) {
    final time = now.toUtc();
    String two(int n) => n.toString().padLeft(2, '0');
    final date =
        '${time.year.toString().padLeft(4, '0')}'
        '${two(time.month)}${two(time.day)}';
    final amzDate =
        '${date}T${two(time.hour)}${two(time.minute)}${two(time.second)}Z';
    final defaultPort =
        (uri.scheme == 'http' && uri.port == 80) ||
        (uri.scheme == 'https' && uri.port == 443);
    final all = <String, String>{
      for (final MapEntry(:key, :value) in headers.entries)
        key.toLowerCase(): value.trim(),
      'host': defaultPort ? uri.host : '${uri.host}:${uri.port}',
      'x-amz-content-sha256': payloadHash,
      'x-amz-date': amzDate,
    };
    final names = all.keys.toList()..sort();
    final signedHeaders = names.join(';');
    final query = [
      for (final MapEntry(:key, :value) in uri.queryParameters.entries)
        '${encode(key)}=${encode(value)}',
    ]..sort();
    final canonical = [
      method,
      uri.path.isEmpty ? '/' : uri.path,
      query.join('&'),
      for (final name in names) '$name:${all[name]}',
      '',
      signedHeaders,
      payloadHash,
    ].join('\n');
    final scope = '$date/$region/$service/aws4_request';
    final toSign = [
      'AWS4-HMAC-SHA256',
      amzDate,
      scope,
      hashHex(utf8.encode(canonical)),
    ].join('\n');
    List<int> hmac(List<int> key, String data) =>
        crypto.Hmac(crypto.sha256, key).convert(utf8.encode(data)).bytes;
    var key = hmac(utf8.encode('AWS4$secretKey'), date);
    key = hmac(key, region);
    key = hmac(key, service);
    key = hmac(key, 'aws4_request');
    final signature = crypto.Hmac(
      crypto.sha256,
      key,
    ).convert(utf8.encode(toSign)).toString();
    return {
      ...all,
      'authorization':
          'AWS4-HMAC-SHA256 Credential=$accessKey/$scope, '
          'SignedHeaders=$signedHeaders, Signature=$signature',
    };
  }
}
