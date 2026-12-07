import 'package:trama/widgets.dart';

import '_helpers.dart';

final count = state('count', 0);

final bump = NamedAction<Object?>(
  'bump',
  build: (_) => Do.set(count, count + 1), // @bump
);

// @screen is the next line.
final screen = Screen(
  id: 'mapa/counter',
  onInit: Do.run(bump), // @init
  build: () => Column(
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
  ),
);
