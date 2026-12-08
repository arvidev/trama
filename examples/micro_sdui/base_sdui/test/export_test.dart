import 'dart:io';

import 'package:base_sdui/base_sdui.dart';
import 'package:test/test.dart';
import 'package:trama/export.dart';

void main() {
  test('MicroSduiScreens lists the modules of every micro_sdui', () {
    final modules = const MicroSduiScreens().modules;
    expect(modules.map((module) => module.namespace), [
      'wallet',
      'payments',
      'profile',
    ]);
    for (final module in modules) {
      final plan = planModule(module);
      expect(plan.diagnostics, isEmpty, reason: plan.diagnostics.join('\n'));
    }
  });

  test('the assets of the base_app are up to date with the screens', () async {
    final result = await Process.run(Platform.resolvedExecutable, [
      'run',
      'trama_cli:trama',
      'check',
      '--out',
      '../assets/trama',
    ]);
    expect(result.exitCode, 0, reason: '${result.stdout}\n${result.stderr}');
  }, timeout: const Timeout(Duration(minutes: 2)));
}
