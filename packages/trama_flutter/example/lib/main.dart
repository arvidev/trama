import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';
import 'package:trama_components/material.dart';

import 'journey/details_page.dart';
import 'journey/fake_cdn.dart';
import 'journey/journey_app.dart';
import 'journey/journey_trama.dart';
import 'journey/step_frame.dart';

/// Starts the `trama_flutter` example app at the round-trip journey:
///
/// ```text
/// Start (native) → journey/offer (SDUI from the server)
///   → /flutter-details (native) → local form (SDUI built on the device)
/// ```
///
/// The advanced **trama shop** example (custom design system components,
/// REST service with auth middleware, `defer`, exit guard and persisted draft)
/// opens from the Start page. See `lib/journey/` and `lib/shop/`.
void main() {
  final registry =
      (TramaWidgets()
            ..use(materialComponents)
            ..observer(LoggingObserver(debugPrint)))
          .freeze();

  final trama = TramaFlutter(
    registry: registry,
    remote: FakeCdn(),
    cache: StorageCache(MemoryStorage()),
    onRoute: (settings) => switch (settings.name) {
      DetailsPage.path => DetailsPage.route(settings),
      _ => null,
    },
    pageRoute: (page, settings) {
      final content = switch (page) {
        TramaPage(:final id?, :final params) => TramaPage(
          id,
          params: params,
          placeholder: CdnPlaceholder(id: id),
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
    },
  );

  runApp(JourneyApp(trama: trama));
}
