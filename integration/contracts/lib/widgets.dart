/// The DSL of the contracts of Tramarket: widgets, actions and functions
/// the screens write with.
library;

import 'package:trama/widgets.dart';

import 'contracts.dart';

export 'contracts.dart';

/// The `market.productCard` component.
final class ProductCard extends StatelessWidget {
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

  /// The name of the product.
  final Object title;

  /// The price, in cents.
  final Object price;

  /// The unit it is sold by, such as `kg`.
  final Object? unit;

  /// A short label over the thumbnail, such as `-20%`.
  final Object? badge;

  /// The color of the thumbnail, `#RRGGBB`.
  final Object? color;

  /// Runs when the tile is tapped.
  final Action? onTap;

  /// Runs when the add button is tapped.
  final Action? onAdd;

  @override
  Widget build(BuildContext context) => Node(
    productCard,
    key: key,
    props: {
      'title': title,
      'price': price,
      'unit': unit,
      'badge': badge,
      'color': color,
    },
    on: {'tap': onTap, 'add': onAdd},
  );
}

/// The `market.deliveryEta` component.
final class DeliveryEta extends StatelessWidget {
  /// A chip that says the delivery takes [minutes].
  const DeliveryEta({super.key, required this.minutes, this.express});

  /// How long the delivery takes.
  final Object minutes;

  /// Whether it is an express delivery.
  final Object? express;

  @override
  Widget build(BuildContext context) => Node(
    deliveryEta,
    key: key,
    props: {'minutes': minutes, 'express': express},
  );
}

/// The `market.mapPreview` component, painted by the app.
final class MapPreview extends StatelessWidget {
  /// A map labelled [label], [distanceKm] away from the store.
  const MapPreview({
    super.key,
    required this.label,
    this.distanceKm,
    this.onTap,
  });

  /// The text over the map.
  final Object label;

  /// The distance from the store.
  final Object? distanceKm;

  /// Runs when the map is tapped.
  final Action? onTap;

  @override
  Widget build(BuildContext context) => Node(
    mapPreview,
    key: key,
    props: {'label': label, 'distanceKm': distanceKm},
    on: {'tap': onTap},
  );
}

/// Shows [message] at the bottom of the screen.
Action toast(Object message) => Do.call(showToast, {'message': message});

/// Hands the session of [user] to the app.
Action signInWith({required Object token, required Object user}) =>
    Do.call(signIn, {'token': token, 'user': user});

/// Ends the session.
Action signOutNow() => Do.call(signOut, const {});

/// [cents] formatted as a price.
Expr<String> money(Object cents) => invoke(formatMoney.name, [cents]);
