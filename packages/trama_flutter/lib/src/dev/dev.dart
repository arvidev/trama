import 'package:flutter/foundation.dart';

import 'package:trama_core/plan.dart' show TramaScreens;
import 'package:trama_core/trama.dart';

import 'local.dart';
import 'source.dart';

/// Screens that change while the app runs, in debug builds only: from a
/// base_sdui linked to the app ([link]), planned again on every hot reload,
/// or from the server of `trama dev`.
///
/// The code of the app passes the source it uses otherwise to [sourceOr],
/// and never imports a base_sdui:
///
/// ```dart
/// TramaFlutter(
///   registry: registry,
///   remote: TramaDev.sourceOr(const AssetSource('assets/trama')),
///   bundled: const AssetSource('assets/trama'),
/// )
/// ```
///
/// `trama link ../base_sdui` writes, out of git, a `pubspec_overrides.yaml`
/// that adds the base_sdui to the app and a `lib/main_dev.dart` that links
/// it before the app starts; `flutter run -t lib/main_dev.dart` then shows
/// every save of a screen after the hot reload of the IDE:
///
/// ```dart
/// // lib/main_dev.dart, written by trama link; not in git.
/// void main() {
///   TramaDev.link(AcmeScreens.new, base: basicCatalog);
///   app.main();
/// }
/// ```
abstract final class TramaDev {
  /// The address of the server of `trama dev`, from
  /// `--dart-define=TRAMA_DEV_URL=...`; empty without it.
  static const String url = String.fromEnvironment('TRAMA_DEV_URL');

  static LocalScreens? _linked;

  /// Links the base_sdui whose `TramaScreens` [screens] creates, in debug
  /// builds; does nothing in release and profile builds. Call it before the
  /// app makes its `TramaFlutter`, as `lib/main_dev.dart` of `trama link`
  /// does.
  ///
  /// [sourceOr] then plans the screens in memory, as `trama export` would,
  /// validated against [base] (the `coreCatalog` by default; the
  /// `basicCatalog` of `package:trama` for its components) and the catalog
  /// of each module; on every hot reload it plans them again and the open
  /// screens that changed load again. A module whose plan fails keeps its
  /// last good version under a thin warning, and its errors go to the
  /// console.
  static void link(TramaScreens Function() screens, {TramaCatalog? base}) {
    if (!kDebugMode) return;
    _linked = LocalScreens(screens, base: base)..plan();
  }

  /// Forgets what [link] linked (tests).
  @visibleForTesting
  static void unlink() => _linked = null;

  /// [fallback] itself in release and profile builds, and in debug when
  /// nothing is linked and [url] is empty: nothing of this is left in
  /// those builds.
  ///
  /// In a debug build with a base_sdui [link]ed, a source that reads its
  /// screens planned in memory, and [fallback] for the namespaces it does
  /// not have. Otherwise, in a debug build run by `trama dev`, a source
  /// that reads the screens from its server, and [fallback] for what the
  /// server does not have or when it cannot be reached.
  ///
  /// Either way, when a save changes screens (after a hot reload, or when
  /// the server says so), the open ones (`TramaScreen`, `TramaPage`,
  /// `openTramaScreen`, `defer` parts) load again and keep their state
  /// when the new document is compatible; when a plan or an export fails,
  /// they keep the last good version under a thin warning at the top.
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
    if (!kDebugMode) return fallback;
    final linked = _linked;
    if (linked != null) return LocalDevSource(linked, fallback);
    if (server.isEmpty) return fallback;
    return DevSource(Uri.parse(server), fallback);
  }
}
