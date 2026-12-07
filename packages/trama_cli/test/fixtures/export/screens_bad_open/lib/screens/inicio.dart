import 'package:trama/widgets.dart';

final screen = Screen(
  id: 'ruim/inicio',
  build: () => FilledButton(
    onPressed: Do.push('ruim/detalhe', params: {'codigo': 1}),
    child: const Text('Abrir'),
  ),
);
