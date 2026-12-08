import 'dart:io';

import 'package:test/test.dart';
import 'package:trama/export.dart';
import 'package:trama_only_screens/counter_module.dart';

void main() {
  test('every screen exports without diagnostics', () {
    final plan = planModule(CounterModule());
    expect(plan.diagnostics, isEmpty, reason: plan.diagnostics.join('\n'));
    expect(plan.screens.map((screen) => screen.id), [
      'counter/home',
      'counter/saved',
      'counter/detail',
    ]);
    expect(
      plan.manifest!.entry('counter/detail')!.params.keys,
      unorderedEquals(['position', 'count']),
    );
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
