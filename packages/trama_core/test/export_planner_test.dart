import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:trama/export.dart';
import 'package:trama_core/trama.dart'
    show
        Capabilities,
        Manifest,
        Protocol,
        Severity,
        TramaCatalog,
        TramaDocument,
        TramaIssue,
        TramaValidator;
import 'package:trama/widgets.dart';

import 'fixtures/author/loja/api.dart';
import 'fixtures/author/loja/descartar.dart' as descartar;
import 'fixtures/author/loja/produto.dart' as produto;
import 'fixtures/author/loja/produtos.dart' as produtos;

final _loja = [
  ScreenEntry('lib/screens/produtos.dart', () => produtos.screen),
  ScreenEntry('lib/screens/produto.dart', () => produto.screen),
  ScreenEntry('lib/screens/descartar.dart', () => descartar.screen),
];

ExportPlanner _planner({List<TramaValidator> validators = const []}) =>
    ExportPlanner(
      catalog: catalogoLoja,
      validators: validators,
      package: 'loja',
    );

Screen _texto(String id, String text) =>
    Screen(id: id, build: () => Text(text));

ScreenEntry _entry(Screen screen) =>
    ScreenEntry('lib/screens/${screen.id.split('/').last}.dart', () => screen);

final class _SemTexto implements TramaValidator {
  const _SemTexto(this.proibido, {this.severity = Severity.error});

  final String proibido;
  final Severity severity;

  @override
  List<TramaIssue> validate(TramaDocument document, TramaCatalog catalog) {
    final found = <TramaIssue>[];
    document.root.visit((node) {
      if (node.id == proibido && node.props.containsKey('data')) {
        found.add(
          TramaIssue(
            'sem-texto',
            node.location,
            'o nó "$proibido" não pode ter texto fixo',
            severity: severity,
          ),
        );
      }
    });
    return found;
  }
}

final class _Quebrado implements TramaValidator {
  const _Quebrado();

  @override
  List<TramaIssue> validate(TramaDocument document, TramaCatalog catalog) =>
      throw StateError('falhou');
}

