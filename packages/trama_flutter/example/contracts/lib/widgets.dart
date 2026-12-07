/// Authoring DSL for the contracts of the shop: the `ShopCard` widget, the
/// `toast` action and the `money` function.
library;

import 'package:trama/widgets.dart';

import 'contracts.dart';

export 'contracts.dart';

/// The `shop.card` component of the design system.
final class ShopCard extends StatelessWidget {
  /// A card with [title], an optional [subtitle] and [badge].
  const ShopCard({
    super.key,
    required this.title,
    this.subtitle,
    this.badge,
    this.onTap,
  });

  /// The main line; a text or an expression.
  final Object title;

  /// The second line.
  final Object? subtitle;

  /// A short label at the end of the card.
  final Object? badge;

  /// The action run on tap.
  final Action? onTap;

  @override
  Widget build(BuildContext context) => Node(
    shopCard,
    key: key,
    props: {'title': title, 'subtitle': subtitle, 'badge': badge},
    on: {'tap': onTap},
  );
}

/// Shows [message] at the bottom of the screen.
Action toast(Object message) => Do.call(showToast, {'message': message});

/// [value] formatted as a price.
Expr<String> money(Object value) => invoke(formatMoney.name, [value]);
