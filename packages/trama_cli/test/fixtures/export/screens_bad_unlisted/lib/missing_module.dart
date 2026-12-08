import 'package:trama/widgets.dart';

import 'home/home_screen.dart';

final class MissingModule extends TramaModule {
  @override
  String get namespace => 'missing';

  @override
  List<Screen> get screens => [HomeScreen()];
}
