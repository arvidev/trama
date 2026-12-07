import 'package:trama/widgets.dart';

import 'catalog.dart';

final contador = state('contador', 0);

Expr<String> rotulo(Expr<num> n) => when(n.eq(1), '1 clique', '$n cliques');

final somar = NamedAction(
  'somar',
  params: ['passo'],
  build: (p) => contador.set(maxOf(0, contador + p<int>('passo'))),
);

final screen = Screen(
  id: 'exemplo/contador',
  build: () => Padding(
    padding: const .all(24),
    child: Column(
      crossAxisAlignment: .stretch,
      spacing: 16,
      children: [
        Text(
          rotulo(contador),
          key: const Key('rotulo'),
          textAlign: .center,
          style: const TextStyle(fontSize: 32, fontWeight: .bold),
        ),
        Text(
          'Valor: ${brl(contador * 1.5)}',
          key: const Key('valor'),
          textAlign: .center,
          style: const TextStyle(color: Color(0xFF616161)),
        ),
        Row(
          mainAxisAlignment: .center,
          spacing: 16,
          children: [
            OutlinedButton(
              key: const Key('menos'),
              enabled: contador > 0,
              onPressed: somar({'passo': -1}),
              child: const Text('−'),
            ),
            FilledButton(
              key: const Key('mais'),
              onPressed: somar({'passo': 1}),
              child: const Text('+'),
            ),
          ],
        ),
        Visibility(
          visible: contador >= 3,
          child: const Container(
            key: Key('aviso'),
            padding: .all(12),
            decoration: BoxDecoration(
              color: Color(0xFFFFF3E0),
              borderRadius: .circular(8),
            ),
            child: Text(
              'Você passou de dois cliques.',
              textAlign: .center,
              style: TextStyle(color: Color(0xFFE65100)),
            ),
          ),
        ),
      ],
    ),
  ),
);
