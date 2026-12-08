import 'package:test/test.dart';
import 'package:trama_core/export.dart';
import 'package:trama/trama.dart';

final class _NoFixedText implements TramaValidator {
  @override
  List<TramaIssue> validate(TramaDocument document, TramaCatalog catalog) {
    final issues = <TramaIssue>[];
    document.visitNodes((TramaNode node) {
      final TramaValue? text = node.props['text'];
      if (node.type == 'text' && text is TramaConstant) {
        issues.add(
          TramaIssue(
            'fixed-text',
            node.location,
            'use a key',
            severity: Severity.warning,
          ),
        );
      }
    });
    document.visitActions((ActionStep step) {
      if (step is CallStep && step.args['message'] is TramaExprValue) {
        issues.add(TramaIssue('dynamic-message', step.location, 'constant'));
      }
    });
    return issues;
  }
}

void main() {
  test('trama.dart exposes what a TramaValidator uses', () {
    final document = TramaDocument.parse({
      'sdui': 1,
      'state': {'m': 'x'},
      'root': {'type': 'text', 'text': 'fixed'},
      'on': {
        'go': [
          {
            'do': 'app.toast',
            'message': {r'$': 'm'},
          },
        ],
      },
    });
    expect(
      [
        for (final issue in _NoFixedText().validate(document, basicCatalog))
          issue.code,
      ],
      ['fixed-text', 'dynamic-message'],
    );
  });

  test('export.dart exposes the command line', () {
    final ExportOptions options = parseExportOptions([
      '--check',
      '--keep',
      '2',
    ]);
    expect(options.check, isTrue);
    expect(options.keep, 2);
    expect(exportUsage, contains('--previous'));
    expect(
      () => parseExportOptions(['--x']),
      throwsA(isA<ExportUsageException>()),
    );
    expect(runExport, isA<Function>());
  });
}
