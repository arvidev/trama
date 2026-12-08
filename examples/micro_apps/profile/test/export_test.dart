import 'dart:io';

import 'package:profile/modules/profile_module.dart';
import 'package:profile/profile.dart';
import 'package:test/test.dart';
import 'package:trama/export.dart';

void main() {
  test('the module exports without diagnostics', () {
    final plan = planModule(ProfileModule());
    expect(plan.diagnostics, isEmpty, reason: plan.diagnostics.join('\n'));
    expect(plan.screens.map((screen) => screen.id), [
      profileEntry,
      'profile/settings',
    ]);
  });

  test('the assets of the base app are up to date with the screens', () async {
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
