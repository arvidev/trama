/// Contracts of Tramarket, an invented grocery delivery marketplace: what
/// its screens may use from the app besides the basic catalog of trama.
///
/// Each component and app action is a class: the screens write it, the app
/// decodes it with its `fromJson` and draws (or runs) it with a builder (or
/// handler) of its own. The screens package exports against
/// [marketCatalog]; the app registers one builder or handler for every
/// class here.
library;

import 'package:trama/widgets.dart';

/// The product tile of the design system: a colored thumbnail, the name,
/// the price and an add button. Built by the app with its own widgets.
final class ProductCard extends TramaWidget {
  /// A tile for a product called [title] costing [price] cents.
  const ProductCard({
    super.key,
    required this.title,
    required this.price,
    this.unit,
    this.badge,
    this.color,
    this.onTap,
    this.onAdd,
  });

  /// Reads a `market.productCard` node.
  factory ProductCard.fromJson(NodeReader r) => ProductCard(
    title: r.requireText('title'),
    price: r.require<int>('price', PropType.integer),
    unit: r.text('unit'),
    badge: r.text('badge'),
    color: r.value<String>('color', PropType.color),
    onTap: r.event('tap'),
    onAdd: r.event('add'),
  );

  /// The name of the product.
  final String title;

  /// The price, in cents.
  final Value<int> price;

  /// The unit it is sold by, such as `kg`.
  final String? unit;

  /// A short label over the thumbnail, such as `-20%`.
  final String? badge;

  /// The color of the thumbnail, `#RRGGBB`.
  final Value<String>? color;

  /// Runs when the tile is tapped.
  final Action? onTap;

  /// Runs when the add button is tapped.
  final Action? onAdd;

  @override
  String get type => 'market.productCard';

  @override
  void encode(NodeWriter w) => w
    ..text('title', title)
    ..value('price', price)
    ..text('unit', unit)
    ..text('badge', badge)
    ..value('color', color)
    ..event('tap', onTap)
    ..event('add', onAdd);
}

/// How long a delivery takes, as a chip with a clock. App 2.0 added it, so
/// app 1.0 opens the older candidate of the screens that use it.
final class DeliveryEta extends TramaWidget {
  /// A chip that says the delivery takes [minutes].
  const DeliveryEta({super.key, required this.minutes, this.express});

  /// Reads a `market.deliveryEta` node.
  factory DeliveryEta.fromJson(NodeReader r) => DeliveryEta(
    minutes: r.require<int>('minutes', PropType.integer),
    express: r.boolean('express'),
  );

  /// How long the delivery takes.
  final Value<int> minutes;

  /// Whether it is an express delivery.
  final Value<bool>? express;

  @override
  String get type => 'market.deliveryEta';

  @override
  void encode(NodeWriter w) => w
    ..value('minutes', minutes)
    ..value('express', express);
}

/// A native map of the store and the delivery address, painted by the
/// app. A trama screen hosting a native component.
final class MapPreview extends TramaWidget {
  /// A map labelled [label], [distanceKm] away from the store.
  const MapPreview({
    super.key,
    required this.label,
    this.distanceKm,
    this.onTap,
  });

  /// Reads a `market.mapPreview` node.
  factory MapPreview.fromJson(NodeReader r) => MapPreview(
    label: r.requireText('label'),
    distanceKm: r.number('distanceKm'),
    onTap: r.event('tap'),
  );

  /// The text over the map.
  final String label;

  /// The distance from the store.
  final Value<double>? distanceKm;

  /// Runs when the map is tapped.
  final Action? onTap;

  @override
  String get type => 'market.mapPreview';

  @override
  void encode(NodeWriter w) => w
    ..text('label', label)
    ..value('distanceKm', distanceKm)
    ..event('tap', onTap);
}

/// Shows a short message at the bottom of the screen.
final class ShowToast extends TramaAction {
  /// Shows [message], a constant text or one that interpolates the state.
  ShowToast({required this.message});

  /// Reads the arguments of a `market.toast` step.
  factory ShowToast.fromJson(ArgsReader r) =>
      ShowToast(message: r.requireText('message'));

  /// The text to show.
  final String message;

  @override
  String get name => 'market.toast';

  @override
  void encode(ArgsWriter w) => w.text('message', message);
}

/// Keeps the session of the signed-in user in the app. The screen hands the
/// token over; from then on the app adds it to every request.
final class SignIn extends TramaAction {
  /// Hands the session of [user] (with its [token]) to the app.
  SignIn({required this.token, required this.user});

  /// Reads the arguments of a `market.signIn` step.
  factory SignIn.fromJson(ArgsReader r) => SignIn(
    token: r.require<String>('token', PropType.string),
    user: r.require<Map<String, Object?>>('user', PropType.map),
  );

  /// The token the app adds to every request.
  final Value<String> token;

  /// The signed-in user.
  final Value<Map<String, Object?>> user;

  @override
  String get name => 'market.signIn';

  @override
  void encode(ArgsWriter w) => w
    ..value('token', token)
    ..value('user', user);
}

/// Forgets the session and goes back to the login screen.
final class SignOut extends TramaAction {
  /// Ends the session.
  SignOut();

  /// Reads a `market.signOut` step.
  factory SignOut.fromJson(ArgsReader r) => SignOut();

  @override
  String get name => 'market.signOut';

  @override
  void encode(ArgsWriter w) {}
}

/// Formats an amount in cents as a price, as `$12.50`.
const formatMoney = FunctionSpec('market.money', minArgs: 1, maxArgs: 1);

/// The REST API of the marketplace. Screens name relative paths only.
const marketApi = ServiceSpec('market.api', timeout: Duration(seconds: 8));

/// Everything above, for the export of the screens.
final marketCatalog = TramaCatalog(
  components: [
    specOf(ProductCard.fromJson),
    specOf(DeliveryEta.fromJson),
    specOf(MapPreview.fromJson),
  ],
  actions: [
    actionSpecOf(ShowToast.fromJson),
    actionSpecOf(SignIn.fromJson),
    actionSpecOf(SignOut.fromJson),
  ],
  functions: const [formatMoney],
  services: const [marketApi],
);
