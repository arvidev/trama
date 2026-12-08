import 'package:trama/widgets.dart';

import 'features/activity/activity_screen.dart';
import 'home/balance_screen.dart';

/// The wallet itself, in the namespace `wallet`: the balance (in `home/`)
/// and the activity (in `features/activity/`). The folders are a choice of
/// this package: `trama export` only reads the modules.
final class WalletModule extends TramaModule {
  @override
  String get namespace => 'wallet';

  @override
  List<Screen> get screens => [BalanceScreen(), ActivityScreen()];
}
