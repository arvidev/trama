import 'package:trama/widgets.dart';

import 'catalog.dart';

Expr<String> label(Expr<num> n) => when(
  n.eq(const .literal(1)),
  const .literal('1 click'),
  .literal('$n clicks'),
);

final class CounterScreen extends Screen {
  CounterScreen() : super('example/counter');

  late final counter = state('counter', 0);
  late final add = NamedAction(
    'add',
    params: ['step'],
    build: (p) => counter.set(
      (maxOf(const .literal(0), counter + p<int>('step'))).cast(),
    ),
  );

  @override
  Widget build() => Padding(
    padding: const .all(24),
    child: Column(
      crossAxisAlignment: .stretch,
      spacing: 16,
      children: [
        Text(
          label(counter).asText,
          key: const Key('label'),
          textAlign: .center,
          style: const TextStyle(fontSize: 32, fontWeight: .bold),
        ),
        Text(
          'Value: ${brl(counter.cast<num>() * const .literal(1.5))}',
          key: const Key('value'),
          textAlign: .center,
          style: const TextStyle(color: Color(0xFF616161)),
        ),
        Row(
          mainAxisAlignment: .center,
          spacing: 16,
          children: [
            OutlinedButton(
              key: const Key('minus'),
              enabled: counter > const .literal(0),
              onPressed: add({'step': const .literal(-1)}),
              child: const Text('−'),
            ),
            FilledButton(
              key: const Key('plus'),
              onPressed: add({'step': const .literal(1)}),
              child: const Text('+'),
            ),
          ],
        ),
        Visibility(
          visible: counter >= const .literal(3),
          child: const Container(
            key: Key('notice'),
            padding: .all(12),
            decoration: BoxDecoration(
              color: Color(0xFFFFF3E0),
              borderRadius: .circular(8),
            ),
            child: Text(
              'You passed two clicks.',
              textAlign: .center,
              style: TextStyle(color: Color(0xFFE65100)),
            ),
          ),
        ),
      ],
    ),
  );
}
