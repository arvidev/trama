import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:trama/export.dart';
import 'package:trama/widgets.dart';
import 'package:trama_core/src/export/semantic.dart';
import 'package:trama_core/trama.dart'
    show Severity, TramaDocument, TramaIssue, coreCatalog;

List<TramaIssue> _issues(
  Map<String, Object?> json, {
  Set<String>? screens = const {'loja/home', 'loja/produto'},
}) => semanticIssues(
  TramaDocument.parse({'sdui': 1, 'id': 'loja/home', ...json}),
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

final class _Selo extends StatelessWidget {
  const _Selo() : super();

  @override
  Widget build(BuildContext context) => const Text('novo', key: Key('selo'));
}

void main() {
  group('duplicate-node-id', () {
    test('id num nó com for, dentro dele e num template usado duas vezes', () {
      final issues = _issues({
        'state': {'itens': <Object?>[]},
        'templates': {
          'card': {
            'type': 'hostSlot',
            'name': 'card',
            'children': [
              {'type': 'hostSlot', 'name': 't', 'id': 'titulo'},
            ],
          },
        },
        'root': {
          'type': 'hostSlot',
          'name': 'raiz',
          'on': {
            'tap': [
              {'do': 'scrollTo', 'target': 'linha'},
            ],
          },
          'children': [
            {
              'type': 'hostSlot',
              'name': 'lista',
              'id': 'lista',
              // Without key: a keyed item with its own id is allowed.
              'for': {'each': 'itens'},
              'children': [
                {'type': 'hostSlot', 'name': 'l', 'id': 'linha'},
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

    test('template usado uma vez, ou dentro de for, e ids fora de for', () {
      final once = _issues({
        'templates': {
          'card': {'type': 'hostSlot', 'name': 'c', 'id': 'card'},
        },
        'root': {
          'type': 'hostSlot',
          'name': 'raiz',
          'id': 'raiz',
          'children': [
            {'use': 'card'},
          ],
        },
      });
      expect(once, isEmpty);

      final repeated = _issues({
        'state': {'itens': <Object?>[]},
        'templates': {
          'card': {'type': 'hostSlot', 'name': 'c', 'id': 'card'},
        },
        'root': {
          'type': 'hostSlot',
          'name': 'raiz',
          'children': [
            {
              'use': 'card',
              'for': {'each': 'itens', 'key': 'item'},
            },
          ],
        },
      });
      expect(_found(repeated), [
        ('duplicate-node-id', Severity.warning, 'templates.card.id'),
      ]);
    });

    test('a mesma Key duas vezes no JSON gerado é erro da exportação', () {
      final plan = ExportPlanner().plan([
        ScreenEntry(
          'lib/screens/home.dart',
          () => Screen(
            id: 'loja/home',
            build: () => const Column(children: [_Selo(), _Selo()]),
          ),
        ),
      ]);
      final issue = plan.errors.single;
      expect(issue.code, 'duplicate-node-id');
      expect(issue.path, 'root.children[1].id');
      expect(
        issue.message,
        contains(
          '"selo" is used by two nodes, at root.children[0].id and '
          'root.children[1].id',
        ),
      );
    });
  });

  group('duplicate-item-key', () {
    Map<String, Object?> lista(String each, String key) => {
      'state': {'itens': <Object?>[], 'fixo': 'a'},
      'root': {
        'type': 'hostSlot',
        'name': 'raiz',
        'children': [
          {
            'type': 'hostSlot',
            'name': 'l',
            'for': {'each': each, 'key': key},
          },
        ],
      },
    };

    test('chave que não usa o item: aviso, ou erro com lista constante', () {
      expect(_found(_issues(lista('itens', "'x'"))), [
        ('duplicate-item-key', Severity.warning, 'root.children[0].for.key'),
      ]);
      expect(_found(_issues(lista('itens', 'fixo'))), [
        ('duplicate-item-key', Severity.warning, 'root.children[0].for.key'),
      ]);
      final certain = _issues(lista('[1, 2, 3]', "'x'"));
      expect(_found(certain), [
        ('duplicate-item-key', Severity.error, 'root.children[0].for.key'),
      ]);
      expect(certain.single.message, contains('the list has 3 items'));
    });

    test('chave do item ou do índice não avisa', () {
      expect(_issues(lista('itens', 'item.id')), isEmpty);
      expect(_issues(lista('itens', "'linha-' + index")), isEmpty);
    });
  });

  group('unknown-screen', () {
    test('screen do namespace que não é exportada é erro; until é aviso', () {
      final issues = _issues({
        'root': _button([
          {'do': 'push', 'screen': 'loja/carrinho'},
          {'do': 'pushReplacement', 'screen': 'loja/produto'},
          {'do': 'popAndPush', 'screen': 'loja/fim'},
          {
            'do': 'pushAndRemoveUntil',
            'screen': 'loja/home',
            'until': 'loja/x',
          },
          {'do': 'popUntil', 'until': 'loja/home'},
        ]),
      });
      expect(_found(issues), [
        ('unknown-screen', Severity.error, 'root.on.tap[0].screen'),
        ('unknown-screen', Severity.error, 'root.on.tap[2].screen'),
        ('unknown-screen', Severity.warning, 'root.on.tap[3].until'),
      ]);
      expect(
        issues.first.message,
        contains('exported: loja/home, loja/produto'),
      );
    });

    test('outro namespace, route, first, expressão e sem lista não contam', () {
      final json = {
        'state': {'alvo': 'loja/x'},
        'root': _button([
          {'do': 'push', 'screen': 'conta/perfil'},
          {'do': 'push', 'route': '/loja/x'},
          {'do': 'popUntil', 'until': 'first'},
          {'do': 'popUntil', 'until': '/carrinho'},
          {
            'do': 'push',
            'screen': {r'$': 'alvo'},
          },
        ]),
      };
      expect(_issues(json), isEmpty);
      expect(
        _issues({
          'root': _button([
            {'do': 'push', 'screen': 'loja/x'},
          ]),
        }, screens: null),
        isEmpty,
      );
    });
  });

  group('runExport', () {
    late Directory temp;
    setUp(() => temp = Directory.systemTemp.createTempSync('trama_sem_'));
    tearDown(() => temp.deleteSync(recursive: true));

    Future<(int, String, Map<String, Object?>)> export(
      Screen screen,
      List<String> args,
    ) async {
      final errors = StringBuffer();
      final report = '${temp.path}/report.json';
      final code = await runExport(
        ['--out', '${temp.path}/out', '--report', report, ...args],
        [ScreenEntry('lib/screens/home.dart', () => screen)],
        output: StringBuffer(),
        diagnostics: errors,
      );
      return (
        code,
        '$errors',
        jsonDecode(File(report).readAsStringSync()) as Map<String, Object?>,
      );
    }

    final v1 = Screen(id: 'loja/home', build: () => const Text('oi'));
    final v2 = Screen(
      id: 'loja/home',
      build: () => FilledButton(onPressed: Do.pop(), child: const Text('oi')),
    );

    test(
      'requires-grew avisa no --check e some com o candidato guardado',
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
          'source': 'lib/screens/home.dart',
          'screen': 'loja/home',
        });
        expect(
          [for (final p in problems.skip(1)) (p! as Map)['code']],
          everyElement('out-of-date'),
        );

        final previous = '${temp.path}/out/loja/manifest.json';
        final (kept, keptErrors, keptReport) = await export(v2, [
          '--previous',
          previous,
        ]);
        expect(kept, 0, reason: keptErrors);
        expect(keptErrors, isNot(contains('requires-grew')));
        expect(keptReport['problems'], isEmpty);
      },
    );

    test('--report traz erros de diagnóstico e de uso', () async {
      final broken = Screen(
        id: 'loja/home',
        build: () => FilledButton(
          onPressed: Do.push('loja/sumida'),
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
          'message': contains('"loja/sumida"'),
          'source': 'lib/screens/home.dart',
          'screen': 'loja/home',
          'path': 'root.on.pressed[0].screen',
        },
      ]);

      final (usage, _, usageReport) = await export(v1, [
        '--previous',
        '${temp.path}/nada.json',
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
