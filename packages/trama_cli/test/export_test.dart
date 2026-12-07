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
    fail('dart pub get falhou em $name:\n${get.stdout}\n${get.stderr}');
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
      'screens_bad_missing',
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

  test('screens_ok: o mapa de origem fica ao lado da tela e '
      '--no-source-map o tira', () async {
    final package = packages['screens_ok']!;
    final out = _path(_temp.path, ['mapa']);
    final run = await _export(package, ['--out', out]);
    expect(run.exitCode, 0, reason: '${run.stderr}');
    final manifest = Manifest.parse(
      File(_path(out, ['ok', 'manifest.json'])).readAsStringSync(),
    );
    final inicio = manifest.entry('ok/inicio')!.candidates.single;
    final mapFile = File(
      _path(out, ['ok', ...TramaSourceMap.pathFor(inicio.file).split('/')]),
    );
    final map = TramaSourceMap.parse(mapFile.readAsStringSync());
    expect(map.screen, 'ok/inicio');
    expect(map.hash, inicio.hash);
    expect(map.package, 'screens_ok');
    final places = map.step('root.children[1].on.pressed[0]');
    // toast() of lib/catalog.dart, called at line 10 of the screen.
    expect(places.map((place) => place.file), [
      'lib/catalog.dart',
      'lib/screens/inicio.dart',
    ]);
    expect(places.last.line, 10);
    expect(map.screenSource!.line, 5);
    expect(map.sourceHash.keys, contains('lib/screens/inicio.dart'));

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

  test('screens_ok: exporta, ignora auxiliares e part, e confere', () async {
    final package = packages['screens_ok']!;
    final run = await _export(package);
    expect(run.exitCode, 0, reason: '${run.stdout}\n${run.stderr}');
    expect(run.stdout, contains('2 screens exported to build/trama/ok'));

    final manifest = Manifest.parse(
      File(_path(package, ['build', 'trama', 'ok', 'manifest.json']))
          .readAsStringSync(),
    );
    expect(manifest.package, 'screens_ok');
    expect(manifest.namespace, 'ok');
    expect(manifest.screens.map((s) => s.id), ['ok/conta/perfil', 'ok/inicio']);
    expect(manifest.screens.map((s) => s.source), [
      'lib/screens/conta/perfil.dart',
      'lib/screens/inicio.dart',
    ]);
    final perfil = manifest.entry('ok/conta/perfil')!.candidates.single;
    expect(
      perfil.file,
      matches(RegExp(r'^files/conta/perfil\.[0-9a-f]{12}\.json$')),
    );
    expect(
      File(_path(package, ['build', 'trama', 'ok', ...perfil.file.split('/')]))
          .existsSync(),
      isTrue,
    );
    expect(manifest.entry('ok/inicio')!.candidates.single.requires.actions, {
      'app.toast': 1,
    });

    final script = File(_path(package, ['.dart_tool', 'trama', 'export.dart']))
        .readAsStringSync();
    expect(script, contains("import 'package:screens_ok/catalog.dart'"));
    expect(script, isNot(contains('_auxiliar')));
    expect(script, isNot(contains('perfil_partes')));

    final check = await _export(package, ['--check']);
    expect(check.exitCode, 0, reason: '${check.stderr}');
    expect(check.stdout, contains('output up to date'));

    final other = _path(_temp.path, ['saida']);
    final custom = await _export(package, ['--out', other]);
    expect(custom.exitCode, 0, reason: '${custom.stderr}');
    expect(File(_path(other, ['ok', 'manifest.json'])).existsSync(), isTrue);
  });

  test('--help e opção desconhecida', () async {
    final package = packages['screens_ok']!;
    final help = await _export(package, ['--help']);
    expect(help.exitCode, 0);
    expect(help.stdout, contains('usage: trama export'));
    final unknown = await _export(package, ['--saida']);
    expect(unknown.exitCode, 64);
    expect(unknown.stderr, contains('unknown option "--saida"'));
  });

  test('screens_bad_missing: arquivo sem screen sai com 64', () async {
    final run = await _export(packages['screens_bad_missing']!);
    expect(run.exitCode, 64);
    expect(
      run.stderr,
      contains(
        'trama: every file in lib/screens must declare '
        '`final screen = Screen(...)`',
      ),
    );
    expect(run.stderr, contains('  lib/screens/rascunho.dart'));
    expect(run.stderr, isNot(contains('inicio.dart')));
  });

  test('screens_bad_invalid: componente fora do catálogo sai com 2', () async {
    final package = packages['screens_bad_invalid']!;
    final run = await _export(package);
    expect(run.exitCode, 2);
    expect(
      run.stderr,
      contains(
        'trama: lib/screens/mapa.dart (invalido/mapa): error unknown-component '
        'at root.children[1]: ',
      ),
    );
    expect(Directory(_path(package, ['build'])).existsSync(), isFalse);
  });

  test('screens_bad_compile: erro de compilação sai com 70', () async {
    final run = await _export(packages['screens_bad_compile']!);
    expect(run.exitCode, 70);
    expect(run.stderr, contains('naoExiste'));
    expect(run.stderr, contains('trama: the generated script did not compile'));
  });

  test(
    'screens_v3: validadores do catálogo, resumo e compatibilidade',
    () async {
      final package = packages['screens_v3']!;
      final novo = File(_path(_temp.path, ['app-2.json']))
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
      final antigo = File(_path(_temp.path, ['app-1.json']))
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
        '${novo.path},${antigo.path}',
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
          'trama: lib/screens/lista.dart (v3/lista): warning sem-id at root',
        ),
      );
      expect(
        File(summary).readAsStringSync(),
        contains('| `v3/lista` | new |'),
      );

      final script = File(
        _path(package, ['.dart_tool', 'trama', 'export.dart']),
      ).readAsStringSync();
      expect(script, contains('validators: catalog.validators'));

      final manifest = Manifest.parse(
        File(_path(package, ['build', 'trama', 'v3', 'manifest.json']))
            .readAsStringSync(),
      );
      expect(manifest.entry('v3/detalhe')!.params.keys, ['id']);
      expect(manifest.entry('v3/lista')!.candidates.single.requires.services, {
        'v3.api': 2,
      });

      final check = await _export(package, ['--check']);
      expect(check.exitCode, 0, reason: '${check.stderr}');
    },
  );

  test(
    'screens_bad_open: push com params errados entre telas sai com 2',
    () async {
      final run = await _export(packages['screens_bad_open']!);
      expect(run.exitCode, 2);
      expect(
        run.stderr,
        contains(
          'trama: lib/screens/inicio.dart (ruim/inicio): error screen-missing-param',
        ),
      );
      expect(run.stderr, contains('warning screen-unknown-param'));
    },
  );

  group('check', () {
    Map<String, Object?> report(ProcessResult run) =>
        jsonDecode('${run.stdout}') as Map<String, Object?>;

    test('screens_ok: em dia, desatualizado, texto e JSON', () async {
      final package = packages['screens_ok']!;
      final out = _path(_temp.path, ['check_ok']);
      final export = await _export(package, ['--out', out]);
      expect(export.exitCode, 0, reason: '${export.stderr}');

      final ok = await trama(package, ['check', '--out', out, '--format=json']);
      expect(ok.exitCode, 0, reason: '${ok.stderr}');
      expect(report(ok), {'version': 1, 'exitCode': 0, 'problems': <Object>[]});

      final file = Directory(_path(out, ['ok', 'files', 'conta']))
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
            'message': 'files/conta/$name is missing',
            'source': '$out/ok/files/conta/$name',
          },
        ],
      });

      final text = await trama(package, ['check', '--out', out]);
      expect(text.exitCode, 1);
      expect(text.stderr, contains('trama: output out of date in $out/ok:'));
      expect(text.stderr, contains('  files/conta/$name (missing)'));
    });

    test('screens_bad_invalid: diagnóstico com tela e caminho', () async {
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
        'source': 'lib/screens/mapa.dart',
        'screen': 'invalido/mapa',
        'path': 'root.children[1]',
      });
    });

    test('screens_semantic: ids repetidos e push para tela ausente', () async {
      final package = packages['screens_semantic']!;
      final run = await trama(package, ['check', '--format=json']);
      expect(run.exitCode, 2, reason: '${run.stderr}');
      expect(report(run), {
        'version': 1,
        'exitCode': 2,
        // The Key("linha") inside the keyed ForEach is no repeated id: each
        // item is keyed `linha/<item key>`.
        'problems': [
          {
            'severity': 'warning',
            'code': 'duplicate-item-key',
            'message': contains('every item gets the same key'),
            'source': 'lib/screens/inicio.dart',
            'screen': 'sem/inicio',
            'path': 'root.children[0].for.key',
          },
          {
            'severity': 'error',
            'code': 'duplicate-node-id',
            'message': contains('"selo" is used by two nodes'),
            'source': 'lib/screens/outra.dart',
            'screen': 'sem/outra',
            'path': 'root.children[1].id',
          },
          {
            'severity': 'error',
            'code': 'unknown-screen',
            'message': contains('"sem/sumida"'),
            'source': 'lib/screens/inicio.dart',
            'screen': 'sem/inicio',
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
          'trama: lib/screens/inicio.dart (sem/inicio): error unknown-screen '
          'at root.children[1].on.pressed[0].screen: "push" opens '
          '"sem/sumida"',
        ),
      );
      expect(text.stdout, isNot(contains('"version"')));
    });

    test('screens_ok: requires que cresceu desde a saída é aviso', () async {
      final package = packages['screens_ok']!;
      final out = _path(_temp.path, ['check_grew']);
      final export = await _export(package, ['--out', out]);
      expect(export.exitCode, 0, reason: '${export.stderr}');
      final file = File(_path(out, ['ok', 'manifest.json']));
      final manifest =
          jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
      final inicio = (manifest['screens']! as List<Object?>)
          .cast<Map<String, Object?>>()
          .singleWhere((screen) => screen['id'] == 'ok/inicio');
      final candidates = inicio['candidates']! as List<Object?>;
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
          'source': 'lib/screens/inicio.dart',
          'screen': 'ok/inicio',
        },
        {
          'severity': 'error',
          'code': 'out-of-date',
          'message': 'manifest.json is different',
          'source': '$out/ok/manifest.json',
        },
      ]);
    });

    test('screens_bad_missing e opções erradas saem com 64', () async {
      final missing = await trama(packages['screens_bad_missing']!, [
        'check',
        '--format=json',
      ]);
      expect(missing.exitCode, 64);
      expect(report(missing)['problems'], [
        {
          'severity': 'error',
          'code': 'usage',
          'message': contains('every file in lib/screens must declare'),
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
    });
  });

  test('without lib/screens, the screens and the catalog of lib/trama are '
      'exported, as an app with a single package keeps them', () async {
    final root = temporary('trama_export_app').path;
    void write(String path, String text) => File(p.join(root, path))
      ..createSync(recursive: true)
      ..writeAsStringSync(text);
    write('pubspec.yaml', 'name: shop\ndependencies:\n  trama: ^0.1.0\n');
    write('lib/trama/catalog.dart', 'final catalog = TramaCatalog();\n');
    for (final name in ['home', 'cart/summary']) {
      write(
        'lib/trama/screens/$name.dart',
        "final screen = Screen(id: 'shop/$name');\n",
      );
    }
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
    expect(run.exitCode, 0, reason: run.err);
    final script = p.join('.dart_tool', 'trama', 'export.dart');
    expect(calls.single, ['run', script, '--out', 'assets/trama']);
    final text = File(p.join(root, script)).readAsStringSync();
    expect(
      text,
      allOf([
        contains("import 'package:shop/trama/catalog.dart' as catalog;"),
        contains(
          "import 'package:shop/trama/screens/cart/summary.dart' as s0;",
        ),
        contains("import 'package:shop/trama/screens/home.dart' as s1;"),
        contains("ScreenEntry('lib/trama/screens/home.dart', () => s1.screen)"),
        contains('catalog: catalog.catalog'),
      ]),
    );
  });
}
