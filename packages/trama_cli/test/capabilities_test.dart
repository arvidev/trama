import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';
import 'package:trama_cli/src/context.dart';

import 'support.dart';

/// An app in a temporary folder with [pubspec] and `lib/trama/host.dart`.
String _app({String pubspec = 'name: shop\nversion: 1.2.0+3\n'}) {
  final root = temporary('trama_capabilities').path;
  File(p.join(root, 'pubspec.yaml')).writeAsStringSync(pubspec);
  File(p.join(root, 'lib', 'trama', 'host.dart'))
    ..createSync(recursive: true)
    ..writeAsStringSync('Object buildTrama() => Object();\n');
  return root;
}

/// Stands in for `flutter test`: records the call and, with [write],
/// writes the file the generated test names.
final class _FakeFlutter {
  _FakeFlutter({this.exitCode = 0, this.write = true, this.failFirst = false});

  final int exitCode;
  final bool write;

  /// Whether the first call fails, as `--no-pub` does with stale packages.
  final bool failFirst;
  final calls = <(String, List<String>, String)>[];

  Future<ProcessOutcome> call(
    String executable,
    List<String> arguments, {
    required String workingDirectory,
    Map<String, String> environment = const {},
    bool capture = false,
  }) async {
    calls.add((executable, arguments, workingDirectory));
    if (failFirst && calls.length == 1) {
      return const ProcessOutcome(1, stdout: '', stderr: 'stale packages\n');
    }
    final test = File(p.join(workingDirectory, arguments.last));
    final output = RegExp(r'File\("([^"]+)"\)')
        .firstMatch(test.readAsStringSync())!
        .group(1)!;
    if (write) {
      File(output)
        ..createSync(recursive: true)
        ..writeAsStringSync('{}\n');
    }
    return ProcessOutcome(
      exitCode,
      stdout: 'flutter output\n',
      stderr: exitCode == 0 ? '' : 'Some tests failed.\n',
    );
  }
}

