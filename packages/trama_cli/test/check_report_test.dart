import 'dart:convert';

import 'package:test/test.dart';
import 'package:trama_cli/src/commands/check.dart';
import 'package:trama_core/export.dart';
import 'package:trama_core/trama.dart' show Severity;

void main() {
  test('diagnostics of the export become problems with their fields', () {
    final error = const ExportDiagnostic(
      source: 'lib/home/home_screen.dart',
      screen: 'shop/home',
      code: 'unknown-component',
      path: 'root.children[0]',
      message: 'unknown component "map"',
    ).format();
    final warning = const ExportDiagnostic(
      source: 'lib/list/list_screen.dart',
      code: 'repeated-subtree',
      severity: Severity.warning,
      message: 'the same subtree\nappears 3 times',
    ).format();
    final report = CheckReport.parse(
      2,
      '$warning\n$error\ntrama: 1 problem; nothing was written\n',
    );
    expect(report.toJson(), {
      'version': 1,
      'exitCode': 2,
      'problems': [
        {
          'severity': 'warning',
          'code': 'repeated-subtree',
          'message': 'the same subtree appears 3 times',
          'source': 'lib/list/list_screen.dart',
        },
        {
          'severity': 'error',
          'code': 'unknown-component',
          'message': 'unknown component "map"',
          'source': 'lib/home/home_screen.dart',
          'screen': 'shop/home',
          'path': 'root.children[0]',
        },
      ],
    });
  });

  test('files out of date and screens lost by an app version', () {
    final stale = CheckReport.parse(1, '''
trama: output out of date in build/trama/shop:
  files/home.0123456789ab.json (missing)
  manifest.json (different)
  files/old.ba9876543210.json (left over)
trama: summary: 0 new, 1 changed, 0 removed
run: trama export --out build/trama
''');
    expect(stale.problems.map((p) => p.toJson()), [
      {
        'severity': 'error',
        'code': 'out-of-date',
        'message': 'files/home.0123456789ab.json is missing',
        'source': 'build/trama/shop/files/home.0123456789ab.json',
      },
      {
        'severity': 'error',
        'code': 'out-of-date',
        'message': 'manifest.json is different',
        'source': 'build/trama/shop/manifest.json',
      },
      {
        'severity': 'error',
        'code': 'out-of-date',
        'message': 'files/old.ba9876543210.json is left over',
        'source': 'build/trama/shop/files/old.ba9876543210.json',
      },
    ]);

    final losses = [
      const CompatibilityLoss('app-1', 'shop/home', missing: ['service a v2']),
      const CompatibilityLoss('app-1', 'shop/old'),
    ];
    final lost = CheckReport.parse(3, '''
trama: 2 screens were lost by app versions that opened them; nothing was written:
${losses.map((loss) => '  $loss').join('\n')}
keep the older candidates with --previous and --keep-for
''');
    expect(lost.problems.map((p) => p.toJson()), [
      {
        'severity': 'error',
        'code': 'lost-screen',
        'message': '${losses.first}',
        'screen': 'shop/home',
      },
      {
        'severity': 'error',
        'code': 'lost-screen',
        'message': '${losses.last}',
        'screen': 'shop/old',
      },
    ]);
  });

  test('a failure nothing explains is one problem of its exit code', () {
    expect(CheckReport.parse(64, 'trama: --keep needs a value\n').toJson(), {
      'version': 1,
      'exitCode': 64,
      'problems': [
        {
          'severity': 'error',
          'code': 'usage',
          'message': '--keep needs a value',
        },
      ],
    });
    expect(
      CheckReport.parse(70, '').problems.single.toJson(),
      {
        'severity': 'error',
        'code': 'compile-error',
        'message': 'the export exited with code 70',
      },
    );
    expect(
      CheckReport.parse(0, 'trama: output up to date\n').problems,
      isEmpty,
    );
  });
  test('the export --report becomes the problems', () {
    final json = jsonEncode({
      'version': 1,
      'exitCode': 2,
      'problems': [
        {
          'severity': 'warning',
          'code': 'requires-grew',
          'message': 'the newest candidate needs action a v1',
          'source': 'lib/home/home_screen.dart',
          'screen': 'shop/home',
        },
        {
          'severity': 'error',
          'code': 'unknown-screen',
          'message': '"push" opens "shop/x"',
          'source': 'lib/home/home_screen.dart',
          'screen': 'shop/home',
          'path': 'root.on.tap[0].screen',
        },
      ],
    });
    final report = CheckReport.read(2, json, 'ignored\n');
    expect(report.toJson(), {
      'version': 1,
      'exitCode': 2,
      'problems': (jsonDecode(json) as Map)['problems'],
    });
  });

  test('an invalid report or one with no error explaining the failure', () {
    expect(
      CheckReport.read(
        64,
        '{"problems": 1}',
        'trama: --out needs a value\n',
      ).problems.single.toJson(),
      {
        'severity': 'error',
        'code': 'usage',
        'message': '--out needs a value',
      },
    );
    expect(
      CheckReport.read(
        2,
        '{"problems": [{"code": 1}]}',
        '',
      ).problems.single.code,
      'export-failed',
    );
    expect(
      CheckReport.read(1, '{"version": 1, "problems": []}', '').toJson(),
      {
        'version': 1,
        'exitCode': 1,
        'problems': [
          {
            'severity': 'error',
            'code': 'export-failed',
            'message': 'the export exited with code 1',
          },
        ],
      },
    );
  });
}
