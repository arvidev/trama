/// The profile micro_sdui: its module, grouped by [ProfileScreens].
///
/// The base_sdui lists it (`...ProfileScreens().modules`) and exports it
/// with its own; the base_app never imports this package, it opens the
/// profile by the id `profileEntry` of the contracts.
library;

import 'package:trama/widgets.dart';

import 'modules/profile_module.dart';

/// Every module of the profile: [ProfileModule] (namespace `profile`).
final class ProfileScreens extends TramaScreens {
  /// The modules of the profile.
  const ProfileScreens();

  @override
  List<TramaModule> get modules => [ProfileModule()];
}
