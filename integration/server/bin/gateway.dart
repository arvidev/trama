import 'dart:io';

import 'package:market_server/http.dart';

/// The gateway of Tramarket on `PORT` (default 8790), the only port the app
/// knows: `/trama` and `/publish` go to `TRAMA_UPSTREAM` (trama_server),
/// `/api` to `MARKET_UPSTREAM`, and the `x-test-*` headers inject faults.
///
/// `--health` asks a running gateway instead and exits with 0 when it
/// answers.
Future<void> main(List<String> args) async {
  final env = Platform.environment;
  final port = int.parse(env['PORT'] ?? '8790');
  if (args.contains('--health')) exit(await healthy(port) ? 0 : 1);
  final gateway = Gateway(
    trama: Uri.parse(env['TRAMA_UPSTREAM'] ?? 'http://trama:8080'),
    market: Uri.parse(env['MARKET_UPSTREAM'] ?? 'http://market:8080'),
  );
  await gateway.listen(port: port);
  stdout.writeln(
    'gateway: listening on :$port (trama ${gateway.trama}, '
    'market ${gateway.market})',
  );
  ProcessSignal.sigterm.watch().listen((_) async {
    await gateway.close();
    exit(0);
  });
}
