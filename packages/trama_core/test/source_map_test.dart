import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:trama/export.dart';
import 'package:trama_core/trama.dart'
    show TramaFormatException, TramaSourceLocation, TramaSourceMap;

// The fixture is a screens package of its own, with its module in lib/.
// ignore: avoid_relative_lib_imports
import 'fixtures/source_map/lib/counter/counter_screen.dart';
// ignore: avoid_relative_lib_imports
import 'fixtures/source_map/lib/map_module.dart';

const _root = 'test/fixtures/source_map';
const _screen = 'lib/counter/counter_screen.dart';
const _helpers = 'lib/counter/helpers.dart';

/// The line of [file] that has the comment `// @<marker>`.
int _line(String file, String marker) =>
    File(
      '$_root/$file',
    ).readAsLinesSync().indexWhere((line) => line.contains('// @$marker')) +
    1;

ExportPlan _plan({bool sourceMaps = true}) =>
    ExportPlanner(
      MapModule(),
      base: basicCatalog,
      declared: [
        DeclaredClass.module(
          'lib/map_module.dart',
          'MapModule',
          type: MapModule,
        ),
        DeclaredClass.screen(_screen, 'CounterScreen', type: CounterScreen),
      ],
      package: 'map_screens',
    ).plan(
      sourceMaps: sourceMaps,
      root: Directory(_root).absolute.path,
      readSource: (file) => File('$_root/$file').readAsBytesSync(),
    );

TramaSourceMap _map(ExportPlan plan) {
  final screen = plan.screens.single;
  return TramaSourceMap.parse(utf8.decode(plan.files[screen.mapFile]!));
}

