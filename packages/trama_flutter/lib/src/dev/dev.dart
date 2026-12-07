import 'package:flutter/foundation.dart';

import 'package:trama_core/trama.dart';

import 'source.dart';

/// The app side of `trama dev`: screens served by the computer while you
/// edit them, in debug builds only.
///
/// `trama dev` runs `flutter run --dart-define=TRAMA_DEV_URL=http://...`;
/// pass the source the app uses otherwise to [sourceOr]:
///
/// ```dart
/// TramaFlutter(
///   registry: registry,
///   remote: TramaDev.sourceOr(const AssetSource('assets/trama')),
///   bundled: const AssetSource('assets/trama'),
/// )
/// ```
abstract final class TramaDev {
  /// The address of the server of `trama dev`, from
  /// `--dart-define=TRAMA_DEV_URL=...`; empty without it.
  static const String url = String.fromEnvironment('TRAMA_DEV_URL');

  /// [fallback] itself in release and profile builds and when [url] is
  /// empty: nothing of `trama dev` is left in those builds.
  ///
  /// In a debug build run by `trama dev`, a source that reads the screens
  /// from its server, and [fallback] for what the server does not have or
  /// when it cannot be reached. The app also listens to the server: when a
  /// save changes screens, the open ones (`TramaScreen`, `TramaPage`,
  /// `openTramaScreen`, `defer` parts) load again and keep their state
  /// when the new document is compatible; when an export fails, they keep
  /// the last good version under a thin warning at the top.
  ///
  /// The new document is compatible when the params the screen was opened
  /// with still fit it. A state key keeps its value when the new document
  /// still declares it and the value has the JSON type of its new initial
  /// value (a `null` on either side fits); the other keys start from the
  /// new initial value. A document that is not compatible is opened as a
  /// new screen, which fails the same way: the screen shows the error of
  /// its params, as on a fresh open. A controller the app built itself
  /// (`TramaFlutter.controller` with `TramaView`) does not reload.
  ///
  /// [server] replaces [url]; tests pass the address of their own server.
  static TramaSource sourceOr(TramaSource fallback, {String server = url}) {
    if (!kDebugMode || server.isEmpty) return fallback;
    return DevSource(Uri.parse(server), fallback);
  }
}
