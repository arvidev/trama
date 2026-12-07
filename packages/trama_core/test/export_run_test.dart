import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:trama/export.dart';
import 'package:trama_core/trama.dart'
    show Manifest, ManifestCandidate, ManifestEntry;
import 'package:trama/widgets.dart';

import 'fixtures/author/catalog.dart';
import 'fixtures/author/contador.dart' as contador;
import 'fixtures/author/home.dart' as home;
import 'fixtures/author/ofertas.dart' as ofertas;
import 'fixtures/author/tarefas.dart' as tarefas;

final _screens = [
  ScreenEntry('lib/screens/contador.dart', () => contador.screen),
  ScreenEntry('lib/screens/home.dart', () => home.screen),
  ScreenEntry('lib/screens/tarefas.dart', () => tarefas.screen),
];

final class _Run {
  _Run(this.code, this.output, this.errors);

  final int code;
  final String output;
  final String errors;
}

late Directory _temp;

String get _out => '${_temp.path}/out';

Future<_Run> _export(
  List<ScreenEntry> entries, [
  List<String> extra = const [],
]) async {
  final output = StringBuffer();
  final errors = StringBuffer();
  final code = await runExport(
    ['--out', _out, ...extra],
    entries,
    catalog: catalogo,
    package: 'example_screens',
    output: output,
    diagnostics: errors,
  );
  return _Run(code, '$output', '$errors');
}

Map<String, List<int>> _tree(String root) {
  final directory = Directory(root);
  if (!directory.existsSync()) return {};
  final prefix = directory.path.length + 1;
  return {
    for (final entity in directory.listSync(recursive: true))
      if (entity is File)
        entity.path.substring(prefix).replaceAll(Platform.pathSeparator, '/'):
            entity.readAsBytesSync(),
  };
}

Manifest _manifest([String namespace = 'exemplo']) =>
    Manifest.parse(File('$_out/$namespace/manifest.json').readAsStringSync());

Screen _simple(String id, String text) =>
    Screen(id: id, build: () => Text(text));

