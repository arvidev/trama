/// The wallet micro_sdui: its modules, grouped by [WalletScreens].
///
/// The base_sdui lists them (`...WalletScreens().modules`) and exports
/// them with its own; the base_app never imports this package, it opens
/// the wallet by the id `walletEntry` of the contracts.
library;

import 'package:trama/widgets.dart';

import 'src/payments/payments_module.dart';
import 'wallet_module.dart';

/// Every module of the wallet: [WalletModule] (namespace `wallet`) and
/// [PaymentsModule] (namespace `payments`).
final class WalletScreens extends TramaScreens {
  /// The modules of the wallet.
  const WalletScreens();

  @override
  List<TramaModule> get modules => [WalletModule(), PaymentsModule()];
}
