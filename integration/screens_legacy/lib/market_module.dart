import 'package:market_contracts/contracts.dart';
import 'package:trama/widgets.dart';

import 'product_screen.dart';

/// The `market/product` published before app 2.0, which app 1.0 opens.
final class MarketModule extends TramaModule {
  @override
  String get namespace => 'market';

  @override
  TramaCatalog get catalog => marketCatalog;

  @override
  List<Screen> get screens => [ProductScreen()];
}
