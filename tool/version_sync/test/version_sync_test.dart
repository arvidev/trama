import 'dart:io';

import 'package:test/test.dart';
import 'package:version_sync/version_sync.dart';

/// A workspace in a temporary folder: [files] by path relative to it.
String _workspace(Map<String, String> files) {
  final root = Directory.systemTemp.createTempSync('version_sync').path;
  addTearDown(() => Directory(root).deleteSync(recursive: true));
  files.forEach((path, text) {
    File('$root/$path')
      ..createSync(recursive: true)
      ..writeAsStringSync(text);
  });
  return root;
}

const _root = '''
name: workspace
publish_to: none

workspace:
  - packages/core
  - packages/dsl
  - example
''';

String _core(String version, {String dsl = '^1.0.0'}) =>
    '''
name: core
description: The core.
version: $version

environment:
  sdk: ^3.14.0

dev_dependencies:
  dsl: $dsl # the DSL, for the tests
  test: ^1.25.0
''';

String _dsl(String version, {String core = '^1.0.0'}) =>
    '''
name: dsl
version: $version

executables:
  core: export

dependencies:
  core: $core
  yaml: ^3.1.0
''';

const _example = '''
name: example
version: 0.0.1
publish_to: none

dependencies:
  dsl: ^1.0.0
  helpers:
    path: helpers
''';

const _readme = '''
# Example

```yaml
dependencies:
  dsl: ^1.0.0
```

The packages depend on each other by version (`core: ^1.0.0`).
''';

Map<String, String> _files({
  String core = '1.0.0',
  String dsl = '1.0.0',
  String readme = _readme,
}) => {
  'pubspec.yaml': _root,
  'README.md': readme,
  'packages/core/pubspec.yaml': _core(core),
  'packages/dsl/pubspec.yaml': _dsl(dsl),
  'example/pubspec.yaml': _example,
};

