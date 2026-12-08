import 'package:trama/widgets.dart';

import '../account/account_screen.dart';
import '../settings/settings_screen.dart';

/// The profile, in the namespace `profile`: the account (in `account/`) and
/// the settings (in `settings/`). The module sits in `modules/`; `trama
/// export` finds it wherever it is in `lib/`.
final class ProfileModule extends TramaModule {
  @override
  String get namespace => 'profile';

  @override
  List<Screen> get screens => [AccountScreen(), SettingsScreen()];
}
