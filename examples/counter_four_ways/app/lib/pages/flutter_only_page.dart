import 'package:material_ui/material_ui.dart';

import '../counter/counter_view.dart';
import '../counter/shared_counter.dart';

/// "Flutter only": a plain Flutter page over the shared [counter].
class FlutterOnlyPage extends StatelessWidget {
  /// The page of [counter].
  const FlutterOnlyPage({super.key, required this.counter});

  /// The count of the app.
  final SharedCounter counter;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Flutter only')),
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 24,
        children: [
          const Text('Flutter draws this whole screen.'),
          ListenableBuilder(
            listenable: counter.changes,
            builder: (context, _) => CounterView(
              count: counter.value,
              onIncrement: counter.increment,
            ),
          ),
        ],
      ),
    ),
  );
}