void main() {
  test('generates the test over lib/trama/host.dart, runs flutter test and '
      'names the file after the version of the app', () async {
    final app = _app();
    final flutter = _FakeFlutter();
    final run = await runInProcess(app, [
      'capabilities',
    ], runProcess: flutter.call);
    expect(run.exitCode, 0, reason: run.err);
    expect(run.out, 'trama: wrote ${p.join('capabilities', '1.2.0+3.json')}\n');
    final (executable, arguments, folder) = flutter.calls.single;
    expect(executable, CliContext.system().flutter);
    expect(arguments, [
      'test',
      p.join('.dart_tool', 'trama', 'capabilities_test.dart'),
    ]);
    expect(folder, app);
    final test = File(
      p.join(app, '.dart_tool', 'trama', 'capabilities_test.dart'),
    ).readAsStringSync();
    expect(test, contains("import 'package:shop/trama/host.dart' as host;"));
    expect(test, contains('await host.buildTrama();'));
    expect(test, contains('TramaFlutter(:final registry)'));
    expect(
      File(p.join(app, 'capabilities', '1.2.0+3.json')).existsSync(),
      isTrue,
    );
  });

  group('with the packages resolved', () {
    String resolvedApp() {
      final app = _app();
      File(p.join(app, '.dart_tool', 'package_config.json'))
        ..createSync(recursive: true)
        ..writeAsStringSync('{}');
      return app;
    }

    final generated = p.join('.dart_tool', 'trama', 'capabilities_test.dart');

    test('runs flutter test without pub get and the test assets', () async {
      final flutter = _FakeFlutter();
      final run = await runInProcess(resolvedApp(), [
        'capabilities',
      ], runProcess: flutter.call);
      expect(run.exitCode, 0, reason: run.err);
      expect(flutter.calls.single.$2, [
        'test',
        '--no-pub',
        '--no-test-assets',
        generated,
      ]);
    });

    test('falls back to a plain flutter test when that fails', () async {
      final app = resolvedApp();
      final flutter = _FakeFlutter(failFirst: true);
      final run = await runInProcess(app, [
        'capabilities',
      ], runProcess: flutter.call);
      expect(run.exitCode, 0, reason: run.err);
      expect(
        [for (final call in flutter.calls) call.$2],
        [
          ['test', '--no-pub', '--no-test-assets', generated],
          ['test', generated],
        ],
      );
      expect(
        File(p.join(app, 'capabilities', '1.2.0+3.json')).existsSync(),
        isTrue,
      );
    });

    test('both failing print the last output and exit with 1', () async {
      final flutter = _FakeFlutter(exitCode: 1, write: false);
      final run = await runInProcess(resolvedApp(), [
        'capabilities',
      ], runProcess: flutter.call);
      expect(run.exitCode, 1);
      expect(flutter.calls, hasLength(2));
      expect(run.err, contains('Some tests failed.'));
    });
  });

  test('--host, --app-version and --out', () async {
    final app = _app();
    File(p.join(app, 'tool', 'root.dart'))
      ..createSync(recursive: true)
      ..writeAsStringSync('Object root() => Object();\n');
    final flutter = _FakeFlutter();
    final run = await runInProcess(app, [
      'capabilities',
      '--host',
      'tool/root.dart:root',
      '--app-version',
      'app',
      '--out',
      'caps',
    ], runProcess: flutter.call);
    expect(run.exitCode, 0, reason: run.err);
    expect(File(p.join(app, 'caps', 'app.json')).existsSync(), isTrue);
    final test = File(
      p.join(app, '.dart_tool', 'trama', 'capabilities_test.dart'),
    ).readAsStringSync();
    expect(
      test,
      contains(
        "import '${p.toUri(p.join(app, 'tool', 'root.dart'))}' as host;",
      ),
    );
    expect(test, contains('await host.root();'));
  });

  test('a failing flutter test prints its output and exits with 1', () async {
    final app = _app();
    final run = await runInProcess(app, [
      'capabilities',
    ], runProcess: _FakeFlutter(exitCode: 1, write: false).call);
    expect(run.exitCode, 1);
    expect(run.err, contains('flutter output'));
    expect(run.err, contains('Some tests failed.'));
    expect(run.err, contains('failed with exit code 1'));
  });

  test('usage errors exit with 64 without running flutter', () async {
    final flutter = _FakeFlutter();
    Future<String> error(List<String> args, {String? pubspec}) async {
      final app = pubspec == null ? _app() : _app(pubspec: pubspec);
      final run = await runInProcess(app, [
        'capabilities',
        ...args,
      ], runProcess: flutter.call);
      expect(run.exitCode, 64);
      return run.err;
    }

    expect(
      await error([], pubspec: 'name: shop\n'),
      contains('pubspec.yaml has no version'),
    );
    expect(
      await error(['--host', 'lib/trama/host.dart']),
      contains('--host expects <file.dart>:<function>'),
    );
    expect(
      await error(['--host', 'lib/app.dart:build']),
      contains('lib/app.dart not found'),
    );
    expect(
      await error(['--app-version', '../x']),
      contains('cannot contain a path separator'),
    );
    expect(flutter.calls, isEmpty);
  });

  test(
    'writes the capabilities of the example app, as committed',
    () async {
      final example = p.join(packagesRoot, 'trama_flutter', 'example');
      final out = temporary('trama_capabilities_out').path;
      final run = await trama(example, [
        'capabilities',
        '--app-version',
        'app',
        '--out',
        out,
      ]);
      expect(run.exitCode, 0, reason: '${run.stdout}\n${run.stderr}');
      expect(
        File(p.join(out, 'app.json')).readAsStringSync(),
        File(p.join(example, 'capabilities', 'app.json')).readAsStringSync(),
      );
    },
    tags: 'flutter',
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
