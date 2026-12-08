import 'package:material_ui/material_ui.dart';

/// The counter drawn by Flutter: the count and a button that adds one. The
/// trama screens draw the same thing (`CounterBody`), with the same keys.
class CounterView extends StatelessWidget {
  /// The counter of [count]; [onIncrement] runs on the button.
  const CounterView({super.key, required this.count, this.onIncrement});

  /// The count to show.
  final int count;

  /// Runs when the button is tapped.
  final VoidCallback? onIncrement;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 16,
    children: [
      Text(
        '$count',
        key: const Key('count'),
        style: Theme.of(context).textTheme.displayLarge,
      ),
      FilledButton(
        key: const Key('increment'),
        onPressed: onIncrement,
        child: const Text('Increment'),
      ),
    ],
  );
}
