// Copies the trama server of this repository into server/trama_server, the
// copy that `trama server up` builds into an image:
//
//   dart run tool/sync_server.dart           # from packages/trama_cli
//   dart run tool/sync_server.dart --check   # exits with 1 when it differs
//
// trama_server is not on pub.dev, so trama_cli ships its code. The copy is
// bin/, lib/ and the pubspec.yaml without the workspace and the
// dev_dependencies, so it resolves alone, trama_core from pub.dev.
import 'dart:io';

import 'package:path/path.dart' as p;

/// The files of the copy, by their path inside server/trama_server.
Map<String, String> expectedFiles(String serverPackage) {
  final files = <String, String>{};
  for (final folder in ['bin', 'lib']) {
    final dir = Directory(p.join(serverPackage, folder));
    for (final file in dir.listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('.dart')) continue;
      files[p.relative(file.path, from: serverPackage)] = file
          .readAsStringSync();
    }
  }
  final pubspec = File(p.join(serverPackage, 'pubspec.yaml'))
      .readAsStringSync();
  final kept = <String>[];
  for (final line in pubspec.split('\n')) {
    if (line.startsWith('dev_dependencies:') ||
        line.startsWith('# Keep dev_dependencies last')) {
      break;
    }
    if (line.startsWith('resolution: workspace') ||
        line.startsWith('# The Docker build removes this line')) {
      continue;
    }
    kept.add(line);
  }
  files['pubspec.yaml'] = '${kept.join('\n').trimRight()}\n';
  return files;
}

void main(List<String> args) {
  final cli = p.dirname(p.dirname(Platform.script.toFilePath()));
  final source = p.normalize(p.join(cli, '..', 'trama_server'));
  final target = p.join(cli, 'server', 'trama_server');
  final expected = expectedFiles(source);
  final actual = <String, String>{
    for (final file in Directory(
      target,
    ).listSync(recursive: true).whereType<File>())
      if (file.path.endsWith('.dart') ||
          p.basename(file.path) == 'pubspec.yaml')
        p.relative(file.path, from: target): file.readAsStringSync(),
  };
  final differs = [
    for (final path in {...expected.keys, ...actual.keys})
      if (expected[path] != actual[path]) path,
  ]..sort();
  if (args.contains('--check')) {
    if (differs.isEmpty) return;
    stderr.writeln(
      'server/trama_server differs from packages/trama_server: '
      '${differs.join(', ')}\nrun: dart run tool/sync_server.dart',
    );
    exitCode = 1;
    return;
  }
  for (final path in differs) {
    final file = File(p.join(target, path));
    if (expected[path] == null) {
      file.deleteSync();
    } else {
      file
        ..createSync(recursive: true)
        ..writeAsStringSync(expected[path]!);
    }
  }
  stdout.writeln('server/trama_server: ${differs.length} files updated');
}
