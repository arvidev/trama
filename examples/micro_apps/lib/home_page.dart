import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'micro_app.dart';

/// The launcher of the base app: one tile per micro-app.
class HomePage extends StatelessWidget {
  /// The launcher of [apps].
  const HomePage({super.key, required this.apps});

  /// The micro-apps to list.
  final List<MicroApp> apps;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Micro-apps')),
    body: ListView(
      children: [
        for (final app in apps)
          ListTile(
            leading: Icon(app.icon),
            title: Text(app.title),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => unawaited(openTramaScreen(context, app.entry)),
          ),
      ],
    ),
  );
}
