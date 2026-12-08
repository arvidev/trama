import 'package:trama/widgets.dart';

import 'helpers.dart';

final class CounterScreen extends Screen {
  CounterScreen() : super('map/counter'); // @screen

  late final count = state('count', 0);

  late final bump = NamedAction<Object?>(
    'bump',
    build: (_) => Do.set(count, count + const .literal(1)), // @bump
  );

  @override
  Action get onInit => Do.run(bump); // @init

  @override
  Widget build() => Column(
    children: [
      Text('$count'),
      FilledButton(
        key: const Key('plus'),
        onPressed: Do.run(bump).then(Do.emit('bumped')), // @plus
        child: const Text('+'),
      ),
      TextButton(
        key: const Key('reset'),
        onPressed: reset(count), // @call-reset
        child: const Text('0'),
      ),
      const Text('no id, no map'),
    ],
  );
}
