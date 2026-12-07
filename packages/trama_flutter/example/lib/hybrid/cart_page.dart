import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'cart_fragments.dart';

/// A native page with two trama fragments in it, both ways:
///
/// - the fragments share the `cart` with each other and with the page
///   (`TramaSharedScope` + `TramaSharedState`): the badge in the app bar
///   follows it with `watch`, and the native coupon field writes it;
/// - the page puts a native widget inside the summary (`hostSlots`), hears
///   the checkout of the items (`onEvent`) and scrolls their list from the
///   app bar (`controller.call`).
class CartPage extends StatefulWidget {
  /// Creates the page.
  const CartPage({super.key});

  /// The route of the page.
  static Route<void> route() =>
      MaterialPageRoute<void>(builder: (_) => const CartPage());

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  /// The state the page shares with its fragments; the page owns it.
  final _checkout = TramaSharedState();
  final _coupon = TextEditingController();
  TramaController? _items;

  @override
  void dispose() {
    _coupon.dispose();
    super.dispose();
  }

  void _checkedOut(TramaEvent event) {
    if (event.name != 'cart.checkout') return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Paid ${event.data}')));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Hybrid cart'),
      actions: [
        ValueListenableBuilder<Object?>(
          valueListenable: _checkout.watch('cart.count'),
          builder: (context, count, _) => Center(
            child: Badge(
              key: const Key('badge'),
              label: Text('${count ?? 0}'),
              child: const Icon(Icons.shopping_cart),
            ),
          ),
        ),
        IconButton(
          key: const Key('to-top'),
          tooltip: 'Back to the first product',
          icon: const Icon(Icons.vertical_align_top),
          onPressed: () => _items?.call(productListId, 'jumpTo', {'offset': 0}),
        ),
      ],
    ),
    body: TramaSharedScope(
      state: _checkout,
      child: Column(
        children: [
          TramaScreen.document(
            summaryDocument,
            hostSlots: {
              'promo': const Chip(
                key: Key('native-promo'),
                avatar: Icon(Icons.local_offer),
                label: Text('Native promo: 10% off with TRAMA10'),
              ),
            },
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('coupon-field'),
                    controller: _coupon,
                    decoration: const InputDecoration(
                      labelText: 'Coupon (native field)',
                    ),
                  ),
                ),
                TextButton(
                  key: const Key('apply-coupon'),
                  onPressed: () =>
                      _checkout.write('cart.coupon', _coupon.text.trim()),
                  child: const Text('Apply'),
                ),
              ],
            ),
          ),
          const Divider(),
          Expanded(
            child: TramaScreen.document(
              itemsDocument,
              onEvent: _checkedOut,
              onController: (controller) => _items = controller,
            ),
          ),
        ],
      ),
    ),
  );
}
