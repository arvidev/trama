import 'package:micro_sdui_contracts/contracts.dart';
import 'package:profile_sdui/modules/profile_module.dart';
import 'package:profile_sdui/profile_sdui.dart';
import 'package:test/test.dart';
import 'package:trama/export.dart';

void main() {
  test('ProfileScreens lists the module', () {
    expect(
      const ProfileScreens().modules.map((module) => module.namespace),
      ['profile'],
    );
  });

  test('the module exports without diagnostics', () {
    final plan = planModule(ProfileModule());
    expect(plan.diagnostics, isEmpty, reason: plan.diagnostics.join('\n'));
    expect(plan.screens.map((screen) => screen.id), [
      profileEntry,
      'profile/settings',
    ]);
  });
}
