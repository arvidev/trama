import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';
import 'package:trama_cli/src/context.dart';
import 'package:trama_cli/src/create/project.dart';
import 'package:trama_cli/src/version.dart';

import 'support.dart';

/// Stands in for `flutter` and `dart`: records the calls, makes what
/// `flutter create --empty` makes and fails the step named in [failing].
final class _FakeTools {
  _FakeTools({this.failing});

  final String? failing;
  final calls = <(String, List<String>, String)>[];

  Future<ProcessOutcome> call(
    String executable,
    List<String> arguments, {
    required String workingDirectory,
    Map<String, String> environment = const {},
    bool capture = false,
  }) async {
    calls.add((p.basename(executable), arguments, workingDirectory));
    final step = arguments.take(2).join(' ');
    if (failing != null && step.startsWith(failing!)) {
      return const ProcessOutcome(1, stdout: 'tool output\n');
    }
    if (arguments.first == 'create') {
      final app = arguments.last;
      for (final file in [
        'pubspec.yaml',
        'pubspec.lock',
        'README.md',
        'analysis_options.yaml',
        'lib/main.dart',
        'web/index.html',
      ]) {
        File(p.join(app, file))
          ..createSync(recursive: true)
          ..writeAsStringSync('from flutter create\n');
      }
      if (arguments.any((arg) => arg.contains('android'))) {
        File(
            p.join(
              app,
              'android',
              'app',
              'src',
              'debug',
              'AndroidManifest.xml',
            ),
          )
          ..createSync(recursive: true)
          ..writeAsStringSync(_debugManifest);
        File(
            p.join(app, 'android', 'app', 'src', 'main', 'AndroidManifest.xml'),
          )
          ..createSync(recursive: true)
          ..writeAsStringSync(_mainManifest);
      }
      if (arguments.any((arg) => arg.contains('macos'))) {
        File(p.join(app, 'macos', 'Runner', 'DebugProfile.entitlements'))
          ..createSync(recursive: true)
          ..writeAsStringSync(_entitlements);
      }
    }
    return const ProcessOutcome(0);
  }
}

/// `macos/Runner/DebugProfile.entitlements` as `flutter create` writes it.
const _entitlements = '''
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0">
<dict>
	<key>com.apple.security.app-sandbox</key>
	<true/>
	<key>com.apple.security.network.server</key>
	<true/>
</dict>
</plist>
''';

/// `android/app/src/debug/AndroidManifest.xml` as `flutter create` writes
/// it.
const _debugManifest = '''
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <uses-permission android:name="android.permission.INTERNET"/>
</manifest>
''';

/// The main manifest, which must stay as it is.
const _mainManifest = '''
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <application android:label="shop">
    </application>
</manifest>
''';

/// The files under [root], relative to it with `/`, sorted.
List<String> _files(String root) => [
  for (final entity in Directory(root).listSync(recursive: true))
    if (entity is File) p.split(p.relative(entity.path, from: root)).join('/'),
]..sort();

String _read(String root, String path) =>
    File(p.joinAll([root, ...path.split('/')])).readAsStringSync();

