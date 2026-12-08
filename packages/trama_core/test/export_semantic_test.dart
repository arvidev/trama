import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:trama/export.dart';
import 'package:trama/widgets.dart';
import 'package:trama_core/src/export/semantic.dart';
import 'package:trama_core/trama.dart'
    show Severity, TramaDocument, TramaIssue, coreCatalog;

import 'package:trama_core/testing.dart' show TestModule;

import 'support/inline_screen.dart';

List<TramaIssue> _issues(
  Map<String, Object?> json, {
  Set<String>? screens = const {'shop/home', 'shop/product'},
}) => semanticIssues(
  TramaDocument.parse({'sdui': 1, 'id': 'shop/home', ...json}),
  coreCatalog,
  screens: screens,
);

List<(String, Severity, String)> _found(List<TramaIssue> issues) => [
  for (final issue in issues) (issue.code, issue.severity, issue.path),
];

Map<String, Object?> _button(List<Object?> steps) => {
  'type': 'hostSlot',
  'name': 'x',
  'on': {'tap': steps},
};

final class _Badge extends StatelessWidget {
  const _Badge() : super();

  @override
  Widget build(BuildContext context) => const Text('new', key: Key('badge'));
}

void main() {
  group('duplicate-node-id', () {
    test('id on a node with for, inside it and in a template used twice', () {
      final issues = _issues({
        'state': {'items': <Object?>[]},
        'templates': {
          'card': {
            'type': 'hostSlot',
            'name': 'card',
            'children': [
              {'type': 'hostSlot', 'name': 't', 'id': 'title'},
            ],
          },
        },
        'root': {
          'type': 'hostSlot',
          'name': 'root',
          'on': {
            'tap': [
              {'do': 'scrollTo', 'target': 'row'},
            ],
          },
          'children': [
            {
              'type': 'hostSlot',
              'name': 'list',
              'id': 'list',
              // Without key: a keyed item with its own id is allowed.
              'for': {'each': 'items'},
              'children': [
                {'type': 'hostSlot', 'name': 'l', 'id': 'row'},
              ],
            },
            {'use': 'card'},
            {'use': 'card'},
          ],
        },
      }).where((issue) => issue.code == 'duplicate-node-id').toList();
      expect(_found(issues), [
        ('duplicate-node-id', Severity.warning, 'root.children[0].id'),
        (
          'duplicate-node-id',
          Severity.warning,
          'root.children[0].children[0].id',
        ),
        (
          'duplicate-node-id',
          Severity.warning,
          'templates.card.children[0].id',
        ),
      ]);
      expect(issues[1].message, contains('the step at root.on.tap[0] fails'));
      expect(issues[2].message, contains('the template "card"'));
    });

    test('template used once, or inside for, and ids outside for', () {
      final once = _issues({
        'templates': {
          'card': {'type': 'hostSlot', 'name': 'c', 'id': 'card'},
        },
        'root': {
          'type': 'hostSlot',
          'name': 'root',
          'id': 'root',
          'children': [
            {'use': 'card'},
          ],
        },
      });
      expect(once, isEmpty);

      final repeated = _issues({
        'state': {'items': <Object?>[]},
        'templates': {
          'card': {'type': 'hostSlot', 'name': 'c', 'id': 'card'},
        },
        'root': {
          'type': 'hostSlot',
          'name': 'root',
          'children': [
            {
              'use': 'card',
              'for': {'each': 'items', 'key': 'item'},
            },
          ],
        },
      });
      expect(_found(repeated), [
        ('duplicate-node-id', Severity.warning, 'templates.card.id'),
      ]);
    });

    test('the same Key twice in the generated JSON is an export error', () {
      final plan = ExportPlanner(
        TestModule('shop', [
          InlineScreen(
            id: 'shop/home',
            build: () => const Column(children: [_Badge(), _Badge()]),
          ),
        ]),
      ).plan();
      final issue = plan.errors.single;
      expect(issue.code, 'duplicate-node-id');
      expect(issue.path, 'root.children[1].id');
      expect(
        issue.message,
        contains(
          '"badge" is used by two nodes, at root.children[0].id and '
          'root.children[1].id',
        ),
      );
    });
  });

  group('duplicate-item-key', () {
    Map<String, Object?> list(String each, String key) => {
      'state': {'items': <Object?>[], 'fixed': 'a'},
      'root': {
        'type': 'hostSlot',
        'name': 'root',
        'children': [
          {
            'type': 'hostSlot',
            'name': 'l',
            'for': {'each': each, 'key': key},
          },
        ],
      },
    };

    test(
      'a key that ignores the item: warning, or error with a constant list',
      () {
        expect(_found(_issues(list('items', "'x'"))), [
          ('duplicate-item-key', Severity.warning, 'root.children[0].for.key'),
        ]);
        expect(_found(_issues(list('items', 'fixed'))), [
          ('duplicate-item-key', Severity.warning, 'root.children[0].for.key'),
        ]);
        final certain = _issues(list('[1, 2, 3]', "'x'"));
        expect(_found(certain), [
          ('duplicate-item-key', Severity.error, 'root.children[0].for.key'),
        ]);
        expect(certain.single.message, contains('the list has 3 items'));
      },
    );

    test('a key from the item or the index does not warn', () {
      expect(_issues(list('items', 'item.id')), isEmpty);
      expect(_issues(list('items', "'row-' + index")), isEmpty);
    });
  });

  group('unknown-screen', () {
    test('a screen of the namespace that is not exported is an error; until is a warning', () {
      final issues = _issues({
        'root': _button([
          {'do': 'push', 'screen': 'shop/cart'},
          {'do': 'pushReplacement', 'screen': 'shop/product'},
          {'do': 'popAndPush', 'screen': 'shop/end'},
          {
            'do': 'pushAndRemoveUntil',
            'screen': 'shop/home',
            'until': 'shop/x',
          },
          {'do': 'popUntil', 'until': 'shop/home'},
        ]),
      });
      expect(_found(issues), [
        ('unknown-screen', Severity.error, 'root.on.tap[0].screen'),
        ('unknown-screen', Severity.error, 'root.on.tap[2].screen'),
        ('unknown-screen', Severity.warning, 'root.on.tap[3].until'),
      ]);
      expect(
        issues.first.message,
        contains('exported: shop/home, shop/product'),
      );
    });

    test(
      'another namespace, route, first, an expression and no list do not count',
      () {
        final json = {
          'state': {'target': 'shop/x'},
          'root': _button([
            {'do': 'push', 'screen': 'account/profile'},
            {'do': 'push', 'route': '/shop/x'},
            {'do': 'popUntil', 'until': 'first'},
            {'do': 'popUntil', 'until': '/cart'},
            {
              'do': 'push',
              'screen': {r'$': 'target'},
            },
          ]),
        };
        expect(_issues(json), isEmpty);
        expect(
          _issues({
            'root': _button([
              {'do': 'push', 'screen': 'shop/x'},
            ]),
          }, screens: null),
          isEmpty,
        );
      },
    );
  });

  group('runExport', () {
    late Directory temp;
    setUp(() => temp = Directory.systemTemp.createTempSync('trama_semantic_'));
    tearDown(() => temp.deleteSync(recursive: true));

    Future<(int, String, Map<String, Object?>)> export(
      Screen screen,
      List<String> args,
    ) async {
      final errors = StringBuffer();
      final report = '${temp.path}/report.json';
      final code = await runExport(
        ['--out', '${temp.path}/out', '--report', report, ...args],
        [
          TestModule(screen.id.split('/').first, [screen]),
        ],
        declared: [
          DeclaredClass.screen(
            'lib/shop/home.dart',
            'InlineScreen',
            type: InlineScreen,
          ),
        ],
        output: StringBuffer(),
        diagnostics: errors,
      );
      return (
        code,
        '$errors',
        jsonDecode(File(report).readAsStringSync()) as Map<String, Object?>,
      );
    }

    final v1 = InlineScreen(id: 'shop/home', build: () => const Text('hi'));
    final v2 = InlineScreen(
      id: 'shop/home',
      build: () => FilledButton(onPressed: Do.pop(), child: const Text('hi')),
    );

    test(
      'requires-grew warns on --check and goes away with the kept candidate',
      () async {
        final (first, _, written) = await export(v1, []);
        expect(first, 0);
        expect(written, {'version': 1, 'exitCode': 0, 'problems': <Object?>[]});

        final (code, errors, report) = await export(v2, ['--check']);
        expect(code, 1);
        expect(errors, contains('warning requires-grew'));
        final problems = report['problems']! as List<Object?>;
        expect(problems.first, {
          'severity': 'warning',
          'code': 'requires-grew',
          'message': allOf(
            contains('component filledButton v1'),
            contains('action pop v1'),
          ),
          'source': 'lib/shop/home.dart',
          'screen': 'shop/home',
        });
        expect(
          [for (final p in problems.skip(1)) (p! as Map)['code']],
          everyElement('out-of-date'),
        );

        final previous = '${temp.path}/out/shop/manifest.json';
        final (kept, keptErrors, keptReport) = await export(v2, [
          '--previous',
          previous,
        ]);
        expect(kept, 0, reason: keptErrors);
        expect(keptErrors, isNot(contains('requires-grew')));
        expect(keptReport['problems'], isEmpty);
      },
    );

    test('--report carries diagnostic and usage errors', () async {
      final broken = InlineScreen(
        id: 'shop/home',
        build: () => FilledButton(
          onPressed: Do.push(const .id('shop/vanished')),
          child: const Text('x'),
        ),
      );
      final (code, _, report) = await export(broken, []);
      expect(code, 2);
      expect(report['exitCode'], 2);
      expect(report['problems'], [
        {
          'severity': 'error',
          'code': 'unknown-screen',
          'message': contains('"shop/vanished"'),
          'source': 'lib/shop/home.dart',
          'screen': 'shop/home',
          'path': 'root.on.pressed[0].screen',
        },
      ]);

      final (usage, _, usageReport) = await export(v1, [
        '--previous',
        '${temp.path}/missing.json',
      ]);
      expect(usage, 64);
      expect(usageReport['problems'], [
        {
          'severity': 'error',
          'code': 'usage',
          'message': contains('--previous'),
        },
      ]);
    });
  });
}
