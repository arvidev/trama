import 'package:trama/trama.dart' show basicCatalog;
import 'package:trama_core/widgets.dart';

const cartao = ComponentSpec(
  'exemplo.cartao',
  props: {
    'titulo': Prop(PropType.string, required: true),
    'descricao': Prop(PropType.string),
  },
  events: {'tap'},
);

const navegar = ActionSpec(
  'app.navigate',
  args: {'screen': Prop(PropType.string, required: true)},
);

const avisar = ActionSpec(
  'app.toast',
  args: {'message': Prop(PropType.string, required: true)},
);

const reais = FunctionSpec('app.brl', minArgs: 1, maxArgs: 1);

final catalogo = TramaCatalog.merge([
  basicCatalog,
  TramaCatalog(
    components: const [cartao],
    actions: const [navegar, avisar],
    functions: const [reais],
  ),
]);

final class Cartao extends StatelessWidget {
  const Cartao({super.key, required this.titulo, this.descricao, this.onTap});

  final Object titulo;
  final Object? descricao;
  final Action? onTap;

  @override
  Widget build(BuildContext context) => Node(
    cartao,
    key: key,
    props: {'titulo': titulo, 'descricao': descricao},
    on: {'tap': onTap},
  );
}

Action navigate(Object screen) => HostAction(navegar, args: {'screen': screen});

Action toast(Object message) => HostAction(avisar, args: {'message': message});

Expr<String> brl(Object value) => invoke(reais.name, [value]);
