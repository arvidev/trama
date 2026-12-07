import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';

import '../host.dart';

/// The native profile page, opened by the home screen with
/// `Do.pushNamed('/profile')`.
///
/// - switches the signed-in user, which reaches the home screen and its
///   deferred deals through `env`;
/// - keeps a native like counter next to an embedded trama screen
///   (`promo/banner`), each with its own state;
/// - opens trama screens and waits for their result: the checkout with
///   `openTramaScreen`, the tasks with `TramaPage.route`;
/// - turns the fake API outage on and off.
class ProfilePage extends StatefulWidget {
  /// Creates the page for [host].
  const ProfilePage({super.key, required this.host});

  /// The app host.
  final ShopHost host;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

/// Native state of the page: the likes and the last order.
class _ProfilePageState extends State<ProfilePage> {
  /// A native counter, independent of the embedded screen.
  int _likes = 0;

  /// The last order returned by the checkout screen.
  String _order = 'No order yet.';

  /// The host of the page.
  ShopHost get host => widget.host;

  /// Moves to the next of [ShopHost.users]; screens follow through `env`.
  void _switchUser() {
    const users = ShopHost.users;
    host.user.value =
        users[(users.indexOf(host.user.value) + 1) % users.length];
  }

  /// Opens the checkout and shows the order it closes with.
  Future<void> _checkout() async {
    final result = await openTramaScreen(context, 'shop/checkout_form');
    if (!mounted) return;
    setState(
      () => _order = switch (result) {
        {'name': final name, 'address': final address} =>
          'Last order: $name, $address',
        _ => 'Checkout left without an order.',
      },
    );
  }

  /// Pushes the tasks screen with `TramaPage.route`.
  void _tasks() => unawaited(
    Navigator.of(context)
        .push(TramaPage.route('shop/tasks', trama: TramaScope.of(context))),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Profile')),
    body: ValueListenableBuilder<String>(
      valueListenable: host.user,
      builder: (context, user, _) => ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            'Signed in as $user',
            key: const Key('signed-in'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            key: const Key('switch-user'),
            onPressed: _switchUser,
            child: const Text('Switch user'),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Text('Native likes: $_likes', key: const Key('likes')),
              const Spacer(),
              IconButton(
                key: const Key('like'),
                icon: const Icon(Icons.thumb_up),
                onPressed: () => setState(() => _likes++),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TramaScreen(
            'promo/banner',
            env: {
              'user': {'name': user},
            },
          ),
          const SizedBox(height: 24),
          FilledButton(
            key: const Key('checkout'),
            onPressed: _checkout,
            child: const Text('Checkout'),
          ),
          const SizedBox(height: 8),
          Text(_order, key: const Key('order')),
          const SizedBox(height: 16),
          OutlinedButton(
            key: const Key('tasks'),
            onPressed: _tasks,
            child: const Text('My tasks'),
          ),
          const SizedBox(height: 16),
          SwitchListTile(
            key: const Key('outage'),
            title: const Text('Simulate an API outage'),
            value: host.api.outage != null,
            onChanged: (value) =>
                setState(() => host.api.outage = value ? 503 : null),
          ),
        ],
      ),
    ),
  );
}