void main() {
  late String parent;
  setUp(() => parent = temporary('trama_create').path);

  test('three packages: flutter create in app/, the trama files, pub get at '
      'the root and the first export into app/assets/trama', () async {
    final tools = _FakeTools();
    final run = await runInProcess(parent, [
      'create',
      'shop',
      '--layout',
      'three',
      '--ci',
      'github',
      '--org',
      'com.example',
      '--platforms',
      'android,web',
    ], runProcess: tools.call);
    expect(run.exitCode, 0, reason: run.err);
    final root = p.join(parent, 'shop');

    final [create, format, get, export] = tools.calls;
    expect(create.$1, startsWith('flutter'));
    expect(create.$2, [
      'create',
      '--empty',
      '--no-pub',
      '--project-name',
      'shop',
      '--org',
      'com.example',
      '--platforms',
      'android,web',
      p.join(root, 'app'),
    ]);
    // Formatted before pub get: names longer than shop move lines.
    expect(format.$1, startsWith('dart'));
    expect(format.$2, ['format', '.']);
    expect(format.$3, root);
    expect(get.$2, ['pub', 'get']);
    expect(get.$3, root);
    expect(export.$2, [
      'run',
      p.join('.dart_tool', 'trama', 'export.dart'),
      '--out',
      '../app/assets/trama',
    ]);
    expect(export.$3, p.join(root, 'screens'));

    // Only the debug build of the Android app may use plain HTTP, the
    // server of trama dev.
    expect(
      _read(root, 'app/android/app/src/debug/AndroidManifest.xml'),
      contains(
        '    <uses-permission android:name="android.permission.INTERNET"/>\n'
        '    <!-- trama dev serves the screens over plain HTTP. -->\n'
        '    <application android:usesCleartextTraffic="true"/>\n'
        '</manifest>',
      ),
    );
    expect(
      _read(root, 'app/android/app/src/main/AndroidManifest.xml'),
      _mainManifest,
    );

    expect(_files(root), [
      '.github/workflows/trama.yml',
      '.gitignore',
      'README.md',
      'analysis_options.yaml',
      'app/analysis_options.yaml',
      'app/android/app/src/debug/AndroidManifest.xml',
      'app/android/app/src/main/AndroidManifest.xml',
      'app/lib/main.dart',
      'app/lib/trama/badge.dart',
      'app/lib/trama/host.dart',
      'app/lib/trama/toast.dart',
      'app/pubspec.yaml',
      'app/web/index.html',
      'contracts/analysis_options.yaml',
      'contracts/lib/contracts.dart',
      'contracts/lib/widgets.dart',
      'contracts/pubspec.yaml',
      'pubspec.yaml',
      'screens/.dart_tool/trama/export.dart',
      'screens/analysis_options.yaml',
      'screens/lib/home.dart',
      'screens/lib/shop_module.dart',
      'screens/pubspec.yaml',
      'screens/test/home_test.dart',
    ]);
    const version = '^$packageVersion';
    expect(
      _read(root, 'pubspec.yaml'),
      allOf([
        contains('workspace:\n  - app\n  - contracts\n  - screens\n'),
        contains('trama_cli: $version'),
        contains('trama_lint: $version'),
      ]),
    );
    expect(
      _read(root, 'app/pubspec.yaml'),
      allOf([
        contains('name: shop\n'),
        contains('resolution: workspace'),
        contains('trama_flutter: $version'),
        contains('trama_components: $version'),
        isNot(contains('  trama: ')),
        contains('    - assets/trama/shop/\n    - assets/trama/shop/files/'),
      ]),
    );
    expect(
      _read(root, 'screens/pubspec.yaml'),
      allOf([
        contains('name: shop_screens'),
        contains('trama: $version'),
        contains('trama_cli: $version'),
      ]),
    );
    expect(
      _read(root, 'analysis_options.yaml'),
      allOf([
        contains('include: package:trama_lint/strict.yaml'),
        isNot(contains('plugins:')),
      ]),
    );
    expect(
      _read(root, 'screens/analysis_options.yaml'),
      'include: ../analysis_options.yaml\n',
    );
    expect(
      _read(root, 'contracts/lib/contracts.dart'),
      allOf([
        contains('final class ShopBadge extends TramaWidget {'),
        contains("String get type => 'shop.badge';"),
        contains('final class ShowToast extends TramaAction {'),
        contains("String get name => 'shop.toast';"),
        contains('components: [\n    specOf(ShopBadge.fromJson),'),
        contains('actions: [actionSpecOf(ShowToast.fromJson)],'),
        contains("const shopApi = ServiceSpec('shop.api');"),
        contains('final shopCatalog = TramaCatalog('),
      ]),
    );
    expect(
      _read(root, 'screens/lib/home.dart'),
      allOf([
        contains("import 'package:shop_contracts/widgets.dart';"),
        contains('final class HomeScreen extends Screen {'),
        contains("HomeScreen() : super('shop/home');"),
        contains('bind: name'),
        contains('Visibility('),
        contains("key: (step) => step['id']"),
        contains(r"onPressed: ShowToast(message: 'Hello, $name!')"),
      ]),
    );
    expect(
      _read(root, 'screens/test/home_test.dart'),
      allOf([
        contains("import 'package:shop_screens/home.dart';"),
        contains("import 'package:shop_screens/shop_module.dart';"),
        contains("import 'package:test/test.dart';"),
        contains("import 'package:trama/testing.dart';"),
        contains('planModule(ShopModule())'),
      ]),
    );
    expect(
      _read(root, 'screens/lib/shop_module.dart'),
      allOf([
        contains('final class ShopModule extends TramaModule {'),
        contains("String get namespace => 'shop';"),
        contains('TramaCatalog get catalog => shopCatalog;'),
        contains('List<Screen> get screens => [HomeScreen()];'),
      ]),
    );
    expect(
      _read(root, 'app/lib/trama/host.dart'),
      allOf([
        contains('TramaFlutter buildTrama({TramaService? api})'),
        contains('..node(ShopBadge.fromJson, const ShopBadgeBuilder())'),
        contains('..handler(ShowToast.fromJson, const ShowToastHandler())'),
        contains(
          "remote: TramaDev.sourceOr(const AssetSource('assets/trama'))",
        ),
        contains("bundled: const AssetSource('assets/trama')"),
      ]),
    );
    expect(
      _read(root, 'README.md'),
      allOf([
        contains('dart run trama_cli:trama dev'),
        contains('cd app && flutter run'),
      ]),
    );
    expect(run.out, contains('cd shop\n  dart run trama_cli:trama dev'));
  });

  test('one package: everything at the root, contracts and screens in '
      'lib/trama', () async {
    final tools = _FakeTools();
    final run = await runInProcess(parent, [
      'create',
      'my_shop',
      '--layout=single',
      '--ci=gitlab',
      '--platforms=web,macos',
    ], runProcess: tools.call);
    expect(run.exitCode, 0, reason: run.err);
    final root = p.join(parent, 'my_shop');
    // The debug build of the macOS app may reach the server of trama dev.
    expect(
      _read(root, 'macos/Runner/DebugProfile.entitlements'),
      contains(
        '\t<key>com.apple.security.network.server</key>\n\t<true/>\n'
        '\t<key>com.apple.security.network.client</key>\n\t<true/>\n'
        '</dict>',
      ),
    );
    expect(tools.calls.first.$2.last, root);
    expect(tools.calls.last.$2.last, 'assets/trama');
    expect(tools.calls.last.$3, root);
    expect(_files(root), [
      '.dart_tool/trama/export.dart',
      '.gitlab-ci.yml',
      'README.md',
      'analysis_options.yaml',
      'lib/main.dart',
      'lib/trama/badge.dart',
      'lib/trama/contracts/contracts.dart',
      'lib/trama/contracts/widgets.dart',
      'lib/trama/host.dart',
      'lib/trama/screens/home.dart',
      'lib/trama/screens/my_shop_module.dart',
      'lib/trama/toast.dart',
      'macos/Runner/DebugProfile.entitlements',
      'pubspec.lock',
      'pubspec.yaml',
      'test/home_test.dart',
      'web/index.html',
    ]);
    expect(
      _read(root, '.dart_tool/trama/export.dart'),
      allOf([
        contains(
          "import 'package:my_shop/trama/screens/my_shop_module.dart' as i0;",
        ),
        contains('i0.MyShopScreens().modules,'),
      ]),
    );
    // Screen ids keep the name; names of the registry are lowerCamelCase.
    expect(
      _read(root, 'lib/trama/screens/home.dart'),
      allOf([
        contains("import 'package:my_shop/trama/contracts/widgets.dart';"),
        contains("HomeScreen() : super('my_shop/home');"),
        contains("const MyShopBadge(label: 'New here')"),
      ]),
    );
    expect(
      _read(root, 'lib/trama/contracts/contracts.dart'),
      contains("String get type => 'myShop.badge';"),
    );
    expect(
      _read(root, 'test/home_test.dart'),
      contains("import 'package:my_shop/trama/screens/home.dart';"),
    );
    expect(
      _read(root, 'pubspec.yaml'),
      allOf([
        contains('name: my_shop\n'),
        isNot(contains('workspace')),
        contains('trama_lint: ^$packageVersion'),
        contains('    - assets/trama/my_shop/'),
      ]),
    );
    expect(
      _read(root, '.gitlab-ci.yml'),
      allOf([
        contains('    - dart run trama_cli:trama check --out assets/trama\n'),
        contains('    - flutter test\n'),
      ]),
    );
  });

  test('the CI files', () {
    String? ci(Layout layout, Ci ci) {
      final files = projectFiles(Project(name: 'shop', layout: layout, ci: ci));
      expect(
        files.keys.where(
          (path) => path.startsWith('.github/') || path == '.gitlab-ci.yml',
        ),
        hasLength(ci == Ci.none ? 0 : 1),
      );
      return files['.github/workflows/trama.yml'] ?? files['.gitlab-ci.yml'];
    }

    String githubOf(Layout layout) => ci(layout, Ci.github)!;
    String gitlabOf(Layout layout) => ci(layout, Ci.gitlab)!;
    final github = ci(Layout.three, Ci.github)!;
    expect(
      github,
      allOf([
        contains('subosito/flutter-action@v2'),
        contains('        run: dart analyze --fatal-warnings\n'),
        contains('        run: flutter analyze --fatal-warnings\n'),
        contains(
          '        working-directory: screens\n'
          '        run: dart run trama_cli:trama check --out '
          '../app/assets/trama\n',
        ),
        contains('        working-directory: screens\n        run: dart test'),
        contains(
          '      # Compares against the manifest committed in the output '
          'folder, so it only guards what has already been committed as '
          'published.\n'
          '      - name: Every released app version still opens its screens\n',
        ),
        contains(r'files=$(ls ../app/capabilities/*.json 2>/dev/null'),
        contains(
          '--check --out ../app/assets/trama --capabilities "\$files" '
          '--require-compatible',
        ),
      ]),
    );
    final gitlab = ci(Layout.three, Ci.gitlab)!;
    expect(
      gitlab,
      allOf([
        contains('image: ghcr.io/cirruslabs/flutter:stable'),
        contains(
          '    - (cd screens && dart run trama_cli:trama check --out '
          '../app/assets/trama)\n',
        ),
        contains('    - (cd screens && dart test)\n'),
        contains(
          '    # Compares against the manifest committed in the output '
          'folder, so it only guards what has already been committed as '
          'published.\n'
          '    # Every released app version still opens its screens\n',
        ),
        contains('    - |\n      (cd screens && files=\$(ls ../app/'),
      ]),
    );
    expect(ci(Layout.single, Ci.github), contains('        run: flutter test'));
    // CI only analyzes and tests: building the app costs minutes and
    // checks nothing the analysis and the tests do not.
    for (final layout in Layout.values) {
      for (final kind in [Ci.github, Ci.gitlab]) {
        expect(
          kind == Ci.github ? githubOf(layout) : gitlabOf(layout),
          isNot(contains('flutter build')),
          reason: '$layout $kind',
        );
      }
    }
    expect(ci(Layout.three, Ci.none), isNull);
    expect(ci(Layout.single, Ci.none), isNull);
  });

  test('--sample shop adds the store of the example, renamed after the '
      'project', () {
    final files = projectFiles(
      const Project(
        name: 'my_shop',
        layout: Layout.three,
        ci: Ci.none,
        sample: true,
      ),
    );
    expect(
      files.keys,
      containsAll([
        'screens/lib/catalog.dart',
        'screens/lib/product.dart',
        'screens/lib/checkout_form.dart',
        'screens/lib/my_shop_module.dart',
        'app/lib/sample/api.dart',
        'app/lib/sample/card.dart',
        'app/lib/sample/dialogs.dart',
        'app/lib/sample/cart_page.dart',
        'app/lib/sample/cart_fragments.dart',
      ]),
    );
    final text = files.values.join('\n');
    expect(text, isNot(contains('{{')));
    expect(text, isNot(contains('example_contracts')));
    expect(text, isNot(contains("'shop/")));
    expect(
      files['screens/lib/catalog.dart'],
      allOf([
        contains("import 'package:my_shop_contracts/widgets.dart';"),
        contains("CatalogScreen() : super('my_shop/catalog');"),
        contains('MyShopCard('),
        contains('myShopApi,'),
      ]),
    );
    expect(
      files['contracts/lib/contracts.dart'],
      allOf([
        contains('final class MyShopCard extends TramaWidget {'),
        contains("String get type => 'myShop.card';"),
        contains("FunctionSpec('myShop.money'"),
        contains(
          '    specOf(MyShopBadge.fromJson),\n    specOf(MyShopCard.fromJson),',
        ),
        contains('functions: const [formatMoney]'),
      ]),
    );
    expect(
      files['app/lib/sample/api.dart'],
      allOf([
        contains('final class MyShopApi implements TramaService'),
        contains('final class AuthHeader implements ServiceMiddleware'),
      ]),
    );
    expect(
      files['app/lib/trama/host.dart'],
      allOf([
        contains('..use(myShopWidgets)'),
        contains('..service(myShopApi, api ?? MyShopApi())'),
        contains('confirmRoute(settings)'),
      ]),
    );
    expect(
      files['screens/lib/my_shop_module.dart'],
      allOf([
        contains("import 'checkout_form.dart';"),
        contains('final class MyShopModule extends TramaModule {'),
        contains('CatalogScreen(),'),
        contains('ProductScreen(),'),
        contains('CheckoutFormScreen(),'),
      ]),
    );
    expect(files['app/pubspec.yaml'], contains('  trama: ^$packageVersion'));
    expect(files['app/lib/main.dart'], contains("'my_shop/checkout_form'"));
  });

  test('--skills adds the skills for AI agents to .claude/skills', () {
    for (final layout in Layout.values) {
      final files = projectFiles(
        Project(name: 'shop', layout: layout, ci: Ci.none, skills: true),
      );
      expect(
        files.keys,
        containsAll([
          '.claude/skills/trama-screens/SKILL.md',
          '.claude/skills/trama-screens/references/dsl.md',
          '.claude/skills/trama-forms/SKILL.md',
          '.claude/skills/trama-mcp/SKILL.md',
        ]),
      );
      expect(files.keys, isNot(contains('.claude/skills/README.md')));
    }
    expect(
      projectFiles(
        const Project(name: 'shop', layout: Layout.three, ci: Ci.none),
      ).keys.where((path) => path.startsWith('.claude/')),
      isEmpty,
    );
  });

  test('--local-packages takes the trama packages and the plugin from a '
      'folder', () {
    final packages = p.join(parent, 'trama', 'packages');
    final files = projectFiles(
      Project(
        name: 'shop',
        layout: Layout.three,
        ci: Ci.none,
        localPackages: packages,
      ),
    );
    expect(
      files['pubspec_overrides.yaml'],
      allOf([
        contains('dependency_overrides:\n'),
        for (final name in ['trama', 'trama_core', 'trama_cli', 'trama_lint'])
          contains("  $name:\n    path: '${p.join(packages, name)}'\n"),
      ]),
    );
    expect(
      files['analysis_options.yaml'],
      contains(
        'plugins:\n  dependency_overrides:\n    trama_lint:\n'
        "      path: '${p.join(packages, 'trama_lint')}'\n",
      ),
    );
  });

  group('questions', () {
    test('on a terminal, the missing answers are asked; Enter takes the '
        'first option and a wrong answer asks again', () async {
      final tools = _FakeTools();
      final run = await runInProcess(
        parent,
        ['create', 'shop'],
        runProcess: tools.call,
        input: ['2', 'x', '9', ''],
      );
      expect(run.exitCode, 0, reason: run.err);
      expect(
        run.out,
        startsWith(
          '? Project layout\n'
          '  1) Three packages (app, contracts, screens)\n'
          '  2) One package\n'
          'Choose 1-2 [1]: '
          '? CI\n'
          '  1) GitHub Actions\n'
          '  2) GitLab CI\n'
          '  3) None\n'
          'Choose 1-3 [1]: Choose 1-3 [1]: Choose 1-3 [1]: '
          'trama: creating shop (one package, GitHub Actions)\n',
        ),
      );
      expect(
        File(
          p.join(parent, 'shop', '.github', 'workflows', 'trama.yml'),
        ).existsSync(),
        isTrue,
      );
    });

    test('an option skips its question', () async {
      final run = await runInProcess(
        parent,
        ['create', 'shop', '--ci', 'none'],
        runProcess: _FakeTools().call,
        input: ['1'],
      );
      expect(run.exitCode, 0, reason: run.err);
      expect(run.out, isNot(contains('? CI')));
      expect(run.out, contains('(three packages (app, contracts, screens), '));
    });

    test('without a terminal, a missing option exits with 64 and lists '
        'them; nothing is created', () async {
      for (final args in [
        <String>[],
        ['--layout', 'three'],
        ['--ci', 'none'],
      ]) {
        final tools = _FakeTools();
        final run = await runInProcess(parent, [
          'create',
          'shop',
          ...args,
        ], runProcess: tools.call);
        expect(run.exitCode, 64);
        expect(
          run.err,
          allOf([
            contains('only on an interactive terminal'),
            contains('--layout three|single'),
            contains('--ci github|gitlab|none'),
          ]),
        );
        expect(tools.calls, isEmpty);
        expect(Directory(p.join(parent, 'shop')).existsSync(), isFalse);
      }
    });

    test('the input ending before an answer exits with 64', () async {
      final run = await runInProcess(
        parent,
        ['create', 'shop'],
        runProcess: _FakeTools().call,
        input: [],
      );
      expect(run.exitCode, 64);
      expect(run.err, contains('no answer'));
    });
  });

  test('usage errors exit with 64', () async {
    Future<InProcessRun> create(List<String> args) => runInProcess(parent, [
      'create',
      ...args,
      '--layout=three',
      '--ci=none',
    ], runProcess: _FakeTools().call);

    final missing = await create([]);
    expect(missing.exitCode, 64);
    expect(missing.err, contains('trama create takes the folder'));
    final name = await create(['My-App']);
    expect(name.exitCode, 64);
    expect(name.err, contains('"My-App" is not a valid package name'));
    final reserved = await create(['class']);
    expect(reserved.err, contains('reserved word'));
    final taken = await create(['trama']);
    expect(taken.err, contains('a package the project depends on'));
    final layout = await runInProcess(parent, [
      'create',
      'shop',
      '--layout=four',
    ]);
    expect(layout.exitCode, 64);
    expect(layout.err, contains('"four" is not an allowed value'));

    File(p.join(parent, 'full', 'file.txt'))
      ..createSync(recursive: true)
      ..writeAsStringSync('');
    final full = await create(['full']);
    expect(full.exitCode, 64);
    expect(full.err, contains('full already exists and is not empty'));
  });

  test('a failed step stops with exit code 1 and its output', () async {
    final tools = _FakeTools(failing: 'pub get');
    final run = await runInProcess(parent, [
      'create',
      'shop',
      '--layout=three',
      '--ci=none',
    ], runProcess: tools.call);
    expect(run.exitCode, 1);
    expect(
      run.err,
      'tool output\ntrama: flutter pub get failed with exit code 1\n',
    );
    expect(tools.calls.map((call) => call.$2.first), [
      'create',
      'format',
      'pub',
    ]);
  });
}
