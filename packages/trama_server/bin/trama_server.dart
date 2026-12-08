import 'dart:async';
import 'dart:io';

import 'package:trama_server/trama_server.dart';

/// Starts the server with the configuration of the environment (see
/// `.env.example`).
///
/// `trama_server healthcheck` asks a running server on `PORT` instead and
/// exits with 0 when it answers: the image has no shell nor curl for the
/// health check of Docker.
Future<void> main(List<String> args) async {
  if (args.isNotEmpty && args.first == 'healthcheck') {
    final port = int.tryParse(Platform.environment['PORT'] ?? '') ?? 8080;
    exit(await _healthy(port) ? 0 : 1);
  }
  final ServerConfig config;
  final TramaServer server;
  try {
    config = ServerConfig.fromEnvironment(Platform.environment);
    server = buildServer(config, accessLog: stdout.writeln, log: _log);
  } on ConfigException catch (error) {
    stderr.writeln('trama_server: $error');
    exit(78); // EX_CONFIG
  }
  final running = await listen(server, config);
  _log(
    'listening on ${config.bind}:${running.port}, data in ${config.dataDir}',
  );
  var stopping = false;
  Future<void> stop(ProcessSignal signal) async {
    if (stopping) return;
    stopping = true;
    _log('$signal: finishing the requests in flight');
    await running.close();
    exit(0);
  }

  ProcessSignal.sigint.watch().listen(stop);
  if (!Platform.isWindows) ProcessSignal.sigterm.watch().listen(stop);
}

void _log(String message) => stderr.writeln('trama_server: $message');

Future<bool> _healthy(int port) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 2);
  try {
    final request = await client.get('127.0.0.1', port, '/healthz');
    final response = await request.close().timeout(const Duration(seconds: 2));
    await response.drain<void>();
    return response.statusCode == 200;
  } on Object {
    return false;
  } finally {
    client.close(force: true);
  }
}
