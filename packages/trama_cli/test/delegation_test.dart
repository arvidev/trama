import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';
import 'package:trama_cli/src/context.dart';
import 'package:trama_cli/src/runner.dart';
import 'package:trama_cli/src/version.dart';

import 'support.dart';

/// A project in a temporary folder whose `pubspec.lock` has `trama_cli`
/// at [version] (no entry when `null`).
String _project(String? version) {
  final root = temporary('trama_delegation').path;
  File(p.join(root, 'pubspec.lock')).writeAsStringSync('''
packages:
  args:
    dependency: transitive
    source: hosted
    version: "2.7.0"
${version == null ? '' : '''
  trama_cli:
    dependency: "direct dev"
    source: hosted
    version: "$version"
'''}sdks:
  dart: ">=3.14.0 <4.0.0"
''');
  return root;
}

/// A process runner that records its calls and exits with 7.
final class _Recorder {
  final calls =
      <
        ({
          String executable,
          List<String> arguments,
          String folder,
          Map<String, String> environment,
        })
      >[];

  Future<ProcessOutcome> call(
    String executable,
    List<String> arguments, {
    required String workingDirectory,
    Map<String, String> environment = const {},
    bool capture = false,
  }) async {
    calls.add((
      executable: executable,
      arguments: arguments,
      folder: workingDirectory,
      environment: environment,
    ));
    return const ProcessOutcome(7);
  }
}

void main() {
  test('another version in the lock runs the one of the project, with the '
      'same arguments, and gives back its exit code', () async {
    final project = _project('9.9.9');
    final recorder = _Recorder();
    final run = await runInProcess(project, [
      'check',
      '--format',
      'json',
    ], runProcess: recorder.call);
    expect(run.exitCode, 7);
    expect(recorder.calls, hasLength(1));
    final call = recorder.calls.single;
    expect(call.executable, CliContext.system().dart);
    expect(call.arguments, [
      'run',
      'trama_cli:trama',
      'check',
      '--format',
      'json',
    ]);
    expect(call.folder, project);
    expect(call.environment, {delegatedVariable: packageVersion});
  });

  test('the lock of a workspace root counts for its members', () async {
    final project = _project('9.9.9');
    final member = Directory(p.join(project, 'app'))..createSync();
    final recorder = _Recorder();
    final run = await runInProcess(member.path, [
      'doctor',
    ], runProcess: recorder.call);
    expect(run.exitCode, 7);
    expect(recorder.calls.single.folder, member.path);
  });

  for (final (name, version, environment) in [
    ('the same version', packageVersion, <String, String>{}),
    ('no trama_cli in the lock', null, <String, String>{}),
    (
      'a process that was handed the command',
      '9.9.9',
      {delegatedVariable: '9.9.9'},
    ),
  ]) {
    test('$name runs here', () async {
      final recorder = _Recorder();
      final run = await runInProcess(
        _project(version),
        ['doctor'],
        environment: environment,
        runProcess: recorder.call,
      );
      expect(recorder.calls, isEmpty);
      expect(run.out, contains('trama doctor (trama_cli $packageVersion)'));
    });
  }

  test('the executable hands the command over as a real process', () async {
    final project = _project('9.9.9');
    // No trama_cli to run in the project: `dart run` fails there, and the
    // failure comes back. With the guard set, the same folder runs here.
    final delegated = await trama(project, ['doctor']);
    expect(delegated.exitCode, isNot(0));
    expect(delegated.stdout, isNot(contains('trama doctor')));

    final here = await trama(
      project,
      ['doctor'],
      environment: {delegatedVariable: '9.9.9'},
    );
    expect(here.stdout, contains('trama doctor (trama_cli $packageVersion)'));
  });

  test('create is never handed on: the new project takes the version of '
      'this trama', () async {
    final project = _project('9.9.9');
    final recorder = _Recorder();
    final run = await runInProcess(project, [
      'create',
      'shop',
    ], runProcess: recorder.call);
    expect(run.exitCode, 64);
    expect(run.err, contains('only on an interactive terminal'));
    expect(recorder.calls, isEmpty);
  });
}
