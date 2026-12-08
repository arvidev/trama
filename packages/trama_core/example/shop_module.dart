import 'package:trama/widgets.dart';

import 'design_system.dart';
import 'screens/confirm.dart';
import 'screens/order_details.dart';

/// The screens of the namespace `shop`, validated against [shopCatalog]:
/// what `trama export` finds scanning the `lib/` of a screens package.
final class ShopModule extends TramaModule {
  @override
  String get namespace => 'shop';

  @override
  TramaCatalog get catalog => shopCatalog;

  @override
  List<Screen> get screens => [OrderDetailsScreen(), ConfirmScreen()];
}
