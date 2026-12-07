import 'package:trama/widgets.dart';

import '../catalog.dart';
import 'detalhe.dart' as detalhe;

final itens = state<List<Object?>>('itens', []);

final Screen screen = Screen(
  id: 'v3/lista',
  onInit: Do.all([
    fetch(api, path: '/itens', result: local('r')),
    itens.set(local<Map<String, Object?>>('r')['body']),
  ]),
  build: () => Column(
    children: [
      ForEach(
        itens,
        (item) => TextButton(
          onPressed: Do.push(detalhe.screen, params: {'id': item['id']}),
          child: Text(item['nome']),
        ),
      ),
    ],
  ),
);
