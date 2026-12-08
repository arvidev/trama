import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';

import '../counter/shared_counter.dart';
import 'flutter_only_page.dart';
import 'flutter_with_trama_page.dart';

/// The four screens of the app, one per way of mixing Flutter and trama.
class HomePage extends StatelessWidget {
  /// The home of [counter].
  const HomePage({super.key, required this.counter});

  /// The count of the app, shown here too.
  final SharedCounter counter;

  void _push(BuildContext context, Widget page) => unawaited(
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page)),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: ListenableBuilder(
        listenable: counter.changes,
        builder: (context, _) => Text('Count: ${counter.value}'),
      ),
    ),
    body: ListView(
      children: [
        ListTile(
          title: const Text('Flutter only'),
          subtitle: const Text('A Flutter page'),
          onTap: () => _push(context, FlutterOnlyPage(counter: counter)),
        ),
        ListTile(
          title: const Text('trama only'),
          subtitle: const Text('A trama screen'),
          onTap: () =>
              unawaited(openTramaScreen(context, 'counter/trama_only')),
        ),
        ListTile(
          title: const Text('Flutter with trama'),
          subtitle: const Text('A Flutter page with a trama fragment'),
          onTap: () => _push(context, const FlutterWithTramaPage()),
        ),
        ListTile(
          title: const Text('trama with Flutter'),
          subtitle: const Text('A trama screen with a Flutter component'),
          onTap: () =>
              unawaited(openTramaScreen(context, 'counter/trama_with_flutter')),
        ),
      ],
    ),
  );
}
