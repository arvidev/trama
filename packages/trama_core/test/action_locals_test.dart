import 'package:test/test.dart';
import 'package:trama_core/renderer.dart';

import 'support/core_functions.dart';

/// An action with a predicate over the local `day`, as the
/// `selectableDayPredicate` of `showDatePicker`.
const _spec = ActionSpec(
  'app.pick',
  args: {
    'from': Prop(PropType.string),
    'allowed': Prop(PropType.boolean),
  },
  locals: {
    'allowed': {'day'},
  },
);

TramaDocument _document(Object? allowed) => TramaDocument.parse({
  'sdui': 1,
  'state': {'blocked': 'sun', 'answers': <Object?>[]},
  'actions': {
    'pick': [
      {
        'do': 'app.pick',
        'from': {r'$': 'blocked'},
        'allowed': allowed,
        'as': 'r',
      },
      {
        'do': 'set',
        'path': 'answers',
        'value': {r'$': 'r'},
      },
    ],
  },
  'root': {'type': 'box'},
});

void main() {
  test('an argument with locals reaches the handler unevaluated, and the '
      'handler evaluates it with each value of the local', () async {
    ActionCall? received;
    final session = TramaSession(
      document: _document({r'$': 'day != blocked'}),
      functions: coreFunctionMap,
      actions: tramaActions({
        'app.pick': ActionDefinition(_spec, (call) {
          received = call;
          final allowed = call.expression('allowed')!;
          return [
            for (final day in ['sat', 'sun']) allowed({'day': day}),
          ];
        }),
      }),
    );
    await session.run('pick');
    expect(session.read('answers'), [true, false]);
    expect(received!['from'], 'sun');
    expect(received!['allowed'], isA<LocalsArgument>());
    expect(received!.expression('from'), isNull);
    expect(received!.expression('missing'), isNull);
  });

  test('a constant argument with locals is a function too', () async {
    final session = TramaSession(
      document: _document(false),
      functions: coreFunctionMap,
      actions: tramaActions({
        'app.pick': ActionDefinition(
          _spec,
          (call) => call.expression('allowed')!({'day': 'mon'}),
        ),
      }),
    );
    await session.run('pick');
    expect(session.read('answers'), false);
  });

  test('the validator knows the locals of the argument, and only there', () {
    final catalog = TramaCatalog(components: const [], actions: [_spec]);
    final document = TramaDocument.parse({
      'sdui': 1,
      'state': {'blocked': 'sun'},
      'actions': {
        'pick': [
          {
            'do': 'app.pick',
            'from': {r'$': 'day'},
            'allowed': {r'$': 'day != blocked'},
          },
        ],
      },
      'root': {'type': 'box'},
    });
    expect(
      [
        for (final issue in tramaValidate(document, catalog))
          if (issue.path.startsWith('actions.')) issue.path,
      ],
      ['actions.pick[0].from'],
    );
  });
}
