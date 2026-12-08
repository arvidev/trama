import 'package:trama/widgets.dart';

/// One saved count. Restoring it closes the screen with the count, which
/// goes back to whoever opened it.
final class DetailScreen extends Screen {
  /// The screen `counter/detail`.
  DetailScreen() : super('counter/detail');

  /// Where the count is in the saved list, from 1.
  late final position = param<int>('position');

  /// The saved count.
  late final count = param<int>('count');

  @override
  List<ParamRef<Object?>> get params => [position, count];

  @override
  Widget build() => Scaffold(
    appBar: AppBar(title: Text('Saved count #$position')),
    body: Padding(
      padding: const .all(24),
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 16,
        children: [
          Text(
            count.asText,
            key: const Key('saved-count'),
            textAlign: .center,
            style: const TextStyle(fontSize: 64, fontWeight: .bold),
          ),
          Text(
            when(
              count > const .literal(9),
              const .literal('A big one.'),
              const .literal('A small one.'),
            ).asText,
            textAlign: .center,
          ),
          FilledButton(
            key: const Key('restore'),
            onPressed: Do.pop(count),
            child: const Text('Restore this count'),
          ),
        ],
      ),
    ),
  );
}
