import 'package:counter_four_ways_contracts/contracts.dart';
import 'package:trama/widgets.dart';

import '../shared/shared_count.dart';

/// "trama with Flutter": trama draws the screen, and the counter in it is
/// [CounterPanel], a component the app draws with Flutter. The screen
/// hands it the count and tells it what its button does.
final class TramaWithFlutterScreen extends Screen with SharedCount {
  /// The screen `counter/trama_with_flutter`.
  TramaWithFlutterScreen() : super('counter/trama_with_flutter');

  @override
  Widget build() => Scaffold(
    appBar: const AppBar(title: Text('trama with Flutter')),
    body: Center(
      child: Column(
        mainAxisSize: .min,
        spacing: 24,
        children: [
          const Text('trama draws this screen; Flutter draws the counter.'),
          CounterPanel(
            count: count,
            onIncrement: count.set(count + const .literal(1)),
          ),
        ],
      ),
    ),
  );
}
