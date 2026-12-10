import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:trama_core/trama.dart' show Capabilities;

import 'access.dart';
import 'auth/jwks.dart';
import 'auth/jwt.dart';
import 'config.dart';
import 'publisher.dart';
import 'server.dart';
import 'storage/disk_storage.dart';
import 'storage/s3_storage.dart';
import 'storage/storage.dart';

/// The capabilities files (`*.json`) of [folder], the released app
/// versions the server negotiates with.
List<Capabilities> readCapabilities(String folder) {
  final directory = Directory(folder);
  if (!directory.existsSync()) {
    throw ConfigException(['TRAMA_CAPABILITIES_DIR: $folder does not exist']);
  }
  final files =
      directory
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.json'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
  return [
    for (final file in files)
      () {
        try {
          return Capabilities.fromJson(
            jsonDecode(file.readAsStringSync()) as Map<String, Object?>,
          );
        } on Object catch (error) {
          throw ConfigException([
            'TRAMA_CAPABILITIES_DIR: ${p.basename(file.path)} is not a '
                'capabilities file ($error)',
          ]);
        }
      }(),
  ];
}

/// Builds the [TramaServer] of [config]: the storage, the access rules,
/// the capabilities, the token verifier and the publisher. [log] gets the
/// startup and error messages.
TramaServer buildServer(
  ServerConfig config, {
  void Function(String line)? accessLog,
  void Function(String message)? log,
  JwksFetcher? jwksFetcher,
}) {
  final say = log ?? ((_) {});
  final s3 = config.s3;
  final ScreenStorage storage;
  if (config.storage == StorageKind.s3 && s3 != null) {
    storage = S3Storage(
      endpoint: s3.endpoint,
      bucket: s3.bucket,
      accessKey: s3.accessKey,
      secretKey: s3.secretKey,
      region: s3.region,
      prefix: s3.prefix,
      pathStyle: s3.pathStyle,
    );
    say('storage: bucket ${s3.bucket} at ${s3.endpoint}');
  } else {
    storage = DiskStorage(config.dataDir);
    say('storage: folder ${config.dataDir}');
  }
  final accessFile = config.accessFile;
  final AccessRules rules;
  if (accessFile == null) {
    rules = AccessRules.authenticated;
    say(
      'no TRAMA_ACCESS_FILE: every namespace needs a valid token, any valid '
      'token reads every namespace, nothing is public',
    );
  } else {
    final file = File(accessFile);
    if (!file.existsSync()) {
      throw ConfigException(['TRAMA_ACCESS_FILE: $accessFile does not exist']);
    }
    try {
      rules = AccessRules.parse(file.readAsStringSync());
    } on AccessRulesException catch (error) {
      throw ConfigException(['TRAMA_ACCESS_FILE: ${error.message}']);
    }
  }
  final capabilitiesDir = config.capabilitiesDir;
  final capabilities = capabilitiesDir == null
      ? const <Capabilities>[]
      : readCapabilities(capabilitiesDir);
  final auth = config.auth;
  final JwtVerifier? verifier;
  switch (auth.mode) {
    case AuthMode.none:
      verifier = null;
      say(
        'WARNING: TRAMA_AUTH_MODE=none. Authentication is OFF and every '
        'namespace is readable by anyone. Use it for local development only, '
        'never on a server others can reach.',
      );
    case AuthMode.hs256:
      verifier = JwtVerifier(
        keys: SecretKeyResolver(auth.hs256Secret!),
        algorithms: auth.algorithms,
        issuer: auth.issuer,
        audiences: auth.audiences,
        audienceClaim: auth.audienceClaim,
        clockSkew: auth.clockSkew,
      );
      say(
        'WARNING: TRAMA_AUTH_MODE=hs256 checks tokens with a shared secret. '
        'It is meant for local testing; use jwks with your identity provider '
        'for anything else.',
      );
    case AuthMode.jwks:
      final keys = JwksKeyResolver(
        fetch: jwksFetcher ?? httpJwksFetcher(auth.jwksUrl!),
        ttl: auth.jwksCacheTtl,
        log: say,
      );
      // Reads the keys now so a wrong URL shows up in the log at once.
      unawaited(keys.refresh());
      verifier = JwtVerifier(
        keys: keys,
        algorithms: auth.algorithms,
        issuer: auth.issuer,
        audiences: auth.audiences,
        audienceClaim: auth.audienceClaim,
        clockSkew: auth.clockSkew,
      );
  }
  final publishKey = config.publishKey;
  if (publishKey == null) {
    say('no TRAMA_PUBLISH_KEY: the publish API is off');
  }
  return TramaServer(
    storage: storage,
    verifier: verifier,
    rules: rules,
    capabilities: capabilities,
    publisher: publishKey == null
        ? null
        : Publisher(storage, keep: config.keep),
    publishKey: publishKey,
    corsOrigins: config.corsOrigins,
    trustProxy: config.trustProxy,
    maxFileBytes: config.maxFileBytes,
    maxManifestBytes: config.maxManifestBytes,
    rateLimitPerMinute: config.rateLimitPerMinute,
    authFailuresPerMinute: config.authFailuresPerMinute,
    accessLog: accessLog,
    errorLog: say,
  );
}

/// Serves [server] on the address and port of [config]; the answer closes
/// it, waiting up to [ServerConfig.shutdownTimeout] for the requests in
/// flight.
Future<({int port, Future<void> Function() close})> listen(
  TramaServer server,
  ServerConfig config,
) async {
  final http = await shelf_io.serve(
    server.handler,
    config.bind,
    config.port,
    poweredByHeader: null,
  );
  http
    ..defaultResponseHeaders.clear()
    ..serverHeader = null
    ..idleTimeout = const Duration(seconds: 30)
    ..autoCompress = false;
  Future<void> close() async {
    try {
      await http.close().timeout(config.shutdownTimeout);
    } on TimeoutException {
      await http.close(force: true);
    }
  }

  return (port: http.port, close: close);
}
