import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';

/// The shell: a `MaterialApp` whose first page is the trama screen
/// `counter/home`. Every other page is pushed by the screens themselves.
class CounterApp extends StatelessWidget {
  /// The app over [trama].
  const CounterApp({super.key, required this.trama});

  /// What the screens use and where they come from.
  final TramaFlutter trama;

  @override
  Widget build(BuildContext context) => TramaScope(
    trama: trama,
    child: MaterialApp(
      title: 'trama only',
      theme: ThemeData(colorSchemeSeed: Colors.indigo),
      home: const TramaPage('counter/home'),
    ),
  );
}
