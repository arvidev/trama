import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';

import '../shop/host.dart';
import 'start_page.dart';

/// The example app: a `MaterialApp` whose first page is the native
/// [StartPage], with the trama root of the journey above it.
///
/// [TramaScope] is how screens and `openTramaScreen` find the root: there
/// is no global, so two roots can live in one app (the advanced shop
/// brings its own).
class JourneyApp extends StatelessWidget {
  /// The app over [trama]. [shopHost] builds the host of the advanced
  /// shop.
  const JourneyApp({
    super.key,
    required this.trama,
    this.shopHost = ShopHost.new,
  });

  /// The composition root, from `createJourneyTrama`.
  final TramaFlutter trama;

  /// Builds the host of the advanced shop each time it opens.
  final ShopHost Function() shopHost;

  @override
  Widget build(BuildContext context) => TramaScope(
    trama: trama,
    child: MaterialApp(
      title: 'trama example',
      home: StartPage(shopHost: shopHost),
    ),
  );
}