void main() {
  group('the export', () {
    test('writes the map next to the screen, with the place of each step', () {
      final plan = _plan();
      expect(plan.hasErrors, isFalse, reason: '${plan.errors}');
      final screen = plan.screens.single;
      expect(screen.mapFile, screen.file.replaceFirst('.json', '.map.json'));
      expect(plan.files.keys, containsAll([screen.file, screen.mapFile]));

      final map = _map(plan);
      expect(map.screen, 'map/counter');
      expect(map.hash, screen.hash);
      expect(map.package, 'map_screens');
      int line(String marker) => _line(_screen, marker);
      expect(map.stepAt('on.init[0]')!.line, line('init'));
      expect(map.stepAt('actions.bump[0]')!.line, line('bump'));
      expect(map.stepAt('root.children[1].on.pressed[0]')!.line, line('plus'));
      expect(map.stepAt('root.children[1].on.pressed[1]')!.line, line('plus'));
      // A step written by a helper: the helper first, then its caller.
      expect(map.step('root.children[2].on.pressed[0]'), [
        isA<TramaSourceLocation>()
            .having((place) => place.file, 'file', _helpers)
            .having((place) => place.line, 'line', _line(_helpers, 'reset')),
        isA<TramaSourceLocation>()
            .having((place) => place.file, 'file', _screen)
            .having((place) => place.line, 'line', line('call-reset')),
      ]);
      expect(map.node('plus').first.line, line('plus'));
      expect(map.node('reset').first.file, _helpers);
      // The screen is where its class calls super(id).
      expect(map.screenSource!.file, _screen);
      expect(map.screenSource!.line, line('screen'));
      expect(plan.manifest!.entry('map/counter')!.source, _screen);
      // The module that created the screen is the next place of its stack.
      expect(
        map.sourceHash.keys,
        unorderedEquals([_screen, _helpers, 'lib/map_module.dart']),
      );
      expect(
        map.sourceHash[_screen],
        sha256(File('$_root/$_screen').readAsBytesSync()),
      );
      // Paths, lines and columns only: no source code.
      final text = utf8.decode(plan.files[screen.mapFile]!);
      expect(text, isNot(contains('Do.set')));
    });

    test('--no-source-map turns it off; it is on by default', () {
      expect(parseExportOptions(const []).sourceMaps, isTrue);
      expect(parseExportOptions(['--no-source-map']).sourceMaps, isFalse);
      expect(exportUsage, contains('--no-source-map'));
    });

    test('the map is the same on every export', () {
      final first = _plan();
      final second = _plan();
      final file = first.screens.single.mapFile;
      expect(second.files[file], first.files[file]);
    });

    test('without source maps there is no map file', () {
      final plan = _plan(sourceMaps: false);
      expect(
        plan.files.keys.where((path) => path.endsWith('.map.json')),
        isEmpty,
      );
    });

    test(
      'write, check and --no-source-map treat the map as an export file',
      () {
        final output = MemoryExportOutput();
        final withMap = _plan();
        writeExport(withMap, output, 'memory');
        final mapFile = withMap.screens.single.mapFile;
        expect(output.files, contains(mapFile));
        expect(checkExport(withMap, output).upToDate, isTrue);

        final withoutMap = _plan(sourceMaps: false);
        expect(checkExport(withoutMap, output).differences, [
          '$mapFile (left over)',
        ]);
        final result = writeExport(withoutMap, output, 'memory');
        expect(result.removed, [mapFile]);
        expect(output.files, isNot(contains(mapFile)));
        expect(checkExport(withMap, output).differences, [
          '$mapFile (missing)',
        ]);
      },
    );

    test('a screen file that goes away takes its map with it', () {
      final output = MemoryExportOutput();
      final plan = _plan();
      writeExport(plan, output, 'memory');
      final screen = plan.screens.single;
      // An older export of the same screen, with its map, in the manifest.
      final manifest = jsonDecode(
        utf8.decode(output.files['manifest.json']!),
      ) as Map<String, Object?>;
      final candidates =
          ((manifest['screens']! as List).single as Map)['candidates']
              as List<Object?>;
      final old = Map<String, Object?>.of(
        candidates.single! as Map<String, Object?>,
      )..['file'] = 'files/counter.000000000000.json';
      candidates.add(old);
      output.files['manifest.json'] = utf8.encode(jsonEncode(manifest));
      output.files['files/counter.000000000000.json'] = utf8.encode('{}');
      output.files['files/counter.000000000000.map.json'] = utf8.encode('{}');

      final result = writeExport(plan, output, 'memory');
      expect(
        result.removed,
        unorderedEquals([
          'files/counter.000000000000.json',
          'files/counter.000000000000.map.json',
        ]),
      );
      expect(output.files, contains(screen.mapFile));
    });
  });

  group('TramaSourceMap', () {
    final map = TramaSourceMap(
      screen: 'shop/cart',
      hash: 'abc',
      package: 'shop_screens',
      sourceHash: {'lib/cart/cart.dart': 'h1'},
      locations: {
        'root.on.tap[0]': [
          const TramaSourceLocation('lib/cart/cart.dart', 10, 5),
        ],
        'root.on.tap[1]': [
          const TramaSourceLocation('lib/cart/helpers.dart', 3, 3),
          const TramaSourceLocation('lib/cart/cart.dart', 10, 9),
        ],
        'actions.load[0]': [
          const TramaSourceLocation('lib/cart/cart.dart', 20, 7),
        ],
        '@node:buy': [
          const TramaSourceLocation('lib/cart/cart.dart', 10, 5),
        ],
      },
      screenSource: const TramaSourceLocation('lib/cart/cart.dart', 4, 14),
    );

    test('toJson and parse go both ways', () {
      final again = TramaSourceMap.parse(jsonEncode(map.toJson()));
      expect(again.toJson(), map.toJson());
      expect(again.screenSource, map.screenSource);
      expect(again.toJson()['map'], TramaSourceMap.format);
    });

    test('pathFor names the map after the screen file', () {
      expect(
        TramaSourceMap.pathFor('files/cart.6cd8a1b2c3d4.json'),
        'files/cart.6cd8a1b2c3d4.map.json',
      );
    });

    test('step, stepAt and node', () {
      expect(map.stepAt('root.on.tap[1]')!.file, 'lib/cart/helpers.dart');
      expect(map.step('root.on.tap[9]'), isEmpty);
      expect(map.stepAt('root.on.tap[9]'), isNull);
      expect(map.node('buy').single.line, 10);
      expect(map.node('none'), isEmpty);
    });

    test('locationsAt matches any place of a step, and the nearest line', () {
      expect(map.locationsAt('lib/cart/cart.dart', 10), [
        'root.on.tap[0]',
        'root.on.tap[1]',
      ]);
      expect(map.locationsAt('lib/cart/helpers.dart', 3), [
        'root.on.tap[1]',
      ]);
      expect(map.locationsAt('lib/cart/cart.dart', 15), isEmpty);
      expect(map.locationsAt('lib/cart/cart.dart', 15, nearest: true), [
        'actions.load[0]',
      ]);
      expect(
        map.locationsAt('lib/cart/cart.dart', 99, nearest: true),
        isEmpty,
      );
    });

    test('isStale compares the hash of the local source', () {
      expect(map.isStale('lib/cart/cart.dart', 'h1'), isFalse);
      expect(map.isStale('lib/cart/cart.dart', 'h2'), isTrue);
      expect(map.isStale('lib/cart/other.dart', 'h2'), isFalse);
    });

    test('an unknown format or a broken location is a format error', () {
      expect(
        () => TramaSourceMap.parse('{"map": 2}'),
        throwsA(isA<TramaFormatException>()),
      );
      expect(
        () => TramaSourceMap.parse(
          '{"map": 1, "screen": "a/b", "hash": "h", "package": "p", '
          '"locations": {"root.on.tap[0]": [["lib/a.dart", "x", 1]]}}',
        ),
        throwsA(
          isA<TramaFormatException>().having(
            (error) => error.path,
            'path',
            'locations.root.on.tap[0][0]',
          ),
        ),
      );
      expect(
        () => TramaSourceMap.parse('not json'),
        throwsA(isA<TramaFormatException>()),
      );
    });
  });
}