void main() {
  test('the members follow the workspace list; published ones have no '
      'publish_to: none', () {
    final members = readMembers(_workspace(_files()));
    expect(members.map((m) => m.name), ['core', 'dsl', 'example']);
    expect(members.map((m) => m.published), [true, true, false]);
    expect(members.last.dependencies['helpers'], {'path': 'helpers'});
  });

  test('a workspace on one version passes', () {
    expect(checkVersions(_workspace(_files())), isEmpty);
  });

  test('published packages on different versions fail', () {
    final problems = checkVersions(_workspace(_files(dsl: '1.1.0')));
    expect(
      problems.first,
      'the published packages must share one version; found 1.0.0 (core) '
      'and 1.1.0 (dsl)',
    );
    // The dependencies on dsl lag behind it as well.
    expect(problems.skip(1), [
      'packages/core/pubspec.yaml: dsl must be "^1.1.0", found "^1.0.0"',
      'example/pubspec.yaml: dsl must be "^1.1.0", found "^1.0.0"',
      'README.md: "dsl: ^1.0.0" must be "dsl: ^1.1.0"',
    ]);
  });

  test('a dependency on a published package that is not ^<version> fails, '
      'also as a path', () {
    final files = _files()
      ..['packages/dsl/pubspec.yaml'] = _dsl('1.0.0', core: '1.0.0')
      ..['example/pubspec.yaml'] = _example.replaceFirst(
        '  dsl: ^1.0.0',
        '  dsl:\n    path: ../packages/dsl',
      );
    expect(checkVersions(_workspace(files)), [
      'packages/dsl/pubspec.yaml: core must be "^1.0.0", found "1.0.0"',
      'example/pubspec.yaml: dsl must be "^1.0.0", found '
          '{path: ../packages/dsl}',
    ]);
  });

  test('set moves every package, the dependencies and the snippets, and '
      'keeps the rest of each file', () {
    final root = _workspace(_files(dsl: '1.1.0'));
    final changed = setVersion(root, '2.0.0-dev.1');
    expect(changed, [
      'packages/core/pubspec.yaml',
      'packages/dsl/pubspec.yaml',
      'example/pubspec.yaml',
      'README.md',
    ]);
    expect(checkVersions(root), isEmpty);
    expect(
      File('$root/packages/core/pubspec.yaml').readAsStringSync(),
      _core('2.0.0-dev.1', dsl: '^2.0.0-dev.1'),
    );
    expect(
      File('$root/packages/dsl/pubspec.yaml').readAsStringSync(),
      _dsl('2.0.0-dev.1', core: '^2.0.0-dev.1'),
    );
    expect(
      File('$root/example/pubspec.yaml').readAsStringSync(),
      _example.replaceFirst('dsl: ^1.0.0', 'dsl: ^2.0.0-dev.1'),
    );
    expect(
      File('$root/README.md').readAsStringSync(),
      _readme
          .replaceFirst('dsl: ^1.0.0', 'dsl: ^2.0.0-dev.1')
          .replaceFirst('core: ^1.0.0', 'core: ^2.0.0-dev.1'),
    );
    expect(setVersion(root, '2.0.0-dev.1'), isEmpty);
  });

  test('a DevTools extension config.yaml follows the version of its '
      'package', () {
    final root = _workspace(
      _files()
        ..['packages/dsl/extension/devtools/config.yaml'] =
            'name: dsl\nversion: 0.9.0\nrequiresConnection: true\n',
    );
    expect(checkVersions(root), [
      'packages/dsl/extension/devtools/config.yaml: version must be 1.0.0, '
          'found 0.9.0',
    ]);
    expect(
      setVersion(root, '1.1.0'),
      contains(
        'packages/dsl/extension/devtools/config.yaml',
      ),
    );
    expect(
      File(
        '$root/packages/dsl/extension/devtools/config.yaml',
      ).readAsStringSync(),
      'name: dsl\nversion: 1.1.0\nrequiresConnection: true\n',
    );
    expect(checkVersions(root), isEmpty);
  });

  test('a lib/src/version.dart follows the version of its package', () {
    final root = _workspace(
      _files()
        ..['packages/dsl/lib/src/version.dart'] =
            "/// The version.\nconst packageVersion = '0.9.0';\n"
        ..['packages/core/lib/src/version.dart'] = 'const other = 1;\n',
    );
    expect(checkVersions(root), [
      "packages/core/lib/src/version.dart: packageVersion must be '1.0.0', "
          'found no packageVersion',
      "packages/dsl/lib/src/version.dart: packageVersion must be '1.0.0', "
          "found '0.9.0'",
    ]);
    File(
      '$root/packages/core/lib/src/version.dart',
    ).writeAsStringSync("const packageVersion = '1.0.0';\n");
    expect(setVersion(root, '1.1.0'), [
      'packages/core/pubspec.yaml',
      'packages/core/lib/src/version.dart',
      'packages/dsl/pubspec.yaml',
      'packages/dsl/lib/src/version.dart',
      'example/pubspec.yaml',
      'README.md',
    ]);
    expect(
      File('$root/packages/dsl/lib/src/version.dart').readAsStringSync(),
      "/// The version.\nconst packageVersion = '1.1.0';\n",
    );
    expect(checkVersions(root), isEmpty);
  });

  test('the presets in lib/*.yaml name the version of their plugin', () {
    const preset = '''
plugins:
  dsl:
    version: ^0.9.0
    diagnostics:
      some_rule: warning
''';
    final root = _workspace(
      _files()
        ..['packages/dsl/lib/strict.yaml'] = preset
        ..['packages/dsl/lib/recommended.yaml'] = 'plugins:\n  dsl: ^1.0.0\n'
        ..['example/lib/options.yaml'] = 'plugins:\n  dsl: ^0.1.0\n',
    );
    expect(checkVersions(root), [
      'packages/dsl/lib/strict.yaml: "dsl: ^0.9.0" must be "dsl: ^1.0.0"',
    ]);
    expect(setVersion(root, '1.1.0'), [
      'packages/core/pubspec.yaml',
      'packages/dsl/pubspec.yaml',
      'example/pubspec.yaml',
      'README.md',
      'packages/dsl/lib/recommended.yaml',
      'packages/dsl/lib/strict.yaml',
    ]);
    expect(
      File('$root/packages/dsl/lib/strict.yaml').readAsStringSync(),
      preset.replaceFirst('^0.9.0', '^1.1.0'),
    );
    expect(checkVersions(root), isEmpty);
  });

  test('the pages of the documentation site follow the version', () {
    final root = _workspace(
      _files()
        ..['packages/trama_cli/doc/install.md'] = 'Add `dsl: ^0.9.0`.\n'
        ..['website/pt-BR/docs/install/index.html'] =
            '<code>dsl: ^1.0.0</code>\n'
        ..['packages/trama_cli/doc/notes.txt'] = 'dsl: ^0.1.0\n',
    );
    expect(checkVersions(root), [
      'packages/trama_cli/doc/install.md: "dsl: ^0.9.0" must be "dsl: ^1.0.0"',
    ]);
    expect(setVersion(root, '1.1.0'), [
      'packages/core/pubspec.yaml',
      'packages/dsl/pubspec.yaml',
      'example/pubspec.yaml',
      'README.md',
      'packages/trama_cli/doc/install.md',
      'website/pt-BR/docs/install/index.html',
    ]);
    expect(checkVersions(root), isEmpty);
  });

  test('set refuses what is not a version', () {
    final root = _workspace(_files());
    expect(() => setVersion(root, '2.0'), throwsArgumentError);
    expect(() => setVersion(root, 'v2.0.0'), throwsArgumentError);
    expect(checkVersions(root), isEmpty);
  });

  test('the command fails with exit code 1 on different versions', () {
    final root = _workspace(
      _files()..['tool/version_sync/pubspec.yaml'] = 'name: version_sync\n',
    );
    File('$root/packages/dsl/pubspec.yaml').writeAsStringSync(_dsl('1.1.0'));
    final script = File('bin/version_sync.dart').absolute.path;
    final result = Process.runSync(Platform.resolvedExecutable, [
      'run',
      '--packages=${File('../../.dart_tool/package_config.json').absolute.path}',
      script,
      'check',
    ], workingDirectory: root);
    expect(result.exitCode, 1, reason: '${result.stdout}${result.stderr}');
    expect(result.stderr, contains('must share one version'));
  });

  test('this repository is on one version', () {
    expect(checkVersions(Directory('../..').absolute.path), isEmpty);
  });
}
