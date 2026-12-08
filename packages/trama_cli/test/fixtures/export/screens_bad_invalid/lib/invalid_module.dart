import 'package:trama/widgets.dart';

import 'map/map_screen.dart';

final class InvalidModule extends TramaModule {
  @override
  String get namespace => 'invalid';

  @override
  List<Screen> get screens => [MapScreen()];
}
