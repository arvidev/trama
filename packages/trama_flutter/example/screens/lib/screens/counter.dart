import 'package:example_contracts/widgets.dart';
import 'package:trama/widgets.dart';

final count = state('count', 0);
final step = state('step', 1);
final saved = state('saved', '');

final label = DocFunction<String>(
  'label',
  (Expr<num> n) => when(n.eq(1), '1 tap', '$n taps'),
);

final add = NamedAction(
  'add',
  params: ['delta'],
  build: (p) => Do.set(count, maxOf(0, count + p<int>('delta'))),
);

final picked = local<int?>('picked');
final reply = local<HttpResult>('reply');

final screen = Screen(
  id: 'shop/counter',
  build: () => Padding(
    padding: const .all(24),
    child: Column(
      crossAxisAlignment: .stretch,
      spacing: 16,
      children: [
        Text(
          label(count),
          key: const Key('label'),
          textAlign: .center,
          style: const TextStyle(fontSize: 32, fontWeight: .bold),
        ),
        Text(
          'Worth ${money(count * 1.5)}',
          key: const Key('worth'),
          textAlign: .center,
          style: const TextStyle(color: Color(0xFF616161)),
        ),
        Row(
          mainAxisAlignment: .center,
          spacing: 16,
          children: [
            OutlinedButton(
              key: const Key('minus'),
              enabled: count > 0,
              onPressed: Do.run(add, {'delta': -step}),
              child: Text('−$step'),
            ),
            FilledButton(
              key: const Key('plus'),
              onPressed: Do.run(add, {'delta': step}),
              child: Text('+$step'),
            ),
          ],
        ),
        TextButton(
          key: const Key('pick-step'),
          onPressed: Do.pushNamed(
            '/step',
            arguments: {'current': step},
            into: picked,
          ).then(Do.when(picked.neq(null), then: Do.set(step, picked))),
          child: Text('Step: $step (change)'),
        ),
        Visibility(
          visible: count >= 3,
          child: const Container(
            key: Key('milestone'),
            padding: .all(12),
            decoration: BoxDecoration(
              color: Color(0xFFFFF3E0),
              borderRadius: .circular(8),
            ),
            child: Text(
              'Three taps or more!',
              textAlign: .center,
              style: TextStyle(color: Color(0xFFE65100)),
            ),
          ),
        ),
        OutlinedButton(
          key: const Key('sync'),
          onPressed: Do.put(shopApi, '/counter', body: {'value': count})
              .into(reply)
              .onError((e) => Do.set(saved, 'Not saved: ${e.type}'))
              .then(
                Do.when(
                  reply.ok,
                  then: Do.set(saved, 'Saved ${reply.body['value']}'),
                ),
              )
              .policy(.queue),
          child: const Text('Sync'),
        ),
        Visibility(
          visible: saved.isNotEmpty,
          child: Text(saved, key: const Key('saved'), textAlign: .center),
        ),
        FilledButton(
          key: const Key('done'),
          onPressed: Do.pop(count),
          child: const Text('Done'),
        ),
      ],
    ),
  ),
);
