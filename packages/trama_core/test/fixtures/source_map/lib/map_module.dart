import 'package:trama/widgets.dart';

import 'counter/counter_screen.dart';

final class MapModule extends TramaModule {
  @override
  String get namespace => 'map';

  @override
  List<Screen> get screens => [CounterScreen()];
}
