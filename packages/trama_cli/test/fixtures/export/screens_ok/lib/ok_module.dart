import 'package:trama/widgets.dart';

import 'contracts.dart';
import 'features/account/profile.dart';
import 'features/home/home_screen.dart';

final class OkModule extends TramaModule {
  @override
  String get namespace => 'ok';

  @override
  TramaCatalog get catalog => contracts;

  @override
  List<Screen> get screens => [HomeScreen(), ProfileScreen(), _AboutScreen()];
}

/// A private screen: the export finds it by its name.
final class _AboutScreen extends Screen {
  _AboutScreen() : super('ok/about');

  @override
  Widget build() => const Text('About');
}
