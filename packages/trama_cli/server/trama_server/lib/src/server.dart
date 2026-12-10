import 'dart:async';
import 'dart:convert';
import 'dart:io' show HttpConnectionInfo;
import 'dart:typed_data';

import 'package:shelf/shelf.dart';
import 'package:trama_core/export.dart' show sha256;
import 'package:trama_core/trama.dart' show Capabilities, Manifest;

import 'access.dart';
import 'auth/api_key.dart';
import 'auth/jwt.dart';
import 'names.dart';
import 'publisher.dart';
import 'rate_limit.dart';
import 'storage/storage.dart';

/// The HTTP API of the server, as a shelf [Handler]:
///
/// - `GET /healthz`;
/// - `GET /trama/<namespace>/manifest.json` and
///   `GET /trama/<namespace>/files/<file>`: the read API, with a bearer
///   token checked by [verifier] and the [rules], negotiation by the
///   `x-trama-capabilities` header, `ETag` and `304`;
/// - `/publish/<namespace>/...`: the publish API, with the publish key
///   (see the server page of the docs for the contract).
///
/// Every answer carries security headers; every request writes one JSON
/// line to [accessLog], which never holds a header, a query or a body.
final class TramaServer {
  /// A server over [storage].
  TramaServer({
    required this.storage,
    this.verifier,
    this.rules = AccessRules.authenticated,
    Iterable<Capabilities> capabilities = const [],
    this.publisher,
    String? publishKey,
    this.corsOrigins = const {},
    this.trustProxy = false,
    this.maxFileBytes = 1024 * 1024,
    this.maxManifestBytes = 1024 * 1024,
    int rateLimitPerMinute = 600,
    int authFailuresPerMinute = 30,
    void Function(String line)? accessLog,
    void Function(String message)? errorLog,
    DateTime Function()? now,
  }) : capabilities = {for (final app in capabilities) app.hash: app},
       _publishKey = publishKey == null ? null : ApiKey(publishKey),
       _requests = RateLimiter(rateLimitPerMinute, now: now),
       _failures = RateLimiter(authFailuresPerMinute, now: now),
       _accessLog = accessLog ?? ((_) {}),
       _errorLog = errorLog ?? ((_) {}),
       _now = now ?? DateTime.now;

  /// Where the screens are.
  final ScreenStorage storage;

  /// Checks the tokens of the read API; `null` turns authentication off
  /// (every namespace is public).
  final JwtVerifier? verifier;

  /// Who reads which namespace.
  final AccessRules rules;

  /// The capabilities of the released app versions, by hash.
  final Map<String, Capabilities> capabilities;

  /// The publish operations; `null` turns the publish API off.
  final Publisher? publisher;

  /// The web origins allowed to call the read API.
  final Set<String> corsOrigins;

  /// Whether the client address is the last one of `X-Forwarded-For`.
  final bool trustProxy;

  /// The largest screen file the publish API takes.
  final int maxFileBytes;

  /// The largest manifest the publish API takes.
  final int maxManifestBytes;

  final ApiKey? _publishKey;
  final RateLimiter _requests;
  final RateLimiter _failures;
  final void Function(String) _accessLog;
  final void Function(String) _errorLog;
  final DateTime Function() _now;

  final Map<String, ({String hash, Manifest manifest})> _parsed = {};

  static const _json = 'application/json; charset=utf-8';
  static const _authKey = 'trama.auth';
  static const _reasonKey = 'trama.reason';

  /// The handler of every route.
  late final Handler handler = const Pipeline()
      .addMiddleware(_logRequests)
      .addMiddleware(_catchErrors)
      .addMiddleware(_headers)
      .addHandler(_route);

  Middleware get _logRequests =>
      (inner) => (request) async {
        final watch = Stopwatch()..start();
        final response = await inner(request);
        var path = request.requestedUri.path;
        if (path.length > 256) path = '${path.substring(0, 256)}...';
        _accessLog(
          jsonEncode({
            'time': _now().toUtc().toIso8601String(),
            'client': _client(request),
            'method': request.method,
            'path': path,
            'status': response.statusCode,
            'ms': watch.elapsedMilliseconds,
            if (response.context[_authKey] case final String auth) 'auth': auth,
            if (response.context[_reasonKey] case final String reason)
              'reason': reason,
          }),
        );
        return response;
      };

  Middleware get _catchErrors =>
      (inner) => (request) async {
        try {
          return await inner(request);
        } on Object catch (error, stack) {
          _errorLog(
            'error on ${request.method} ${request.requestedUri.path}: '
            '$error\n$stack',
          );
          return _error(500, 'internal', 'internal error');
        }
      };

