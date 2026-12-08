import 'package:trama/widgets.dart';

/// Picks an amount and closes with it; whoever opened the screen takes it
/// from the balance.
final class SendScreen extends Screen {
  /// The screen `payments/send`.
  SendScreen() : super('payments/send');

  /// What can be sent at most, in dollars.
  late final balance = param<int>('balance');

  /// The amount to send.
  late final amount = state('amount', 10);

  @override
  List<ParamRef<Object?>> get params => [balance];

  @override
  Widget build() => Scaffold(
    appBar: const AppBar(title: Text('Send money')),
    body: Padding(
      padding: const .all(24),
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 16,
        children: [
          Text('Available: \$$balance', textAlign: .center),
          Row(
            mainAxisAlignment: .center,
            spacing: 16,
            children: [
              IconButton(
                key: const Key('less'),
                tooltip: 'Less',
                icon: const Icon(Icons.remove),
                onPressed: amount.set(
                  maxOf(const .literal(5), amount - const .literal(5)).cast(),
                ),
              ),
              Text(
                '\$$amount',
                key: const Key('amount'),
                style: const TextStyle(fontSize: 32, fontWeight: .bold),
              ),
              IconButton(
                key: const Key('more'),
                tooltip: 'More',
                icon: const Icon(Icons.add),
                onPressed: amount.set(amount + const .literal(5)),
              ),
            ],
          ),
          FilledButton(
            key: const Key('confirm'),
            enabled: amount <= balance,
            onPressed: Do.pop(amount),
            child: Text('Send \$$amount'),
          ),
        ],
      ),
    ),
  );
}
