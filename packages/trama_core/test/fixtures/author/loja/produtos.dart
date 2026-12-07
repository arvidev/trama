import 'package:trama/widgets.dart';

import '../catalog.dart';
import 'api.dart';
import 'produto.dart' as produto;

final produtos = state<List<Object?>>('produtos', []);
final carregando = state('carregando', false);
final erro = state<String?>('erro', null);
final carrinho = state('carrinho', 0);

final carregar = NamedAction<List<Object?>>(
  'carregar',
  build: (_) {
    final resposta = local<Map<String, Object?>>('resposta');
    return Do.all([
      carregando.set(true),
      fetch(
        api,
        path: '/produtos',
        query: {'pagina': 1},
        result: resposta,
        onError: erro.set(error['message']),
        whenComplete: carregando.set(false),
      ),
      Return(resposta['body']),
    ]);
  },
);

final Screen screen = Screen(
  id: 'loja/produtos',
  onInit: Do.all([
    carregar({}, result: local('lista')),
    produtos.set(local('lista')),
  ]),
  on: {
    'refresh': Handler(
      Do.all([
        carregar({}, result: local('lista')),
        produtos.set(local('lista')),
      ]),
      policy: .restart,
    ),
  },
  build: () => Column(
    children: [
      Text(rotulo(carrinho), key: const Key('carrinho')),
      Visibility(visible: erro.neq(null), child: Text(erro.orElse(''))),
      // The flow tests check the list without a key on purpose.
      // ignore: trama_lint/missing_foreach_key
      ForEach(
        produtos,
        (item) => Cartao(
          titulo: item['nome'],
          onTap: Do.all([
            Do.push(
              produto.screen,
              params: {'id': item['id']},
              into: local('quantidade'),
            ),
            If(
              local<int?>('quantidade').neq(null),
              then: carrinho.set(carrinho + local<int>('quantidade')),
            ),
          ]),
        ),
      ),
    ],
  ),
);
