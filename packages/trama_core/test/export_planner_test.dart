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

import 'fixtures/author/shop/api.dart';
import 'fixtures/author/shop/discard.dart' as discard;
import 'fixtures/author/shop/product.dart' as product;
import 'fixtures/author/shop/products.dart' as products;

import 'package:trama_core/testing.dart' show TestModule;

import 'support/inline_screen.dart';

List<Screen> _storeScreens() => [
  products.ProductsScreen(),
  product.ProductScreen(),
  discard.DiscardScreen(),
];

final _declared = [
  DeclaredClass.screen(
    'lib/shop/products.dart',
    'ProductsScreen',
    type: products.ProductsScreen,
  ),
  DeclaredClass.screen(
    'lib/shop/product.dart',
    'ProductScreen',
    type: product.ProductScreen,
  ),
  DeclaredClass.screen(
    'lib/shop/discard.dart',
    'DiscardScreen',
    type: discard.DiscardScreen,
  ),
  DeclaredClass.module('lib/shop/module.dart', '_Module', type: _Module),
];

/// A module of "shop" whose screens come from [screens], called by the
/// export: what it throws becomes a diagnostic of the module.
final class _Module extends TramaModule {
  _Module(this._screens, {this.validators = const []});

  final List<Screen> Function() _screens;

  @override
  String get namespace => 'shop';

  @override
  final List<TramaValidator> validators;

  @override
  TramaCatalog get catalog => shopCatalog;

  @override
  List<Screen> get screens => _screens();
}

ExportPlanner _planner(
  List<Screen> screens, {
  List<TramaValidator> validators = const [],
}) => ExportPlanner(
  _Module(() => screens, validators: validators),
  declared: _declared,
  package: 'shop',
);

Screen _textScreen(String id, String text) =>
    InlineScreen(id: id, build: () => Text(text));

final class _NoText implements TramaValidator {
  const _NoText(this.forbidden, {this.severity = Severity.error});

  final String forbidden;
  final Severity severity;

  @override
  List<TramaIssue> validate(TramaDocument document, TramaCatalog catalog) {
    final found = <TramaIssue>[];
    document.root.visit((node) {
      if (node.id == forbidden && node.props.containsKey('data')) {
        found.add(
          TramaIssue(
            'no-text',
            node.location,
            'node "$forbidden" must not have fixed text',
            severity: severity,
          ),
        );
      }
    });
    return found;
  }
}

final class _Broken implements TramaValidator {
  const _Broken();

  @override
  List<TramaIssue> validate(TramaDocument document, TramaCatalog catalog) =>
      throw StateError('failed');
}

