import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trama/testing.dart';
import 'package:trama_flutter/trama_flutter.dart';
import 'package:trama_core/renderer.dart'
    show ActionDefinition, RegistryDefinitions;

import 'support/plain_widgets.dart';

const _save = ActionSpec('app.save', args: {'name': Prop(PropType.string)});

Map<String, Object?> expr(String source) => {r'$': source};

Map<String, Object?> _screen = {
  'sdui': 1,
  'id': 'ns/profile',
  'state': {'name': '', 'age': 0, 'saved': '', 'cart': <Object?>[]},
  'root': {
    'type': 'column',
    'children': [
      {'type': 'textField', 'bind': 'name'},
      {'type': 'text', 'data': expr("'name: ' + name")},
      {'type': 'text', 'data': expr("'age: ' + age")},
      {'type': 'text', 'data': expr("'saved: ' + saved")},
      {'type': 'text', 'data': expr("'items: ' + len(cart)")},
      {
        'type': 'filledButton',
        'on': {
          'pressed': {'do': 'set', 'path': 'age', 'value': expr('age - 1')},
        },
        'children': [
          {'type': 'text', 'data': 'less'},
        ],
      },
      {
        'type': 'filledButton',
        'on': {
          'pressed': {'do': 'set', 'path': 'age', 'value': expr('age + 1')},
        },
        'children': [
          {'type': 'text', 'data': 'more'},
        ],
      },
      {
        'type': 'filledButton',
        'on': {
          'pressed': [
            {'do': 'app.save', 'name': expr('name'), 'as': 'r'},
            {'do': 'set', 'path': 'saved', 'value': expr('r')},
          ],
        },
        'children': [
          {'type': 'text', 'data': 'save'},
        ],
      },
    ],
  },
};

void main() {
  testWidgets('action and state middlewares on a real screen', (tester) async {
    final recorder = RecordingObserver();
    final handled = <Map<String, Object?>>[];
    final log = <String>[];
    final storage = MemoryStorage({
      'trama.state/cart': utf8.encode('["a","b"]'),
    });
    final registry = TramaWidgets()
      ..use(plainWidgets)
      ..action(
        ActionDefinition(_save, (call) {
          handled.add(call.args);
          return 'ok:${call.string('name')}';
        }),
      )
      ..stateMiddleware(PersistedState(storage, keys: ['cart']))
      ..stateMiddleware(
        StateMiddleware.of((write, next) {
          final value = write.value;
          if (write.key == 'name' && value is String) {
            return next(write.withValue(value.toUpperCase()));
          }
          if (write.key == 'age' && value is num && value < 0) {
            return StateWrite.veto;
          }
          return next(write);
        }),
      )
      ..actionMiddleware(
        ActionMiddleware.of((invocation, next) async {
          log.add('before ${invocation.name}');
          final result = await next(
            invocation.copyWith(args: {...invocation.args, 'origin': 'app'}),
          );
          log.add('after $result');
          return '$result!';
        }),
      )
      ..observer(recorder);
    final controller = TramaController(
      document: TramaDocument.parse(_screen),
      registry: registry.freeze(),
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(plainApp(home: TramaView(controller: controller)));
    await tester.pumpAndSettle();
    expect(find.text('items: 2'), findsOneWidget);

    await tester.enterText(find.byType(EditableText), 'ana');
    await tester.pump();
    expect(controller.read('name'), 'ANA');
    expect(find.text('name: ANA'), findsOneWidget);

    await tester.tap(find.text('less'));
    await tester.pump();
    expect(find.text('age: 0'), findsOneWidget);
    await tester.tap(find.text('more'));
    await tester.pump();
    expect(find.text('age: 1'), findsOneWidget);

    await tester.tap(find.text('save'));
    await tester.pumpAndSettle();
    expect(find.text('saved: ok:ANA!'), findsOneWidget);
    expect(handled.single, {'name': 'ANA', 'origin': 'app'});
    expect(log, ['before app.save', 'after ok:ANA']);

    controller.write('name', 'bea');
    await tester.pump();
    expect(find.text('name: BEA'), findsOneWidget);

    expect(recorder.of<ScreenOpened>().single.screen, 'ns/profile');
    expect(recorder.of<ActionCompleted>().single.result, 'ok:ANA!');
    expect(recorder.of<StateChanged>().map((e) => e.path), [
      'cart',
      'name',
      'age',
      'saved',
      'name',
    ]);
  });

  testWidgets('registry validators feed controller.validate', (
    tester,
  ) async {
    final registry = TramaWidgets()
      ..use(plainWidgets)
      ..validator(_RequiresId());
    final controller = TramaController(
      document: TramaDocument.parse({
        'sdui': 1,
        'root': {'type': 'container'},
      }),
      registry: registry.freeze(),
    );
    addTearDown(controller.dispose);
    expect(controller.validate().map((i) => i.code), ['missing-id']);
  });
}

final class _RequiresId implements TramaValidator {
  @override
  List<TramaIssue> validate(TramaDocument document, TramaCatalog catalog) => [
    if (document.id == null)
      const TramaIssue('missing-id', 'id', 'the screen needs an id'),
  ];
}
