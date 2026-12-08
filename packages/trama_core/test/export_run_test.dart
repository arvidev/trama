import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:trama/export.dart';
import 'package:trama_core/trama.dart'
    show Manifest, ManifestCandidate, ManifestEntry;
import 'package:trama/widgets.dart';

import 'fixtures/author/catalog.dart' as fixture;
import 'fixtures/author/counter.dart' as counter;
import 'fixtures/author/home.dart' as home;
import 'fixtures/author/offers.dart' as offers;
import 'fixtures/author/tasks.dart' as tasks;

import 'package:trama_core/testing.dart' show TestModule;

import 'support/inline_screen.dart';
import 'support/spec_node.dart';

List<Screen> _screens() => [
  counter.CounterScreen(),
  home.HomeScreen(),
  tasks.TasksScreen(),
];

List<Screen> _first() => [counter.CounterScreen()];

final _declared = [
  DeclaredClass.screen(
    'lib/example/counter.dart',
    'CounterScreen',
    type: counter.CounterScreen,
  ),
  DeclaredClass.screen(
    'lib/example/home.dart',
    'HomeScreen',
    type: home.HomeScreen,
  ),
  DeclaredClass.screen(
    'lib/example/tasks.dart',
    'TasksScreen',
    type: tasks.TasksScreen,
  ),
  DeclaredClass.screen(
    'lib/offers/offers.dart',
    'OffersScreen',
    type: offers.OffersScreen,
  ),
  DeclaredClass.module('lib/example/module.dart', '_Module', type: _Module),
];

/// The module "example" whose screens come from [_screens], called by the
/// export.
final class _Module extends TramaModule {
  _Module(this._screens, {TramaCatalog? catalog})
    : catalog = catalog ?? fixture.catalog;

  final List<Screen> Function() _screens;

  @override
  String get namespace => 'example';

  @override
  final TramaCatalog catalog;

  @override
  List<Screen> get screens => _screens();
}

/// The module "offers", with [offers.OffersScreen].
final class _Offers extends TramaModule {
  @override
  String get namespace => 'offers';

  @override
  TramaCatalog get catalog => fixture.catalog;

  @override
  List<Screen> get screens => [offers.OffersScreen()];
}

final class _Run {
  _Run(this.code, this.output, this.errors);

  final int code;
  final String output;
  final String errors;
}

late Directory _temp;

String get _out => '${_temp.path}/out';

/// Exports the module "example" with [screens]; an [InlineScreen] is in
/// [inline], when given.
Future<_Run> _export(
  List<Screen> Function() screens, [
  List<String> extra = const [],
  String? inline,
]) => _exportModules([_Module(screens)], extra, inline);

