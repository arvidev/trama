import 'package:trama/widgets.dart';

import 'wallet/balance_screen.dart';

/// The modules of this micro_sdui, which the base_sdui lists.
final class MicroScreens extends TramaScreens {
  @override
  List<TramaModule> get modules => [WalletModule()];
}

final class WalletModule extends TramaModule {
  @override
  String get namespace => 'wallet';

  @override
  List<Screen> get screens => [BalanceScreen()];
}
