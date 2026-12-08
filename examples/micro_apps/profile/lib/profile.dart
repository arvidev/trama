/// The profile micro-app, as a host app sees it: the screen that opens it.
///
/// The screens themselves reach the host as exported files (`trama export
/// --out ../assets/trama`), so a host only needs this id.
library;

/// The first screen of the profile, the account.
const profileEntry = 'profile/account';
