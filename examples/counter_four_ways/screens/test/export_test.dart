import 'dart:io';

import 'package:counter_four_ways_screens/counter_module.dart';
import 'package:test/test.dart';
import 'package:trama/export.dart';

void main() {
  test('every screen exports without diagnostics and shares the count', () {
    final plan = planModule(CounterModule());
    expect(plan.diagnostics, isEmpty, reason: plan.diagnostics.join('\n'));
    expect(plan.screens.map((screen) => screen.id), [
      'counter/trama_only',
      'counter/trama_with_flutter',
      'counter/fragment',
    ]);
    for (final screen in plan.screens) {
      expect(screen.document.shared, ['count'], reason: screen.id);
    }
  });

  test('the assets of the app are up to date with the screens', () async {
    final result = await Process.run(Platform.resolvedExecutable, [
      'run',
      'trama_cli:trama',
      'check',
      '--out',
      '../app/assets/trama',
    ]);
    expect(result.exitCode, 0, reason: '${result.stdout}\n${result.stderr}');
  }, timeout: const Timeout(Duration(minutes: 2)));
}
