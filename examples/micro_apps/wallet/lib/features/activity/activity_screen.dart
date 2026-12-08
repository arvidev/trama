import 'package:trama/widgets.dart';

/// The receipts of the payments sent from the wallet, newest last.
final class ActivityScreen extends Screen {
  /// The screen `wallet/activity`.
  ActivityScreen() : super('wallet/activity');

  /// One line per payment, as `Payment 1: sent $15`.
  late final receipts = param<List<String>>('receipts');

  @override
  List<ParamRef<Object?>> get params => [receipts];

  @override
  Widget build() => Scaffold(
    appBar: const AppBar(title: Text('Activity')),
    body: ListView(
      children: [
        Visibility(
          visible: receipts.isEmpty,
          child: const Padding(
            padding: .all(24),
            child: Text('No payments yet', textAlign: .center),
          ),
        ),
        ForEach(
          receipts,
          (receipt) => ListTile(
            leading: const Icon(Icons.send),
            title: Text(receipt.asText),
          ),
          key: (receipt) => receipt,
        ),
      ],
    ),
  );
}
