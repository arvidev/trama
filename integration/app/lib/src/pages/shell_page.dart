import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';

import '../host.dart';
import 'profile_page.dart';

/// The tabs of the shell, each a trama screen.
const shellTabs = [
  ('market/home', 'Home', Icons.storefront),
  ('market/catalog', 'Catalog', Icons.search),
  ('market/cart', 'Cart', Icons.shopping_cart),
  ('market/orders', 'Orders', Icons.receipt_long),
];

/// The native shell after sign-in: a navigation bar whose tabs are trama
/// screens, a cart badge that follows the shared state, and the native
/// profile page.
class ShellPage extends StatefulWidget {
  /// The shell of [host].
  const ShellPage({super.key, required this.host});

  /// The composition root.
  final MarketHost host;

  @override
  State<ShellPage> createState() => ShellPageState();
}

/// The state of [ShellPage]; tests switch tabs through it.
class ShellPageState extends State<ShellPage> {
  int _tab = 0;
  final Map<String, TramaController> _controllers = {};
  bool _deliveryPass = false;

  /// The tab shown.
  int get tab => _tab;

  /// Shows the tab [index] and refreshes its screen.
  void select(int index) {
    setState(() => _tab = index);
    _controllers[shellTabs[index].$1]?.dispatch('refresh');
  }

  Future<void> _openProfile() async {
    final result = await Navigator.of(context).push<Object?>(
      MaterialPageRoute(builder: (_) => ProfilePage(host: widget.host)),
    );
    if (result == 'orders' && mounted) select(3);
  }

  void _onEvent(TramaEvent event) {
    if (event.name == 'order.placed') {
      _controllers['market/orders']?.dispatch('refresh');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(shellTabs[_tab].$2),
      actions: [
        ValueListenableBuilder<Object?>(
          valueListenable: widget.host.shared.watch('cart.count'),
          builder: (context, count, _) => IconButton(
            key: const ValueKey('cart-badge'),
            tooltip: 'Cart',
            onPressed: () => select(2),
            icon: Badge(
              isLabelVisible: count is num && count > 0,
              label: Text('${count ?? 0}', key: const ValueKey('cart-count')),
              child: const Icon(Icons.shopping_cart_outlined),
            ),
          ),
        ),
        IconButton(
          key: const ValueKey('open-profile'),
          tooltip: 'Profile',
          onPressed: () => unawaited(_openProfile()),
          icon: const Icon(Icons.person_outline),
        ),
      ],
    ),
    body: IndexedStack(
      index: _tab,
      children: [
        for (final (id, _, _) in shellTabs)
          TramaScreen(
            id,
            key: ValueKey('tab-$id'),
            onController: (controller) {
              if (controller == null) {
                _controllers.remove(id);
              } else {
                _controllers[id] = controller;
              }
            },
            onEvent: _onEvent,
            hostSlots: {
              if (id == 'market/cart')
                'delivery': SwitchListTile(
                  key: const ValueKey('delivery-pass'),
                  title: const Text('Delivery pass'),
                  subtitle: Text(
                    _deliveryPass ? 'Free delivery' : 'Standard delivery',
                  ),
                  value: _deliveryPass,
                  onChanged: (value) => setState(() => _deliveryPass = value),
                ),
            },
          ),
      ],
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: _tab,
      onDestinationSelected: select,
      destinations: [
        for (final (_, label, icon) in shellTabs)
          NavigationDestination(icon: Icon(icon), label: label),
      ],
    ),
  );
}
