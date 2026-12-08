import 'dart:io';

import 'package:test/test.dart';
import 'package:trama/export.dart';
import 'package:wallet/src/payments/payments_module.dart';
import 'package:wallet/wallet.dart';
import 'package:wallet/wallet_module.dart';

void main() {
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