/// Exports [modules]; by default the export knows where the classes the
/// modules list are (as `trama export` does), and with [declared], where
/// every class of [declared] is, listed or not.
Future<_Run> _exportModules(
  List<TramaModule> modules, [
  List<String> extra = const [],
  String? inline,
  List<DeclaredClass>? declared,
]) async {
  final output = StringBuffer();
  final errors = StringBuffer();
  final listed = <Type>{
    for (final module in modules) module.runtimeType,
    for (final module in modules)
      ...() {
        try {
          return [for (final screen in module.screens) screen.runtimeType];
        } on Object {
          return const <Type>[];
        }
      }(),
  };
  final code = await runExport(
    ['--out', _out, ...extra],
    modules,
    declared: [
      ...(declared ??
          [
            for (final item in _declared)
              if (listed.contains(item.type)) item,
          ]),
      if (inline != null)
        DeclaredClass.screen(inline, 'InlineScreen', type: InlineScreen),
    ],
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

Manifest _manifest([String namespace = 'example']) =>
    Manifest.parse(File('$_out/$namespace/manifest.json').readAsStringSync());

Screen _simple(String id, String text) =>
    InlineScreen(id: id, build: () => Text(text));

void main() {
  setUp(() async {
    _temp = await Directory.systemTemp.createTemp('trama_export_');
  });
  tearDown(() => _temp.delete(recursive: true));

  group('output', () {
    test('layout per namespace with files named by hash', () async {
      final run = await _export(_screens);
      expect(run.code, 0, reason: run.errors);
      expect(run.errors, isEmpty);
      expect(run.output, contains('3 screens exported'));

      final tree = _tree(_out);
      final files = tree.keys.toList()..sort();
      expect(files, hasLength(4));
      expect(files.last, 'example/manifest.json');
      final pattern = RegExp(
        r'^example/files/(counter|home|tasks)\.[0-9a-f]{12}\.json$',
      );
      for (final file in files.take(3)) {
        expect(file, matches(pattern));
      }

      final manifest = _manifest();
      expect(manifest.namespace, 'example');
      expect(manifest.package, 'example_screens');
      expect(manifest.screens.map((s) => s.id), [
        'example/counter',
        'example/home',
        'example/tasks',
      ]);
      for (final screen in manifest.screens) {
        final name = screen.id.split('/').last;
        expect(screen.source, 'lib/example/$name.dart');
        expect(screen.candidates, hasLength(1));
        final candidate = screen.candidates.single;
        expect(
          candidate.file,
          'files/$name.${candidate.hash.substring(0, 12)}.json',
        );
        final bytes = tree['example/${candidate.file}']!;
        expect(candidate.hash, sha256(bytes));
        expect(candidate.bytes, bytes.length);
        final text = utf8.decode(bytes);
        expect(text, canonicalJson(jsonDecode(text)));
        expect((jsonDecode(text) as Map)['id'], screen.id);
      }
      final counterRequires = manifest
          .entry('example/counter')!
          .candidates
          .single
          .requires;
      expect(counterRequires.functions, {'app.brl': 1, 'max': 1});
      expect(
        utf8.decode(tree['example/manifest.json']!),
        canonicalJson(manifest.toJson()),
      );
    });

    test(
      'an id with more than one segment becomes a subfolder in files',
      () async {
        final run = await _export(
          () => [_simple('example/cards/invoice', 'Invoice')],
          const [],
          r'lib\example\cards\invoice.dart',
        );
        expect(run.code, 0, reason: run.errors);
        final entry = _manifest().screens.single;
        expect(entry.source, 'lib/example/cards/invoice.dart');
        expect(
          entry.candidates.single.file,
          matches(RegExp(r'^files/cards/invoice\.[0-9a-f]{12}\.json$')),
        );
        expect(
          File('$_out/example/${entry.candidates.single.file}').existsSync(),
          isTrue,
        );
      },
    );

    test('two exports in a row produce identical bytes', () async {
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

    test('a missing package uses the namespace', () async {
      final code = await runExport(
        ['--out', _out],
        [
          TestModule('solo', [_simple('solo/a', 'A')]),
        ],
        output: StringBuffer(),
        diagnostics: StringBuffer(),
      );
      expect(code, 0);
      expect(_manifest('solo').package, 'solo');
    });

    test('a screen over 64 KiB warns and is exported', () async {
      final run = await _export(
        () => [_simple('example/large', 'x' * (70 * 1024))],
        const [],
        'lib/example/large.dart',
      );
      expect(run.code, 0);
      expect(
        run.errors,
        contains(
          'trama: lib/example/large.dart (example/large): warning size',
        ),
      );
      expect(run.errors, contains('Defer'));
    });
  });

  group('--check', () {
    test('0 when up to date', () async {
      expect((await _export(_screens)).code, 0);
      final before = _tree(_out);
      final run = await _export(_screens, ['--check']);
      expect(run.code, 0, reason: run.errors);
      expect(run.output, contains('output up to date'));
      expect(_tree(_out).keys, unorderedEquals(before.keys));
    });

    test(
      '1 when a file changes, is missing or is left over, without writing',
      () async {
        expect((await _export(_screens)).code, 0);
        final manifest = _manifest();
        final home = manifest.entry('example/home')!.candidates.single.file;
        final tasks = manifest.entry('example/tasks')!.candidates.single.file;
        File('$_out/example/$home').writeAsStringSync('{}\n');
        File('$_out/example/$tasks').deleteSync();
        File('$_out/example/files/stale.000000000000.json')
            .writeAsStringSync('');
        final before = _tree(_out);

        final run = await _export(_screens, ['--check']);
        expect(run.code, 1);
        expect(run.errors, contains('output out of date in $_out/example:'));
        expect(run.errors, contains('  $home (different)'));
        expect(run.errors, contains('  $tasks (missing)'));
        expect(
          run.errors,
          contains('  files/stale.000000000000.json (left over)'),
        );
        expect(run.errors, contains('run: trama export --out $_out'));
        expect(run.errors, isNot(contains('counter')));
        final after = _tree(_out);
        expect(after.keys, unorderedEquals(before.keys));
        expect(after['example/$home'], before['example/$home']);
      },
    );

    test('1 when the folder does not exist', () async {
      final run = await _export(_screens, ['--check']);
      expect(run.code, 1);
      expect(run.errors, contains('manifest.json (missing)'));
      expect(Directory(_out).existsSync(), isFalse);
    });
  });

  group('invalid screens', () {
    test('validation error: code 2 with code and path', () async {
      final run = await _export(
        () => [
          InlineScreen(
            id: 'example/map',
            build: () => const Column(
              // A component outside the catalog on purpose: the export
              // must refuse it.
              children: [Text('Map'), SpecNode(ComponentSpec('example.map'))],
            ),
          ),
        ],
        const [],
        'lib/example/map.dart',
      );
      expect(run.code, 2);
      expect(
        run.errors,
        contains(
          'trama: lib/example/map.dart (example/map): error unknown-component '
          'at root.children[1]: ',
        ),
      );
      expect(run.errors, contains('the catalog of the module'));
      expect(run.errors, contains('nothing was written'));
      expect(Directory(_out).existsSync(), isFalse);
    });

    test('duplicate ids', () async {
      final run = await _export(
        () => [_simple('example/x', 'A'), _simple('example/x', 'B')],
        const [],
        'lib/example/x.dart',
      );
      expect(run.code, 2);
      expect(
        run.errors,
        contains(
          'trama: lib/example/x.dart (example/x): error duplicate-id: the id '
          'is also used by InlineScreen (lib/example/x.dart)',
        ),
      );
    });

    test('an id without a namespace', () async {
      final run = await _export(() => [_simple('nonamespace', 'A')]);
      expect(run.code, 2);
      expect(run.errors, contains('trama: lib/example/module.dart: error dsl'));
      expect(run.errors, contains('"namespace/name"'));
    });

    test('an id outside the module namespace', () async {
      final run = await _export(
        () => [..._screens(), offers.OffersScreen()],
      );
      expect(run.code, 2);
      expect(
        run.errors,
        contains(
          'trama: lib/offers/offers.dart (offers/featured): error '
          'namespace: the id is outside the namespace "example" of _Module',
        ),
      );
      expect(run.errors, contains('"example/featured"'));
      expect(run.errors, isNot(contains('(example/home): error')));
      expect(Directory(_out).existsSync(), isFalse);
    });

    test('a non-deterministic screen', () async {
      var count = 0;
      final run = await _export(
        () => [
          InlineScreen(
            id: 'example/clock',
            build: () =>
                Column(children: [const Text('Time'), Text('${count++}')]),
          ),
        ],
        const [],
        'lib/example/clock.dart',
      );
      expect(run.code, 2);
      expect(
        run.errors,
        contains(
          'trama: lib/example/clock.dart (example/clock): error '
          'non-deterministic at root.children[1].data:',
        ),
      );
      expect(run.errors, contains('DateTime.now()'));
    });

    test('error getting the screens of the module', () async {
      final run = await _export(() => throw StateError('broke'));
      expect(run.code, 2);
      expect(
        run.errors,
        contains('trama: lib/example/module.dart: error load'),
      );
      expect(run.errors, contains('broke'));
    });

    test('a screen no module lists', () async {
      final run = await _exportModules(
        [_Module(_first)],
        const [],
        null,
        _declared,
      );
      expect(run.code, 2);
      expect(
        run.errors,
        contains(
          'trama: lib/example/home.dart: error unlisted-screen: the class '
          'HomeScreen extends Screen, but no module lists it; add '
          'HomeScreen() to the `screens` of a TramaModule',
        ),
      );
      expect(run.errors, contains('lib/example/tasks.dart'));
      expect(run.errors, contains('lib/offers/offers.dart'));
      expect(run.errors, contains('3 problems; nothing was written'));
      expect(Directory(_out).existsSync(), isFalse);
    });

    test('two modules with the same namespace', () async {
      final run = await _exportModules([
        _Module(() => [..._screens(), offers.OffersScreen()]),
        _Module(() => [_simple('example/another', 'x')]),
      ]);
      expect(run.code, 2);
      expect(run.errors, contains('error duplicate-namespace'));
      expect(run.errors, contains('the namespace "example" is used by'));
    });

    test('two modules: a folder and a manifest per namespace', () async {
      final run = await _exportModules([_Module(_screens), _Offers()]);
      expect(run.code, 0, reason: run.errors);
      expect(run.output, contains('3 screens exported to $_out/example'));
      expect(run.output, contains('1 screen exported to $_out/offers'));
      expect(_manifest().screens, hasLength(3));
      final offers = _manifest('offers');
      expect(offers.package, 'example_screens');
      expect(offers.screens.single.source, 'lib/offers/offers.dart');

      final check = await _exportModules(
        [_Module(_screens), _Offers()],
        ['--check'],
      );
      expect(check.code, 0, reason: check.errors);
      expect(check.output, contains('output up to date in $_out/offers'));
    });

    test('no module is a usage error', () async {
      final run = await _exportModules(const []);
      expect(run.code, 64);
      expect(run.errors, contains('no module found'));
    });
  });

  group('safe cleanup', () {
    test('keeps files the manifest does not list', () async {
      expect((await _export(_screens)).code, 0);
      File('$_out/example/README.txt').writeAsStringSync('mine');
      File('$_out/example/files/mine.json').writeAsStringSync('{}');
      File('$_out/other.txt').writeAsStringSync('root');
      expect((await _export(() => _screens().take(2).toList())).code, 0);
      final tree = _tree(_out);
      expect(
        tree.keys,
        containsAll([
          'example/README.txt',
          'example/files/mine.json',
          'other.txt',
        ]),
      );
      expect(tree.keys.where((path) => path.contains('tasks')), isEmpty);
    });

    test('refuses a non-empty folder without a trama manifest', () async {
      Directory('$_out/example').createSync(recursive: true);
      File('$_out/example/main.dart').writeAsStringSync('void main() {}');
      final run = await _export(_screens);
      expect(run.code, 64);
      expect(run.errors, contains('has no trama manifest.json'));
      expect(_tree(_out).keys, ['example/main.dart']);
    });

    test('refuses a manifest.json that is not from trama', () async {
      Directory('$_out/example').createSync(recursive: true);
      File('$_out/example/manifest.json').writeAsStringSync('{"name": "x"}');
      final run = await _export(_screens);
      expect(run.code, 64);
      expect(_tree(_out).keys, ['example/manifest.json']);
    });

    test('an existing empty folder is accepted', () async {
      Directory('$_out/example/files').createSync(recursive: true);
      expect((await _export(_screens)).code, 0);
    });

    test('a changed screen deletes the old file', () async {
      var text = 'first';
      List<Screen> entries() => [_simple('example/cards/invoice', text)];
      expect((await _export(entries)).code, 0);
      final old = _manifest().screens.single.candidates.single.file;
      text = 'second';
      final run = await _export(entries);
      expect(run.code, 0);
      expect(run.output, contains('1 removed'));
      final current = _manifest().screens.single.candidates.single.file;
      expect(current, isNot(old));
      expect(File('$_out/example/$old').existsSync(), isFalse);
      expect(File('$_out/example/$current').existsSync(), isTrue);
    });

    test(
      'does not delete outside files/ even if the manifest lists it',
      () async {
        expect((await _export(_screens)).code, 0);
        final manifest = _manifest();
        final tampered = Manifest(
          namespace: 'example',
          package: manifest.package,
          screens: [
            ...manifest.screens,
            ManifestEntry(
              id: 'example/outside',
              source: 'lib/example/outside.dart',
              candidates: [
                ManifestCandidate(
                  file: '../other.txt',
                  hash: 'a' * 64,
                  bytes: 1,
                  requires: manifest.screens.first.candidates.first.requires,
                ),
              ],
            ),
          ],
        );
        File('$_out/example/manifest.json')
            .writeAsStringSync(canonicalJson(tampered.toJson()));
        File('$_out/other.txt').writeAsStringSync('root');
        expect((await _export(_screens)).code, 0);
        expect(File('$_out/other.txt').existsSync(), isTrue);
      },
    );
  });

  group('--previous', () {
    Future<String> previousWith(List<Map<String, Object?>> candidates) async {
      final path = '${_temp.path}/previous.json';
      File(path).writeAsStringSync(
        canonicalJson({
          'manifest': 1,
          'namespace': 'example',
          'package': 'example_screens',
          'screens': [
            {
              'id': 'example/counter',
              'source': 'lib/example/counter.dart',
              'candidates': candidates,
            },
            {
              'id': 'example/gone',
              'source': 'lib/example/gone.dart',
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
      'file': 'files/counter.${hash.substring(0, 12)}.json',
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

    test('keeps the old one with different requires, even with the same '
        'hash', () async {
      expect((await _export(_screens)).code, 0);
      final current = _manifest().entry('example/counter')!.candidates.single;
      final sameRequires = candidate('b' * 64)
        ..['requires'] = current.requires.toJson();
      final sameHash = candidate(current.hash, components: {'box': 1});
      final older = candidate('c' * 64);
      final path = await previousWith([sameHash, sameRequires, older]);

      final run = await _export(_screens, ['--previous', path, '--keep', '5']);
      expect(run.code, 0, reason: run.errors);
      final manifest = _manifest();
      expect(manifest.entry('example/gone'), isNull);
      final candidates = manifest.entry('example/counter')!.candidates;
      expect(candidates.map((c) => c.hash), [
        current.hash,
        current.hash,
        'c' * 64,
      ]);
      expect(candidates[1].requires.components, {'box': 1});
      expect(manifest.entry('example/home')!.candidates, hasLength(1));
    });

    test('--check with --previous checks the merged manifest', () async {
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

    test('--keep limits the candidates', () async {
      expect((await _export(_screens)).code, 0);
      final path = await previousWith([candidate('c' * 64)]);
      final run = await _export(_screens, ['--previous', path, '--keep', '1']);
      expect(run.code, 0);
      expect(_manifest().entry('example/counter')!.candidates, hasLength(1));
    });

    test('a missing or invalid file is a usage error', () async {
      final missing = await _export(_screens, [
        '--previous',
        '${_temp.path}/does-not-exist.json',
      ]);
      expect(missing.code, 64);
      expect(missing.errors, contains('run without --previous'));
      final path = '${_temp.path}/bad.json';
      File(path).writeAsStringSync('{"manifest": 9}');
      final invalid = await _export(_screens, ['--previous', path]);
      expect(invalid.code, 64);
      expect(invalid.errors, contains('is not a trama manifest'));
    });

    test('a manifest from another namespace is a usage error', () async {
      final path = '${_temp.path}/other.json';
      File(path).writeAsStringSync(
        canonicalJson({
          'manifest': 1,
          'namespace': 'offers',
          'package': 'x',
          'screens': <Object?>[],
        }),
      );
      final run = await _export(_screens, ['--previous', path]);
      expect(run.code, 64);
      expect(run.errors, contains('another namespace'));
    });
  });

  group('compatibility', () {
    const oldHash =
        'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';

    /// A published manifest whose only screen is `example/counter`, with
    /// a candidate that only needs `text`.
    String published() {
      final path = '${_temp.path}/published.json';
      File(path).writeAsStringSync(
        canonicalJson({
          'manifest': 1,
          'namespace': 'example',
          'package': 'example_screens',
          'screens': [
            {
              'id': 'example/counter',
              'source': 'lib/example/counter.dart',
              'candidates': [
                {
                  'file': 'files/counter.cccccccccccc.json',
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

    test('--keep-for keeps the candidate the version opens', () async {
      final run = await _export(
        _first,
        [
          '--previous',
          published(),
          '--keep-for',
          textOnlyApp(),
        ],
      );
      expect(run.code, 0, reason: run.errors);
      final candidates = _manifest().entry('example/counter')!.candidates;
      expect(candidates, hasLength(2));
      expect(candidates.last.hash, oldHash);
      expect(run.output, contains('app-1.0: older #1'));
    });

    test('--check with --keep-for accepts the kept old file', () async {
      final flags = ['--previous', published(), '--keep-for', textOnlyApp()];
      expect((await _export(_first, flags)).code, 0);
      // The older file, copied from the CDN next to the new ones.
      File('$_out/example/files/counter.cccccccccccc.json')
        ..createSync(recursive: true)
        ..writeAsStringSync('{}');

      final check = await _export(_first, ['--check', ...flags]);
      expect(check.code, 0, reason: check.errors);
      expect(check.output, contains('output up to date'));

      // Without the flags, the export keeps no older candidate.
      final alone = await _export(_first, ['--check']);
      expect(alone.code, 1);
      expect(alone.errors, contains('counter.cccccccccccc.json (left over)'));
    });

    test('a spec version goes up without changing the screen: the old app '
        'version keeps opening it', () async {
      Future<_Run> export(int version, [List<String> extra = const []]) async {
        final spec = ComponentSpec('example.card', version: version);
        final output = StringBuffer();
        final errors = StringBuffer();
        final code = await runExport(
          ['--out', _out, ...extra],
          [
            TestModule('example', [
              InlineScreen(id: 'example/card', build: () => SpecNode(spec)),
            ], catalog: TramaCatalog(components: [spec])),
          ],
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
            'components': {'example.card': version},
          }),
        );
        return path;
      }

      expect((await export(1)).code, 0);
      final published = '${_temp.path}/published.json';
      File('$_out/example/manifest.json').copySync(published);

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
      final candidates = _manifest().entry('example/card')!.candidates;
      expect(
        [for (final c in candidates) c.requires.components],
        [
          {'example.card': 2},
          {'example.card': 1},
        ],
      );
      expect(candidates.first.file, candidates.last.file);
      expect((await export(2, ['--check', ...flags])).code, 0);
    });

    test('requires-grew with --capabilities: only what a version actually '
        'loses', () async {
      // An app that has everything the new counter needs.
      expect((await _export(_first)).code, 0);
      final needs = _manifest()
          .entry('example/counter')!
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
        _first,
        ['--previous', published(), '--keep', '1'],
      );
      expect(guess.code, 0, reason: guess.errors);
      expect(guess.errors, contains('warning requires-grew'));
      Directory(_out).deleteSync(recursive: true);

      // With the released version, which has it all: nothing to warn.
      final known = await _export(
        _first,
        ['--previous', published(), '--keep', '1', '--capabilities', fullApp],
      );
      expect(known.code, 0, reason: known.errors);
      expect(known.errors, isNot(contains('requires-grew')));
      Directory(_out).deleteSync(recursive: true);

      // With one that lacks it: a warning that names the version.
      final lost = await _export(
        _first,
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

    test('--require-compatible fails with 3 and writes nothing', () async {
      final run = await _export(
        _first,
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
        contains('app-1.0: example/counter has no candidate it opens'),
      );
      expect(Directory(_out).existsSync(), isFalse);
    });

    test(
      '--require-compatible passes when --keep-for keeps the version',
      () async {
        final run = await _export(
          _first,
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

    test('--require-compatible points at the screen that left', () async {
      final run = await _export(
        () => [home.HomeScreen()],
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
        contains('app-1.0: example/counter left the manifest'),
      );
    });

    test('invalid combinations are a usage error', () async {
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

  group('options', () {
    test('unknown option', () async {
      final run = await _export(_screens, ['--bogus']);
      expect(run.code, 64);
      expect(run.errors, contains('unknown option "--bogus"'));
    });

    test('invalid --keep', () async {
      final run = await _export(_screens, ['--keep', '0']);
      expect(run.code, 64);
    });

    test('--out=value is accepted', () async {
      final output = StringBuffer();
      final code = await runExport(
        ['--out=$_out/x'],
        [_Module(_screens)],
        output: output,
        diagnostics: StringBuffer(),
      );
      expect(code, 0);
      expect(File('$_out/x/example/manifest.json').existsSync(), isTrue);
    });

    test('--help', () async {
      final run = await _export(_screens, ['--help']);
      expect(run.code, 0);
      expect(run.output, contains('usage: trama export'));
    });

    test('a module without screens', () async {
      final run = await _export(() => const []);
      expect(run.code, 2);
      expect(run.errors, contains('error no-screens'));
    });
  });
}
