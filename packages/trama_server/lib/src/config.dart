/// How the read API checks the `Authorization: Bearer <token>` header.
enum AuthMode {
  /// JWTs of an identity provider, checked against the keys of its JWKS
  /// URL, its issuer and the audience of the app.
  jwks,

  /// JWTs signed with a shared HS256 secret. For local testing only.
  hs256,

  /// No authentication at all: every namespace is public. For local
  /// development only; the server logs a warning when it starts.
  none,
}

/// The algorithms a JWKS mode may accept. `none` and the HMAC ones never:
/// a JWKS publishes public keys.
const jwksAlgorithms = {
  'RS256',
  'RS384',
  'RS512',
  'PS256',
  'PS384',
  'PS512',
  'ES256',
  'ES384',
  'ES512',
  'EdDSA',
};

/// What is wrong with the configuration; the server does not start.
final class ConfigException implements Exception {
  /// The [problems], one per variable.
  const ConfigException(this.problems);

  /// One line per problem.
  final List<String> problems;

  @override
  String toString() => 'invalid configuration:\n  ${problems.join('\n  ')}';
}

/// How the read API authenticates.
final class AuthConfig {
  /// Describes the authentication.
  const AuthConfig({
    required this.mode,
    this.jwksUrl,
    this.hs256Secret,
    this.issuer,
    this.audiences = const {},
    this.audienceClaim = 'aud',
    this.algorithms = const {'RS256', 'ES256'},
    this.clockSkew = const Duration(seconds: 60),
    this.jwksCacheTtl = const Duration(minutes: 10),
  });

  /// The mode.
  final AuthMode mode;

  /// [AuthMode.jwks]: where the public keys are.
  final Uri? jwksUrl;

  /// [AuthMode.hs256]: the shared secret.
  final String? hs256Secret;

  /// The expected `iss` claim; required by [AuthMode.jwks].
  final String? issuer;

  /// The accepted audiences (one is enough); required by [AuthMode.jwks].
  final Set<String> audiences;

  /// The claim holding the audience: `aud`, or `client_id` for the access
  /// tokens of Amazon Cognito, which have no `aud`.
  final String audienceClaim;

  /// The accepted `alg` values.
  final Set<String> algorithms;

  /// How far `exp`, `nbf` and `iat` may be off.
  final Duration clockSkew;

  /// How long the keys of the JWKS are used before being read again.
  final Duration jwksCacheTtl;
}

/// Where the published screens live (`TRAMA_STORAGE`).
enum StorageKind {
  /// A folder (`TRAMA_DATA_DIR`), the Docker volume.
  disk,

  /// A bucket of an S3-compatible object storage (`TRAMA_S3_*`).
  s3,
}

/// The bucket of [StorageKind.s3].
final class S3Config {
  /// Describes a bucket.
  const S3Config({
    required this.endpoint,
    required this.bucket,
    required this.accessKey,
    required this.secretKey,
    this.region = 'us-east-1',
    this.prefix = '',
    this.pathStyle = false,
  });

  /// The URL of the service (`TRAMA_S3_ENDPOINT`).
  final Uri endpoint;

  /// The bucket (`TRAMA_S3_BUCKET`).
  final String bucket;

  /// The access key id (`TRAMA_S3_ACCESS_KEY_ID`).
  final String accessKey;

  /// The secret access key (`TRAMA_S3_SECRET_ACCESS_KEY`).
  final String secretKey;

  /// The region (`TRAMA_S3_REGION`).
  final String region;

  /// A folder above the namespaces, ending with `/` (`TRAMA_S3_PREFIX`).
  final String prefix;

  /// Whether the bucket goes in the path (`TRAMA_S3_PATH_STYLE`).
  final bool pathStyle;
}

/// The configuration of the server, read from environment variables.
final class ServerConfig {
  /// Describes a server.
  const ServerConfig({
    required this.auth,
    this.bind = '0.0.0.0',
    this.port = 8080,
    this.dataDir = '/data',
    this.storage = StorageKind.disk,
    this.s3,
    this.accessFile,
    this.capabilitiesDir,
    this.publishKey,
    this.keep = 10,
    this.maxFileBytes = 1024 * 1024,
    this.maxManifestBytes = 1024 * 1024,
    this.rateLimitPerMinute = 600,
    this.authFailuresPerMinute = 30,
    this.trustProxy = false,
    this.corsOrigins = const {},
    this.shutdownTimeout = const Duration(seconds: 10),
  });

