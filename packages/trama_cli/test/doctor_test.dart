import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'support.dart';

void _write(String root, String path, [String text = '']) {
  File(p.join(root, path))
    ..createSync(recursive: true)
    ..writeAsStringSync(text);
}

/// A machine and an app in a temporary folder: `bin/flutter`, a home with
/// `.pub-cache/bin`, and an app with one exported namespace.
({String app, Map<String, String> environment}) _setup({
  bool flutterOnPath = true,
  bool pubCacheOnPath = true,
  List<String> assets = const [
    'assets/trama/shop/',
    'assets/trama/shop/files/',
  ],
  String? analysisOptions,
}) {
  final root = temporary('trama_doctor').path;
  _write(root, 'flutter/bin/flutter');
  final home = p.join(root, 'home');
  Directory(p.join(home, '.pub-cache', 'bin')).createSync(recursive: true);
  final app = p.join(root, 'app');
  _write(app, 'pubspec.yaml', '''
name: shop
version: 1.0.0

dependencies:
  flutter:
    sdk: flutter

flutter:
  assets:
${assets.map((asset) => '    - $asset').join('\n')}
''');
  _write(app, 'assets/trama/shop/manifest.json', '{}');
  _write(app, 'assets/trama/shop/files/home.0123456789ab.json', '{}');
  if (analysisOptions != null) {
    _write(app, 'analysis_options.yaml', analysisOptions);
  }
  return (
    app: app,
    environment: {
      'HOME': home,
      'PATH': [
        p.join(root, 'empty'),
        if (flutterOnPath) p.join(root, 'flutter', 'bin'),
        if (pubCacheOnPath) p.join(home, '.pub-cache', 'bin'),
      ].join(':'),
    },
  );
}

void main() {
  test(
    'a complete setup passes, the plugin not enabled is only info',
    () async {
      final setup = _setup(
        analysisOptions: 'include: package:lints/core.yaml\n',
      );
      final run = await runInProcess(
        setup.app,
        ['doctor'],
        environment: setup.environment,
      );
      expect(run.exitCode, 0, reason: run.out);
      final lines = run.out.split('\n');
      expect(lines[1], startsWith('[ok] flutter: '));
      expect(lines[2], startsWith('[ok] pub-cache: '));
      expect(
        lines[3],
        '[ok] assets: 1 folder of exported screens declared in pubspec.yaml',
      );
      expect(
        lines[4],
        '[info] trama_lint: plugin not enabled in analysis_options.yaml',
      );
      expect(lines[5], startsWith('[info] mcp: '));
      expect(lines[6], '0 errors, 0 warnings');
    },
  );

  test('says how to register trama mcp for the project', () async {
    final setup = _setup();
    final run = await runInProcess(
      setup.app,
      ['doctor'],
      environment: setup.environment,
    );
    final line = run.out
        .split('\n')
        .firstWhere((line) => line.startsWith('[info] mcp: '));
    final entry = jsonDecode(line.substring(line.indexOf('{'))) as Map;
    expect(entry, {
      'mcpServers': {
        'trama': {
          'command': 'trama',
          'args': ['mcp', '--project', p.normalize(setup.app)],
        },
      },
    });
  });

  test('the plugin enabled in analysis_options.yaml is ok', () async {
    final setup = _setup(
      analysisOptions: 'plugins:\n  trama_lint: ^0.1.0\n',
    );
    final run = await runInProcess(
      setup.app,
      ['doctor'],
      environment: setup.environment,
    );
    expect(
      run.out,
      contains('[ok] trama_lint: plugin enabled in analysis_options.yaml'),
    );
  });

  test('a preset of trama_lint in include: is ok', () async {
    final setup = _setup(
      analysisOptions: 'include: package:trama_lint/strict.yaml\n',
    );
    final run = await runInProcess(
      setup.app,
      ['doctor'],
      environment: setup.environment,
    );
    expect(
      run.out,
      contains('[ok] trama_lint: plugin enabled in analysis_options.yaml'),
    );
  });

  test('a preset included by the options of the workspace is ok', () async {
    // As the packages of a workspace: include: ../analysis_options.yaml.
    final setup = _setup(
      analysisOptions: 'include: ../analysis_options.yaml\n',
    );
    _write(
      p.dirname(setup.app),
      'analysis_options.yaml',
      'include: package:trama_lint/strict.yaml\n',
    );
    final run = await runInProcess(
      setup.app,
      ['doctor'],
      environment: setup.environment,
    );
    expect(
      run.out,
      contains('[ok] trama_lint: plugin enabled in analysis_options.yaml'),
    );
  });

  test('the pub cache off the PATH is a warning; exit code 0', () async {
    final setup = _setup(pubCacheOnPath: false);
    final run = await runInProcess(
      setup.app,
      ['doctor'],
      environment: setup.environment,
    );
    expect(run.exitCode, 0);
    expect(run.out, contains('[warning] pub-cache: '));
    expect(run.out, contains('0 errors, 1 warning'));
  });

  test('no Flutter on the PATH and an export folder left out of the '
      'assets are errors; exit code 1', () async {
    final setup = _setup(
      flutterOnPath: false,
      assets: ['assets/trama/shop/'],
    );
    final run = await runInProcess(
      setup.app,
      ['doctor'],
      environment: setup.environment,
    );
    expect(run.exitCode, 1);
    expect(run.out, contains('[error] flutter: flutter is not on the PATH'));
    expect(
      run.out,
      contains(
        '[error] assets: declare under flutter: assets: in pubspec.yaml (the '
        'app cannot read them otherwise): assets/trama/shop/files/',
      ),
    );
    expect(run.out, contains('2 errors, 0 warnings'));
  });

  test('outside an app the asset check is skipped', () async {
    final setup = _setup();
    final run = await runInProcess(
      p.dirname(setup.app),
      ['doctor'],
      environment: setup.environment,
    );
    expect(run.exitCode, 0);
    expect(run.out, contains('[info] assets: no pubspec.yaml here'));
  });

  test(
    'the base app of the micro-apps declares every exported folder',
    () async {
      final run = await trama(
        p.join(repositoryRoot, 'examples', 'micro_apps'),
        ['doctor'],
      );
      expect(
        run.stdout,
        contains(
          '[ok] assets: 3 folders of exported screens declared in pubspec.yaml',
        ),
      );
    },
  );
}
