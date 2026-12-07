import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';

import '../hybrid/cart_page.dart';
import '../shop/host.dart';
import '../shop/shop_app.dart';
import 'step_frame.dart';

/// Step 1 of the journey: a native Flutter page, the kind every app has.
///
/// It opens the server screen with `openTramaScreen` and waits: the
/// `Future` completes with the value the screen passes to `pop`, or
/// `null` when the user goes back without it. The value is a trail of the
/// steps it went through, shown as `Start ← offer ← details ← local form`.
class StartPage extends StatefulWidget {
  /// Creates the page. [shopHost] builds the host of the advanced shop
  /// each time it is opened; the tests pass one over in-memory files.
  const StartPage({super.key, this.shopHost = ShopHost.new});

  /// Builds a fresh host for the advanced shop.
  final ShopHost Function() shopHost;

  @override
  State<StartPage> createState() => _StartPageState();
}

/// Holds the last result of the journey.
class _StartPageState extends State<StartPage> {
  /// The trail that came back, or a hint before the first run.
  String _result = 'Nothing came back yet.';

  /// Opens `journey/offer` from the server with two `params` and shows
  /// what comes back.
  ///
  /// The screen declares both params; a missing or mistyped one fails the
  /// open with a readable error instead of a broken screen.
  Future<void> _openServerScreen() async {
    final result = await openTramaScreen(
      context,
      'journey/offer',
      params: {'customer': 'Ada', 'pricePerSeat': 12},
    );
    if (!mounted) return;
    setState(
      () => _result = result == null
          ? 'You came back without a result.'
          : 'Start ← $result',
    );
  }

  /// Opens the advanced shop, which has a trama root of its own.
  void _openShop() =>
      unawaited(Navigator.of(context).push(shopRoute(widget.shopHost())));

  @override
  Widget build(BuildContext context) => StepFrame(
    title: StepTitles.start,
    child: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          'A journey through four pages',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 12),
        const Text(
          '1. This page is native Flutter.\n'
          '2. The button opens a screen the app downloads from the server '
          '(a simulated CDN) as JSON.\n'
          '3. That screen opens a native Flutter page.\n'
          '4. The native page opens a form built in code on the device.\n\n'
          'Each page hands a value back to the one before it, all the way '
          'back here.',
        ),
        const SizedBox(height: 24),
        FilledButton(
          key: const Key('open-server-screen'),
          onPressed: _openServerScreen,
          child: const Text('Open the server screen'),
        ),
        const SizedBox(height: 16),
        Text(
          _result,
          key: const Key('journey-result'),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 48),
        const Divider(),
        OutlinedButton(
          key: const Key('open-shop'),
          onPressed: _openShop,
          child: const Text('More examples (advanced shop)'),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          key: const Key('open-hybrid'),
          onPressed: () =>
              unawaited(Navigator.of(context).push(CartPage.route())),
          child: const Text('Hybrid page (trama fragments + native widgets)'),
        ),
      ],
    ),
  );
}
