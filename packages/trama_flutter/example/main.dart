/// The smallest app of `trama_flutter`, with no Material: a counter screen
/// written with the DSL of `package:trama`, drawn by three builders of the
/// app on top of `coreWidgets`.
///
/// The complete apps live in the repository, under `examples/`:
///
/// - `examples/trama_only`: an app whose screens are all trama screens;
/// - `examples/counter_four_ways`: Flutter and trama screens sharing one
///   counter;
/// - `examples/micro_sdui`: a base_app showing the screens of two
///   micro_sdui packages, exported by one base_sdui.
library;

import 'package:flutter/widgets.dart';
import 'package:trama/trama.dart' show basicCatalog;
import 'package:trama/widgets.dart' as t;
import 'package:trama_flutter/trama_flutter.dart';

/// The counter, written with the DSL.
final class CounterScreen extends t.Screen {
  /// The screen `demo/counter`.
  CounterScreen() : super('demo/counter');

  /// How many times the button was tapped.
  late final count = t.state('count', 0);

  @override
  t.Widget build() => t.Column(
    mainAxisAlignment: .center,
    spacing: 16,
    children: [
      t.Text('Tapped $count times', style: const t.TextStyle(fontSize: 24)),
      t.FilledButton(
        onPressed: count.set(count + const .literal(1)),
        child: const t.Text('Increment'),
      ),
    ],
  );
}

/// The registry: the core of the protocol and a builder per component the
/// screen uses.
TramaWidgets buildRegistry() => TramaWidgets()
  ..use(coreWidgets)
  ..reserve(basicCatalog)
  ..node(t.Column.fromJson, const ColumnBuilder())
  ..node(t.Text.fromJson, const TextBuilder())
  ..node(t.FilledButton.fromJson, const ButtonBuilder());

/// Draws `column`: the node arrives decoded as a [t.Column].
final class ColumnBuilder extends TramaBuilder<t.Column> {
  /// The builder.
  const ColumnBuilder();

  @override
  Widget build(BuildContext context, t.Column node, TramaBuildScope s) =>
      Column(
        mainAxisAlignment:
            s.enumOfValue(node.mainAxisAlignment, MainAxisAlignment.values) ??
            MainAxisAlignment.start,
        spacing: node.spacing ?? 0,
        children: s.children(node.children),
      );
}

/// Draws `text`; `s.text` evaluates the text and rebuilds this node alone
/// when `count` changes.
final class TextBuilder extends TramaBuilder<t.Text> {
  /// The builder.
  const TextBuilder();

  @override
  Widget build(BuildContext context, t.Text node, TramaBuildScope s) => Text(
    s.text(node.data) ?? '',
    style: TramaValues(context).textStyle(s.raw(node.style)),
  );
}

/// Draws `filledButton` without Material.
final class ButtonBuilder extends TramaBuilder<t.FilledButton> {
  /// The builder.
  const ButtonBuilder();

  @override
  Widget build(BuildContext context, t.FilledButton node, TramaBuildScope s) =>
      GestureDetector(
        onTap: s.handler(node.onPressed),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          color: const Color(0xFF1565C0),
          child: DefaultTextStyle.merge(
            style: const TextStyle(color: Color(0xFFFFFFFF)),
            child: s.child(node.child) ?? const SizedBox.shrink(),
          ),
        ),
      );
}

/// The counter document, generated once from [CounterScreen].
final counter = TramaDocument.parse(CounterScreen().toJson());

void main() {
  final trama = TramaFlutter(registry: buildRegistry().freeze());
  runApp(
    TramaScope(
      trama: trama,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: ColoredBox(
          color: const Color(0xFFFAFAFA),
          child: Center(child: TramaScreen.document(counter)),
        ),
      ),
    ),
  );
}