  Middleware get _headers =>
      (inner) => (request) async {
        final response = await inner(request);
        final headers = <String, String>{
          'x-content-type-options': 'nosniff',
          'x-frame-options': 'DENY',
          'referrer-policy': 'no-referrer',
          'content-security-policy':
              "default-src 'none'; frame-ancestors 'none'",
        };
        final origin = request.headers['origin'];
        if (origin != null &&
            request.requestedUri.path.startsWith('/trama/') &&
            (corsOrigins.contains(origin) || corsOrigins.contains('*'))) {
          headers['access-control-allow-origin'] = origin;
          headers['access-control-expose-headers'] = 'etag';
          final vary = response.headers['vary'];
          headers['vary'] = vary == null ? 'origin' : '$vary, origin';
        }
        return response.change(headers: headers);
      };

  String _client(Request request) {
    if (trustProxy) {
      final forwarded = request.headers['x-forwarded-for'];
      if (forwarded != null) {
        final last = forwarded.split(',').last.trim();
        if (last.isNotEmpty && last.length <= 64) return last;
      }
    }
    final info = request.context['shelf.io.connection_info'];
    if (info is HttpConnectionInfo) return info.remoteAddress.address;
    return 'unknown';
  }

  Future<Response> _route(Request request) async {
    final path = request.requestedUri.path;
    if (path == '/healthz') {
      return request.method == 'GET' || request.method == 'HEAD'
          ? Response.ok(
              '{"status":"ok"}',
              headers: {'content-type': _json, 'cache-control': 'no-store'},
            )
          : _error(405, 'method', 'method not allowed', {'allow': 'GET'});
    }
    final client = _client(request);
    if (!_requests.take(client)) {
      return _error(429, 'rate-limited', 'too many requests', {
        'retry-after': '${_requests.retryAfter(client)}',
      });
    }
    // Valid names never need escapes, dots in folders or backslashes.
    if (path.contains('%') || path.contains(r'\') || path.contains('//')) {
      return _notFound();
    }
    final segments = path.split('/');
    if (segments.length < 4 || segments[0].isNotEmpty) return _notFound();
    final namespace = segments[2];
    final rest = segments.sublist(3).join('/');
    if (!Names.isNamespace(namespace)) return _notFound();
    return switch (segments[1]) {
      'trama' => _read(request, namespace, rest, client),
      'publish' => _publish(request, namespace, rest, client),
      _ => _notFound(),
    };
  }

  // --- read API

  Future<Response> _read(
    Request request,
    String namespace,
    String rest,
    String client,
  ) async {
    final isManifest = rest == 'manifest.json';
    final fileHash = isManifest ? null : Names.fileHash(rest);
    if (!isManifest && fileHash == null) return _notFound();
    if (request.method == 'OPTIONS') return _preflight(request);
    if (request.method != 'GET' && request.method != 'HEAD') {
      return _error(405, 'method', 'method not allowed', {
        'allow': 'GET, HEAD',
      });
    }
    final rule = rules.ruleFor(namespace);
    final verifier = this.verifier;
    Access access;
    String auth;
    Map<String, Object?>? claims;
    if (verifier == null) {
      access = Access.full;
      auth = 'off';
    } else if (rule.public) {
      access = Access.full;
      auth = 'public';
    } else {
      final header = request.headers['authorization'];
      final token = bearerToken(header);
      if (header != null && token == null) {
        return _unauthorized('rejected', 'not a bearer token');
      }
      if (token == null) {
        auth = 'anonymous';
      } else {
        if (!_failures.allows(client)) {
          return _error(429, 'rate-limited', 'too many failed attempts', {
            'retry-after': '${_failures.retryAfter(client)}',
          });
        }
        try {
          claims = (await verifier.verify(token)).claims;
          auth = 'jwt';
        } on TokenRejected catch (error) {
          _failures.take(client);
          return _unauthorized('rejected', error.reason);
        }
      }
      access = rules.decide(namespace, claims);
    }
    switch (access) {
      case Access.needsToken:
        return _unauthorized(auth, null);
      case Access.denied:
        return _error(
          403,
          'forbidden',
          'this token does not grant this namespace',
        ).change(context: {_authKey: auth});
      case Access.full || Access.publicScreens:
        break;
    }
    final publicOnly = access == Access.publicScreens;
    final shared = rule.public || verifier == null;
    final Response response;
    if (isManifest) {
      response = await _manifest(request, namespace, rule, publicOnly, shared);
    } else {
      if (publicOnly && !(await _publicFiles(namespace, rule)).contains(rest)) {
        return claims == null
            ? _unauthorized(auth, null)
            : _error(
                403,
                'forbidden',
                'this token does not grant this file',
              ).change(context: {_authKey: auth});
      }
      final bytes = await storage.read('$namespace/$rest');
      if (bytes == null) {
        response = _notFound();
      } else {
        response = _conditional(
          request,
          bytes,
          '"$fileHash"',
          '${shared ? 'public' : 'private'}, max-age=31536000, immutable',
          shared ? null : 'authorization',
        );
      }
    }
    return response.change(context: {_authKey: auth});
  }

  Future<Response> _manifest(
    Request request,
    String namespace,
    NamespaceRule rule,
    bool publicOnly,
    bool shared,
  ) async {
    final raw = await storage.read('$namespace/manifest.json');
    if (raw == null) return _notFound();
    final hash = request.headers['x-trama-capabilities'];
    final app = hash != null && Names.isCapabilitiesHash(hash)
        ? capabilities[hash]
        : null;
    List<int> body = raw;
    if (publicOnly || app != null) {
      var manifest = _parse(namespace, raw);
      if (publicOnly) {
        manifest = Manifest(
          namespace: manifest.namespace,
          package: manifest.package,
          screens: [
            for (final screen in manifest.screens)
              if (rule.publicScreens.contains(screen.id)) screen,
          ],
        );
      }
      if (app != null) manifest = manifest.select(app);
      body = utf8.encode(jsonEncode(manifest.toJson()));
    }
    final vary = [
      if (!shared) 'authorization',
      if (capabilities.isNotEmpty) 'x-trama-capabilities',
    ];
    return _conditional(
      request,
      body,
      '"${sha256(body).substring(0, 32)}"',
      '${shared ? 'public' : 'private'}, no-cache',
      vary.isEmpty ? null : vary.join(', '),
    );
  }

  Manifest _parse(String namespace, List<int> raw) {
    final hash = sha256(raw);
    final cached = _parsed[namespace];
    if (cached != null && cached.hash == hash) return cached.manifest;
    final manifest = Manifest.parse(utf8.decode(raw));
    _parsed[namespace] = (hash: hash, manifest: manifest);
    return manifest;
  }

  Future<Set<String>> _publicFiles(String namespace, NamespaceRule rule) async {
    final raw = await storage.read('$namespace/manifest.json');
    if (raw == null) return const {};
    final manifest = _parse(namespace, raw);
    return {
      for (final screen in manifest.screens)
        if (rule.publicScreens.contains(screen.id))
          for (final candidate in screen.candidates) candidate.file,
    };
  }

  Response _conditional(
    Request request,
    List<int> bytes,
    String etag,
    String cacheControl,
    String? vary,
  ) {
    final headers = {
      'etag': etag,
      'cache-control': cacheControl,
      'vary': ?vary,
    };
    if (_matches(request.headers['if-none-match'], etag)) {
      return Response.notModified(headers: headers);
    }
    return Response.ok(
      request.method == 'HEAD' ? null : bytes,
      headers: {
        ...headers,
        'content-type': _json,
        if (request.method == 'HEAD') 'content-length': '${bytes.length}',
      },
    );
  }

  static bool _matches(String? ifNoneMatch, String etag) {
    if (ifNoneMatch == null) return false;
    for (final part in ifNoneMatch.split(',')) {
      final tag = part.trim();
      if (tag == '*') return true;
      if ((tag.startsWith('W/') ? tag.substring(2) : tag) == etag) return true;
    }
    return false;
  }

  Response _preflight(Request request) {
    final origin = request.headers['origin'];
    if (origin == null ||
        !(corsOrigins.contains(origin) || corsOrigins.contains('*'))) {
      return _error(403, 'cors', 'origin not allowed');
    }
    return Response(
      204,
      headers: {
        'access-control-allow-methods': 'GET, HEAD',
        'access-control-allow-headers':
            'authorization, if-none-match, x-trama-capabilities',
        'access-control-max-age': '600',
        'cache-control': 'no-store',
      },
    );
  }

  // --- publish API

  Future<Response> _publish(
    Request request,
    String namespace,
    String rest,
    String client,
  ) async {
    final publisher = this.publisher;
    final key = _publishKey;
    if (publisher == null || key == null) {
      return _error(403, 'publishing-disabled', 'the publish API is off');
    }
    if (!_failures.allows(client)) {
      return _error(429, 'rate-limited', 'too many failed attempts', {
        'retry-after': '${_failures.retryAfter(client)}',
      });
    }
    if (!key.matches(bearerToken(request.headers['authorization']))) {
      _failures.take(client);
      return _unauthorized('rejected', 'wrong publish key');
    }
    final method = request.method;
    try {
      final Response response;
      if (rest.startsWith('files/')) {
        response = switch (method) {
          'PUT' => await _upload(request, publisher, namespace, rest),
          'HEAD' || 'GET' =>
            await publisher.hasFile(namespace, rest)
                ? Response.ok(null, headers: {'cache-control': 'no-store'})
                : _notFound(),
          _ => _error(405, 'method', 'method not allowed', {
            'allow': 'PUT, HEAD',
          }),
        };
      } else {
        response = switch ((method, rest)) {
          ('POST', 'manifest') => await _commit(request, publisher, namespace),
          ('POST', 'rollback') => await _rollback(
            request,
            publisher,
            namespace,
          ),
          ('GET', 'history') => await _history(request, publisher, namespace),
          ('GET', 'current') => await _current(publisher, namespace),
          (_, 'manifest' || 'rollback') => _error(
            405,
            'method',
            'method not allowed',
            {'allow': 'POST'},
          ),
          (_, 'history' || 'current') => _error(
            405,
            'method',
            'method not allowed',
            {'allow': 'GET'},
          ),
          _ => _notFound(),
        };
      }
      return response.change(context: {_authKey: 'publish'});
    } on PublishException catch (error) {
      return _send(error.status, error.toJson()).change(
        context: {_authKey: 'publish', _reasonKey: error.code},
      );
    }
  }

  Future<Response> _upload(
    Request request,
    Publisher publisher,
    String namespace,
    String file,
  ) async {
    // A bad name is refused before the body is read.
    if (Names.fileHash(file) == null) {
      await publisher.upload(namespace, file, []);
    }
    final body = await _body(request, maxFileBytes);
    if (body == null) return _tooLarge(maxFileBytes);
    final result = await publisher.upload(namespace, file, body);
    return _send(result == UploadResult.created ? 201 : 200, {
      'status': result.name,
      'file': file,
    });
  }

  Future<Response> _commit(
    Request request,
    Publisher publisher,
    String namespace,
  ) async {
    final body = await _body(request, maxManifestBytes);
    if (body == null) return _tooLarge(maxManifestBytes);
    final id = await publisher.commit(namespace, body);
    return _send(201, {'status': 'published', 'id': id});
  }

  Future<Response> _rollback(
    Request request,
    Publisher publisher,
    String namespace,
  ) async {
    final id = request.requestedUri.queryParameters['id'];
    final live = await publisher.rollback(
      namespace,
      id: id == null || id.isEmpty ? null : id,
    );
    return _send(200, {'status': 'rolled-back', 'id': live});
  }

  Future<Response> _history(
    Request request,
    Publisher publisher,
    String namespace,
  ) async {
    final entries = await publisher.history(namespace);
    if ((request.headers['accept'] ?? '').contains('application/json')) {
      return _send(200, {
        'manifests': [for (final e in entries) e.id],
        'live': [
          for (final e in entries)
            if (e.live) e.id,
        ].lastOrNull,
      });
    }
    return Response.ok(
      entries.map((e) => '${e.live ? '*' : ' '} ${e.id}\n').join(),
      headers: {
        'content-type': 'text/plain; charset=utf-8',
        'cache-control': 'no-store',
      },
    );
  }

  Future<Response> _current(Publisher publisher, String namespace) async {
    final bytes = await publisher.current(namespace);
    if (bytes == null) return _notFound();
    return Response.ok(
      bytes,
      headers: {'content-type': _json, 'cache-control': 'no-store'},
    );
  }

  /// The body of [request], or `null` when it has more than [max] bytes.
  static Future<List<int>?> _body(Request request, int max) async {
    final length = request.contentLength;
    if (length != null && length > max) return null;
    final builder = BytesBuilder(copy: false);
    await for (final chunk in request.read()) {
      builder.add(chunk);
      if (builder.length > max) return null;
    }
    return builder.takeBytes();
  }

  // --- answers

  static Response _send(
    int status,
    Object? json, [
    Map<String, String> headers = const {},
  ]) => Response(
    status,
    body: jsonEncode(json),
    headers: {'content-type': _json, 'cache-control': 'no-store', ...headers},
  );

  static Response _error(
    int status,
    String code,
    String message, [
    Map<String, String> headers = const {},
  ]) => _send(status, {'error': code, 'message': message}, headers);

  static Response _notFound() => _error(404, 'not-found', 'not found');

  static Response _tooLarge(int max) =>
      _error(413, 'too-large', 'the body has more than $max bytes');

  static Response _unauthorized(String auth, String? reason) => _error(
    401,
    'unauthorized',
    'a valid bearer token is required',
    {
      'www-authenticate': reason == null
          ? 'Bearer realm="trama"'
          : 'Bearer realm="trama", error="invalid_token"',
    },
  ).change(context: {_authKey: auth, _reasonKey: ?reason});
}
