import 'package:micro_sdui/micro_sdui.dart';
import 'package:trama/widgets.dart';

/// Every module the export publishes: the base one and the micro_sdui ones.
final class BaseScreens extends TramaScreens {
  @override
  List<TramaModule> get modules => [BaseModule(), ...MicroScreens().modules];
}

final class BaseModule extends TramaModule {
  @override
  String get namespace => 'base';

  @override
  List<Screen> get screens => [HomeScreen()];
}

final class HomeScreen extends Screen {
  HomeScreen() : super('base/home');

  @override
  Widget build() => const Text('Home');
}
