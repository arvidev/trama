import 'package:trama/widgets.dart';

final id = param<String>('id');

final Screen screen = Screen(
  id: 'v3/detalhe',
  params: [id],
  build: () => Column(
    key: const Key('detalhe'),
    children: [
      Text('Item $id'),
      FilledButton(onPressed: Do.pop(id), child: const Text('Voltar')),
    ],
  ),
);
