import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';

/// "Flutter with trama": a Flutter page with the trama fragment
/// `counter/fragment` inside it. The fragment shares the count through the
/// `TramaSharedScope` of the app, so the page needs nothing else.
class FlutterWithTramaPage extends StatelessWidget {
  /// The page.
  const FlutterWithTramaPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Flutter with trama')),
    body: const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 24,
        children: [
          Text('Flutter draws this screen; trama draws the counter.'),
          TramaScreen('counter/fragment'),
        ],
      ),
    ),
  );
}
