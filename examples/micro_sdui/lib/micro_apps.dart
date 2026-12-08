import 'package:material_ui/material_ui.dart';
import 'package:micro_sdui_contracts/contracts.dart';

import 'micro_app.dart';

/// Every micro-app of the base_app, opened by the entry ids of the
/// contracts: the base_app never imports a screens package. Adding one is
/// a micro_sdui with its modules, listed in `MicroSduiScreens` of the
/// base_sdui, its entry id in the contracts, its namespace in
/// `assets/trama` (declared in `pubspec.yaml`) and a line here.
const microApps = [
  MicroApp(
    title: 'Wallet',
    icon: Icons.account_balance_wallet,
    entry: walletEntry,
  ),
  MicroApp(title: 'Profile', icon: Icons.person, entry: profileEntry),
];
