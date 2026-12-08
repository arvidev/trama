import 'package:market_contracts/contracts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';

/// The design system of Tramarket as a module of the registry: the builders
/// of the components of the contracts.
///
/// [withDeliveryEta] false is app 1.0, released before `market.deliveryEta`.
void Function(TramaWidgets) marketComponents({bool withDeliveryEta = true}) =>
    (widgets) {
      widgets
        ..node(ProductCard.fromJson, const ProductCardBuilder())
        ..node(MapPreview.fromJson, const MapPreviewBuilder());
      if (withDeliveryEta) {
        widgets.node(DeliveryEta.fromJson, const DeliveryEtaBuilder());
      }
    };

/// `$12.50` for 1250 cents.
String formatCents(Object? cents) {
  final value = cents is num ? cents : 0;
  return '\$${(value / 100).toStringAsFixed(2)}';
}

/// Draws `market.productCard` as a Material list tile.
final class ProductCardBuilder extends TramaBuilder<ProductCard> {
  /// The builder.
  const ProductCardBuilder();

  @override
  Widget build(BuildContext context, ProductCard node, TramaBuildScope s) {
    final title = s.text(node.title) ?? '';
    final badge = s.text(node.badge);
    final unit = s.text(node.unit);
    final onAdd = s.handler(node.onAdd);
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        onTap: s.handler(node.onTap),
        leading: Badge(
          isLabelVisible: badge != null,
          label: Text(badge ?? ''),
          child: CircleAvatar(
            backgroundColor:
                TramaStyle.color(s.raw(node.color)) ?? Colors.green.shade200,
            child: Text(title.isEmpty ? '?' : title[0]),
          ),
        ),
        title: Text(title),
        subtitle: Text(
          '${formatCents(s.watch(node.price))}'
          '${unit == null ? '' : ' / $unit'}',
        ),
        trailing: onAdd == null
            ? null
            : IconButton.filledTonal(
                key: ValueKey('add-$title'),
                tooltip: 'Add $title',
                onPressed: onAdd,
                icon: const Icon(Icons.add_shopping_cart),
              ),
      ),
    );
  }
}

/// Draws `market.deliveryEta` as a chip with a clock (a bolt when
/// express).
final class DeliveryEtaBuilder extends TramaBuilder<DeliveryEta> {
  /// The builder.
  const DeliveryEtaBuilder();

  @override
  Widget build(BuildContext context, DeliveryEta node, TramaBuildScope s) {
    final express = s.watch(node.express) ?? false;
    return Align(
      alignment: Alignment.centerLeft,
      child: Chip(
        key: const ValueKey('delivery-eta'),
        avatar: Icon(express ? Icons.bolt : Icons.schedule),
        label: Text('Arrives in ${s.watch(node.minutes) ?? 0} min'),
      ),
    );
  }
}

/// Draws `market.mapPreview` with the native [MapPreviewWidget].
final class MapPreviewBuilder extends TramaBuilder<MapPreview> {
  /// The builder.
  const MapPreviewBuilder();

  @override
  Widget build(BuildContext context, MapPreview node, TramaBuildScope s) =>
      MapPreviewWidget(
        label: s.text(node.label) ?? '',
        distanceKm: s.watch(node.distanceKm),
        onTap: s.handler(node.onTap),
      );
}

/// A native map: the store, the address and the road between them, painted
/// by the app.
class MapPreviewWidget extends StatelessWidget {
  /// A map labelled [label].
  const MapPreviewWidget({
    super.key,
    required this.label,
    this.distanceKm,
    this.onTap,
  });

  /// The address.
  final String label;

  /// How far it is from the store.
  final double? distanceKm;

  /// Runs on tap.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: onTap != null,
      label: 'Map of $label',
      child: GestureDetector(
        key: const ValueKey('native-map'),
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            height: 120,
            child: CustomPaint(
              painter: _MapPainter(scheme.primary, scheme.surfaceContainer),
              child: Align(
                alignment: Alignment.bottomLeft,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(
                    distanceKm == null
                        ? label
                        : '$label · ${distanceKm!.toStringAsFixed(1)} km',
                    key: const ValueKey('map-label'),
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class _MapPainter extends CustomPainter {
  _MapPainter(this.road, this.ground);

  final Color road;
  final Color ground;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = ground);
    final grid = Paint()
      ..color = road.withValues(alpha: 0.12)
      ..strokeWidth = 1;
    for (var x = 0.0; x < size.width; x += 24) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (var y = 0.0; y < size.height; y += 24) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    final store = Offset(size.width * 0.2, size.height * 0.3);
    final home = Offset(size.width * 0.75, size.height * 0.55);
    canvas
      ..drawLine(
        store,
        home,
        Paint()
          ..color = road
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round,
      )
      ..drawCircle(store, 8, Paint()..color = road)
      ..drawCircle(home, 10, Paint()..color = Colors.redAccent);
  }

  @override
  bool shouldRepaint(_MapPainter oldDelegate) =>
      oldDelegate.road != road || oldDelegate.ground != ground;
}
