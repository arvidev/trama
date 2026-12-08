import 'package:trama/widgets.dart';

import '../shared/counter_body.dart';
import '../shared/shared_count.dart';

/// "trama only": trama draws the whole screen, app bar included.
final class TramaOnlyScreen extends Screen with SharedCount {
  /// The screen `counter/trama_only`.
  TramaOnlyScreen() : super('counter/trama_only');

  @override
  Widget build() => Scaffold(
    appBar: const AppBar(title: Text('trama only')),
    body: Center(
      child: Column(
        mainAxisSize: .min,
        spacing: 24,
        children: [
          const Text('trama draws this whole screen.'),
          CounterBody(count: count),
        ],
      ),
    ),
  );
}
