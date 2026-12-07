import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'host.dart';

/// The advanced example as an app of its own: a small shop mixing trama
/// screens and native pages.
///
/// The shop tests pump it directly. Inside the journey app the shop is
/// opened with [shopRoute] instead, so both share one `Navigator` while
/// each keeps its own `TramaFlutter`.
class ShopApp extends StatelessWidget {
  /// Creates the app over [host].
  const ShopApp({super.key, required this.host});

  /// The registry, the composition root and the fakes.
  final ShopHost host;

  @override
  Widget build(BuildContext context) => TramaScope(
    trama: host.trama,
    child: MaterialApp(
      title: 'trama shop',
      scaffoldMessengerKey: host.messenger,
      home: ShopHomePage(host: host),
    ),
  );
}

/// The route that opens the shop from another app, as the Start page of
/// the journey does.
///
/// The shop has a `TramaFlutter` of its own (its components, services and
/// middlewares), so the route puts a [TramaScope] with it above the home
/// page; [ShopHost] does the same for every route the shop pushes later.
/// The [ScaffoldMessenger] keyed by `host.messenger` lets the shop show
/// the snack bar of `emit` without owning the `MaterialApp`.
Route<void> shopRoute(ShopHost host) => MaterialPageRoute<void>(
  settings: const RouteSettings(name: '/shop'),
  builder: (_) => TramaScope(
    trama: host.trama,
    child: ScaffoldMessenger(
      key: host.messenger,
      child: ShopHomePage(host: host),
    ),
  ),
);

/// The first page of the shop: a native frame with the `shop/home` trama
/// screen, whose `env.user` follows the signed-in user.
class ShopHomePage extends StatelessWidget {
  /// Creates the page for [host].
  const ShopHomePage({super.key, required this.host});

  /// The app host.
  final ShopHost host;

  @override
  Widget build(BuildContext context) => ScreenFrame(
    title: 'trama shop',
    child: ValueListenableBuilder<String>(
      valueListenable: host.user,
      builder: (context, user, _) => TramaScreen(
        'shop/home',
        env: {
          'user': {'name': user},
        },
      ),
    ),
  );
}
