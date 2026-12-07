import 'package:example_contracts/widgets.dart';
import 'package:trama/widgets.dart';

final entries = state('entries', [
  {
    'key': 'counter',
    'screen': 'shop/counter',
    'title': 'Counter',
    'subtitle': 'State, named actions, conditions',
  },
  {
    'key': 'catalog',
    'route': '/catalog',
    'title': 'Catalog',
    'subtitle': 'HTTP through a named service',
  },
  {
    'key': 'tasks',
    'screen': 'shop/tasks',
    'title': 'Tasks',
    'subtitle': 'Lists, binding and document functions',
  },
  {
    'key': 'checkout',
    'screen': 'shop/checkout_form',
    'title': 'Checkout',
    'subtitle': 'Exit guard and a saved draft',
  },
  {
    'key': 'profile',
    'route': '/profile',
    'title': 'Profile',
    'subtitle': 'A native page',
  },
  {
    'key': 'orders',
    'screen': 'shop/orders',
    'title': 'Orders',
    'subtitle': 'Pages of a service, with search and tabs',
  },
]);

final lastResult = state('lastResult', '');

final result = local<Object?>('result');

final screen = Screen(
  id: 'shop/home',
  build: () => SingleChildScrollView(
    padding: const .all(24),
    child: Column(
      crossAxisAlignment: .stretch,
      spacing: 16,
      children: [
        Text(
          'Hello, ${env['user']['name'].orElse('guest')}',
          key: const Key('greeting'),
          style: const TextStyle(fontSize: 28, fontWeight: .bold),
        ),
        ForEach(
          entries,
          (entry) => ShopCard(
            title: entry['title'],
            subtitle: entry['subtitle'],
            onTap: Do.when(
              entry['route'].neq(null),
              then: Do.pushNamed(entry['route']),
              orElse: Do.push(entry['screen'], into: result).then(
                Do.when(
                  result.neq(null),
                  then: Do.set(
                    lastResult,
                    '${entry['title']} returned $result',
                  ),
                ),
              ),
            ),
          ),
          key: (entry) => entry['key'],
        ),
        Visibility(
          visible: lastResult.isNotEmpty,
          child: Text(
            lastResult,
            key: const Key('last-result'),
            style: const TextStyle(color: Color(0xFF2E7D32)),
          ),
        ),
        const Text(
          'Deals (deferred, from the promo team)',
          style: TextStyle(fontWeight: .w500, color: Color(0xFF616161)),
        ),
        const Defer(
          key: Key('deals'),
          source: 'promo/banner',
          placeholder: Container(
            height: 132,
            alignment: .center,
            decoration: BoxDecoration(
              color: Color(0xFFEEEEEE),
              borderRadius: .circular(12),
            ),
            child: CircularProgressIndicator(),
          ),
          error: Text(
            'Deals are not available right now.',
            style: TextStyle(color: Color(0xFFB00020)),
          ),
        ),
      ],
    ),
  ),
);
