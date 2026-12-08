import 'package:trama_core/widgets.dart';

/// A component of the design system: one line of an order. The class is
/// the contract (its `fromJson` declares the props and events), what the
/// screens write and what the app decodes; the app pairs it with a
/// builder (in Flutter, a `TramaBuilder<OrderLine>`).
final class OrderLine extends TramaWidget {
  /// A line showing [title], [quantity] and [price].
  const OrderLine({
    super.key,
    required this.title,
    this.quantity,
    this.price,
    this.onTap,
  });

  /// Reads a `shop.orderLine` node.
  factory OrderLine.fromJson(NodeReader r) => OrderLine(
    title: r.requireText('title'),
    quantity: r.integer('quantity'),
    price: r.text('price'),
    onTap: r.event('tap'),
  );

  /// The product name: a text, constant or interpolated (`item.asText`
  /// for an expression as the whole text).
  final String title;

  /// How many units: a variable prop, as `item.field<int>('quantity')`.
  final Value<int>? quantity;

  /// The formatted price, a text.
  final String? price;

  /// The action run when the line is tapped.
  final Action? onTap;

  @override
  String get type => 'shop.orderLine';

  @override
  void encode(NodeWriter w) => w
    ..text('title', title)
    ..value('quantity', quantity)
    ..text('price', price)
    ..event('tap', onTap);
}

/// An action of the app: shows a short message,
/// `{"do": "shop.toast", "message": ...}`. The app pairs it with a
/// `TramaActionHandler<ShowToast>`.
final class ShowToast extends TramaAction {
  /// Shows [message], a constant text or one that interpolates the state.
  ShowToast({required this.message});

  /// Reads the arguments of a `shop.toast` step.
  factory ShowToast.fromJson(ArgsReader r) =>
      ShowToast(message: r.requireText('message'));

  /// The text to show.
  final String message;

  @override
  String get name => 'shop.toast';

  @override
  void encode(ArgsWriter w) => w.text('message', message);
}

/// The contract of a function of the app: formats an amount of money,
/// `shop.money(amount, currency?)`.
const moneySpec = FunctionSpec('shop.money', minArgs: 1, maxArgs: 2);

/// The contract of an API of the app. Screens name it in `fetch`; the app
/// decides host, authentication and retries.
const ordersApi = ServiceSpec('shop.orders', timeout: Duration(seconds: 10));

/// What the screens of this package may use besides the basic catalog: the
/// `catalog` of its `TramaModule` (see `shop_module.dart`).
final shopCatalog = TramaCatalog(
  components: [specOf(OrderLine.fromJson)],
  actions: [actionSpecOf(ShowToast.fromJson)],
  functions: const [moneySpec],
  services: const [ordersApi],
);

/// `shop.money(amount, currency)` as an expression of the DSL.
Expr<String> money(Value<num?> amount, [Value<String?>? currency]) =>
    invoke(moneySpec.name, [amount, ?currency]);
