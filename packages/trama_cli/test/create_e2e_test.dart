// Creates real projects with `trama create`, over the trama packages of
// this repository, and runs in them what their CI runs (flutter analyze,
// the tests, trama check), and dart format. Slow: run with
// `dart test -P create`.
@Tags(['create'])
@Timeout(Duration(minutes: 10))
library;

import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';
import 'package:trama_cli/src/context.dart';

import 'support.dart';

final _flutter = CliContext.system().flutter;

/// Runs [executable] with [args] in [directory] and expects exit code 0.
Future<String> _run(
  String directory,
  String executable,
  List<String> args,
) async {
  final run = await Process.run(
    executable,
    args,
    workingDirectory: directory,
    runInShell: Platform.isWindows,
  );
  expect(
    run.exitCode,
    0,
    reason:
        '$executable ${args.join(' ')} in $directory:\n'
        '${run.stdout}\n${run.stderr}',
  );
  return '${run.stdout}';
}

/// Creates `<name>` with [options] and checks it as its CI would.
Future<void> _createAndCheck(
  String name,
  List<String> options, {
  required bool three,
}) async {
  final parent = temporary('trama_create_e2e').path;
  final create = await runInProcess(parent, [
    'create',
    name,
    ...options,
    '--local-packages',
    packagesRoot,
  ]);
  expect(create.exitCode, 0, reason: '${create.out}\n${create.err}');
  final root = p.join(parent, name);
  final screens = three ? p.join(root, 'screens') : root;
  final assets = three ? '../app/assets/trama' : 'assets/trama';
  expect(
    File(p.join(screens, assets, name, 'manifest.json')).existsSync(),
    isTrue,
    reason: 'the first export',
  );

  await _run(root, _flutter, ['analyze', '--fatal-warnings']);
  // A plugin that fails to load reports nothing: the strict preset of
  // trama_lint must flag a known problem.
  final probe =
      File(
        p.join(screens, 'lib', three ? '' : 'trama/screens', 'zz.dart'),
      )..writeAsStringSync(
        "import 'package:trama/widgets.dart';\n"
        "final probe = param<String>('probe');\n"
        "bool isX() => probe == 'x';\n",
      );
  final lint = await Process.run(_flutter, [
    'analyze',
    probe.path,
  ], workingDirectory: root);
  probe.deleteSync();
  expect('${lint.stdout}', contains('avoid_expr_equality'));

  if (three) {
    await _run(screens, Platform.resolvedExecutable, ['test']);
  } else {
    await _run(root, _flutter, ['test']);
  }
  await _run(screens, Platform.resolvedExecutable, [
    'run',
    'trama_cli:trama',
    'check',
    '--out',
    assets,
  ]);
  await _run(root, Platform.resolvedExecutable, [
    'format',
    '--output=none',
    '--set-exit-if-changed',
    '.',
  ]);
}

void main() {
  test('three packages with a long name, the shop sample and GitHub '
      'Actions', () {
    // A long name: the templates are formatted for a short one.
    return _createAndCheck('my_very_long_store_name', [
      '--layout=three',
      '--ci=github',
      '--sample=shop',
    ], three: true);
  });

  test('one package with the shop sample, GitLab CI and publishing to '
      'trama_server', () {
    return _createAndCheck('my_store', [
      '--layout=single',
      '--ci=gitlab',
      '--sample=shop',
      '--publish=bff',
    ], three: false);
  });

  test('three packages without CI', () {
    return _createAndCheck('starter', [
      '--layout=three',
      '--ci=none',
      '--platforms=web',
    ], three: true);
  });

  test('one package without CI', () {
    return _createAndCheck('solo', [
      '--layout=single',
      '--ci=none',
      '--org=dev.trama',
    ], three: false);
  });
}
