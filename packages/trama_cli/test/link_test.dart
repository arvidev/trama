import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';
import 'package:trama_cli/src/context.dart';

import 'support.dart';

/// A Flutter app and a base_sdui side by side in a new folder.
({String app, String sdui}) _project() {
  final root = temporary('trama_link').path;
  void write(String path, String text) => File(p.join(root, path))
    ..createSync(recursive: true)
    ..writeAsStringSync(text);
  write('app/pubspec.yaml', '''
name: shop_app
dependencies:
  flutter:
    sdk: flutter
  trama_flutter: ^0.0.4
''');
  write('app/lib/main.dart', 'void main() {}\n');
  write('base_sdui/pubspec.yaml', '''
name: base_sdui
dependencies:
  trama: ^0.0.4
''');
  write('base_sdui/lib/acme_screens.dart', '''
import 'package:trama/widgets.dart';

final class AcmeScreens extends TramaScreens {
  @override
  List<TramaModule> get modules => [];
}
''');
  return (app: p.join(root, 'app'), sdui: p.join(root, 'base_sdui'));
}

void main() {
  test('link writes main_dev.dart and the override out of git; unlink '
      'removes them', () async {
    final project = _project();
    final calls = <String>[];
    Future<ProcessOutcome> run(
      String executable,
      List<String> arguments, {
      required String workingDirectory,
      Map<String, String> environment = const {},
      bool capture = false,
    }) async {
      calls.add('${p.basename(executable)} ${arguments.join(' ')}');
      // git ls-files: the overrides file is not in git.
      return ProcessOutcome(executable == 'git' ? 1 : 0);
    }

    final link = await runInProcess(project.app, [
      'link',
      '../base_sdui',
    ], runProcess: run);
    expect(link.exitCode, 0, reason: link.err);
    expect(link.out, contains('linked base_sdui (AcmeScreens) to shop_app'));

    final mainDev = File(
      p.join(project.app, 'lib', 'main_dev.dart'),
    ).readAsStringSync();
    expect(mainDev, startsWith('// Written by `trama link`'));
    expect(mainDev, contains("import 'package:base_sdui/acme_screens.dart';"));
    expect(
      mainDev,
      contains('TramaDev.link(AcmeScreens.new, base: basicCatalog);'),
    );
    expect(mainDev, contains('ignore_for_file: trama_lint/app_imports_sdui'));

    final overrides = File(p.join(project.app, 'pubspec_overrides.yaml'));
    expect(
      overrides.readAsStringSync(),
      'dependency_overrides:\n'
      '  # trama link: begin\n'
      '  base_sdui:\n'
      '    path: ../base_sdui\n'
      '  # trama link: end\n',
    );
    final ignore = File(
      p.join(project.app, '.gitignore'),
    ).readAsStringSync().split('\n');
    expect(
      ignore,
      containsAll(['/lib/main_dev.dart', '/pubspec_overrides.yaml']),
    );
    expect(calls, contains('flutter pub get'));

    final again = await runInProcess(project.app, [
      'link',
      '../base_sdui',
    ], runProcess: run);
    expect(again.exitCode, 64);
    expect(again.err, contains('run trama unlink first'));

    final unlink = await runInProcess(project.app, [
      'unlink',
    ], runProcess: run);
    expect(unlink.exitCode, 0, reason: unlink.err);
    expect(
      File(p.join(project.app, 'lib', 'main_dev.dart')).existsSync(),
      isFalse,
    );
    expect(overrides.existsSync(), isFalse);
  });

  test('an existing overrides file keeps its entries', () async {
    final project = _project();
    final overrides = File(p.join(project.app, 'pubspec_overrides.yaml'))
      ..writeAsStringSync(
        'dependency_overrides:\n  shop_contracts:\n    path: ../contracts\n',
      );
    Future<ProcessOutcome> run(
      String executable,
      List<String> arguments, {
      required String workingDirectory,
      Map<String, String> environment = const {},
      bool capture = false,
    }) async => ProcessOutcome(executable == 'git' ? 1 : 0);

    expect(
      (await runInProcess(project.app, [
        'link',
        '../base_sdui',
      ], runProcess: run)).exitCode,
      0,
    );
    expect(overrides.readAsStringSync(), contains('shop_contracts:'));
    expect(overrides.readAsStringSync(), contains('base_sdui:'));
    expect(
      (await runInProcess(project.app, ['unlink'], runProcess: run)).exitCode,
      0,
    );
    expect(
      overrides.readAsStringSync(),
      'dependency_overrides:\n  shop_contracts:\n    path: ../contracts\n',
    );
  });

  test('a base_sdui without TramaScreens, or a folder that is not an app, '
      'is a usage error', () async {
    final project = _project();
    File(p.join(project.sdui, 'lib', 'acme_screens.dart')).deleteSync();
    final noEntry = await runInProcess(project.app, ['link', '../base_sdui']);
    expect(noEntry.exitCode, 64);
    expect(noEntry.err, contains('no TramaScreens'));
    final notApp = await runInProcess(project.sdui, ['link']);
    expect(notApp.exitCode, 64);
    expect(notApp.err, contains('folder of the Flutter app'));
  });

  test('the overrides file in git is refused', () async {
    final project = _project();
    final run = await runInProcess(
      project.app,
      ['link', '../base_sdui'],
      runProcess: (
        executable,
        arguments, {
        required workingDirectory,
        environment = const {},
        capture = false,
      }) async => const ProcessOutcome(0),
    );
    expect(run.exitCode, 64);
    expect(run.err, contains('is in git'));
  });
}
