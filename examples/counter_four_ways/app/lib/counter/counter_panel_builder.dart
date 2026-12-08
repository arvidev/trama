import 'package:counter_four_ways_contracts/contracts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'counter_view.dart';

/// Draws the [CounterPanel] of the trama screens with the Flutter
/// [CounterView]: the count comes from the screen, and the button runs the
/// action the screen gave to `onIncrement`.
final class CounterPanelBuilder extends TramaBuilder<CounterPanel> {
  /// The builder.
  const CounterPanelBuilder();

  @override
  Widget build(BuildContext context, CounterPanel node, TramaBuildScope s) =>
      CounterView(
        count: s.watch(node.count) ?? 0,
        onIncrement: s.handler(node.onIncrement),
      );
}
