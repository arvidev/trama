import 'package:micro_sdui_contracts/contracts.dart';
import 'package:test/test.dart';
import 'package:trama/export.dart';
import 'package:wallet_sdui/src/payments/payments_module.dart';
import 'package:wallet_sdui/wallet_module.dart';
import 'package:wallet_sdui/wallet_sdui.dart';

void main() {
  test('WalletScreens lists both modules', () {
    expect(
      const WalletScreens().modules.map((module) => module.namespace),
      ['wallet', 'payments'],
    );
  });

  test('both modules export without diagnostics', () {
    final wallet = planModule(WalletModule());
    expect(wallet.diagnostics, isEmpty, reason: wallet.diagnostics.join('\n'));
    expect(wallet.screens.map((screen) => screen.id), [
      walletEntry,
      'wallet/activity',
    ]);

    final payments = planModule(PaymentsModule());
    expect(
      payments.diagnostics,
      isEmpty,
      reason: payments.diagnostics.join('\n'),
    );
    expect(payments.screens.map((screen) => screen.id), ['payments/send']);
  });
}
