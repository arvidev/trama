@Timeout(Duration(minutes: 3))
library;

import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';
import 'package:trama_cli/src/context.dart';
import 'package:trama_core/trama.dart'
    show Capabilities, Manifest, TramaSourceMap;

import 'support.dart';

final _core = '$packagesRoot${Platform.pathSeparator}trama_core';
final _trama = '$packagesRoot${Platform.pathSeparator}trama';
final _dart = Platform.resolvedExecutable;
final _fixtures = ['test', 'fixtures', 'export'].join(Platform.pathSeparator);

late Directory _temp;

String _path(String root, List<String> parts) =>
    [root, ...parts].join(Platform.pathSeparator);

void _copy(Directory from, Directory to) {
  to.createSync(recursive: true);
  for (final entity in from.listSync()) {
    final name = entity.uri.pathSegments.lastWhere((s) => s.isNotEmpty);
    final target = _path(to.path, [name]);
    if (entity is Directory) {
      _copy(entity, Directory(target));
    } else if (entity is File) {
      entity.copySync(target);
    }
  }
}

Future<String> _prepare(String name) async {
  final package = _path(_temp.path, [name]);
  _copy(Directory(_path(_fixtures, [name])), Directory(package));
  final pubspec = File(_path(package, ['pubspec.yaml']));
  pubspec.writeAsStringSync(
    pubspec
        .readAsStringSync()
        .replaceFirst(
          'path: ../../../../../trama',
          "path: '${_trama.replaceAll(r'\', '/')}'",
        )
        .replaceFirst(
          'path: ../../../../../trama_core',
          "path: '${_core.replaceAll(r'\', '/')}'",
        ),
  );
  final get = await Process.run(_dart, [
    'pub',
    'get',
    '--offline',
  ], workingDirectory: package);
  if (get.exitCode != 0) {
    fail('dart pub get failed in $name:\n${get.stdout}\n${get.stderr}');
  }
  return package;
}

Future<ProcessResult> _export(String package, [List<String> args = const []]) =>
    trama(package, ['export', ...args]);

