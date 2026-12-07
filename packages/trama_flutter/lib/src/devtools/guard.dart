import 'package:flutter/foundation.dart';

/// Whether the DevTools support of trama is on: in debug and profile
/// builds, unless the app is built with
/// `--dart-define=TRAMA_DEVTOOLS=false`.
///
/// A constant, so that in release builds the compiler drops every branch
/// guarded by it, with its strings and closures: what records for the
/// inspector and for DevTools never reaches the release binary.
const bool tramaDevToolsEnabled =
    !kReleaseMode && bool.fromEnvironment('TRAMA_DEVTOOLS', defaultValue: true);
