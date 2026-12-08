import 'package:counter_four_ways_contracts/contracts.dart';
import 'package:trama/widgets.dart';

import 'fragment/counter_fragment.dart';
import 'trama_only/trama_only_screen.dart';
import 'trama_with_flutter/trama_with_flutter_screen.dart';

/// The trama screens of the app, in the namespace `counter`, checked
/// against [counterCatalog]. Every one of them shares the count.
final class CounterModule extends TramaModule {
  @override
  String get namespace => 'counter';

  @override
  TramaCatalog get catalog => counterCatalog;

  @override
  List<Screen> get screens => [
    TramaOnlyScreen(),
    TramaWithFlutterScreen(),
    CounterFragment(),
  ];
}
