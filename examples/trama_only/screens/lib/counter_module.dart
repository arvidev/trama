import 'package:trama/widgets.dart';

import 'counter/counter_screen.dart';
import 'saved/detail_screen.dart';
import 'saved/saved_screen.dart';

/// Every screen of the app, in the namespace `counter`.
///
/// `trama export` finds this class anywhere in `lib/` and writes each
/// screen to `<out>/counter/`.
final class CounterModule extends TramaModule {
  @override
  String get namespace => 'counter';

  @override
  List<Screen> get screens => [CounterScreen(), SavedScreen(), DetailScreen()];
}