void main() {
  group('ExportPlanner', () {
    test('plano puro: manifesto, arquivos e nenhum diagnóstico', () {
      final plan = _planner().plan(_loja);
      expect(plan.hasErrors, isFalse, reason: '${plan.diagnostics}');
      expect(plan.diagnostics, isEmpty);
      expect(plan.namespace, 'loja');
      final manifest = plan.manifest!;
      expect(manifest.package, 'loja');
      expect(manifest.screens.map((s) => s.id), [
        'loja/descartar',
        'loja/produto',
        'loja/produtos',
      ]);
      expect(manifest.entry('loja/produto')!.params.keys, ['id', 'preco']);
      expect(
        manifest.entry('loja/produtos')!.candidates.single.requires.services,
        {'loja.api': 1},
      );
      expect(plan.files.keys, hasLength(4));
      expect(plan.files.keys.last, 'manifest.json');
      for (final screen in plan.screens) {
        expect(plan.files[screen.file], screen.bytes);
        expect(screen.hash, sha256(screen.bytes));
        expect(screen.text, canonicalJson(jsonDecode(screen.text)));
      }
      expect(
        utf8.decode(plan.files['manifest.json']!),
        canonicalJson(manifest.toJson()),
      );
    });

    test('tela sai com o sdui do SDK e o expr mínimo', () {
      final guarda = Screen(
        id: 'loja/guarda',
        canPop: false,
        onPopRequest: Do.returns(true),
        build: () => const Text('x'),
      );
      final plan = _planner().plan([..._loja, _entry(guarda)]);
      expect(plan.hasErrors, isFalse, reason: '${plan.diagnostics}');
      expect(plan.screens, hasLength(4));
      for (final screen in plan.screens) {
        expect(
          (jsonDecode(screen.text) as Map)['sdui'],
          Protocol.maxVersion,
          reason: screen.id,
        );
        expect(screen.document.version, Protocol.maxVersion);
        expect(screen.requires.sdui, Protocol.maxVersion);
        expect(screen.requires.expr, 1, reason: screen.id);
        expect(screen.requires.unknown, isEmpty);
      }
    });

    test('screens: confere push entre telas do pacote', () {
      final ruim = Screen(
        id: 'loja/atalho',
        build: () => FilledButton(
          onPressed: Do.push('loja/produto', params: {'cor': 1}),
          child: const Text('x'),
        ),
      );
      final plan = _planner().plan([..._loja, _entry(ruim)]);
      final codes = {for (final d in plan.diagnostics) d.code: d};
      expect(codes['screen-missing-param']!.isError, isTrue);
      expect(codes['screen-missing-param']!.screen, 'loja/atalho');
      expect(codes['screen-unknown-param']!.severity, Severity.warning);
      expect(plan.manifest, isNull);
      expect(plan.files, isEmpty);
    });

    test(
      'screens: os params do --previous valem para telas fora do pacote',
      () {
        final previous = Manifest.parse({
          'manifest': 1,
          'namespace': 'loja',
          'package': 'loja',
          'screens': [
            {
              'id': 'loja/antiga',
              'source': 'lib/screens/antiga.dart',
              'params': {
                'codigo': {'type': 'integer', 'required': true},
              },
              'candidates': [
                {
                  'file': 'files/antiga.000000000000.json',
                  'hash': '0' * 64,
                  'bytes': 10,
                  'requires': {
                    'sdui': 1,
                    'expr': 1,
                    'components': <String, Object?>{},
                    'actions': <String, Object?>{},
                    'functions': <String, Object?>{},
                  },
                },
              ],
            },
          ],
        });
        final abre = Screen(
          id: 'loja/abre',
          build: () => FilledButton(
            onPressed: Do.push('loja/antiga', params: {'codigo': 'x'}),
            child: const Text('x'),
          ),
        );
        final plan = _planner().plan([_entry(abre)], previous: previous);
        expect(plan.errors.map((issue) => issue.code), [
          'screen-param-type',
          'unknown-screen',
        ]);
        final semPrevious = _planner().plan([_entry(abre)]);
        expect(semPrevious.diagnostics.map((issue) => issue.code), [
          'unknown-screen',
        ]);
      },
    );

    test('validadores extras: erro, aviso e exceção', () {
      final tela = Screen(
        id: 'loja/aviso',
        build: () => const Text('fixo', key: Key('titulo')),
      );
      final erro = _planner(validators: [const _SemTexto('titulo')])
          .plan([_entry(tela)]);
      expect(erro.errors.single.code, 'sem-texto');
      expect(erro.errors.single.format(), contains('error sem-texto at root'));
      expect(erro.manifest, isNull);

      final aviso = _planner(
        validators: [const _SemTexto('titulo', severity: Severity.warning)],
      ).plan([_entry(tela)]);
      expect(aviso.hasErrors, isFalse);
      expect(aviso.warnings.single.code, 'sem-texto');
      expect(aviso.manifest, isNotNull);

      final quebrado = _planner(validators: [const _Quebrado()])
          .plan([_entry(tela)]);
      expect(quebrado.errors.single.code, 'validator');
      expect(quebrado.errors.single.message, contains('_Quebrado failed'));
    });

    test('erros da DSL, de carga e de id viram diagnósticos', () {
      final plan = _planner().plan([
        ScreenEntry('lib/screens/a.dart', () => throw StateError('boom')),
        ScreenEntry(
          'lib/screens/b.dart',
          () => Screen(id: 'loja/b', build: () => Text(raw<String>('1 +'))),
        ),
        _entry(_texto('loja/c', 'c')),
        ScreenEntry('lib/screens/c2.dart', () => _texto('loja/c', 'd')),
      ]);
      expect(
        [for (final d in plan.errors) d.code],
        ['load', 'dsl', 'duplicate-id'],
      );
    });

    test('aviso de tela grande', () {
      final plan = ExportPlanner(
        base: basicCatalog,
        sizeWarning: 100,
      ).plan([_entry(_texto('loja/grande', 'x' * 200))]);
      expect(plan.warnings.single.code, 'size');
      expect(plan.manifest, isNotNull);
    });

    test('--previous de outro namespace lança ArgumentError', () {
      final outro = Manifest(namespace: 'outro', package: 'outro', screens: []);
      expect(
        () => _planner().plan(_loja, previous: outro),
        throwsArgumentError,
      );
    });
  });

  group('aviso de subárvore repetida', () {
    Widget bloco(String titulo) => Container(
      padding: const .all(16),
      decoration: const BoxDecoration(
        color: Color(0xFFEEEEEE),
        borderRadius: .circular(12),
        border: Border.all(color: Color(0xFF999999)),
      ),
      child: Column(
        children: [
          Text(titulo, style: const TextStyle(fontSize: 20, fontWeight: .bold)),
          const Text('Uma descrição longa o bastante para pesar no JSON.'),
          const Text('Mais uma linha de texto fixo que se repete.'),
        ],
      ),
    );

    test('sugere ForEach para nós repetidos, só a repetição mais externa', () {
      final tela = Screen(
        id: 'loja/repetida',
        build: () =>
            Column(children: [bloco('Igual'), bloco('Igual'), bloco('Outro')]),
      );
      final plan = _planner().plan([_entry(tela)]);
      final warning = plan.warnings.single;
      expect(warning.code, 'repeated-subtree');
      expect(warning.path, 'root.children[0]');
      expect(warning.message, contains('appears 2 times'));
      expect(warning.message, contains('root.children[1]'));
      expect(warning.message, contains('ForEach'));
      expect(plan.manifest, isNotNull);
    });

    test('ações e expressões repetidas sugerem NamedAction e DocFunction', () {
      final passos = [
        for (var i = 0; i < 6; i++)
          {
            'do': 'set',
            'path': 'contador',
            'value': {r'$': 'contador + $i * 1000000'},
          },
      ];
      final expressao = {r'$': 'a' * 320};
      final found = repeatedSubtrees({
        'actions': {'a': passos, 'b': passos},
        'root': {'x': expressao, 'y': expressao},
      });
      expect(found.map((r) => r.kind), [
        SubtreeKind.actions,
        SubtreeKind.expression,
      ]);
      expect(found.first.paths, ['actions.a', 'actions.b']);
      expect(found.first.kind.hint, contains('NamedAction'));
      expect(found.last.kind.hint, contains('DocFunction'));
    });

    test('abaixo do limite ou uma só vez não avisa', () {
      expect(
        repeatedSubtrees({
          'a': {'b': 1},
          'c': {'b': 1},
        }),
        isEmpty,
      );
      expect(repeatedSubtrees({'a': 'x' * 400}), isEmpty);
      expect(
        repeatedSubtrees({
          'a': {'b': 'x' * 400},
        }),
        isEmpty,
      );
    });
  });

  group('ExportOutput', () {
    test('grava em memória, confere e apaga o que só o anterior listava', () {
      final output = MemoryExportOutput();
      final plan = _planner().plan(_loja);
      final first = writeExport(plan, output, 'out/loja');
      expect(first.refused, isNull);
      expect(first.written, 4);
      expect(output.list(), plan.files.keys.toSet());
      expect(checkExport(plan, output).upToDate, isTrue);

      final again = writeExport(plan, output, 'out/loja');
      expect(again.written, 0);

      final mudou = _planner().plan([
        _loja.first,
        _loja[1],
        ScreenEntry(
          'lib/screens/descartar.dart',
          () => _texto('loja/descartar', 'outro'),
        ),
      ]);
      final check = checkExport(mudou, output);
      expect(check.upToDate, isFalse);
      expect(
        check.differences.where((d) => d.endsWith('(missing)')),
        hasLength(1),
      );
      expect(
        check.differences.where((d) => d.endsWith('(left over)')),
        hasLength(1),
      );
      expect(check.differences, contains('manifest.json (different)'));

      final escrito = writeExport(mudou, output, 'out/loja');
      expect(escrito.removed, hasLength(1));
      expect(escrito.written, 2);
      expect(output.list(), mudou.files.keys.toSet());
      expect(existingManifest(output)!.screens, hasLength(3));
    });

    test('recusa pasta sem manifesto ou de outro namespace', () {
      final plan = _planner().plan(_loja);
      final suja = MemoryExportOutput({'leia-me.txt': utf8.encode('x')});
      final recusa = writeExport(plan, suja, 'out/loja');
      expect(recusa.refused, contains('is not empty'));
      expect(suja.list(), {'leia-me.txt'});

      final outro = MemoryExportOutput({
        'manifest.json': utf8.encode(
          canonicalJson(
            Manifest(namespace: 'outro', package: 'x', screens: []).toJson(),
          ),
        ),
      });
      expect(
        writeExport(plan, outro, 'out/loja').refused,
        contains('namespace "outro"'),
      );
    });

    test('FileSystemOutput grava, lista, lê e apaga pastas vazias', () async {
      final temp = await Directory.systemTemp.createTemp('trama_output_');
      addTearDown(() => temp.delete(recursive: true));
      final output = FileSystemOutput(Directory('${temp.path}/loja'));
      expect(output.list(), isEmpty);
      output.write('files/a/b.json', [1, 2]);
      output.write('manifest.json', [3]);
      expect(output.list(), {'files/a/b.json', 'manifest.json'});
      expect(output.read('files/a/b.json'), [1, 2]);
      expect(output.read('nada.json'), isNull);
      output.delete('files/a/b.json');
      expect(Directory('${temp.path}/loja/files/a').existsSync(), isFalse);
      expect(Directory('${temp.path}/loja/files').existsSync(), isTrue);
    });
  });

  group('resumo', () {
    test('telas novas, alteradas, removidas, requisitos e bytes', () {
      final antes = _planner().plan([_loja[1], _loja[2]]).manifest!;
      final antiga = _planner().plan([
        _entry(_texto('loja/removida', 'x')),
      ]).manifest!;
      final base = Manifest(
        namespace: 'loja',
        package: 'loja',
        screens: [...antes.screens, ...antiga.screens],
      );
      final agora = _planner().plan([
        _loja[0],
        _loja[1],
        ScreenEntry(
          'lib/screens/descartar.dart',
          () => _texto('loja/descartar', 'mudou'),
        ),
      ]).manifest!;
      final summary = summarize(agora, base);
      expect(summary.added, ['loja/produtos']);
      expect(summary.changed, ['loja/descartar']);
      expect(summary.removed, ['loja/removida']);
      expect(summary.unchanged, 1);
      expect(summary.newRequirements, contains('component exemplo.cartao@1'));
      expect(summary.newRequirements, isNot(contains('service loja.api@1')));
      expect(
        summary.bytes,
        agora.screens.fold(0, (s, e) => s + e.candidates.first.bytes),
      );
      final lines = summary.lines();
      expect(
        lines.first,
        startsWith('trama: summary: 1 new, 1 changed, 1 removed, 1 unchanged'),
      );
      expect(lines, contains(startsWith('  + loja/produtos (')));
      expect(lines, contains(startsWith('  ~ loja/descartar (')));
      expect(lines, contains('  - loja/removida'));
      final markdown = summary.markdown();
      expect(markdown, contains('| `loja/produtos` | new |'));
      expect(markdown, contains('| `loja/removida` | removed | |'));
      expect(markdown, contains('- `component exemplo.cartao@1`'));
    });

    test('sem base, tudo é novo e não há delta', () {
      final summary = summarize(_planner().plan(_loja).manifest!, null);
      expect(summary.added, hasLength(3));
      expect(summary.hasBaseline, isFalse);
      expect(summary.lines().first, isNot(contains('(+')));
      expect(summary.newRequirements, contains('service loja.api@1'));
    });
  });

  group('compatibilidade', () {
    test('candidato por versão do app e o que falta', () {
      final manifest = _planner().plan(_loja).manifest!;
      final completo = Capabilities.of(catalogoLoja);
      final semServico = Capabilities.of(
        TramaCatalog(
          components: [...catalogoLoja.components.values],
          actions: [...catalogoLoja.actions.values],
          functions: [...catalogoLoja.functions.values],
        ),
      );
      final apps = [
        AppVersion('app-2', completo),
        AppVersion('app-1', semServico),
      ];
      final report = compatibility(manifest, apps);
      expect(report['loja/produtos']!['app-2']!.index, 0);
      expect(report['loja/produtos']!['app-1']!.opens, isFalse);
      expect(report['loja/produtos']!['app-1']!.missing, [
        'service loja.api v1',
      ]);
      expect(report['loja/descartar']!['app-1']!.opens, isTrue);
      final lines = compatibilityLines(report, apps);
      expect(lines.first, 'trama: compatibility with 2 app versions:');
      expect(
        lines,
        contains('    app-1: no candidate; missing service loja.api v1'),
      );
      expect(lines.last, contains('2 screen/app pairs have no compatible'));
    });

    test('categoria desconhecida no requires: nenhuma versão abre', () {
      final manifest = Manifest.parse({
        'manifest': 1,
        'namespace': 'loja',
        'package': 'loja',
        'screens': [
          {
            'id': 'loja/nova',
            'source': 'lib/screens/nova.dart',
            'candidates': [
              {
                'file': 'files/nova.000000000000.json',
                'hash': '0' * 64,
                'bytes': 10,
                'requires': {
                  'sdui': 1,
                  'expr': 1,
                  'components': <String, Object?>{},
                  'actions': <String, Object?>{},
                  'functions': <String, Object?>{},
                  'templates': {'loja.card': 1},
                },
              },
            ],
          },
        ],
      });
      final requires = manifest.screens.single.candidates.single.requires;
      expect(requirementLabels(requires), contains('unknown templates'));
      final apps = [AppVersion('app', Capabilities.of(catalogoLoja))];
      final cell = compatibility(manifest, apps)['loja/nova']!['app']!;
      expect(cell.opens, isFalse);
      expect(cell.missing, ['unknown requirement templates']);
    });

    test('app antigo abre o candidato anterior', () {
      final v1 = _planner().plan([_entry(_texto('loja/a', 'x'))]).manifest!;
      final v2 = _planner().plan([
        ScreenEntry(
          'lib/screens/a.dart',
          () => Screen(
            id: 'loja/a',
            build: () => FilledButton(
              // The request only makes the screen require the service.
              // ignore: trama_lint/unhandled_request_error
              onPressed: fetch(api, path: '/x'),
              child: const Text('x'),
            ),
          ),
        ),
      ], previous: v1).manifest!;
      final antigo = AppVersion(
        'antigo',
        Capabilities.of(TramaCatalog.merge([catalogoLoja])),
      );
      final semApi = AppVersion(
        'sem-api',
        Capabilities(
          components: {...antigo.capabilities.components},
          functions: {...antigo.capabilities.functions},
        ),
      );
      final report = compatibility(v2, [antigo, semApi]);
      expect(report['loja/a']!['antigo']!.index, 0);
      expect(report['loja/a']!['sem-api']!.index, 1);
      expect(
        compatibilityLines(report, [antigo, semApi]),
        contains(contains('sem-api: older #1')),
      );
    });
  });

  group('runExport', () {
    late Directory temp;
    setUp(() async {
      temp = await Directory.systemTemp.createTemp('trama_run_');
    });
    tearDown(() => temp.delete(recursive: true));

    Future<(int, String, String)> run(List<String> args) async {
      final out = StringBuffer();
      final err = StringBuffer();
      final code = await runExport(
        ['--out', '${temp.path}/out', ...args],
        _loja,
        catalog: catalogoLoja,
        validators: const [_SemTexto('nada')],
        package: 'loja',
        output: out,
        diagnostics: err,
      );
      return (code, '$out', '$err');
    }

    test('resumo no stdout, --summary em Markdown e --capabilities', () async {
      final caps = File('${temp.path}/app-1.4.json')
        ..writeAsStringSync(jsonEncode(Capabilities.of(catalogoLoja).toJson()));
      final velho = File('${temp.path}/app-1.3.json')
        ..writeAsStringSync(jsonEncode(Capabilities().toJson()));
      final (code, out, err) = await run([
        '--capabilities',
        '${caps.path},${velho.path}',
        '--summary',
        '${temp.path}/resumo.md',
      ]);
      expect(code, 0, reason: err);
      expect(out, contains('3 screens exported'));
      expect(out, contains('trama: summary: 3 new, 0 changed, 0 removed'));
      expect(out, contains('trama: compatibility with 2 app versions:'));
      expect(out, contains('app-1.4: newest'));
      expect(out, contains('app-1.3: no candidate; missing'));
      final markdown = File('${temp.path}/resumo.md').readAsStringSync();
      expect(markdown, startsWith('### trama export'));

      final (again, out2, _) = await run([]);
      expect(again, 0);
      expect(out2, contains('0 new, 0 changed, 0 removed, 3 unchanged'));

      final (check, out3, _) = await run(['--check']);
      expect(check, 0);
      expect(out3, contains('output up to date'));
    });

    test('--capabilities com o mesmo nome em pastas diferentes', () async {
      final novo = File('${temp.path}/v2/app.json')
        ..createSync(recursive: true)
        ..writeAsStringSync(jsonEncode(Capabilities.of(catalogoLoja).toJson()));
      final velho = File('${temp.path}/v1/app.json')
        ..createSync(recursive: true)
        ..writeAsStringSync(jsonEncode(Capabilities().toJson()));
      final (code, out, err) = await run([
        '--capabilities',
        '${novo.path},${velho.path}',
      ]);
      expect(code, 0, reason: err);
      expect(out, contains('trama: compatibility with 2 app versions:'));
      expect(out, contains('${temp.path}/v2/app: newest'));
      expect(out, contains('${temp.path}/v1/app: no candidate; missing'));
    });

    test('compatibility recusa duas versões com o mesmo nome', () {
      final manifest = _planner().plan([
        _entry(_texto('loja/a', 'x')),
      ]).manifest!;
      expect(
        () => compatibility(manifest, [
          AppVersion('app', Capabilities()),
          AppVersion('app', Capabilities()),
        ]),
        throwsArgumentError,
      );
    });

    test('--capabilities inválido ou ausente é erro de uso', () async {
      final ruim = File('${temp.path}/ruim.json')..writeAsStringSync('[1]');
      expect((await run(['--capabilities', ruim.path])).$1, 64);
      final (code, _, err) = await run([
        '--capabilities',
        '${temp.path}/nada.json',
      ]);
      expect(code, 64);
      expect(err, contains('does not exist'));
      expect((await run(['--capabilities='])).$1, 64);
    });
  });
}
