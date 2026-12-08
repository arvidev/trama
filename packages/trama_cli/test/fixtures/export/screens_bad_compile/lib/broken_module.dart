import 'package:trama/widgets.dart';

final class BrokenModule extends TramaModule {
  @override
  String get namespace => 'broken';

  @override
  List<Screen> get screens => [BrokenScreen()];
}

final class BrokenScreen extends Screen {
  BrokenScreen() : super('broken/screen');

  @override
  Widget build() => Text(missing);
}
