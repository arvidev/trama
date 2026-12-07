import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trama/testing.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'support/plain_widgets.dart';

const _salvar = ActionSpec('app.salvar', args: {'nome': Prop(PropType.string)});

Map<String, Object?> expr(String source) => {r'$': source};

Map<String, Object?> _tela = {
  'sdui': 1,
  'id': 'ns/perfil',
  'state': {'nome': '', 'idade': 0, 'salvo': '', 'carrinho': <Object?>[]},
  'root': {
    'type': 'column',
    'children': [
      {'type': 'textField', 'bind': 'nome'},
      {'type': 'text', 'data': expr("'nome: ' + nome")},
      {'type': 'text', 'data': expr("'idade: ' + idade")},
      {'type': 'text', 'data': expr("'salvo: ' + salvo")},
      {'type': 'text', 'data': expr("'itens: ' + len(carrinho)")},
      {
        'type': 'filledButton',
        'on': {
          'pressed': {'do': 'set', 'path': 'idade', 'value': expr('idade - 1')},
        },
        'children': [
          {'type': 'text', 'data': 'menos'},
        ],
      },
      {
        'type': 'filledButton',
        'on': {
          'pressed': {'do': 'set', 'path': 'idade', 'value': expr('idade + 1')},
        },
        'children': [
          {'type': 'text', 'data': 'mais'},
        ],
      },
      {
        'type': 'filledButton',
        'on': {
          'pressed': [
            {'do': 'app.salvar', 'nome': expr('nome'), 'as': 'r'},
            {'do': 'set', 'path': 'salvo', 'value': expr('r')},
          ],
        },
        'children': [
          {'type': 'text', 'data': 'salvar'},
        ],
      },
    ],
  },
};

void main() {
  testWidgets('middlewares de ação e de estado numa tela real', (tester) async {
    final recorder = RecordingObserver();
    final handled = <Map<String, Object?>>[];
    final log = <String>[];
    final storage = MemoryStorage({
      'trama.state/carrinho': utf8.encode('["a","b"]'),
    });
    final registry = TramaWidgets()
      ..use(plainWidgets)
      ..action(
        ActionDefinition(_salvar, (call) {
          handled.add(call.args);
          return 'ok:${call.string('nome')}';
        }),
      )
      ..stateMiddleware(PersistedState(storage, keys: ['carrinho']))
      ..stateMiddleware(
        StateMiddleware.of((write, next) {
          final value = write.value;
          if (write.key == 'nome' && value is String) {
            return next(write.withValue(value.toUpperCase()));
          }
          if (write.key == 'idade' && value is num && value < 0) {
            return StateWrite.veto;
          }
          return next(write);
        }),
      )
      ..actionMiddleware(
        ActionMiddleware.of((invocation, next) async {
          log.add('antes ${invocation.name}');
          final result = await next(
            invocation.copyWith(args: {...invocation.args, 'origem': 'app'}),
          );
          log.add('depois $result');
          return '$result!';
        }),
      )
      ..observer(recorder);
    final controller = TramaController(
      document: TramaDocument.parse(_tela),
      registry: registry.freeze(),
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(plainApp(home: TramaView(controller: controller)));
    await tester.pumpAndSettle();
    expect(find.text('itens: 2'), findsOneWidget);

    await tester.enterText(find.byType(EditableText), 'ana');
    await tester.pump();
    expect(controller.read('nome'), 'ANA');
    expect(find.text('nome: ANA'), findsOneWidget);

    await tester.tap(find.text('menos'));
    await tester.pump();
    expect(find.text('idade: 0'), findsOneWidget);
    await tester.tap(find.text('mais'));
    await tester.pump();
    expect(find.text('idade: 1'), findsOneWidget);

    await tester.tap(find.text('salvar'));
    await tester.pumpAndSettle();
    expect(find.text('salvo: ok:ANA!'), findsOneWidget);
    expect(handled.single, {'nome': 'ANA', 'origem': 'app'});
    expect(log, ['antes app.salvar', 'depois ok:ANA']);

    controller.write('nome', 'bia');
    await tester.pump();
    expect(find.text('nome: BIA'), findsOneWidget);

    expect(recorder.of<ScreenOpened>().single.screen, 'ns/perfil');
    expect(recorder.of<ActionCompleted>().single.result, 'ok:ANA!');
    expect(recorder.of<StateChanged>().map((e) => e.path), [
      'carrinho',
      'nome',
      'idade',
      'salvo',
      'nome',
    ]);
  });

  testWidgets('validadores do registro entram no controller.validate', (
    tester,
  ) async {
    final registry = TramaWidgets()
      ..use(plainWidgets)
      ..validator(_ExigeId());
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

final class _ExigeId implements TramaValidator {
  @override
  List<TramaIssue> validate(TramaDocument document, TramaCatalog catalog) => [
    if (document.id == null)
      const TramaIssue('missing-id', 'id', 'a tela precisa de id'),
  ];
}
