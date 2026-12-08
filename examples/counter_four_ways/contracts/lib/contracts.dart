/// The contracts between the trama screens and the app: the components the
/// screens may use besides the basic catalog. The screens write them, the
/// app draws them with builders of its own.
library;

import 'package:trama/widgets.dart';

/// The counter of the app, drawn by the app with Flutter: the count and a
/// button that asks for one more.
///
/// ```dart
/// CounterPanel(count: count, onIncrement: count.set(count + const .literal(1)))
/// ```
final class CounterPanel extends TramaWidget {
  /// A panel that shows [count] and runs [onIncrement] on its button.
  const CounterPanel({super.key, required this.count, this.onIncrement});

  /// Reads a `counter.panel` node.
  factory CounterPanel.fromJson(NodeReader r) => CounterPanel(
    count: r.require<int>('count', PropType.integer),
    onIncrement: r.event('increment'),
  );

  /// The count to show.
  final Value<int> count;

  /// Runs when the button is tapped.
  final Action? onIncrement;

  @override
  String get type => 'counter.panel';

  @override
  void encode(NodeWriter w) => w
    ..value('count', count)
    ..event('increment', onIncrement);
}

/// What the screens are checked against, besides the basic catalog.
final counterCatalog = TramaCatalog(
  components: [specOf(CounterPanel.fromJson)],
);