  /// Reads the configuration from [env] (`Platform.environment`); every
  /// problem found is listed in one [ConfigException].
  factory ServerConfig.fromEnvironment(Map<String, String> env) {
    final problems = <String>[];
    String? text(String name) {
      final value = env[name]?.trim();
      return value == null || value.isEmpty ? null : value;
    }

    int number(String name, int fallback, {int min = 0, int? max}) {
      final value = text(name);
      if (value == null) return fallback;
      final parsed = int.tryParse(value);
      if (parsed == null || parsed < min || (max != null && parsed > max)) {
        problems.add(
          '$name must be an integer from $min${max == null ? '' : ' to $max'}'
          ', not "$value"',
        );
        return fallback;
      }
      return parsed;
    }

    bool flag(String name) {
      final value = text(name)?.toLowerCase();
      if (value == null) return false;
      if (const {'1', 'true', 'yes'}.contains(value)) return true;
      if (const {'0', 'false', 'no'}.contains(value)) return false;
      problems.add('$name must be true or false, not "$value"');
      return false;
    }

    Set<String> list(String name) => {
      for (final item in (text(name) ?? '').split(','))
        if (item.trim().isNotEmpty) item.trim(),
    };

    final auth = _auth(env, text, list, number, problems);
    final publishKey = text('TRAMA_PUBLISH_KEY');
    if (publishKey != null && publishKey.length < 32) {
      problems.add(
        'TRAMA_PUBLISH_KEY must have at least 32 characters '
        '(openssl rand -hex 32)',
      );
    }
    final cors = list('TRAMA_CORS_ORIGINS');
    for (final origin in cors) {
      if (origin == '*') continue;
      final uri = Uri.tryParse(origin);
      if (uri == null ||
          !uri.hasScheme ||
          uri.host.isEmpty ||
          (uri.path.isNotEmpty && uri.path != '/')) {
        problems.add(
          'TRAMA_CORS_ORIGINS: "$origin" is not an origin '
          '(https://app.example.com)',
        );
      }
    }
    final storageName = text('TRAMA_STORAGE') ?? 'disk';
    final storage = switch (storageName) {
      'disk' => StorageKind.disk,
      's3' => StorageKind.s3,
      _ => null,
    };
    if (storage == null) {
      problems.add('TRAMA_STORAGE must be disk or s3, not "$storageName"');
    }
    S3Config? s3;
    if (storage == StorageKind.s3) {
      final endpoint = text('TRAMA_S3_ENDPOINT');
      final uri = endpoint == null ? null : Uri.tryParse(endpoint);
      if (uri == null ||
          uri.host.isEmpty ||
          (uri.scheme != 'https' && uri.scheme != 'http')) {
        problems.add(
          'TRAMA_S3_ENDPOINT must be the URL of the object storage '
          '(https://s3.us-east-1.amazonaws.com, http://minio:9000) (s3)',
        );
      }
      String required(String name) {
        final value = text(name);
        if (value == null) problems.add('$name is required (s3)');
        return value ?? '';
      }

      final bucket = required('TRAMA_S3_BUCKET');
      final accessKey = required('TRAMA_S3_ACCESS_KEY_ID');
      final secretKey = required('TRAMA_S3_SECRET_ACCESS_KEY');
      final prefix = text('TRAMA_S3_PREFIX') ?? '';
      if (prefix.isNotEmpty && !prefix.endsWith('/')) {
        problems.add('TRAMA_S3_PREFIX must end with / (screens/)');
      }
      s3 = S3Config(
        endpoint: uri ?? Uri(),
        bucket: bucket,
        accessKey: accessKey,
        secretKey: secretKey,
        region: text('TRAMA_S3_REGION') ?? 'us-east-1',
        prefix: prefix,
        pathStyle: flag('TRAMA_S3_PATH_STYLE'),
      );
    }
    final config = ServerConfig(
      auth: auth,
      bind: text('TRAMA_BIND') ?? '0.0.0.0',
      port: number('PORT', 8080, min: 1, max: 65535),
      dataDir: text('TRAMA_DATA_DIR') ?? '/data',
      storage: storage ?? StorageKind.disk,
      s3: s3,
      accessFile: text('TRAMA_ACCESS_FILE'),
      capabilitiesDir: text('TRAMA_CAPABILITIES_DIR'),
      publishKey: publishKey,
      keep: number('TRAMA_KEEP', 10, min: 1, max: 1000),
      maxFileBytes: number(
        'TRAMA_MAX_FILE_BYTES',
        1024 * 1024,
        min: 1024,
        max: 64 * 1024 * 1024,
      ),
      maxManifestBytes: number(
        'TRAMA_MAX_MANIFEST_BYTES',
        1024 * 1024,
        min: 1024,
        max: 64 * 1024 * 1024,
      ),
      rateLimitPerMinute: number('TRAMA_RATE_LIMIT_PER_MINUTE', 600),
      authFailuresPerMinute: number('TRAMA_AUTH_FAILURES_PER_MINUTE', 30),
      trustProxy: flag('TRAMA_TRUST_PROXY'),
      corsOrigins: {for (final origin in cors) _origin(origin)},
      shutdownTimeout: Duration(
        seconds: number('TRAMA_SHUTDOWN_SECONDS', 10, max: 300),
      ),
    );
    if (problems.isNotEmpty) throw ConfigException(problems);
    return config;
  }

  static String _origin(String value) =>
      value.endsWith('/') ? value.substring(0, value.length - 1) : value;

