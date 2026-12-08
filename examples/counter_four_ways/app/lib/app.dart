import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'counter/shared_counter.dart';
import 'pages/home_page.dart';

/// The app: one [SharedCounter] for every screen.
///
/// The `TramaSharedScope` sits above the navigator (in `builder`), so every
/// page pushed on it, Flutter or trama, sees the same shared state.
class CounterApp extends StatelessWidget {
  /// The app over [trama] and [counter].
  const CounterApp({super.key, required this.trama, required this.counter});

  /// What the trama screens use and where they come from.
  final TramaFlutter trama;

  /// The count every screen shows.
  final SharedCounter counter;

  @override
  Widget build(BuildContext context) => TramaScope(
    trama: trama,
    child: MaterialApp(
      title: 'Counter four ways',
      theme: ThemeData(colorSchemeSeed: Colors.teal),
      builder: (context, navigator) =>
          TramaSharedScope(state: counter.state, child: navigator!),
      home: HomePage(counter: counter),
    ),
  );
}
