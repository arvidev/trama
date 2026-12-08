// A screen written with the trama DSL, its module, and the export of the
// module in memory: `dart run example/main.dart` prints the manifest and
// the JSON of the screen, as `trama export` would write them.
import 'dart:convert';
import 'dart:io';

import 'package:trama/export.dart';
import 'package:trama/widgets.dart';

/// A counter: a state, a text that reads it and a button that changes it.
final class CounterScreen extends Screen {
  /// Creates the screen `demo/counter`.
  CounterScreen() : super('demo/counter');

  /// The count, starting at 0.
  late final count = state('count', 0);

  @override
  Widget build() => Column(
    spacing: 12,
    children: [
      Text('Count: $count'),
      FilledButton(
        onPressed: Do.set(count, count + const .literal(1)),
        child: const Text('+'),
      ),
    ],
  );
}

/// The screens of the namespace `demo`.
final class DemoModule extends TramaModule {
  @override
  String get namespace => 'demo';

  @override
  List<Screen> get screens => [CounterScreen()];
}

void main() {
  final plan = planModule(DemoModule());
  for (final issue in plan.diagnostics) {
    stdout.writeln(issue);
  }
  if (plan.hasErrors) return;
  const json = JsonEncoder.withIndent('  ');
  stdout.writeln(json.convert(plan.manifest!.toJson()));
  for (final MapEntry(:key, :value) in plan.files.entries) {
    stdout.writeln('--- $key');
    stdout.writeln(utf8.decode(value));
  }
}
