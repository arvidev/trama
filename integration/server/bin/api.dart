import 'dart:io';

import 'package:market_server/http.dart';
import 'package:market_server/market_server.dart';

/// The JSON API of Tramarket on `PORT` (default 8080), behind the gateway.
///
/// The sign-in issues HS256 tokens with `MARKET_JWT_SECRET` (32+
/// characters), `MARKET_JWT_ISSUER` and `MARKET_JWT_AUDIENCE`: trama_server
/// checks them with the same values.
///
/// `--health` asks a running server instead and exits with 0 when it
/// answers.
Future<void> main(List<String> args) async {
  final env = Platform.environment;
  final port = int.parse(env['PORT'] ?? '8080');
  if (args.contains('--health')) exit(await healthy(port) ? 0 : 1);
  final secret = env['MARKET_JWT_SECRET'] ?? '';
  if (secret.length < 32) {
    stderr.writeln('market api: MARKET_JWT_SECRET needs 32+ characters');
    exit(78);
  }
  final server = MarketApiServer(
    backend: MarketBackend(
      jwtSecret: secret,
      jwtIssuer: env['MARKET_JWT_ISSUER'] ?? MarketBackend.devJwtIssuer,
      jwtAudience: env['MARKET_JWT_AUDIENCE'] ?? MarketBackend.devJwtAudience,
    ),
  );
  await server.listen(port: port);
  stdout.writeln('market api: listening on :$port');
  ProcessSignal.sigterm.watch().listen((_) async {
    await server.close();
    exit(0);
  });
}