void main() {
  final packages = <String, String>{};

  setUpAll(() async {
    _temp = await Directory.systemTemp.createTemp('trama_export_');
    for (final name in [
      'screens_ok',
      'screens_bad_unlisted',
      'screens_base',
      'screens_bad_namespace',
      'screens_bad_invalid',
      'screens_bad_compile',
      'screens_v3',
      'screens_bad_open',
      'screens_semantic',
    ]) {
      packages[name] = await _prepare(name);
    }
  });
  tearDownAll(() => _temp.delete(recursive: true));

  test('screens_ok: the source map sits next to the screen and '
      '--no-source-map removes it', () async {
    final package = packages['screens_ok']!;
    final out = _path(_temp.path, ['map']);
    final run = await _export(package, ['--out', out]);
    expect(run.exitCode, 0, reason: '${run.stderr}');
    final manifest = Manifest.parse(
      File(_path(out, ['ok', 'manifest.json'])).readAsStringSync(),
    );
    final home = manifest.entry('ok/home')!.candidates.single;
    final mapFile = File(
      _path(out, ['ok', ...TramaSourceMap.pathFor(home.file).split('/')]),
    );
    final map = TramaSourceMap.parse(mapFile.readAsStringSync());
    expect(map.screen, 'ok/home');
    expect(map.hash, home.hash);
    expect(map.package, 'screens_ok');
    final places = map.step('root.children[1].on.pressed[0]');
    // toast() of lib/contracts.dart, called at line 12 of the screen.
    expect(places.map((place) => place.file), [
      'lib/contracts.dart',
      'lib/features/home/home_screen.dart',
    ]);
    expect(places.last.line, 12);
    // The screen is where its class calls super(id), then the module.
    expect(map.screenSource!.file, 'lib/features/home/home_screen.dart');
    expect(map.screenSource!.line, 6);
    expect(
      map.sourceHash.keys,
      containsAll([
        'lib/features/home/home_screen.dart',
        'lib/ok_module.dart',
      ]),
    );

    final check = await trama(package, ['check', '--out', out]);
    expect(check.exitCode, 0, reason: '${check.stderr}');

    final off = await _export(package, ['--out', out, '--no-source-map']);
    expect(off.exitCode, 0, reason: '${off.stderr}');
    expect(mapFile.existsSync(), isFalse);
    final offCheck = await trama(package, [
      'check',
      '--out',
      out,
      '--no-source-map',
    ]);
    expect(offCheck.exitCode, 0, reason: '${offCheck.stderr}');
  });

  test('screens_ok: finds the module and the screens in any folder of lib/, '
      'exports and checks', () async {
    final package = packages['screens_ok']!;
    final run = await _export(package);
    expect(run.exitCode, 0, reason: '${run.stdout}\n${run.stderr}');
    expect(run.stdout, contains('3 screens exported to build/trama/ok'));

    final manifest = Manifest.parse(
      File(_path(package, ['build', 'trama', 'ok', 'manifest.json']))
          .readAsStringSync(),
    );
    expect(manifest.package, 'screens_ok');
    expect(manifest.namespace, 'ok');
    expect(manifest.screens.map((s) => s.id), [
      'ok/about',
      'ok/account/profile',
      'ok/home',
    ]);
    expect(manifest.screens.map((s) => s.source), [
      'lib/ok_module.dart',
      'lib/features/account/profile.dart',
      'lib/features/home/home_screen.dart',
    ]);
    final profile = manifest.entry('ok/account/profile')!.candidates.single;
    expect(
      profile.file,
      matches(RegExp(r'^files/account/profile\.[0-9a-f]{12}\.json$')),
    );
    expect(
      File(_path(package, ['build', 'trama', 'ok', ...profile.file.split('/')]))
          .existsSync(),
      isTrue,
    );
    expect(manifest.entry('ok/home')!.candidates.single.requires.actions, {
      'app.toast': 1,
    });

    final script = File(_path(package, ['.dart_tool', 'trama', 'export.dart']))
        .readAsStringSync();
    expect(script, contains("import 'package:screens_ok/ok_module.dart' as"));
    expect(script, contains('.OkModule(),'));
    // The abstract base is not a screen; the private one goes by name.
    expect(script, isNot(contains('AccountScreen')));
    expect(
      script,
      contains(
        "DeclaredClass.screen('lib/ok_module.dart', "
        "'_AboutScreen'),",
      ),
    );
    expect(script, isNot(contains('helper')));
    expect(script, isNot(contains('Fake')));
    expect(script, isNot(contains('profile_parts')));

    final check = await _export(package, ['--check']);
    expect(check.exitCode, 0, reason: '${check.stderr}');
    expect(check.stdout, contains('output up to date'));

    final other = _path(_temp.path, ['output']);
    final custom = await _export(package, ['--out', other]);
    expect(custom.exitCode, 0, reason: '${custom.stderr}');
    expect(File(_path(other, ['ok', 'manifest.json'])).existsSync(), isTrue);
  });

  test('--help and an unknown option', () async {
    final package = packages['screens_ok']!;
    final help = await _export(package, ['--help']);
    expect(help.exitCode, 0);
    expect(help.stdout, contains('usage: trama export'));
    final unknown = await _export(package, ['--output']);
    expect(unknown.exitCode, 64);
    expect(unknown.stderr, contains('unknown option "--output"'));
  });

  test('screens_bad_unlisted: a screen no module lists exits with 2', () async {
    final package = packages['screens_bad_unlisted']!;
    final run = await _export(package);
    expect(run.exitCode, 2, reason: '${run.stderr}');
    expect(
      run.stderr,
      contains(
        'trama: lib/draft/draft_screen.dart: error unlisted-screen: the '
        'class DraftScreen extends Screen, but no module lists it; add '
        'DraftScreen() to the `screens` of a TramaModule',
      ),
    );
    expect(run.stderr, isNot(contains('HomeScreen')));
    expect(run.stderr, contains('nothing was written'));
    expect(Directory(_path(package, ['build'])).existsSync(), isFalse);
  });

  test('screens_base: a TramaScreens exports its modules and those of '
      'the micro_sdui it depends on', () async {
    final package = packages['screens_base']!;
    final out = _path(_temp.path, ['base']);
    final run = await _export(package, ['--out', out]);
    expect(run.exitCode, 0, reason: '${run.stderr}');
    final base = Manifest.parse(
      File(_path(out, ['base', 'manifest.json'])).readAsStringSync(),
    );
    final wallet = Manifest.parse(
      File(_path(out, ['wallet', 'manifest.json'])).readAsStringSync(),
    );
    expect(base.entry('base/home'), isNotNull);
    final balance = wallet.entry('wallet/balance')!.candidates.single;
    // The source map points into the micro_sdui, relative to the base_sdui.
    final map = TramaSourceMap.parse(
      File(
        _path(out, [
          'wallet',
          ...TramaSourceMap.pathFor(balance.file).split('/'),
        ]),
      ).readAsStringSync(),
    );
    expect(map.screenSource?.file, 'micro/lib/wallet/balance_screen.dart');
    expect(
      map.sourceHash.keys,
      contains('micro/lib/wallet/balance_screen.dart'),
    );
    final script = File(
      _path(package, ['.dart_tool', 'trama', 'export.dart']),
    ).readAsStringSync();
    expect(script, contains('BaseScreens().modules'));
    expect(
      script,
      contains(
        "DeclaredClass.screen('package:micro_sdui/wallet/balance_screen.dart', "
        "'BalanceScreen'",
      ),
    );
  });

  test('screens_bad_namespace: id outside the namespace of the module exits with 2', () async {
    final package = packages['screens_bad_namespace']!;
    final run = await _export(package);
    expect(run.exitCode, 2, reason: '${run.stderr}');
    expect(
      run.stderr,
      contains(
        'trama: lib/screens.dart (purchases/cart): error namespace: the id is '
        'outside the namespace "shop" of ShopModule; use "shop/cart", or '
        'list CartScreen in the module of the namespace "purchases"',
      ),
    );
    expect(Directory(_path(package, ['build'])).existsSync(), isFalse);
  });

  test(
    'screens_bad_invalid: component outside the catalog exits with 2',
    () async {
      final package = packages['screens_bad_invalid']!;
      final run = await _export(package);
      expect(run.exitCode, 2);
      expect(
        run.stderr,
        contains(
          'trama: lib/map/map_screen.dart (invalid/map): error '
          'unknown-component at root.children[1]: ',
        ),
      );
      expect(Directory(_path(package, ['build'])).existsSync(), isFalse);
    },
  );

  test('screens_bad_compile: compile error exits with 70', () async {
    final run = await _export(packages['screens_bad_compile']!);
    expect(run.exitCode, 70);
    expect(run.stderr, contains('missing'));
    expect(run.stderr, contains('trama: the generated script did not compile'));
  });

  test(
    'screens_v3: catalog validators, summary and compatibility',
    () async {
      final package = packages['screens_v3']!;
      final newer = File(_path(_temp.path, ['app-2.json']))
        ..writeAsStringSync(
          jsonEncode(
            Capabilities(
              services: {'v3.api': 2},
              actions: {'fetch': 1, 'push': 1, 'pop': 1},
              components: {
                'column': 1,
                'text': 1,
                'filledButton': 1,
                'textButton': 1,
              },
            ).toJson(),
          ),
        );
      final older = File(_path(_temp.path, ['app-1.json']))
        ..writeAsStringSync(
          jsonEncode(
            Capabilities(
              services: {'v3.api': 1},
              actions: {'fetch': 1, 'push': 1, 'pop': 1},
              components: {
                'column': 1,
                'text': 1,
                'filledButton': 1,
                'textButton': 1,
              },
            ).toJson(),
          ),
        );
      final summary = _path(_temp.path, ['resumo.md']);
      final run = await _export(package, [
        '--capabilities',
        '${newer.path},${older.path}',
        '--summary',
        summary,
      ]);
      expect(run.exitCode, 0, reason: '${run.stdout}\n${run.stderr}');
      expect(run.stdout, contains('2 screens exported to build/trama/v3'));
      expect(run.stdout, contains('trama: summary: 2 new, 0 changed'));
      expect(run.stdout, contains('new requirements: '));
      expect(run.stdout, contains('service v3.api@2'));
      expect(run.stdout, contains('app-2: newest'));
      expect(
        run.stdout,
        contains('app-1: no candidate; missing service v3.api v2'),
      );
      expect(
        run.stderr,
        contains(
          'trama: lib/screens/list.dart (v3/list): warning no-id at root',
        ),
      );
      expect(
        File(summary).readAsStringSync(),
        contains('| `v3/list` | new |'),
      );

      final script = File(
        _path(package, ['.dart_tool', 'trama', 'export.dart']),
      ).readAsStringSync();
      expect(script, contains('.V3Module(),'));

      final manifest = Manifest.parse(
        File(_path(package, ['build', 'trama', 'v3', 'manifest.json']))
            .readAsStringSync(),
      );
      expect(manifest.entry('v3/detail')!.params.keys, ['id']);
      expect(manifest.entry('v3/list')!.candidates.single.requires.services, {
        'v3.api': 2,
      });

      final check = await _export(package, ['--check']);
      expect(check.exitCode, 0, reason: '${check.stderr}');
    },
  );

  test(
    'screens_bad_open: push with wrong params between screens exits with 2',
    () async {
      final run = await _export(packages['screens_bad_open']!);
      expect(run.exitCode, 2);
      expect(
        run.stderr,
        contains(
          'trama: lib/home.dart (bad/home): error screen-missing-param',
        ),
      );
      expect(run.stderr, contains('warning screen-unknown-param'));
    },
  );

  group('check', () {
    Map<String, Object?> report(ProcessResult run) =>
        jsonDecode('${run.stdout}') as Map<String, Object?>;

    test('screens_ok: up to date, stale, text and JSON', () async {
      final package = packages['screens_ok']!;
      final out = _path(_temp.path, ['check_ok']);
      final export = await _export(package, ['--out', out]);
      expect(export.exitCode, 0, reason: '${export.stderr}');

      final ok = await trama(package, ['check', '--out', out, '--format=json']);
      expect(ok.exitCode, 0, reason: '${ok.stderr}');
      expect(report(ok), {'version': 1, 'exitCode': 0, 'problems': <Object>[]});

      final file = Directory(_path(out, ['ok', 'files', 'account']))
          .listSync()
          .whereType<File>()
          .where((file) => !file.path.endsWith('.map.json'))
          .single;
      final name = file.uri.pathSegments.last;
      file.deleteSync();
      final stale = await trama(package, [
        'check',
        '--out',
        out,
        '--format',
        'json',
      ]);
      expect(stale.exitCode, 1);
      expect(report(stale), {
        'version': 1,
        'exitCode': 1,
        'problems': [
          {
            'severity': 'error',
            'code': 'out-of-date',
            'message': 'files/account/$name is missing',
            'source': '$out/ok/files/account/$name',
          },
        ],
      });

      final text = await trama(package, ['check', '--out', out]);
      expect(text.exitCode, 1);
      expect(text.stderr, contains('trama: output out of date in $out/ok:'));
      expect(text.stderr, contains('  files/account/$name (missing)'));
    });

    test('screens_bad_invalid: diagnostic with screen and path', () async {
      final run = await trama(packages['screens_bad_invalid']!, [
        'check',
        '--format=json',
      ]);
      expect(run.exitCode, 2);
      final problems = report(run)['problems']! as List<Object?>;
      expect(problems.first, {
        'severity': 'error',
        'code': 'unknown-component',
        'message': isA<String>(),
        'source': 'lib/map/map_screen.dart',
        'screen': 'invalid/map',
        'path': 'root.children[1]',
      });
    });

    test(
      'screens_semantic: repeated ids and push to a missing screen',
      () async {
        final package = packages['screens_semantic']!;
        final run = await trama(package, ['check', '--format=json']);
        expect(run.exitCode, 2, reason: '${run.stderr}');
        expect(report(run), {
          'version': 1,
          'exitCode': 2,
          // The Key("row") inside the keyed ForEach is no repeated id: each
          // item is keyed `row/<item key>`.
          'problems': [
            {
              'severity': 'warning',
              'code': 'duplicate-item-key',
              'message': contains('every item gets the same key'),
              'source': 'lib/home.dart',
              'screen': 'semantic/home',
              'path': 'root.children[0].for.key',
            },
            {
              'severity': 'error',
              'code': 'duplicate-node-id',
              'message': contains('"badge" is used by two nodes'),
              'source': 'lib/other.dart',
              'screen': 'semantic/other',
              'path': 'root.children[1].id',
            },
            {
              'severity': 'error',
              'code': 'unknown-screen',
              'message': contains('"semantic/gone"'),
              'source': 'lib/home.dart',
              'screen': 'semantic/home',
              'path': 'root.children[1].on.pressed[0].screen',
            },
          ],
        });
        expect(
          File(_path(package, ['.dart_tool', 'trama', 'check.json']))
              .existsSync(),
          isTrue,
        );

        final text = await trama(package, ['check']);
        expect(text.exitCode, 2);
        expect(
          text.stderr,
          contains(
            'trama: lib/home.dart (semantic/home): error unknown-screen '
            'at root.children[1].on.pressed[0].screen: "push" opens '
            '"semantic/gone"',
          ),
        );
        expect(text.stdout, isNot(contains('"version"')));
      },
    );

    test(
      'screens_ok: requires that grew since the output is a warning',
      () async {
        final package = packages['screens_ok']!;
        final out = _path(_temp.path, ['check_grew']);
        final export = await _export(package, ['--out', out]);
        expect(export.exitCode, 0, reason: '${export.stderr}');
        final file = File(_path(out, ['ok', 'manifest.json']));
        final manifest =
            jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
        final home = (manifest['screens']! as List<Object?>)
            .cast<Map<String, Object?>>()
            .singleWhere((screen) => screen['id'] == 'ok/home');
        final candidates = home['candidates']! as List<Object?>;
        final candidate = candidates.first! as Map<String, Object?>;
        final requires = candidate['requires']! as Map<String, Object?>;
        (requires['actions']! as Map<String, Object?>).clear();
        file.writeAsStringSync(jsonEncode(manifest));

        final run = await trama(package, [
          'check',
          '--out',
          out,
          '--format=json',
        ]);
        expect(run.exitCode, 1, reason: '${run.stderr}');
        expect(report(run)['problems'], [
          {
            'severity': 'warning',
            'code': 'requires-grew',
            'message': contains('needs action app.toast v1'),
            'source': 'lib/features/home/home_screen.dart',
            'screen': 'ok/home',
          },
          {
            'severity': 'error',
            'code': 'out-of-date',
            'message': 'manifest.json is different',
            'source': '$out/ok/manifest.json',
          },
        ]);
      },
    );

    test(
      'screens_bad_unlisted fails the check; wrong options exit with 64',
      () async {
        final unlisted = await trama(packages['screens_bad_unlisted']!, [
          'check',
          '--format=json',
        ]);
        expect(unlisted.exitCode, 2);
        expect(report(unlisted)['problems'], [
          {
            'severity': 'error',
            'code': 'unlisted-screen',
            'message': contains('DraftScreen() to the `screens`'),
            'source': 'lib/draft/draft_screen.dart',
          },
        ]);

        final package = packages['screens_ok']!;
        final format = await trama(package, ['check', '--format=xml']);
        expect(format.exitCode, 64);
        expect(format.stderr, contains('--format expects text or json'));
        final watch = await trama(package, ['check', '--watch']);
        expect(watch.exitCode, 64);
        final help = await trama(package, ['check', '--help']);
        expect(help.exitCode, 0);
        expect(help.stdout, contains('usage: trama check'));
      },
    );
  });

  group('lib/ without a folder convention', () {
    Future<(InProcessRun, List<List<String>>, String)> exportIn(
      Map<String, String> files,
    ) async {
      final root = temporary('trama_export_app').path;
      files.forEach(
        (path, text) => File(p.join(root, path))
          ..createSync(recursive: true)
          ..writeAsStringSync(text),
      );
      final calls = <List<String>>[];
      final run = await runInProcess(
        root,
        ['export', '--out', 'assets/trama'],
        runProcess:
            (
              executable,
              arguments, {
              required workingDirectory,
              environment = const {},
              capture = false,
            }) async {
              calls.add(arguments);
              return const ProcessOutcome(0);
            },
      );
      final script = File(p.join(root, '.dart_tool', 'trama', 'export.dart'));
      return (run, calls, script.existsSync() ? script.readAsStringSync() : '');
    }

    const pubspec = 'name: shop\ndependencies:\n  trama: ^0.1.0\n';

    test('modules and screens anywhere in lib/, several modules', () async {
      final (run, calls, script) = await exportIn({
        'pubspec.yaml': pubspec,
        'lib/main.dart': 'void main() {}\n',
        'lib/trama/shop_module.dart': '''
final class ShopModule extends TramaModule {
  String get namespace => 'shop';
  List<Screen> get screens => [HomeScreen(), SummaryScreen()];
}
''',
        'lib/features/home/home_screen.dart': '''
final class HomeScreen extends Screen {
  HomeScreen() : super('shop/home');
}
''',
        'lib/features/cart/summary.dart': '''
final class SummaryScreen extends Screen {
  SummaryScreen() : super('shop/cart/summary');
}
''',
        'lib/micro/promo/promo.dart': '''
final class PromoModule extends TramaModule {
  const PromoModule();
  String get namespace => 'promo';
  List<Screen> get screens => [_Banner()];
}

final class _Banner extends Screen {
  _Banner() : super('promo/banner');
}
''',
      });
      expect(run.exitCode, 0, reason: run.err);
      final script0 = p.join('.dart_tool', 'trama', 'export.dart');
      expect(calls.single, ['run', script0, '--out', 'assets/trama']);
      expect(
        script,
        allOf([
          contains("import 'package:shop/features/cart/summary.dart' as i"),
          contains("import 'package:shop/micro/promo/promo.dart' as i"),
          contains("import 'package:shop/trama/shop_module.dart' as i"),
          isNot(contains('main.dart')),
          contains('.PromoModule(),'),
          contains('.ShopModule(),'),
          contains(
            "DeclaredClass.screen('lib/features/home/home_screen.dart', "
            "'HomeScreen', type: i",
          ),
          contains(
            "DeclaredClass.screen('lib/micro/promo/promo.dart', "
            "'_Banner'),",
          ),
          contains("package: 'shop'"),
        ]),
      );
    });

    test('no module is a usage error that lists the screens', () async {
      final (run, calls, _) = await exportIn({
        'pubspec.yaml': pubspec,
        'lib/a/home.dart':
            'final class HomeScreen extends Screen { HomeScreen() : '
            "super('shop/home'); }\n",
      });
      expect(run.exitCode, 64);
      expect(calls, isEmpty);
      expect(
        run.err,
        contains(
          '1 class extends Screen, but no class of lib/ extends '
          'TramaModule',
        ),
      );
      expect(run.err, contains('  HomeScreen (lib/a/home.dart)'));

      final (empty, _, _) = await exportIn({'pubspec.yaml': pubspec});
      expect(empty.exitCode, 64);
    });

    test('a module the export cannot create is a usage error', () async {
      final (run, calls, _) = await exportIn({
        'pubspec.yaml': pubspec,
        'lib/a.dart': '''
final class AModule extends TramaModule {
  AModule(this.namespace);
  final String namespace;
  List<Screen> get screens => [];
}
''',
        'lib/b.dart': '''
final class _BModule extends TramaModule {
  String get namespace => 'b';
  List<Screen> get screens => [];
}
''',
      });
      expect(run.exitCode, 64);
      expect(calls, isEmpty);
      expect(
        run.err,
        allOf([
          contains('lib/a.dart: AModule has a constructor with arguments'),
          contains('give it a constructor without arguments'),
          contains('lib/b.dart: the module _BModule is private'),
        ]),
      );
    });
  });
}
