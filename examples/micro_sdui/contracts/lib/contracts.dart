/// The contracts of the micro_sdui example: what the base_app and the
/// micro_sdui packages share without depending on each other.
///
/// The base_app opens the screens by these ids and never imports a
/// screens package; each micro_sdui declares its screen with the same id.
library;

/// The first screen of the wallet, its balance (micro_sdui `wallet_sdui`).
const walletEntry = 'wallet/balance';

/// The first screen of the profile, the account (micro_sdui
/// `profile_sdui`).
const profileEntry = 'profile/account';