  static AuthConfig _auth(
    Map<String, String> env,
    String? Function(String) text,
    Set<String> Function(String) list,
    int Function(String, int, {int min, int? max}) number,
    List<String> problems,
  ) {
    final modeName = text('TRAMA_AUTH_MODE');
    final mode = switch (modeName) {
      'jwks' => AuthMode.jwks,
      'hs256' => AuthMode.hs256,
      'none' => AuthMode.none,
      _ => null,
    };
    if (mode == null) {
      problems.add(
        modeName == null
            ? 'TRAMA_AUTH_MODE is not set: use jwks (your identity provider), '
                  'hs256 (local testing) or none (local development only)'
            : 'TRAMA_AUTH_MODE must be jwks, hs256 or none, not "$modeName"',
      );
      return const AuthConfig(mode: AuthMode.none);
    }
    final issuer = text('TRAMA_JWT_ISSUER');
    final audiences = list('TRAMA_JWT_AUDIENCE');
    final audienceClaim = text('TRAMA_JWT_AUDIENCE_CLAIM') ?? 'aud';
    final skew = Duration(
      seconds: number('TRAMA_JWT_CLOCK_SKEW_SECONDS', 60, max: 300),
    );
    final ttl = Duration(
      seconds: number('TRAMA_JWKS_CACHE_SECONDS', 600, min: 30, max: 86400),
    );
    switch (mode) {
      case AuthMode.none:
        return const AuthConfig(mode: AuthMode.none);
      case AuthMode.hs256:
        final secret = text('TRAMA_JWT_HS256_SECRET');
        if (secret == null || secret.length < 32) {
          problems.add(
            'TRAMA_JWT_HS256_SECRET must have at least 32 characters '
            '(hs256 mode)',
          );
        }
        return AuthConfig(
          mode: mode,
          hs256Secret: secret,
          issuer: issuer,
          audiences: audiences,
          audienceClaim: audienceClaim,
          algorithms: const {'HS256'},
          clockSkew: skew,
        );
      case AuthMode.jwks:
        final url = text('TRAMA_JWKS_URL');
        final uri = url == null ? null : Uri.tryParse(url);
        if (uri == null || uri.host.isEmpty) {
          problems.add(
            'TRAMA_JWKS_URL must be the URL of the JWKS (jwks mode)',
          );
        } else if (uri.scheme != 'https' &&
            !(uri.scheme == 'http' && _isLoopback(uri.host))) {
          problems.add(
            'TRAMA_JWKS_URL must use https (http only on localhost)',
          );
        }
        if (issuer == null) {
          problems.add('TRAMA_JWT_ISSUER is required (jwks mode)');
        }
        if (audiences.isEmpty) {
          problems.add('TRAMA_JWT_AUDIENCE is required (jwks mode)');
        }
        final algorithms = list('TRAMA_JWT_ALGORITHMS');
        for (final alg in algorithms) {
          if (!jwksAlgorithms.contains(alg)) {
            problems.add(
              'TRAMA_JWT_ALGORITHMS: "$alg" is not accepted '
              '(${jwksAlgorithms.join(', ')})',
            );
          }
        }
        return AuthConfig(
          mode: mode,
          jwksUrl: uri,
          issuer: issuer,
          audiences: audiences,
          audienceClaim: audienceClaim,
          algorithms: algorithms.isEmpty
              ? const {'RS256', 'ES256'}
              : algorithms.intersection(jwksAlgorithms),
          clockSkew: skew,
          jwksCacheTtl: ttl,
        );
    }
  }

  static bool _isLoopback(String host) =>
      host == 'localhost' || host == '127.0.0.1' || host == '::1';

  /// How the read API authenticates.
  final AuthConfig auth;

  /// The address to listen on (`TRAMA_BIND`).
  final String bind;

  /// The port to listen on (`PORT`).
  final int port;

  /// The folder of the namespaces (`TRAMA_DATA_DIR`), with
  /// [StorageKind.disk].
  final String dataDir;

  /// Where the published screens live (`TRAMA_STORAGE`).
  final StorageKind storage;

  /// The bucket, with [StorageKind.s3].
  final S3Config? s3;

  /// The access rules file (`TRAMA_ACCESS_FILE`); without it every
  /// namespace needs a valid token and none is public.
  final String? accessFile;

  /// The folder of the capabilities files of the released app versions
  /// (`TRAMA_CAPABILITIES_DIR`), for negotiation.
  final String? capabilitiesDir;

  /// The key of the publish API (`TRAMA_PUBLISH_KEY`); without it the
  /// publish API is off.
  final String? publishKey;

  /// How many published manifests to keep for rollback (`TRAMA_KEEP`).
  final int keep;

  /// The largest screen file the publish API takes.
  final int maxFileBytes;

  /// The largest manifest the publish API takes.
  final int maxManifestBytes;

  /// Requests per minute and client address; 0 turns the limit off.
  final int rateLimitPerMinute;

  /// Failed authentications per minute and client address before the
  /// address gets `429`; 0 turns the limit off.
  final int authFailuresPerMinute;

  /// Whether the client address is the last one of `X-Forwarded-For` (set
  /// it only behind a proxy that writes that header, as Caddy does).
  final bool trustProxy;

  /// The web origins allowed to call the read API (CORS); empty is none.
  final Set<String> corsOrigins;

  /// How long a shutdown waits for the requests in flight.
  final Duration shutdownTimeout;
}
