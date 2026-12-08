import 'package:trama/widgets.dart';

import '../saved/saved_screen.dart';

/// The first screen: a counter whose values can be saved, and a way to the
/// saved ones.
final class CounterScreen extends Screen {
  /// The screen `counter/home`.
  CounterScreen() : super('counter/home');

  /// The current count.
  late final count = state('count', 0);

  /// The counts saved so far, oldest first, each one once.
  late final saved = state<List<int>>('saved', []);

  @override
  Widget build() {
    final restored = local<int?>('restored');
    return Scaffold(
      appBar: AppBar(
        title: const Text('Counter'),
        actions: [
          IconButton(
            key: const Key('open-saved'),
            tooltip: 'Saved counts',
            icon: const Icon(Icons.history),
            onPressed:
                Do.push(
                  SavedScreen(),
                  params: {'counts': saved},
                  into: restored,
                ).then(
                  Do.when(restored.isNotNull, then: Do.set(count, restored)),
                ),
          ),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisSize: .min,
          spacing: 24,
          children: [
            Text(
              count.asText,
              key: const Key('count'),
              style: const TextStyle(fontSize: 64, fontWeight: .bold),
            ),
            Row(
              mainAxisSize: .min,
              spacing: 16,
              children: [
                OutlinedButton(
                  key: const Key('decrement'),
                  enabled: count > const .literal(0),
                  onPressed: count.set(count - const .literal(1)),
                  child: const Icon(Icons.remove),
                ),
                FilledButton(
                  key: const Key('increment'),
                  onPressed: count.set(count + const .literal(1)),
                  child: const Icon(Icons.add),
                ),
              ],
            ),
            // Each count is saved once: it is also the key of its row.
            TextButton(
              key: const Key('save'),
              enabled: saved.any((value) => value.eq(count)).not(),
              onPressed: saved.set(saved.append(count)),
              child: Text('Save $count (${saved.length} saved)'),
            ),
          ],
        ),
      ),
    );
  }
}
