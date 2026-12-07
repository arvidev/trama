import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';
import 'package:trama_components/material.dart';

import 'details_page.dart';
import 'fake_cdn.dart';
import 'step_frame.dart';

/// The app bar title of each server screen opened as a page, by id.
const serverScreenTitles = {'journey/offer': StepTitles.server};

/// Builds the composition root of the journey: everything trama needs,
/// made once in `main` and put above the app with `TramaScope`.
///
/// - `registry`: the widgets the screens may use. `materialComponents` maps
///   the basic catalog (`text`, `column`, `button`, `input`...) to Material
///   widgets; the frozen registry is immutable.
/// - `remote`: where screens are downloaded from, here a [FakeCdn] (pass
///   [cdn] to replace it, as the tests do).
/// - `cache`: the last manifest and every screen file already downloaded.
///   `StorageCache(MemoryStorage())` lasts while the app runs; a real app
///   gives `StorageCache` a storage on disk.
/// - `onRoute`: the native pages that screens may open with
///   `Do.pushNamed(...)`.
/// - `pageRoute`: how a server screen is shown as a page.
/// - [onError] gets every error of every screen; [log] gets one line per
///   screen loaded, opened and closed, from a `LoggingObserver`.
TramaFlutter createJourneyTrama({
  TramaSource? cdn,
  void Function(TramaError error)? onError,
  void Function(String line)? log,
}) {
  final registry = TramaWidgets()
    ..use(materialComponents)
    ..observer(
      LoggingObserver(log ?? debugPrint),
    );
  final registryFreezed = registry.freeze();
  return TramaFlutter(
    registry: registryFreezed,
    remote: cdn ?? FakeCdn(),
    cache: StorageCache(MemoryStorage()),
    onError: onError,
    onRoute: _nativeRoutes,
    pageRoute: _serverScreenPage,
  );
}

/// The `onRoute` of the journey: maps the route names used by screens to
/// native pages. `null` falls back to `Navigator.pushNamed`, which this app
/// does not use, so an unknown route fails with a clear error.
Route<Object?>? _nativeRoutes(RouteSettings settings) =>
    switch (settings.name) {
      DetailsPage.path => DetailsPage.route(settings),
      _ => null,
    };

/// The page of a server screen opened by id (`openTramaScreen` or
/// `Do.push(...)`): the step frame around it and a placeholder while
/// it downloads.
///
/// `TramaFlutter(placeholder:, errorBuilder:)` would give every page the
/// same placeholder; this one names the screen being downloaded, so it
/// copies the `TramaPage` with a [CdnPlaceholder] for its id and a
/// readable error.
Route<Object?> _serverScreenPage(Widget page, RouteSettings settings) {
  final content = switch (page) {
    TramaPage(:final id?, :final params) => TramaPage(
      id,
      params: params,
      placeholder: CdnPlaceholder(id: id),
      errorBuilder: _screenError,
    ),
    _ => page,
  };
  return MaterialPageRoute<Object?>(
    settings: settings,
    builder: (_) => StepFrame(
      title: serverScreenTitles[settings.name] ?? settings.name ?? '',
      child: content,
    ),
  );
}

/// What the user sees when a server screen cannot be opened: no network
/// and nothing cached, a wrong `params`, a screen newer than the app.
Widget _screenError(BuildContext context, Object error) => Center(
  child: Padding(
    padding: const EdgeInsets.all(24),
    child: Text(
      error is TramaError ? error.message : '$error',
      key: const Key('screen-error'),
      textAlign: TextAlign.center,
    ),
  ),
);

/// Shown while a server screen downloads from the [FakeCdn].
class CdnPlaceholder extends StatelessWidget {
  /// The placeholder of the screen [id].
  const CdnPlaceholder({super.key, required this.id});

  /// The screen being downloaded.
  final String id;

  @override
  Widget build(BuildContext context) => Center(
    key: const Key('cdn-loading'),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const CircularProgressIndicator(),
        const SizedBox(height: 16),
        Text('Downloading $id from the CDN…'),
      ],
    ),
  );
}
