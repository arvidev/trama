import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'home_page.dart';
import 'micro_app.dart';

/// The base app: the launcher of [apps] over one [TramaScope]. The
/// micro-apps navigate inside and between themselves with their own
/// screens.
class BaseApp extends StatelessWidget {
  /// The base app over [trama], hosting [apps].
  const BaseApp({super.key, required this.trama, required this.apps});

  /// What the screens use and where they come from.
  final TramaFlutter trama;

  /// The micro-apps the launcher lists.
  final List<MicroApp> apps;

  @override
  Widget build(BuildContext context) => TramaScope(
    trama: trama,
    child: MaterialApp(
      title: 'Micro-apps',
      theme: ThemeData(colorSchemeSeed: Colors.deepPurple),
      home: HomePage(apps: apps),
    ),
  );
}
