import 'package:trama/widgets.dart';

import 'api.dart';

final id = param<String>('id');
final preco = param<num?>('preco');
final quantidade = state('quantidade', 1);
final alterado = state('alterado', false);

final Screen screen = Screen(
  id: 'loja/produto',
  params: [id, preco],
  canPop: alterado.not(),
  onPopRequest: Do.all([
    Do.push('loja/descartar', into: local('descartar')),
    Return(local<bool?>('descartar').eq(true)),
  ]),
  build: () => Column(
    children: [
      Text('Produto $id', key: const Key('titulo')),
      Text(subtotal(preco.orElse(0), quantidade), key: const Key('subtotal')),
      FilledButton(
        key: const Key('mais'),
        onPressed: Do.all([quantidade.set(quantidade + 1), alterado.set(true)]),
        child: const Text('+'),
      ),
      FilledButton(
        key: const Key('adicionar'),
        onPressed: Handler(
          Do.all([
            // The flow tests drive this request without onError on purpose.
            // ignore: trama_lint/unhandled_request_error
            fetch(
              api,
              method: .post,
              path: '/carrinho/$id',
              body: {'quantidade': quantidade},
            ),
            Do.pop(quantidade),
          ]),
        ),
        child: const Text('Adicionar'),
      ),
    ],
  ),
);
