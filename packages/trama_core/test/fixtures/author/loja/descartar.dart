import 'package:trama/widgets.dart';

final Screen screen = Screen(
  id: 'loja/descartar',
  build: () => Row(
    children: [
      TextButton(onPressed: Do.pop(false), child: const Text('Continuar')),
      FilledButton(onPressed: Do.pop(true), child: const Text('Descartar')),
    ],
  ),
);
