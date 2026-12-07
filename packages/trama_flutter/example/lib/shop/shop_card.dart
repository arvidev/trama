import 'package:example_contracts/contracts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';

/// The design system module of the app: the native `shop.card` component.
void shopWidgets(TramaWidgets registry) =>
    registry.component(const ComponentDefinition(shopCard, buildShopCard));

/// Builds `shop.card` with Material widgets.
Widget buildShopCard(TramaContext c) {
  final subtitle = c.string('subtitle');
  final badge = c.string('badge');
  return Card(
    margin: EdgeInsets.zero,
    child: ListTile(
      title: Text(c.string('title') ?? ''),
      subtitle: subtitle == null ? null : Text(subtitle),
      trailing: badge == null
          ? const Icon(Icons.chevron_right)
          : Chip(label: Text(badge)),
      onTap: c.handler('tap'),
    ),
  );
}
