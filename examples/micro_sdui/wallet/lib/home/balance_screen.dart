import 'package:micro_sdui_contracts/contracts.dart';
import 'package:trama/widgets.dart';

import '../features/activity/activity_screen.dart';
import '../src/payments/send_screen.dart';

/// The balance, and the way to send money and to see what was sent.
final class BalanceScreen extends Screen {
  /// The screen [walletEntry].
  BalanceScreen() : super(walletEntry);

  /// What is left to spend, in dollars.
  late final balance = state('balance', 120);

  /// One line per payment, oldest first; numbered, so each is unique.
  late final receipts = state<List<String>>('receipts', []);

  @override
  Widget build() {
    final sent = local<int?>('sent');
    return Scaffold(
      appBar: const AppBar(title: Text('Wallet')),
      body: ListView(
        padding: const .all(16),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.account_balance_wallet),
              title: const Text('Balance'),
              subtitle: Text('\$$balance', key: const Key('balance')),
            ),
          ),
          // Send lives in the payments module: it closes with the amount.
          ListTile(
            key: const Key('send'),
            leading: const Icon(Icons.send),
            title: const Text('Send money'),
            enabled: balance > const .literal(0),
            onTap: Do.push(
              SendScreen(),
              params: {'balance': balance},
              into: sent,
            ).then(Do.when(sent.isNotNull, then: _pay(sent.cast()))),
          ),
          ListTile(
            key: const Key('activity'),
            leading: const Icon(Icons.receipt_long),
            title: const Text('Activity'),
            subtitle: Text('${receipts.length} payments'),
            onTap: Do.push(ActivityScreen(), params: {'receipts': receipts}),
          ),
        ],
      ),
    );
  }

  /// Takes [amount] from the balance and writes its receipt.
  Action _pay(Expr<int> amount) => balance
      .set(balance - amount)
      .then(
        receipts.set(
          receipts.append(
            .literal(
              'Payment ${receipts.length + const .literal(1)}: '
              'sent \$$amount',
            ),
          ),
        ),
      );
}
