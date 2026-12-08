import 'package:micro_sdui_contracts/contracts.dart';
import 'package:trama/widgets.dart';

import '../settings/settings_screen.dart';

/// The account: who is signed in, the settings, and a way into the wallet,
/// another micro_sdui.
final class AccountScreen extends Screen {
  /// The screen [profileEntry].
  AccountScreen() : super(profileEntry);

  /// The name of the person signed in.
  late final name = state('name', 'Ada Lovelace');

  @override
  Widget build() => Scaffold(
    appBar: const AppBar(title: Text('Profile')),
    body: ListView(
      children: [
        ListTile(
          leading: const Icon(Icons.account_circle),
          title: Text(name.asText, key: const Key('name')),
          subtitle: const Text('Signed in'),
        ),
        ListTile(
          key: const Key('settings'),
          leading: const Icon(Icons.settings),
          title: const Text('Settings'),
          onTap: Do.push(SettingsScreen()),
        ),
        // The wallet is another micro_sdui: this screen opens it by the id
        // of the contracts, with no dependency on it.
        ListTile(
          key: const Key('open-wallet'),
          leading: const Icon(Icons.account_balance_wallet),
          title: const Text('Open the wallet'),
          onTap: Do.push(const .id(walletEntry)),
        ),
      ],
    ),
  );
}
