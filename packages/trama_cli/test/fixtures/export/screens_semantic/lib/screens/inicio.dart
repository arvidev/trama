import 'package:trama/widgets.dart';

final itens = state<List<Object?>>('itens', []);

final screen = Screen(
  id: 'sem/inicio',
  build: () => Column(
    children: [
      ForEach(
        itens,
        (item) => Text('${item['nome']}', key: const Key('linha')),
        key: (_) => 'fixo',
      ),
      FilledButton(
        onPressed: Do.push('sem/sumida'),
        child: const Text('Abrir'),
      ),
      FilledButton(onPressed: Do.push('sem/outra'), child: const Text('Ir')),
    ],
  ),
);
