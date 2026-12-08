/// A counter screen written with the DSL of `package:trama` and drawn with
/// `materialComponents`.
///
/// The complete apps live in the repository, under `examples/`:
///
/// - `examples/trama_only`: an app whose screens are all trama screens;
/// - `examples/counter_four_ways`: Flutter and trama screens sharing one
///   counter;
/// - `examples/micro_sdui`: a base_app showing the screens of two
///   micro_sdui packages, exported by one base_sdui.
///
/// Apps that use trama build with `--no-tree-shake-icons`: the icons of
/// the screens are built from their code points, so the app keeps the
/// whole icon font.
library;

import 'package:material_ui/material_ui.dart';
import 'package:trama/widgets.dart' as t;
import 'package:trama_components/material.dart';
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
    crossAxisAlignment: .stretch,
    spacing: 16,
    children: [
      t.Text(
        'Tapped $count times',
        textAlign: .center,
        style: const t.TextStyle(fontSize: 24),
      ),
      t.FilledButton(
        onPressed: count.set(count + const .literal(1)),
        child: const t.Text('Tap me'),
      ),
    ],
  );
}

/// The counter document, generated once from [CounterScreen].
final counter = TramaDocument.parse(CounterScreen().toJson());

void main() {
  final trama = TramaFlutter(
    registry: (TramaWidgets()..use(materialComponents)).freeze(),
  );
  runApp(
    TramaScope(
      trama: trama,
      child: MaterialApp(
        home: Scaffold(
          appBar: AppBar(title: const Text('trama_components')),
          body: Center(child: TramaScreen.document(counter)),
        ),
      ),
    ),
  );
}
