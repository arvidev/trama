import 'package:trama/widgets.dart';

import 'detail_screen.dart';

/// The saved counts, in a list. Tapping one opens its details; when the
/// details hand a count back, this screen hands it to the counter.
final class SavedScreen extends Screen {
  /// The screen `counter/saved`.
  SavedScreen() : super('counter/saved');

  /// The counts the counter saved, oldest first.
  late final counts = param<List<int>>('counts');

  @override
  List<ParamRef<Object?>> get params => [counts];

  @override
  Widget build() {
    final picked = local<int?>('picked');
    return Scaffold(
      appBar: const AppBar(title: Text('Saved counts')),
      body: ListView(
        children: [
          Visibility(
            visible: counts.isEmpty,
            child: const Padding(
              padding: .all(24),
              child: Text(
                'Nothing saved yet',
                key: Key('empty'),
                textAlign: .center,
              ),
            ),
          ),
          ForEach.indexed(
            counts,
            (count, index) => ListTile(
              leading: Text('#${index + const .literal(1)}'),
              title: Text('Count $count'),
              trailing: const Icon(Icons.chevron_right),
              onTap:
                  Do.push(
                    DetailScreen(),
                    params: {
                      'position': index + const .literal(1),
                      'count': count,
                    },
                    into: picked,
                  ).then(
                    Do.when(picked.isNotNull, then: Do.pop(picked)),
                  ),
            ),
            key: (count) => count,
          ),
        ],
      ),
    );
  }
}
