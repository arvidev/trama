import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:trama/export.dart';
import 'package:trama/widgets.dart';

import 'support/inline_screen.dart';

const _toast = ActionSpec(
  'app.toast',
  args: {'message': Prop(PropType.string, required: true)},
);

final _catalog = TramaCatalog(actions: const [_toast]);

List<Screen> _entries() => [
  InlineScreen(id: 'shop/home', build: () => const Text('Home')),
];

/// The module "shop" over [_catalog], whose screens come from [_screens].
final class _Shop extends TramaModule {
  _Shop(this._screens);

  final List<Screen> Function() _screens;

  @override
  String get namespace => 'shop';

  @override
  TramaCatalog get catalog => _catalog;

  @override
  List<Screen> get screens => _screens();
}

void main() {
  late Directory temp;
  setUp(() => temp = Directory.systemTemp.createTempSync('trama_inspect_'));
  tearDown(() => temp.deleteSync(recursive: true));

  Future<(int, String, String)> run(
    List<String> args, {
    List<Screen> Function()? entries,
  }) async {
    final out = StringBuffer();
    final err = StringBuffer();
    final code = await runExport(
      ['--out', '${temp.path}/out', ...args],
      [_Shop(entries ?? _entries)],
      package: 'shop_screens',
      output: out,
      diagnostics: err,
    );
    return (code, '$out', '$err');
  }

  group('--describe', () {
    test('writes the contracts of the merged catalog and exports '
        'nothing', () async {
      final file = '${temp.path}/catalog.json';
      final (code, out, err) = await run(['--describe', file]);
      expect(code, 0, reason: err);
      expect(out, contains('wrote the contracts of the catalog'));
      expect(Directory('${temp.path}/out').existsSync(), isFalse);
      final json = jsonDecode(File(file).readAsStringSync()) as Map;
      expect(json['version'], 1);
      final components = json['components'] as Map;
      expect(
        components['filledButton'],
        containsPair('events', contains('pressed')),
      );
      expect(
        (components['filledButton'] as Map)['variants'],
        contains('tonal'),
      );
      expect((components['textFormField'] as Map)['bind'], 'string');
      expect((components['form'] as Map)['methods'], contains('validate'));
      expect((json['actions'] as Map)['app.toast'], {
        'version': 1,
        'args': {
          'message': {'required': true, 'type': 'string'},
        },
      });
      expect(json['actions'], contains('push'));
      expect(json['functions'], contains('trim'));
    });

    test('describeCatalog is the same JSON', () {
      final catalog = TramaCatalog(
        components: const [
          ComponentSpec(
            'shop.card',
            props: {'title': Prop(PropType.string, required: true)},
            events: {'tap'},
            slots: {'badge'},
          ),
        ],
        services: const [ServiceSpec('shop.api', version: 2)],
      );
      expect(describeCatalog(catalog), {
        'version': 1,
        'components': {
          'shop.card': {
            'version': 1,
            'children': 'none',
            'props': {
              'title': {'required': true, 'type': 'string'},
            },
            'events': ['tap'],
            'slots': ['badge'],
          },
        },
        'actions': <String, Object?>{},
        'functions': <String, Object?>{},
        'services': {
          'shop.api': {'version': 2},
        },
      });
      expect(formatCatalogDescription(catalog), endsWith('}\n'));
    });
  });

  group('--validate', () {
    String write(Object json) {
      final file = File('${temp.path}/doc.json')
        ..writeAsStringSync(json is String ? json : jsonEncode(json));
      return file.path;
    }

    test('a valid document', () async {
      final path = write({
        'sdui': 1,
        'id': 'shop/x',
        'root': {
          'type': 'filledButton',
          'on': {
            'pressed': [
              {'do': 'app.toast', 'message': 'hi'},
            ],
          },
          'children': [
            {'type': 'text', 'data': 'Go'},
          ],
        },
      });
      final (code, out, err) = await run(['--validate', path]);
      expect(code, 0, reason: err);
      expect(out, contains('is valid'));
      expect(Directory('${temp.path}/out').existsSync(), isFalse);
    });

    test('problems are diagnostics and go to --report', () async {
      final path = write({
        'sdui': 1,
        'id': 'shop/x',
        'root': {'type': 'shop.map', 'data': 'x'},
        'on': {
          'init': [
            {'do': 'app.toast'},
          ],
        },
      });
      final report = '${temp.path}/report.json';
      final (code, _, err) = await run([
        '--validate',
        path,
        '--report',
        report,
      ]);
      expect(code, 2);
      expect(err, contains('error unknown-component'));
      expect(err, contains('problem'));
      final json = jsonDecode(File(report).readAsStringSync()) as Map;
      expect(json['exitCode'], 2);
      final codes = [
        for (final problem in json['problems'] as List)
          (problem as Map)['code'],
      ];
      expect(codes, containsAll(['unknown-component', 'missing-arg']));
      expect((json['problems'] as List).first, containsPair('source', path));
    });

    test('a document that is not JSON is a format problem', () async {
      final (code, _, err) = await run(['--validate', write('{"sdui": ')]);
      expect(code, 2);
      expect(err, contains('error format'));
    });

    test('a missing file is a usage error', () async {
      final (code, _, err) = await run([
        '--validate',
        '${temp.path}/none.json',
      ]);
      expect(code, 64);
      expect(err, contains('does not exist'));
    });

    test('cannot be combined with --check', () {
      expect(
        () => parseExportOptions(['--validate', 'a.json', '--check']),
        throwsA(isA<ExportUsageException>()),
      );
    });
  });

  group('--dry-run', () {
    test('says what it would write and writes nothing', () async {
      final (code, out, err) = await run(['--dry-run']);
      expect(code, 0, reason: err);
      expect(out, contains('dry run, nothing written'));
      expect(out, contains('would write 2 files'));
      expect(out, contains('manifest.json (new)'));
      expect(Directory('${temp.path}/out').existsSync(), isFalse);

      final (written, _, _) = await run([]);
      expect(written, 0);
      final (again, unchanged, _) = await run(['--dry-run']);
      expect(again, 0);
      expect(unchanged, contains('would write 0 files and remove 0'));
    });

    test(
      'fails on invalid screens and cannot be combined with --check',
      () async {
        final (code, _, _) = await run(
          ['--dry-run'],
          entries: () => [
            InlineScreen(id: 'bad', build: () => const Text('x')),
          ],
        );
        expect(code, 2);
        expect(
          () => parseExportOptions(['--dry-run', '--check']),
          throwsA(isA<ExportUsageException>()),
        );
      },
    );
  });

  group('diagnosticCodes', () {
    test('codes are unique and explained', () {
      final codes = [for (final code in diagnosticCodes) code.code];
      expect(codes.toSet(), hasLength(codes.length));
      for (final code in diagnosticCodes) {
        expect(code.meaning, isNotEmpty, reason: code.code);
        expect(code.fix, isNotEmpty, reason: code.code);
        expect(
          ['validation', 'package', 'export', 'command'],
          contains(code.source),
        );
      }
      expect(explainDiagnostic('unknown-identifier')!.toJson(), {
        'code': 'unknown-identifier',
        'severity': 'error',
        'source': 'validation',
        'meaning': contains('neither state nor a local'),
        'fix': isNotEmpty,
      });
      expect(explainDiagnostic('my-rule'), isNull);
    });

    test('every code reported in lib/ is explained', () {
      final reported = <String>{};
      final call = RegExp(
        r"(?:\b_add|TramaIssue|\bfail|\bwarn|\badd)\(\s*'([a-z][a-z0-9-]*)'",
      );
      final named = RegExp(r"code: '([a-z][a-z0-9-]*)'");
      for (final entity in Directory('lib/src').listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;
        final text = entity.readAsStringSync();
        for (final match in [
          ...call.allMatches(text),
          ...named.allMatches(text),
        ]) {
          reported.add(match.group(1)!);
        }
      }
      final explained = {for (final code in diagnosticCodes) code.code};
      expect(reported.difference(explained), isEmpty);
      expect(reported, containsAll(['unknown-component', 'size', 'dsl']));
    });
  });
}
