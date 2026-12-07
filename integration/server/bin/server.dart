import 'dart:io';

import 'dart:convert';

import 'package:market_server/http.dart';
import 'package:market_server/market_server.dart';

/// Serves the exported screens of `TRAMA_DIR` (default `/data/trama`) and
/// the API on `PORT` (default 8790). The capabilities files of `CAPS_DIR`
/// (default `/data/caps`) are the app versions it negotiates with.
///
/// `--health` asks a running server instead and exits with 0 when it
/// answers: the image has no shell or curl for the health check of Docker.
Future<void> main(List<String> args) async {
  final port = int.parse(Platform.environment['PORT'] ?? '8790');
  if (args.contains('--health')) exit(await _healthy(port) ? 0 : 1);
  final root = Directory(Platform.environment['TRAMA_DIR'] ?? '/data/trama');
  final caps = Directory(Platform.environment['CAPS_DIR'] ?? '/data/caps');
  final server = MarketServer(
    loadScreens: () => readTree(root),
    negotiator: Negotiator([
      for (final bytes in readTree(caps).values)
        jsonDecode(utf8.decode(bytes)) as Map<String, Object?>,
    ]),
  );
  await server.listen(port: port);
  stdout.writeln(
    'tramarket: ${server.screens.paths.length} screen files from '
    '${root.path}, listening on :$port',
  );
  ProcessSignal.sigterm.watch().listen((_) async {
    await server.close();
    exit(0);
  });
}

Future<bool> _healthy(int port) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 1);
  try {
    final request = await client.get('127.0.0.1', port, '/__control/health');
    final response = await request.close();
    await response.drain<void>();
    return response.statusCode == 200;
  } on Object {
    return false;
  } finally {
    client.close(force: true);
  }
}
