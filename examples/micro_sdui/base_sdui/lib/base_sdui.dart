/// The base_sdui of the micro_sdui example: every module the base_app
/// shows, in [MicroSduiScreens].
///
/// It is the only package that exports: `trama export --out
/// ../assets/trama` in this folder writes the modules of every micro_sdui
/// into the assets of the base_app. The base_app never imports it; in
/// debug, `trama link ../base_sdui` links it to show the screens as you
/// save them.
library;

import 'package:profile_sdui/profile_sdui.dart';
import 'package:trama/widgets.dart';
import 'package:wallet_sdui/wallet_sdui.dart';

/// Every module of the base_app: those of the wallet and of the profile.
final class MicroSduiScreens extends TramaScreens {
  /// The modules of every micro_sdui.
  const MicroSduiScreens();

  @override
  List<TramaModule> get modules => [
    ...const WalletScreens().modules,
    ...const ProfileScreens().modules,
  ];
}