void main() {
  setUp(() async {
    _temp = await Directory.systemTemp.createTemp('trama_export_');
  });
  tearDown(() => _temp.delete(recursive: true));

  group('saída', () {
    test('layout por namespace com arquivos nomeados pelo hash', () async {
      final run = await _export(_screens);
      expect(run.code, 0, reason: run.errors);
      expect(run.errors, isEmpty);
      expect(run.output, contains('3 screens exported'));

      final tree = _tree(_out);
      final files = tree.keys.toList()..sort();
      expect(files, hasLength(4));
      expect(files.last, 'exemplo/manifest.json');
      final pattern = RegExp(
        r'^exemplo/files/(contador|home|tarefas)\.[0-9a-f]{12}\.json$',
      );
      for (final file in files.take(3)) {
        expect(file, matches(pattern));
      }

      final manifest = _manifest();
      expect(manifest.namespace, 'exemplo');
      expect(manifest.package, 'example_screens');
      expect(manifest.screens.map((s) => s.id), [
        'exemplo/contador',
        'exemplo/home',
        'exemplo/tarefas',
      ]);
      for (final screen in manifest.screens) {
        final name = screen.id.split('/').last;
        expect(screen.source, 'lib/screens/$name.dart');
        expect(screen.candidates, hasLength(1));
        final candidate = screen.candidates.single;
        expect(
          candidate.file,
          'files/$name.${candidate.hash.substring(0, 12)}.json',
        );
        final bytes = tree['exemplo/${candidate.file}']!;
        expect(candidate.hash, sha256(bytes));
        expect(candidate.bytes, bytes.length);
        final text = utf8.decode(bytes);
        expect(text, canonicalJson(jsonDecode(text)));
        expect((jsonDecode(text) as Map)['id'], screen.id);
      }
      final contadorRequires = manifest
          .entry('exemplo/contador')!
          .candidates
          .single
          .requires;
      expect(contadorRequires.functions, {'app.brl': 1, 'max': 1});
      expect(
        utf8.decode(tree['exemplo/manifest.json']!),
        canonicalJson(manifest.toJson()),
      );
    });

    test('id com mais de um segmento vira subpasta em files', () async {
      final run = await _export([
        ScreenEntry(
          r'lib\screens\cartoes\fatura.dart',
          () => _simple('exemplo/cartoes/fatura', 'Fatura'),
        ),
      ]);
      expect(run.code, 0, reason: run.errors);
      final entry = _manifest().screens.single;
      expect(entry.source, 'lib/screens/cartoes/fatura.dart');
      expect(
        entry.candidates.single.file,
        matches(RegExp(r'^files/cartoes/fatura\.[0-9a-f]{12}\.json$')),
      );
      expect(
        File('$_out/exemplo/${entry.candidates.single.file}').existsSync(),
        isTrue,
      );
    });

    test('duas exportações seguidas geram bytes idênticos', () async {
      expect((await _export(_screens)).code, 0);
      final first = _tree(_out);
      final again = await _export(_screens);
      expect(again.code, 0);
      expect(again.output, contains('0 files written'));
      final second = _tree(_out);
      expect(second.keys, unorderedEquals(first.keys));
      for (final path in first.keys) {
        expect(second[path], first[path], reason: path);
      }
    });

    test('package ausente usa o namespace', () async {
      final code = await runExport(
        ['--out', _out],
        [ScreenEntry('lib/screens/a.dart', () => _simple('solo/a', 'A'))],
        output: StringBuffer(),
        diagnostics: StringBuffer(),
      );
      expect(code, 0);
      expect(_manifest('solo').package, 'solo');
    });

    test('tela acima de 64 KiB gera aviso e é exportada', () async {
      final run = await _export([
        ScreenEntry(
          'lib/screens/grande.dart',
          () => _simple('exemplo/grande', 'x' * (70 * 1024)),
        ),
      ]);
      expect(run.code, 0);
      expect(
        run.errors,
        contains(
          'trama: lib/screens/grande.dart (exemplo/grande): warning size',
        ),
      );
      expect(run.errors, contains('Defer'));
    });
  });

  group('--check', () {
    test('0 quando em dia', () async {
      expect((await _export(_screens)).code, 0);
      final before = _tree(_out);
      final run = await _export(_screens, ['--check']);
      expect(run.code, 0, reason: run.errors);
      expect(run.output, contains('output up to date'));
      expect(_tree(_out).keys, unorderedEquals(before.keys));
    });

    test('1 quando um arquivo muda, falta ou sobra, sem escrever', () async {
      expect((await _export(_screens)).code, 0);
      final manifest = _manifest();
      final home = manifest.entry('exemplo/home')!.candidates.single.file;
      final tarefas = manifest.entry('exemplo/tarefas')!.candidates.single.file;
      File('$_out/exemplo/$home').writeAsStringSync('{}\n');
      File('$_out/exemplo/$tarefas').deleteSync();
      File('$_out/exemplo/files/velha.000000000000.json').writeAsStringSync('');
      final before = _tree(_out);

      final run = await _export(_screens, ['--check']);
      expect(run.code, 1);
      expect(run.errors, contains('output out of date in $_out/exemplo:'));
      expect(run.errors, contains('  $home (different)'));
      expect(run.errors, contains('  $tarefas (missing)'));
      expect(
        run.errors,
        contains('  files/velha.000000000000.json (left over)'),
      );
      expect(run.errors, contains('run: trama export --out $_out'));
      expect(run.errors, isNot(contains('contador')));
      final after = _tree(_out);
      expect(after.keys, unorderedEquals(before.keys));
      expect(after['exemplo/$home'], before['exemplo/$home']);
    });

    test('1 quando a pasta não existe', () async {
      final run = await _export(_screens, ['--check']);
      expect(run.code, 1);
      expect(run.errors, contains('manifest.json (missing)'));
      expect(Directory(_out).existsSync(), isFalse);
    });
  });

  group('telas inválidas', () {
    test('erro de validação: código 2 com código e caminho', () async {
      final run = await _export([
        ScreenEntry(
          'lib/screens/mapa.dart',
          () => Screen(
            id: 'exemplo/mapa',
            build: () => const Column(
              // A component outside the catalog on purpose: the export
              // must refuse it.
              // ignore: trama_lint/component_outside_contract
              children: [Text('Mapa'), Node(ComponentSpec('exemplo.mapa'))],
            ),
          ),
        ),
      ]);
      expect(run.code, 2);
      expect(
        run.errors,
        contains(
          'trama: lib/screens/mapa.dart (exemplo/mapa): error unknown-component '
          'at root.children[1]: ',
        ),
      );
      expect(run.errors, contains('lib/catalog.dart'));
      expect(run.errors, contains('nothing was written'));
      expect(Directory(_out).existsSync(), isFalse);
    });

    test('ids duplicados', () async {
      final run = await _export([
        ScreenEntry('lib/screens/a.dart', () => _simple('exemplo/x', 'A')),
        ScreenEntry('lib/screens/b.dart', () => _simple('exemplo/x', 'B')),
      ]);
      expect(run.code, 2);
      expect(
        run.errors,
        contains(
          'trama: lib/screens/b.dart (exemplo/x): error duplicate-id: the id '
          'is also used by lib/screens/a.dart',
        ),
      );
    });

    test('id sem namespace', () async {
      final run = await _export([
        ScreenEntry('lib/screens/a.dart', () => _simple('semnamespace', 'A')),
      ]);
      expect(run.code, 2);
      expect(run.errors, contains('trama: lib/screens/a.dart: error dsl'));
      expect(run.errors, contains('"namespace/name"'));
    });

    test('dois namespaces no mesmo pacote', () async {
      final run = await _export([
        ..._screens,
        ScreenEntry('lib/screens/ofertas.dart', () => ofertas.screen),
      ]);
      expect(run.code, 2);
      expect(
        run.errors,
        contains(
          'trama: lib/screens/ofertas.dart (ofertas/destaque): error namespace: '
          'the namespace "ofertas" differs from "exemplo"',
        ),
      );
      expect(run.errors, isNot(contains('(exemplo/home): error')));
    });

    test('tela não determinística', () async {
      var count = 0;
      final run = await _export([
        ScreenEntry(
          'lib/screens/relogio.dart',
          () => Screen(
            id: 'exemplo/relogio',
            build: () =>
                Column(children: [const Text('Hora'), Text('${count++}')]),
          ),
        ),
      ]);
      expect(run.code, 2);
      expect(
        run.errors,
        contains(
          'trama: lib/screens/relogio.dart (exemplo/relogio): error '
          'non-deterministic at root.children[1].data:',
        ),
      );
      expect(run.errors, contains('DateTime.now()'));
    });

    test('erro ao obter a tela', () async {
      final run = await _export([
        ScreenEntry('lib/screens/a.dart', () => throw StateError('quebrou')),
      ]);
      expect(run.code, 2);
      expect(run.errors, contains('trama: lib/screens/a.dart: error load'));
      expect(run.errors, contains('quebrou'));
    });
  });

  group('limpeza segura', () {
    test('preserva arquivos que o manifesto não lista', () async {
      expect((await _export(_screens)).code, 0);
      File('$_out/exemplo/LEIA-ME.txt').writeAsStringSync('meu');
      File('$_out/exemplo/files/meu.json').writeAsStringSync('{}');
      File('$_out/outro.txt').writeAsStringSync('raiz');
      expect((await _export(_screens.take(2).toList())).code, 0);
      final tree = _tree(_out);
      expect(
        tree.keys,
        containsAll([
          'exemplo/LEIA-ME.txt',
          'exemplo/files/meu.json',
          'outro.txt',
        ]),
      );
      expect(tree.keys.where((path) => path.contains('tarefas')), isEmpty);
    });

    test('recusa pasta não vazia sem manifesto do trama', () async {
      Directory('$_out/exemplo').createSync(recursive: true);
      File('$_out/exemplo/main.dart').writeAsStringSync('void main() {}');
      final run = await _export(_screens);
      expect(run.code, 64);
      expect(run.errors, contains('has no trama manifest.json'));
      expect(_tree(_out).keys, ['exemplo/main.dart']);
    });

    test('recusa manifest.json que não é do trama', () async {
      Directory('$_out/exemplo').createSync(recursive: true);
      File('$_out/exemplo/manifest.json').writeAsStringSync('{"name": "x"}');
      final run = await _export(_screens);
      expect(run.code, 64);
      expect(_tree(_out).keys, ['exemplo/manifest.json']);
    });

    test('pasta existente vazia é aceita', () async {
      Directory('$_out/exemplo/files').createSync(recursive: true);
      expect((await _export(_screens)).code, 0);
    });

    test('tela alterada apaga o arquivo antigo', () async {
      var text = 'primeira';
      final entries = [
        ScreenEntry(
          'lib/screens/cartoes/fatura.dart',
          () => _simple('exemplo/cartoes/fatura', text),
        ),
      ];
      expect((await _export(entries)).code, 0);
      final old = _manifest().screens.single.candidates.single.file;
      text = 'segunda';
      final run = await _export(entries);
      expect(run.code, 0);
      expect(run.output, contains('1 removed'));
      final current = _manifest().screens.single.candidates.single.file;
      expect(current, isNot(old));
      expect(File('$_out/exemplo/$old').existsSync(), isFalse);
      expect(File('$_out/exemplo/$current').existsSync(), isTrue);
    });

    test('não apaga fora de files/ mesmo que o manifesto liste', () async {
      expect((await _export(_screens)).code, 0);
      final manifest = _manifest();
      final tampered = Manifest(
        namespace: 'exemplo',
        package: manifest.package,
        screens: [
          ...manifest.screens,
          ManifestEntry(
            id: 'exemplo/fora',
            source: 'lib/screens/fora.dart',
            candidates: [
              ManifestCandidate(
                file: '../outro.txt',
                hash: 'a' * 64,
                bytes: 1,
                requires: manifest.screens.first.candidates.first.requires,
              ),
            ],
          ),
        ],
      );
      File('$_out/exemplo/manifest.json')
          .writeAsStringSync(canonicalJson(tampered.toJson()));
      File('$_out/outro.txt').writeAsStringSync('raiz');
      expect((await _export(_screens)).code, 0);
      expect(File('$_out/outro.txt').existsSync(), isTrue);
    });
  });

  group('--previous', () {
    Future<String> previousWith(List<Map<String, Object?>> candidates) async {
      final path = '${_temp.path}/anterior.json';
      File(path).writeAsStringSync(
        canonicalJson({
          'manifest': 1,
          'namespace': 'exemplo',
          'package': 'example_screens',
          'screens': [
            {
              'id': 'exemplo/contador',
              'source': 'lib/screens/contador.dart',
              'candidates': candidates,
            },
            {
              'id': 'exemplo/sumiu',
              'source': 'lib/screens/sumiu.dart',
              'candidates': [candidates.first],
            },
          ],
        }),
      );
      return path;
    }

    Map<String, Object?> candidate(
      String hash, {
      Map<String, int> components = const {'text': 1},
    }) => {
      'file': 'files/contador.${hash.substring(0, 12)}.json',
      'hash': hash,
      'bytes': 10,
      'requires': {
        'sdui': 1,
        'expr': 1,
        'components': components,
        'actions': <String, int>{},
        'functions': <String, int>{},
      },
    };

    test('mantém o antigo de requires diferente, mesmo com o hash '
        'igual', () async {
      expect((await _export(_screens)).code, 0);
      final current = _manifest().entry('exemplo/contador')!.candidates.single;
      final sameRequires = candidate('b' * 64)
        ..['requires'] = current.requires.toJson();
      final sameHash = candidate(current.hash, components: {'box': 1});
      final older = candidate('c' * 64);
      final path = await previousWith([sameHash, sameRequires, older]);

      final run = await _export(_screens, ['--previous', path, '--keep', '5']);
      expect(run.code, 0, reason: run.errors);
      final manifest = _manifest();
      expect(manifest.entry('exemplo/sumiu'), isNull);
      final candidates = manifest.entry('exemplo/contador')!.candidates;
      expect(candidates.map((c) => c.hash), [
        current.hash,
        current.hash,
        'c' * 64,
      ]);
      expect(candidates[1].requires.components, {'box': 1});
      expect(manifest.entry('exemplo/home')!.candidates, hasLength(1));
    });

    test('--check com --previous confere o manifesto mesclado', () async {
      expect((await _export(_screens)).code, 0);
      final path = await previousWith([candidate('c' * 64)]);
      expect((await _export(_screens, ['--previous', path])).code, 0);
      final merged = await _export(_screens, ['--check', '--previous', path]);
      expect(merged.code, 0);
      expect(merged.output, contains('output up to date'));
      final alone = await _export(_screens, ['--check']);
      expect(alone.code, 1);
      expect(alone.errors, contains('manifest.json (different)'));
    });

    test('--keep limita os candidatos', () async {
      expect((await _export(_screens)).code, 0);
      final path = await previousWith([candidate('c' * 64)]);
      final run = await _export(_screens, ['--previous', path, '--keep', '1']);
      expect(run.code, 0);
      expect(_manifest().entry('exemplo/contador')!.candidates, hasLength(1));
    });

    test('arquivo ausente ou inválido é erro de uso', () async {
      final missing = await _export(_screens, [
        '--previous',
        '${_temp.path}/nao-existe.json',
      ]);
      expect(missing.code, 64);
      expect(missing.errors, contains('run without --previous'));
      final path = '${_temp.path}/ruim.json';
      File(path).writeAsStringSync('{"manifest": 9}');
      final invalid = await _export(_screens, ['--previous', path]);
      expect(invalid.code, 64);
      expect(invalid.errors, contains('is not a trama manifest'));
    });

    test('manifesto de outro namespace é erro de uso', () async {
      final path = '${_temp.path}/outro.json';
      File(path).writeAsStringSync(
        canonicalJson({
          'manifest': 1,
          'namespace': 'ofertas',
          'package': 'x',
          'screens': <Object?>[],
        }),
      );
      final run = await _export(_screens, ['--previous', path]);
      expect(run.code, 64);
      expect(run.errors, contains('another namespace'));
    });
  });

  group('compatibilidade', () {
    const oldHash =
        'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';

    /// A published manifest whose only screen is `exemplo/contador`, with
    /// a candidate that only needs `text`.
    String published() {
      final path = '${_temp.path}/publicado.json';
      File(path).writeAsStringSync(
        canonicalJson({
          'manifest': 1,
          'namespace': 'exemplo',
          'package': 'example_screens',
          'screens': [
            {
              'id': 'exemplo/contador',
              'source': 'lib/screens/contador.dart',
              'candidates': [
                {
                  'file': 'files/contador.cccccccccccc.json',
                  'hash': oldHash,
                  'bytes': 10,
                  'requires': {
                    'sdui': 1,
                    'expr': 1,
                    'components': {'text': 1},
                    'actions': <String, int>{},
                    'functions': <String, int>{},
                  },
                },
              ],
            },
          ],
        }),
      );
      return path;
    }

    /// An app version that only has `text`.
    String textOnlyApp() {
      final path = '${_temp.path}/app-1.0.json';
      File(path).writeAsStringSync(
        jsonEncode({
          'sdui': [1, 1],
          'expr': 1,
          'components': {'text': 1},
        }),
      );
      return path;
    }

    test('--keep-for guarda o candidato que a versão abre', () async {
      final run = await _export(
        [_screens.first],
        [
          '--previous',
          published(),
          '--keep-for',
          textOnlyApp(),
        ],
      );
      expect(run.code, 0, reason: run.errors);
      final candidates = _manifest().entry('exemplo/contador')!.candidates;
      expect(candidates, hasLength(2));
      expect(candidates.last.hash, oldHash);
      expect(run.output, contains('app-1.0: older #1'));
    });

    test('--check com --keep-for aceita o arquivo antigo guardado', () async {
      final flags = ['--previous', published(), '--keep-for', textOnlyApp()];
      expect((await _export([_screens.first], flags)).code, 0);
      // The older file, copied from the CDN next to the new ones.
      File('$_out/exemplo/files/contador.cccccccccccc.json')
        ..createSync(recursive: true)
        ..writeAsStringSync('{}');

      final check = await _export([_screens.first], ['--check', ...flags]);
      expect(check.code, 0, reason: check.errors);
      expect(check.output, contains('output up to date'));

      // Without the flags, the export keeps no older candidate.
      final alone = await _export([_screens.first], ['--check']);
      expect(alone.code, 1);
      expect(alone.errors, contains('contador.cccccccccccc.json (left over)'));
    });

    test('a versão de um spec sobe sem mudar a tela: a versão antiga do app '
        'segue abrindo', () async {
      Future<_Run> export(int version, [List<String> extra = const []]) async {
        final spec = ComponentSpec('exemplo.card', version: version);
        final output = StringBuffer();
        final errors = StringBuffer();
        final code = await runExport(
          ['--out', _out, ...extra],
          [
            ScreenEntry(
              'lib/screens/card.dart',
              () => Screen(id: 'exemplo/card', build: () => Node(spec)),
            ),
          ],
          catalog: TramaCatalog(components: [spec]),
          package: 'example_screens',
          output: output,
          diagnostics: errors,
        );
        return _Run(code, '$output', '$errors');
      }

      String app(int version) {
        final path = '${_temp.path}/app-$version.json';
        File(path).writeAsStringSync(
          jsonEncode({
            'sdui': [1, 1],
            'expr': 1,
            'components': {'exemplo.card': version},
          }),
        );
        return path;
      }

      expect((await export(1)).code, 0);
      final published = '${_temp.path}/publicado.json';
      File('$_out/exemplo/manifest.json').copySync(published);

      final flags = [
        '--previous',
        published,
        '--keep-for',
        '${app(1)},${app(2)}',
        '--require-compatible',
      ];
      final run = await export(2, flags);
      expect(run.code, 0, reason: run.errors);
      expect(run.errors, isNot(contains('requires-grew')));
      final candidates = _manifest().entry('exemplo/card')!.candidates;
      expect(
        [for (final c in candidates) c.requires.components],
        [
          {'exemplo.card': 2},
          {'exemplo.card': 1},
        ],
      );
      expect(candidates.first.file, candidates.last.file);
      expect((await export(2, ['--check', ...flags])).code, 0);
    });

    test('requires-grew com --capabilities: só o que uma versão perde de '
        'fato', () async {
      // An app that has everything the new contador needs.
      expect((await _export([_screens.first])).code, 0);
      final needs = _manifest()
          .entry('exemplo/contador')!
          .candidates
          .single
          .requires;
      final fullApp = '${_temp.path}/app-2.0.json';
      File(fullApp).writeAsStringSync(
        jsonEncode({
          'sdui': [1, 1],
          'expr': needs.expr,
          'components': needs.components,
          'actions': needs.actions,
          'functions': needs.functions,
        }),
      );
      Directory(_out).deleteSync(recursive: true);

      // Without app versions, the export guesses: the app that opened the
      // published candidate had only `text`.
      final guess = await _export(
        [_screens.first],
        ['--previous', published(), '--keep', '1'],
      );
      expect(guess.code, 0, reason: guess.errors);
      expect(guess.errors, contains('warning requires-grew'));
      Directory(_out).deleteSync(recursive: true);

      // With the released version, which has it all: nothing to warn.
      final known = await _export(
        [_screens.first],
        ['--previous', published(), '--keep', '1', '--capabilities', fullApp],
      );
      expect(known.code, 0, reason: known.errors);
      expect(known.errors, isNot(contains('requires-grew')));
      Directory(_out).deleteSync(recursive: true);

      // With one that lacks it: a warning that names the version.
      final lost = await _export(
        [_screens.first],
        [
          '--previous',
          published(),
          '--keep',
          '1',
          '--capabilities',
          textOnlyApp(),
        ],
      );
      expect(lost.code, 0, reason: lost.errors);
      expect(
        lost.errors,
        contains('requires-grew: app app-1.0 opened the screen'),
      );
    });

    test('--require-compatible falha com 3 e não escreve', () async {
      final run = await _export(
        [_screens.first],
        [
          '--previous',
          published(),
          '--keep',
          '1',
          '--capabilities',
          textOnlyApp(),
          '--require-compatible',
        ],
      );
      expect(run.code, 3);
      expect(
        run.errors,
        contains('app-1.0: exemplo/contador has no candidate it opens'),
      );
      expect(Directory(_out).existsSync(), isFalse);
    });

    test(
      '--require-compatible passa quando --keep-for guarda a versão',
      () async {
        final run = await _export(
          [_screens.first],
          [
            '--previous',
            published(),
            '--keep-for',
            textOnlyApp(),
            '--require-compatible',
          ],
        );
        expect(run.code, 0, reason: run.errors);
      },
    );

    test('--require-compatible aponta a tela que saiu', () async {
      final run = await _export(
        [ScreenEntry('lib/screens/home.dart', () => home.screen)],
        [
          '--previous',
          published(),
          '--keep-for',
          textOnlyApp(),
          '--require-compatible',
        ],
      );
      expect(run.code, 3);
      expect(
        run.errors,
        contains('app-1.0: exemplo/contador left the manifest'),
      );
    });

    test('combinações inválidas são erro de uso', () async {
      final app = textOnlyApp();
      for (final (args, message) in [
        (['--keep-for', app], '--keep-for needs --previous'),
        (
          ['--previous', published(), '--keep-for', app, '--keep', '2'],
          '--keep cannot be combined with --keep-for',
        ),
        (['--require-compatible'], '--require-compatible needs'),
        (
          ['--previous', published(), '--keep-for', '${_temp.path}/x.json'],
          '--keep-for ${_temp.path}/x.json does not exist',
        ),
      ]) {
        final run = await _export(_screens, args);
        expect(run.code, 64, reason: args.join(' '));
        expect(run.errors, contains(message));
      }
    });

    test('--manifest-schema e --capabilities-schema', () async {
      final run = await _export(_screens, [
        '--manifest-schema',
        '${_temp.path}/schemas/manifest.json',
        '--capabilities-schema',
        '${_temp.path}/schemas/capabilities.json',
      ]);
      expect(run.code, 0, reason: run.errors);
      final manifest = jsonDecode(
        File('${_temp.path}/schemas/manifest.json').readAsStringSync(),
      ) as Map<String, Object?>;
      final capabilities = jsonDecode(
        File('${_temp.path}/schemas/capabilities.json').readAsStringSync(),
      ) as Map<String, Object?>;
      expect(manifest['title'], 'trama manifest');
      expect(capabilities['title'], 'trama capabilities');
      expect(manifest, manifestJsonSchema());
      expect(capabilities, capabilitiesJsonSchema());
    });
  });

  group('opções', () {
    test('opção desconhecida', () async {
      final run = await _export(_screens, ['--saida']);
      expect(run.code, 64);
      expect(run.errors, contains('unknown option "--saida"'));
    });

    test('--keep inválido', () async {
      final run = await _export(_screens, ['--keep', '0']);
      expect(run.code, 64);
    });

    test('--out=valor é aceito', () async {
      final output = StringBuffer();
      final code = await runExport(
        ['--out=$_out/x'],
        _screens,
        catalog: catalogo,
        output: output,
        diagnostics: StringBuffer(),
      );
      expect(code, 0);
      expect(File('$_out/x/exemplo/manifest.json').existsSync(), isTrue);
    });

    test('--help', () async {
      final run = await _export(_screens, ['--help']);
      expect(run.code, 0);
      expect(run.output, contains('usage: trama export'));
    });

    test('sem telas', () async {
      final run = await _export(const []);
      expect(run.code, 64);
      expect(run.errors, contains('no screen'));
    });
  });
}
