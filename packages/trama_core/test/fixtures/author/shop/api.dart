import 'package:trama_core/widgets.dart';

import '../catalog.dart';

const api = ServiceSpec('shop.api');

final shopCatalog = TramaCatalog.merge([
  catalog,
  TramaCatalog(services: const [api]),
]);

final itemsLabel = DocFunction<String>(
  'itemsLabel',
  (Expr<num> n) => when(
    n.eq(const .literal(1)),
    const .literal('1 item'),
    .literal('$n items'),
  ),
);

final subtotal = DocFunction<num>(
  'subtotal',
  (Expr<num> price, Expr<num> quantity) => price * quantity,
);
