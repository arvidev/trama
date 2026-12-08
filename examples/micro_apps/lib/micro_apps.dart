import 'package:material_ui/material_ui.dart';
import 'package:profile/profile.dart';
import 'package:wallet/wallet.dart';

import 'micro_app.dart';

/// Every micro-app of the base app. Adding one is a package with its
/// modules, its export in `assets/trama` (declared in `pubspec.yaml`) and
/// a line here.
const microApps = [
  MicroApp(
    title: 'Wallet',
    icon: Icons.account_balance_wallet,
    entry: walletEntry,
  ),
  MicroApp(title: 'Profile', icon: Icons.person, entry: profileEntry),
];
