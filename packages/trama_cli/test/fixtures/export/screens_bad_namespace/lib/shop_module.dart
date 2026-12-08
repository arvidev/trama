import 'package:trama/widgets.dart';

import 'screens.dart';

final class ShopModule extends TramaModule {
  @override
  String get namespace => 'shop';

  @override
  List<Screen> get screens => [HomeScreen(), CartScreen()];
}
