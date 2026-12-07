import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';
import 'package:trama_cli/src/context.dart';
import 'package:trama_cli/src/runner.dart';

/// The folder of this package (tests run from it).
final cliRoot = Directory.current.absolute.path;

/// The `packages` folder of the repository.
final packagesRoot = p.dirname(cliRoot);

/// The root of the repository.
final repositoryRoot = p.dirname(packagesRoot);

/// Runs `bin/trama.dart` with [args] in [workingDirectory], as a real
/// process over the package config of the repository.
Future<ProcessResult> trama(
  String workingDirectory,
  List<String> args, {
  Map<String, String>? environment,
}) => Process.run(
  Platform.resolvedExecutable,
  [
    'run',
    '--packages=${p.join(repositoryRoot, '.dart_tool', 'package_config.json')}',
    p.join(cliRoot, 'bin', 'trama.dart'),
    ...args,
  ],
  workingDirectory: workingDirectory,
  environment: environment,
);

/// What [runInProcess] gave back.
typedef InProcessRun = ({int exitCode, String out, String err});

/// Runs `trama` with [args] in this process, in [workingDirectory], with
/// [environment] and, when given, [runProcess] instead of real processes.
/// With [input], the standard input is an interactive terminal that
/// answers these lines, in order, then ends.
Future<InProcessRun> runInProcess(
  String workingDirectory,
  List<String> args, {
  Map<String, String> environment = const {},
  ProcessRunner? runProcess,
  List<String>? input,
}) async {
  final out = StringBuffer();
  final err = StringBuffer();
  final system = CliContext.system();
  final lines = [...?input];
  final code = await runTrama(
    args,
    context: CliContext(
      workingDirectory: workingDirectory,
      environment: environment,
      out: out,
      err: err,
      runProcess: runProcess ?? system.runProcess,
      dart: system.dart,
      flutter: system.flutter,
      hasTerminal: input != null,
      readLine: () => lines.isEmpty ? null : lines.removeAt(0),
    ),
  );
  return (exitCode: code, out: '$out', err: '$err');
}

/// A new temporary folder, deleted after the test.
Directory temporary(String name) {
  final folder = Directory.systemTemp.createTempSync(name);
  addTearDown(() => folder.deleteSync(recursive: true));
  return folder;
}

/// Copies the screens package `test/fixtures/export/<fixture>` to [into],
/// points its trama packages at this repository and runs
/// `dart pub get --offline` there. Returns [into].
Future<String> prepareScreens(String fixture, String into) async {
  void copy(Directory from, Directory to) {
    to.createSync(recursive: true);
    for (final entity in from.listSync()) {
      final target = p.join(to.path, p.basename(entity.path));
      if (entity is Directory) {
        copy(entity, Directory(target));
      } else if (entity is File) {
        entity.copySync(target);
      }
    }
  }

  copy(
    Directory(p.join(cliRoot, 'test', 'fixtures', 'export', fixture)),
    Directory(into),
  );
  String path(String package) =>
      "path: '${p.join(packagesRoot, package).replaceAll(r'\', '/')}'";
  final pubspec = File(p.join(into, 'pubspec.yaml'));
  pubspec.writeAsStringSync(
    pubspec
        .readAsStringSync()
        .replaceFirst('path: ../../../../../trama_core', path('trama_core'))
        .replaceFirst('path: ../../../../../trama', path('trama')),
  );
  final get = await Process.run(Platform.resolvedExecutable, [
    'pub',
    'get',
    '--offline',
  ], workingDirectory: into);
  if (get.exitCode != 0) {
    fail('dart pub get failed in $into:\n${get.stdout}\n${get.stderr}');
  }
  return into;
}
