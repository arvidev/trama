import 'package:trama_core/widgets.dart';

import '../catalog.dart';

const api = ServiceSpec('loja.api');

final catalogoLoja = TramaCatalog.merge([
  catalogo,
  TramaCatalog(services: const [api]),
]);

final rotulo = DocFunction<String>(
  'rotulo',
  (Expr<num> n) => when(n.eq(1), '1 item', '$n itens'),
);

final subtotal = DocFunction<num>(
  'subtotal',
  (Expr<num> preco, Expr<num> quantidade) => preco * quantidade,
);
