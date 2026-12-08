import 'package:trama/widgets.dart';

final offers = state('offers', [
  {'id': 1, 'name': '5% cashback', 'active': false},
  {'id': 2, 'name': 'Free shipping', 'active': true},
]);

Expr<int> activeCount() => offers.where((o) => o['active'].cast()).length;

final class OffersScreen extends Screen {
  OffersScreen() : super('offers/featured');

  @override
  Widget build() => Column(
    crossAxisAlignment: .stretch,
    mainAxisSize: .min,
    spacing: 8,
    children: [
      ForEach(
        offers,
        (o) => Container(
          padding: const .fromLTRB(16, 4, 8, 4),
          decoration: BoxDecoration(
            color: .of(
              when(
                o['active'].cast(),
                const Color(0xFFE8F5E9),
                const Color(0xFFF5F5F5),
              ),
            ),
            borderRadius: const .circular(12),
          ),
          child: Row(
            mainAxisAlignment: .spaceBetween,
            children: [
              Text(o['name'].asText),
              Switch(bind: o.field('active')),
            ],
          ),
        ),
        key: (o) => o['id'],
      ),
      Text(
        '${activeCount()} of ${offers.length} active',
        key: const Key('summary'),
        style: const TextStyle(color: Color(0xFF616161)),
      ),
    ],
  );
}