void main() {
  group('ExportPlanner', () {
    test('pure plan: manifest, files and no diagnostics', () {
      final plan = _planner(_storeScreens()).plan();
      expect(plan.hasErrors, isFalse, reason: '${plan.diagnostics}');
      expect(plan.diagnostics, isEmpty);
      expect(plan.namespace, 'shop');
      final manifest = plan.manifest!;
      expect(manifest.package, 'shop');
      expect(manifest.screens.map((s) => s.id), [
        'shop/discard',
        'shop/product',
        'shop/products',
      ]);
      expect(manifest.entry('shop/product')!.params.keys, ['id', 'price']);
      expect(
        manifest.entry('shop/products')!.candidates.single.requires.services,
        {'shop.api': 1},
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

    test('screen exports with the SDK sdui and the minimal expr', () {
      final guard = InlineScreen(
        id: 'shop/guard',
        canPop: const .literal(false),
        onPopRequest: Do.returns(const .literal(true)),
        build: () => const Text('x'),
      );
      final plan = _planner([..._storeScreens(), guard]).plan();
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

    test('screens: checks push between screens of the package', () {
      final bad = InlineScreen(
        id: 'shop/shortcut',
        build: () => FilledButton(
          onPressed: Do.push(
            const .id('shop/product'),
            params: {'color': const .literal(1)},
          ),
          child: const Text('x'),
        ),
      );
      final plan = _planner([..._storeScreens(), bad]).plan();
      final codes = {for (final d in plan.diagnostics) d.code: d};
      expect(codes['screen-missing-param']!.isError, isTrue);
      expect(codes['screen-missing-param']!.screen, 'shop/shortcut');
      expect(codes['screen-unknown-param']!.severity, Severity.warning);
      expect(plan.manifest, isNull);
      expect(plan.files, isEmpty);
    });

    test(
      'screens: the --previous params apply to screens outside the package',
      () {
        final previous = Manifest.parse({
          'manifest': 1,
          'namespace': 'shop',
          'package': 'shop',
          'screens': [
            {
              'id': 'shop/old',
              'source': 'lib/old.dart',
              'params': {
                'code': {'type': 'integer', 'required': true},
              },
              'candidates': [
                {
                  'file': 'files/old.000000000000.json',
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
        final opens = InlineScreen(
          id: 'shop/opens',
          build: () => FilledButton(
            onPressed: Do.push(
              const .id('shop/old'),
              params: {'code': const .literal('x')},
            ),
            child: const Text('x'),
          ),
        );
        final plan = _planner([opens]).plan(previous: previous);
        expect(plan.errors.map((issue) => issue.code), [
          'screen-param-type',
          'unknown-screen',
        ]);
        final withoutPrevious = _planner([opens]).plan();
        expect(withoutPrevious.diagnostics.map((issue) => issue.code), [
          'unknown-screen',
        ]);
      },
    );

    test('extra validators: error, warning and exception', () {
      final screen = InlineScreen(
        id: 'shop/warning',
        build: () => const Text('fixed', key: Key('title')),
      );
      final errorPlan = _planner(
        [
          screen,
        ],
        validators: [const _NoText('title')],
      ).plan();
      expect(errorPlan.errors.single.code, 'no-text');
      expect(
        errorPlan.errors.single.format(),
        contains('error no-text at root'),
      );
      expect(errorPlan.manifest, isNull);

      final warningPlan = _planner(
        [screen],
        validators: [const _NoText('title', severity: Severity.warning)],
      ).plan();
      expect(warningPlan.hasErrors, isFalse);
      expect(warningPlan.warnings.single.code, 'no-text');
      expect(warningPlan.manifest, isNotNull);

      final brokenPlan = _planner(
        [
          screen,
        ],
        validators: [const _Broken()],
      ).plan();
      expect(brokenPlan.errors.single.code, 'validator');
      expect(brokenPlan.errors.single.message, contains('_Broken failed'));
    });

    test('DSL and id errors become diagnostics', () {
      final plan = _planner([
        InlineScreen(
          id: 'shop/b',
          build: () => Text(raw<String>('1 +').asText),
        ),
        _textScreen('shop/c', 'c'),
        _textScreen('shop/c', 'd'),
      ]).plan();
      expect(
        [for (final d in plan.errors) d.code],
        ['dsl', 'duplicate-id'],
      );
      expect(plan.errors.last.message, contains('also used by InlineScreen'));
    });

    test('a module that throws becomes a diagnostic of the module file', () {
      final load = ExportPlanner(
        _Module(() => throw StateError('boom')),
        declared: _declared,
      ).plan();
      expect(load.errors.single.code, 'load');
      expect(load.errors.single.source, 'lib/shop/module.dart');
      expect(load.errors.single.message, contains('_Module'));
      expect(load.namespace, 'shop');
      expect(load.manifest, isNull);

      final id = ExportPlanner(
        _Module(() => [_textScreen('Shop/x', 'x')]),
        declared: _declared,
      ).plan();
      expect(id.errors.single.code, 'dsl');
      expect(id.errors.single.message, contains('invalid screen id'));
    });

    test('id outside the namespace, invalid namespace and empty module', () {
      final outside = _planner([
        ..._storeScreens(),
        _textScreen('other/x', 'x'),
      ]).plan();
      expect(outside.errors.single.code, 'namespace');
      expect(outside.errors.single.screen, 'other/x');
      expect(outside.errors.single.message, contains('"shop/x"'));
      expect(outside.errors.single.message, contains('namespace "other"'));

      final invalid = ExportPlanner(
        TestModule('Shop', [_textScreen('a/b', 'x')]),
      ).plan();
      expect(invalid.errors.single.code, 'namespace');
      expect(invalid.errors.single.source, 'TestModule');

      final empty = ExportPlanner(TestModule('shop', [])).plan();
      expect(empty.errors.single.code, 'no-screens');
      expect(empty.namespace, 'shop');
    });

    test('source: the file of the declared class, or the class name', () {
      final plan = _planner([
        ..._storeScreens(),
        _textScreen('shop/loose', 'x'),
      ]).plan();
      expect(
        {for (final s in plan.screens) s.id: s.source},
        {
          'shop/products': 'lib/shop/products.dart',
          'shop/product': 'lib/shop/product.dart',
          'shop/discard': 'lib/shop/discard.dart',
          'shop/loose': 'InlineScreen',
        },
      );
      expect(plan.screenTypes, [
        products.ProductsScreen,
        product.ProductScreen,
        discard.DiscardScreen,
        InlineScreen,
      ]);
    });

    test('unlistedScreens points at the screens no module lists', () {
      final plan = _planner([product.ProductScreen()]).plan();
      final loose = unlistedScreens(
        [
          ..._declared,
          DeclaredClass.screen('lib/private.dart', '_Private'),
          DeclaredClass.screen('lib/inline.dart', 'InlineScreen'),
        ],
        [plan],
      );
      expect(
        [for (final d in loose) d.source],
        [
          'lib/shop/products.dart',
          'lib/shop/discard.dart',
          'lib/private.dart',
          'lib/inline.dart',
        ],
      );
      expect(loose.first.code, 'unlisted-screen');
      expect(loose.first.message, contains('ProductsScreen()'));
      final all = unlistedScreens(_declared, [
        _planner(_storeScreens()).plan(),
      ]);
      expect(all, isEmpty);
    });

    test('warning for a large screen', () {
      final plan = ExportPlanner(
        TestModule('shop', [_textScreen('shop/large', 'x' * 200)]),
        base: basicCatalog,
        sizeWarning: 100,
      ).plan();
      expect(plan.warnings.single.code, 'size');
      expect(plan.manifest, isNotNull);
    });

    test('--previous from another namespace throws ArgumentError', () {
      final other = Manifest(namespace: 'other', package: 'other', screens: []);
      expect(
        () => _planner(_storeScreens()).plan(previous: other),
        throwsArgumentError,
      );
    });
  });

  group('repeated subtree warning', () {
    Widget block(String title) => Container(
      padding: const .all(16),
      decoration: const BoxDecoration(
        color: Color(0xFFEEEEEE),
        borderRadius: .circular(12),
        border: Border.all(color: Color(0xFF999999)),
      ),
      child: Column(
        children: [
          Text(title, style: const TextStyle(fontSize: 20, fontWeight: .bold)),
          const Text('A description long enough to weigh on the JSON.'),
          const Text('Another line of fixed text that repeats.'),
        ],
      ),
    );

    test(
      'suggests ForEach for repeated nodes, only the outermost repetition',
      () {
        final screen = InlineScreen(
          id: 'shop/repeated',
          build: () =>
              Column(children: [block('Same'), block('Same'), block('Other')]),
        );
        final plan = _planner([screen]).plan();
        final warning = plan.warnings.single;
        expect(warning.code, 'repeated-subtree');
        expect(warning.path, 'root.children[0]');
        expect(warning.message, contains('appears 2 times'));
        expect(warning.message, contains('root.children[1]'));
        expect(warning.message, contains('ForEach'));
        expect(plan.manifest, isNotNull);
      },
    );

    test(
      'repeated actions and expressions suggest NamedAction and DocFunction',
      () {
        final steps = [
          for (var i = 0; i < 6; i++)
            {
              'do': 'set',
              'path': 'counter',
              'value': {r'$': 'counter + $i * 1000000'},
            },
        ];
        final expression = {r'$': 'a' * 320};
        final found = repeatedSubtrees({
          'actions': {'a': steps, 'b': steps},
          'root': {'x': expression, 'y': expression},
        });
        expect(found.map((r) => r.kind), [
          SubtreeKind.actions,
          SubtreeKind.expression,
        ]);
        expect(found.first.paths, ['actions.a', 'actions.b']);
        expect(found.first.kind.hint, contains('NamedAction'));
        expect(found.last.kind.hint, contains('DocFunction'));
      },
    );

    test('below the limit or only once does not warn', () {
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
    test(
      'writes to memory, checks and deletes what only the previous one listed',
      () {
        final output = MemoryExportOutput();
        final plan = _planner(_storeScreens()).plan();
        final first = writeExport(plan, output, 'out/shop');
        expect(first.refused, isNull);
        expect(first.written, 4);
        expect(output.list(), plan.files.keys.toSet());
        expect(checkExport(plan, output).upToDate, isTrue);

        final again = writeExport(plan, output, 'out/shop');
        expect(again.written, 0);

        final changedPlan = _planner([
          _storeScreens()[0],
          _storeScreens()[1],
          _textScreen('shop/discard', 'other'),
        ]).plan();
        final check = checkExport(changedPlan, output);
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

        final result = writeExport(changedPlan, output, 'out/shop');
        expect(result.removed, hasLength(1));
        expect(result.written, 2);
        expect(output.list(), changedPlan.files.keys.toSet());
        expect(existingManifest(output)!.screens, hasLength(3));
      },
    );

    test('refuses a folder without a manifest or from another namespace', () {
      final plan = _planner(_storeScreens()).plan();
      final dirty = MemoryExportOutput({'readme.txt': utf8.encode('x')});
      final refusal = writeExport(plan, dirty, 'out/shop');
      expect(refusal.refused, contains('is not empty'));
      expect(dirty.list(), {'readme.txt'});

      final other = MemoryExportOutput({
        'manifest.json': utf8.encode(
          canonicalJson(
            Manifest(namespace: 'other', package: 'x', screens: []).toJson(),
          ),
        ),
      });
      expect(
        writeExport(plan, other, 'out/shop').refused,
        contains('namespace "other"'),
      );
    });

    test(
      'FileSystemOutput writes, lists, reads and deletes empty folders',
      () async {
        final temp = await Directory.systemTemp.createTemp('trama_output_');
        addTearDown(() => temp.delete(recursive: true));
        final output = FileSystemOutput(Directory('${temp.path}/shop'));
        expect(output.list(), isEmpty);
        output.write('files/a/b.json', [1, 2]);
        output.write('manifest.json', [3]);
        expect(output.list(), {'files/a/b.json', 'manifest.json'});
        expect(output.read('files/a/b.json'), [1, 2]);
        expect(output.read('none.json'), isNull);
        output.delete('files/a/b.json');
        expect(Directory('${temp.path}/shop/files/a').existsSync(), isFalse);
        expect(Directory('${temp.path}/shop/files').existsSync(), isTrue);
      },
    );
  });

  group('summary', () {
    test('new, changed and removed screens, requirements and bytes', () {
      final before = _planner([_storeScreens()[1], _storeScreens()[2]])
          .plan()
          .manifest!;
      final old = _planner([
        _textScreen('shop/removed', 'x'),
      ]).plan().manifest!;
      final base = Manifest(
        namespace: 'shop',
        package: 'shop',
        screens: [...before.screens, ...old.screens],
      );
      final now = _planner([
        _storeScreens()[0],
        _storeScreens()[1],
        _textScreen('shop/discard', 'changed'),
      ]).plan().manifest!;
      final summary = summarize(now, base);
      expect(summary.added, ['shop/products']);
      expect(summary.changed, ['shop/discard']);
      expect(summary.removed, ['shop/removed']);
      expect(summary.unchanged, 1);
      expect(summary.newRequirements, contains('component example.card@1'));
      expect(summary.newRequirements, isNot(contains('service shop.api@1')));
      expect(
        summary.bytes,
        now.screens.fold(0, (s, e) => s + e.candidates.first.bytes),
      );
      final lines = summary.lines();
      expect(
        lines.first,
        startsWith('trama: summary: 1 new, 1 changed, 1 removed, 1 unchanged'),
      );
      expect(lines, contains(startsWith('  + shop/products (')));
      expect(lines, contains(startsWith('  ~ shop/discard (')));
      expect(lines, contains('  - shop/removed'));
      final markdown = summary.markdown();
      expect(markdown, contains('| `shop/products` | new |'));
      expect(markdown, contains('| `shop/removed` | removed | |'));
      expect(markdown, contains('- `component example.card@1`'));
    });

    test('without a base, everything is new and there is no delta', () {
      final summary = summarize(
        _planner(_storeScreens()).plan().manifest!,
        null,
      );
      expect(summary.added, hasLength(3));
      expect(summary.hasBaseline, isFalse);
      expect(summary.lines().first, isNot(contains('(+')));
      expect(summary.newRequirements, contains('service shop.api@1'));
    });
  });

  group('compatibility', () {
    test('candidate per app version and what is missing', () {
      final manifest = _planner(_storeScreens()).plan().manifest!;
      final full = Capabilities.of(shopCatalog);
      final withoutService = Capabilities.of(
        TramaCatalog(
          components: [...shopCatalog.components.values],
          actions: [...shopCatalog.actions.values],
          functions: [...shopCatalog.functions.values],
        ),
      );
      final apps = [
        AppVersion('app-2', full),
        AppVersion('app-1', withoutService),
      ];
      final report = compatibility(manifest, apps);
      expect(report['shop/products']!['app-2']!.index, 0);
      expect(report['shop/products']!['app-1']!.opens, isFalse);
      expect(report['shop/products']!['app-1']!.missing, [
        'service shop.api v1',
      ]);
      expect(report['shop/discard']!['app-1']!.opens, isTrue);
      final lines = compatibilityLines(report, apps);
      expect(lines.first, 'trama: compatibility with 2 app versions:');
      expect(
        lines,
        contains('    app-1: no candidate; missing service shop.api v1'),
      );
      expect(lines.last, contains('2 screen/app pairs have no compatible'));
    });

    test('unknown category in requires: no version opens', () {
      final manifest = Manifest.parse({
        'manifest': 1,
        'namespace': 'shop',
        'package': 'shop',
        'screens': [
          {
            'id': 'shop/new',
            'source': 'lib/new.dart',
            'candidates': [
              {
                'file': 'files/new.000000000000.json',
                'hash': '0' * 64,
                'bytes': 10,
                'requires': {
                  'sdui': 1,
                  'expr': 1,
                  'components': <String, Object?>{},
                  'actions': <String, Object?>{},
                  'functions': <String, Object?>{},
                  'templates': {'shop.card': 1},
                },
              },
            ],
          },
        ],
      });
      final requires = manifest.screens.single.candidates.single.requires;
      expect(requirementLabels(requires), contains('unknown templates'));
      final apps = [AppVersion('app', Capabilities.of(shopCatalog))];
      final cell = compatibility(manifest, apps)['shop/new']!['app']!;
      expect(cell.opens, isFalse);
      expect(cell.missing, ['unknown requirement templates']);
    });

    test('an old app opens the previous candidate', () {
      final v1 = _planner([_textScreen('shop/a', 'x')]).plan().manifest!;
      final v2 = _planner([
        InlineScreen(
          id: 'shop/a',
          build: () => FilledButton(
            // The request only makes the screen require the service.
            // ignore: trama_lint/unhandled_request_error
            onPressed: fetch(api, path: '/x'),
            child: const Text('x'),
          ),
        ),
      ]).plan(previous: v1).manifest!;
      final oldApp = AppVersion(
        'old-app',
        Capabilities.of(TramaCatalog.merge([shopCatalog])),
      );
      final withoutApi = AppVersion(
        'no-api',
        Capabilities(
          components: {...oldApp.capabilities.components},
          functions: {...oldApp.capabilities.functions},
        ),
      );
      final report = compatibility(v2, [oldApp, withoutApi]);
      expect(report['shop/a']!['old-app']!.index, 0);
      expect(report['shop/a']!['no-api']!.index, 1);
      expect(
        compatibilityLines(report, [oldApp, withoutApi]),
        contains(contains('no-api: older #1')),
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
        [
          _Module(_storeScreens, validators: const [_NoText('nothing')]),
        ],
        package: 'shop',
        output: out,
        diagnostics: err,
      );
      return (code, '$out', '$err');
    }

    test(
      'summary on stdout, --summary in Markdown and --capabilities',
      () async {
        final caps = File('${temp.path}/app-1.4.json')
          ..writeAsStringSync(
            jsonEncode(Capabilities.of(shopCatalog).toJson()),
          );
        final stale = File('${temp.path}/app-1.3.json')
          ..writeAsStringSync(jsonEncode(Capabilities().toJson()));
        final (code, out, err) = await run([
          '--capabilities',
          '${caps.path},${stale.path}',
          '--summary',
          '${temp.path}/summary.md',
        ]);
        expect(code, 0, reason: err);
        expect(out, contains('3 screens exported'));
        expect(out, contains('trama: summary: 3 new, 0 changed, 0 removed'));
        expect(out, contains('trama: compatibility with 2 app versions:'));
        expect(out, contains('app-1.4: newest'));
        expect(out, contains('app-1.3: no candidate; missing'));
        final markdown = File('${temp.path}/summary.md').readAsStringSync();
        expect(markdown, startsWith('### trama export'));

        final (again, out2, _) = await run([]);
        expect(again, 0);
        expect(out2, contains('0 new, 0 changed, 0 removed, 3 unchanged'));

        final (check, out3, _) = await run(['--check']);
        expect(check, 0);
        expect(out3, contains('output up to date'));
      },
    );

    test('--capabilities with the same name in different folders', () async {
      final fresh = File('${temp.path}/v2/app.json')
        ..createSync(recursive: true)
        ..writeAsStringSync(jsonEncode(Capabilities.of(shopCatalog).toJson()));
      final stale = File('${temp.path}/v1/app.json')
        ..createSync(recursive: true)
        ..writeAsStringSync(jsonEncode(Capabilities().toJson()));
      final (code, out, err) = await run([
        '--capabilities',
        '${fresh.path},${stale.path}',
      ]);
      expect(code, 0, reason: err);
      expect(out, contains('trama: compatibility with 2 app versions:'));
      expect(out, contains('${temp.path}/v2/app: newest'));
      expect(out, contains('${temp.path}/v1/app: no candidate; missing'));
    });

    test('compatibility refuses two versions with the same name', () {
      final manifest = _planner([_textScreen('shop/a', 'x')]).plan().manifest!;
      expect(
        () => compatibility(manifest, [
          AppVersion('app', Capabilities()),
          AppVersion('app', Capabilities()),
        ]),
        throwsArgumentError,
      );
    });

    test('--capabilities invalid or missing is a usage error', () async {
      final bad = File('${temp.path}/bad.json')..writeAsStringSync('[1]');
      expect((await run(['--capabilities', bad.path])).$1, 64);
      final (code, _, err) = await run([
        '--capabilities',
        '${temp.path}/none.json',
      ]);
      expect(code, 64);
      expect(err, contains('does not exist'));
      expect((await run(['--capabilities='])).$1, 64);
    });
  });
}
