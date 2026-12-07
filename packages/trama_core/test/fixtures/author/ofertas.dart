import 'package:trama/widgets.dart';

final ofertas = state('ofertas', [
  {'id': 1, 'nome': 'Cashback de 5%', 'ativa': false},
  {'id': 2, 'nome': 'Frete grátis', 'ativa': true},
]);

Expr<int> ativas() => ofertas.where((o) => o['ativa']).length;

final screen = Screen(
  id: 'ofertas/destaque',
  build: () => Column(
    crossAxisAlignment: .stretch,
    mainAxisSize: .min,
    spacing: 8,
    children: [
      ForEach(
        ofertas,
        (o) => Container(
          padding: const .fromLTRB(16, 4, 8, 4),
          decoration: BoxDecoration(
            color: .dynamic(
              when(
                o['ativa'],
                const Color(0xFFE8F5E9),
                const Color(0xFFF5F5F5),
              ),
            ),
            borderRadius: const .circular(12),
          ),
          child: Row(
            mainAxisAlignment: .spaceBetween,
            children: [
              Text(o['nome']),
              Switch(bind: o.field('ativa')),
            ],
          ),
        ),
        key: (o) => o['id'],
      ),
      Text(
        '${ativas()} de ${ofertas.length} ativa(s)',
        key: const Key('resumo'),
        style: const TextStyle(color: Color(0xFF616161)),
      ),
    ],
  ),
);
