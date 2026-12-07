import 'package:trama/widgets.dart';

final deals = state('deals', [
  {'id': 1, 'name': '5% cashback', 'active': false},
  {'id': 2, 'name': 'Free shipping', 'active': true},
]);

Expr<int> activeCount() => deals.where((d) => d['active']).length;

final screen = Screen(
  id: 'promo/banner',
  build: () => Column(
    crossAxisAlignment: .stretch,
    mainAxisSize: .min,
    spacing: 8,
    children: [
      Text(
        'Deals for ${env['user']['name'].orElse('everyone')}',
        key: const Key('title'),
        style: const TextStyle(fontWeight: .bold),
      ),
      ForEach(
        deals,
        (d) => Container(
          padding: const .fromLTRB(16, 4, 8, 4),
          decoration: BoxDecoration(
            color: .dynamic(
              when(
                d['active'],
                const Color(0xFFE8F5E9),
                const Color(0xFFF5F5F5),
              ),
            ),
            borderRadius: const .circular(12),
          ),
          child: Row(
            mainAxisAlignment: .spaceBetween,
            children: [
              Text(d['name']),
              Switch(bind: d.field('active')),
            ],
          ),
        ),
        key: (d) => d['id'],
      ),
      Text(
        '${activeCount()} of ${deals.length} active',
        key: const Key('summary'),
        style: const TextStyle(color: Color(0xFF616161)),
      ),
    ],
  ),
);
