import 'package:trama/widgets.dart';

import 'home.dart';
import 'other.dart';

final class SemanticModule extends TramaModule {
  @override
  String get namespace => 'semantic';

  @override
  List<Screen> get screens => [HomeScreen(), OtherScreen()];
}
