import 'package:trama_core/widgets.dart';

/// The contract of a component of the design system: one line of an order.
///
/// The app registers a builder for it (in Flutter, a `ComponentBuilder`);
/// the screens use it through [OrderLine].
const orderLine = ComponentSpec(
  'shop.orderLine',
  props: {
    'title': Prop(PropType.string, required: true),
    'quantity': Prop(PropType.integer),
    'price': Prop(PropType.string),
  },
  events: {'tap'},
);

/// The contract of an action of the app: shows a short message.
const toastSpec = ActionSpec(
  'shop.toast',
  args: {'message': Prop(PropType.string, required: true)},
);

/// The contract of a function of the app: formats an amount of money,
/// `shop.money(amount, currency?)`.
const moneySpec = FunctionSpec('shop.money', minArgs: 1, maxArgs: 2);

/// The contract of an API of the app. Screens name it in `fetch`; the app
/// decides host, authentication and retries.
const ordersApi = ServiceSpec('shop.orders', timeout: Duration(seconds: 10));

/// What the screens of this package may use besides the basic catalog. In a
/// screens package this is `lib/catalog.dart`, read by `trama export`.
final catalog = TramaCatalog(
  components: const [orderLine],
  actions: const [toastSpec],
  functions: const [moneySpec],
  services: const [ordersApi],
);

/// [orderLine] as a widget of the DSL, so a screen writes
/// `OrderLine(title: ..., onTap: ...)` instead of a raw `Node`.
final class OrderLine extends StatelessWidget {
  /// A line showing [title], [quantity] and [price].
  const OrderLine({
    super.key,
    required this.title,
    this.quantity,
    this.price,
    this.onTap,
  });

  /// The product name; a text or an expression.
  final Object title;

  /// How many units.
  final Object? quantity;

  /// The formatted price.
  final Object? price;

  /// The action run when the line is tapped.
  final Action? onTap;

  @override
  Widget build(BuildContext context) => Node(
    orderLine,
    key: key,
    props: {'title': title, 'quantity': quantity, 'price': price},
    on: {'tap': onTap},
  );
}

/// `{"do": "shop.toast", "message": ...}`.
Action toast(Object message) => Do.call(toastSpec, {'message': message});

/// `shop.money(amount, currency)` as an expression of the DSL.
Expr<String> money(Object amount, [Object? currency]) =>
    invoke(moneySpec.name, [amount, ?currency]);
