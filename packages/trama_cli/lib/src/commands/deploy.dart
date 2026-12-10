import 'dart:convert';
import 'dart:io';

import 'package:args/args.dart';
import 'package:path/path.dart' as p;

import 'command.dart';
import 'server.dart';

/// `trama deploy --local <url>`: publishes the exported screens to the
/// local server of `trama server`, through its publish API: every screen
/// file first, then the manifest of each namespace.
final class DeployCommand extends TramaCommand {
  /// The command over [context].
  DeployCommand(super.context) {
    argParser
      ..addOption(
        'local',
        help: 'The URL of the local server, as trama server up prints it.',
        valueHelp: 'url',
      )
      ..addOption(
        'out',
        help: 'The folder trama export wrote.',
        defaultsTo: 'build/trama',
      )
      ..addOption(
        'dir',
        help: 'The folder of the local server, where its publish key is.',
        defaultsTo: defaultServerFolder,
      );
  }

  @override
  String get name => 'deploy';

  @override
  String get description =>
      'Publishes the exported screens to the local server of trama server: '
      'the files first, the manifest of each namespace last.';

  @override
  String get invocation => 'trama deploy --local <url> [--out <dir>]';

  @override
  final ArgParser argParser = ArgParser();

  @override
  Future<int> run() async {
    final local = argResults!.option('local');
    if (local == null) {
      context.err.writeln(
        'trama: deploy needs --local <url>, the local server',
      );
      return 64;
    }
    final server = Uri.tryParse(local);
    if (server == null || !server.hasScheme || server.host.isEmpty) {
      context.err.writeln(
        'trama: --local must be a URL, as http://127.0.0.1:$defaultServerPort',
      );
      return 64;
    }
    final loopback = {'localhost', '127.0.0.1', '::1'}.contains(server.host);
    if (server.scheme != 'https' && !loopback) {
      context.err.writeln(
        'trama: the publish key goes over plain http only to this machine; '
        'use https for ${server.host}',
      );
      return 64;
    }
    final key = context.environment['TRAMA_PUBLISH_KEY'] ?? _keyFromServer();
    if (key == null) return 66;
    final out = p.normalize(
      p.join(context.workingDirectory, argResults!.option('out')),
    );
    final namespaces = Directory(out).existsSync()
        ? [
            for (final dir in Directory(out).listSync().whereType<Directory>())
              if (File(p.join(dir.path, 'manifest.json')).existsSync()) dir,
          ]
        : <Directory>[];
    if (namespaces.isEmpty) {
      context.err.writeln(
        'trama: no exported namespace in ${p.relative(out, from: context.workingDirectory)}; '
        'run trama export --out ${argResults!.option('out')} first',
      );
      return 66;
    }
    namespaces.sort((a, b) => a.path.compareTo(b.path));
    final client = HttpClient();
    try {
      for (final dir in namespaces) {
        final namespace = p.basename(dir.path);
        final api = server.resolve('publish/$namespace/');
        final files = [
          for (final file in Directory(
            p.join(dir.path, 'files'),
          ).listSync().whereType<File>())
            if (file.path.endsWith('.json') && !file.path.endsWith('.map.json'))
              file,
        ]..sort((a, b) => a.path.compareTo(b.path));
        var created = 0;
        for (final file in files) {
          final answer = await _send(
            client,
            'PUT',
            api.resolve('files/${p.basename(file.path)}'),
            key,
            file.readAsBytesSync(),
          );
          if (answer == null) return 1;
          if (answer['status'] != 'unchanged') created++;
        }
        final published = await _send(
          client,
          'POST',
          api.resolve('manifest'),
          key,
          File(p.join(dir.path, 'manifest.json')).readAsBytesSync(),
        );
        if (published == null) return 1;
        context.out.writeln(
          'trama: published $namespace (${files.length} files, $created new) '
          'to ${server.resolve('trama/$namespace/manifest.json')}',
        );
      }
    } on SocketException catch (error) {
      context.err.writeln(
        'trama: cannot reach $server (${error.osError?.message ?? error.message}); '
        'is the local server up? trama server status',
      );
      return 69;
    } finally {
      client.close(force: true);
    }
    return 0;
  }

  String? _keyFromServer() {
    final folder = p.join(context.workingDirectory, argResults!.option('dir'));
    final file = File(p.join(folder, '.env'));
    final key = file.existsSync()
        ? parseEnv(file.readAsStringSync())['TRAMA_PUBLISH_KEY']
        : null;
    if (key == null || key.isEmpty) {
      context.err.writeln(
        'trama: no publish key: run trama server up in this project, or set '
        'TRAMA_PUBLISH_KEY',
      );
    }
    return key;
  }

  Future<Map<String, Object?>?> _send(
    HttpClient client,
    String method,
    Uri url,
    String key,
    List<int> body,
  ) async {
    final request = await client.openUrl(method, url);
    request.headers
      ..set(HttpHeaders.authorizationHeader, 'Bearer $key')
      ..contentType = ContentType.json;
    request
      ..contentLength = body.length
      ..add(body);
    final response = await request.close();
    final text = await utf8.decodeStream(response);
    final answer = text.isEmpty ? null : jsonDecode(text);
    if (response.statusCode >= 300) {
      final message = answer is Map
          ? answer['message'] ?? answer['error']
          : text;
      context.err.writeln(
        'trama: $method $url: HTTP ${response.statusCode} $message',
      );
      return null;
    }
    return answer is Map<String, Object?> ? answer : const {};
  }
}
