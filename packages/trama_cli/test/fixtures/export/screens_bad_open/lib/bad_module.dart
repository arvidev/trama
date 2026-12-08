import 'package:trama/widgets.dart';

import 'detail.dart';
import 'home.dart';

final class BadModule extends TramaModule {
  @override
  String get namespace => 'bad';

  @override
  List<Screen> get screens => [HomeScreen(), DetailScreen()];
}
