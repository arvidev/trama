import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';

/// A native page opened by the `shop/tasks` screen with
/// `Do.pushNamed('/help')`. It opens the `shop/counter` screen in turn and
/// shows what it closed with.
class HelpPage extends StatefulWidget {
  /// Creates the page.
  const HelpPage({super.key});

  @override
  State<HelpPage> createState() => _HelpPageState();
}

/// Keeps the last result of the counter screen.
class _HelpPageState extends State<HelpPage> {
  /// What the counter screen returned, as text.
  String _counter = 'The counter was not opened yet.';

  /// Opens `shop/counter` with `openTramaScreen` and shows its `close`
  /// value, or that the user went back.
  Future<void> _openCounter() async {
    final result = await openTramaScreen(context, 'shop/counter');
    if (!mounted) return;
    setState(
      () => _counter = result == null
          ? 'The counter was left without "Done".'
          : 'The counter closed at $result.',
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Help')),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Text(
          'This page is native Flutter. The screen before it is a trama '
          'screen, and the button below opens another one.',
        ),
        const SizedBox(height: 16),
        FilledButton(
          key: const Key('open-counter'),
          onPressed: _openCounter,
          child: const Text('Try the counter'),
        ),
        const SizedBox(height: 16),
        Text(_counter, key: const Key('counter-result')),
      ],
    ),
  );
}
