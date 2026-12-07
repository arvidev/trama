import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'support/material_harness.dart';

Map<String, Object?> _button(String text, List<Object?> steps) => {
  'type': 'textButton',
  'on': {'pressed': steps},
  'children': [label(text)],
};

void main() {
  testWidgets('alertDialog, dialog e simpleDialog desenhados no lugar', (
    tester,
  ) async {
    final s = await show(tester, {
      'type': 'singleChildScrollView',
      'children': [
        {
          'type': 'column',
          'children': [
            {
              'type': 'alertDialog',
              'backgroundColor': '#FFFAFAFA',
              'elevation': 8,
              'actionsAlignment': 'center',
              'actionsOverflowDirection': 'up',
              'insetPadding': 10,
              'scrollable': true,
              'semanticLabel': 'Confirmação',
              'titleTextStyle': {'fontSize': 21},
              'slots': {
                'icon': {'type': 'icon', 'icon': 'warning'},
                'title': label('Excluir?'),
                'content': label('Não tem volta.'),
                'actions': [label('Não'), label('Sim')],
              },
            },
            {
              'type': 'dialog',
              'shape': {'type': 'roundedRectangle', 'borderRadius': 4},
              'alignment': 'topCenter',
              'insetAnimationDuration': 50,
              'constraints': {'maxWidth': 300},
              'children': [label('caixa')],
            },
            {
              'type': 'sizedBox',
              'height': 200,
              'children': [
                {
                  'type': 'dialog',
                  'variant': 'fullscreen',
                  'backgroundColor': '#FF101010',
                  'children': [label('tela cheia')],
                },
              ],
            },
            {
              'type': 'simpleDialog',
              'titlePadding': 8,
              'contentPadding': 4,
              'slots': {'title': label('Tamanho')},
              'children': [
                {
                  'type': 'simpleDialogOption',
                  'padding': 6,
                  'on': {
                    'pressed': [emit('size', 'M')],
                  },
                  'children': [label('M')],
                },
              ],
            },
          ],
        },
      ],
    });
    final alert = one<AlertDialog>(tester);
    expect(alert.backgroundColor, const Color(0xFFFAFAFA));
    expect(alert.elevation, 8);
    expect(alert.actionsAlignment, MainAxisAlignment.center);
    expect(alert.actionsOverflowDirection, VerticalDirection.up);
    expect(alert.insetPadding, const EdgeInsets.all(10));
    expect(alert.scrollable, isTrue);
    expect(alert.semanticLabel, 'Confirmação');
    expect(alert.titleTextStyle!.fontSize, 21);
    expect(alert.actions, hasLength(2));
    // The first `Dialog` is the one inside the `AlertDialog`.
    final dialogs = tester.widgetList<Dialog>(find.byType(Dialog)).toList();
    expect(dialogs[1].shape, isA<RoundedRectangleBorder>());
    expect(dialogs[1].alignment, Alignment.topCenter);
    expect(
      dialogs[1].insetAnimationDuration,
      const Duration(milliseconds: 50),
    );
    expect(dialogs[1].constraints!.maxWidth, 300);
    expect(find.text('tela cheia'), findsOneWidget);
    final simple = one<SimpleDialog>(tester);
    expect(simple.titlePadding, const EdgeInsets.all(8));
    expect(simple.contentPadding, const EdgeInsets.all(4));
    expect(one<SimpleDialogOption>(tester).padding, const EdgeInsets.all(6));
    await tester.tap(find.text('M'));
    await tester.pump();
    expect(s.data('size'), ['M']);
  });

  testWidgets('showDialog com child: pop devolve o valor ao as', (
    tester,
  ) async {
    final s = await show(
      tester,
      _button('excluir', [
        {
          'do': 'showDialog',
          'barrierDismissible': false,
          'barrierColor': '#80FF0000',
          'child': {
            'type': 'alertDialog',
            'slots': {
              'title': {
                'type': 'text',
                'data': expr("'Excluir ' + name + '?'"),
              },
              'actions': [
                _button('cancelar', [
                  {'do': 'pop', 'result': false},
                ]),
                _button('confirmar', [
                  set('name', 'outro'),
                  {'do': 'pop', 'result': true},
                ]),
              ],
            },
          },
          'as': 'ok',
        },
        set('result', expr('ok')),
      ]),
      state: {'name': 'pedido', 'result': null},
    );
    await tester.tap(find.text('excluir'));
    await tester.pumpAndSettle();
    expect(find.text('Excluir pedido?'), findsOneWidget);
    final barrier = tester
        .widgetList<ModalBarrier>(find.byType(ModalBarrier))
        .last;
    expect(barrier.dismissible, isFalse);
    expect(barrier.color, const Color(0x80FF0000));
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.text('Excluir pedido?'), findsOneWidget);
    await tester.tap(find.text('confirmar'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(s.read('result'), isTrue);
    expect(s.read('name'), 'outro');
  });

  testWidgets('showModalBottomSheet com shape, alça e resultado', (
    tester,
  ) async {
    final s = await show(
      tester,
      _button('filtrar', [
        {
          'do': 'showModalBottomSheet',
          'showDragHandle': true,
          'isScrollControlled': true,
          'backgroundColor': '#FFEEEEEE',
          'shape': {'type': 'roundedRectangle', 'borderRadius': 16},
          'child': _button('aplicar', [
            {'do': 'pop', 'result': 'barato'},
          ]),
          'as': 'chosen',
        },
        set('filtro', expr('chosen')),
      ]),
      state: {'filtro': null},
    );
    await tester.tap(find.text('filtrar'));
    await tester.pumpAndSettle();
    final sheet = tester.widget<BottomSheet>(find.byType(BottomSheet));
    expect(sheet.showDragHandle, isTrue);
    expect(sheet.backgroundColor, const Color(0xFFEEEEEE));
    expect(sheet.shape, isA<RoundedRectangleBorder>());
    await tester.tap(find.text('aplicar'));
    await tester.pumpAndSettle();
    expect(s.read('filtro'), 'barato');
  });

  testWidgets('showSnackBar com content e action: o as recebe o motivo', (
    tester,
  ) async {
    final s = await show(
      tester,
      _button('salvar', [
        {
          'do': 'showSnackBar',
          'content': 'Salvo',
          'action': 'Desfazer',
          'as': 'reason',
        },
        set('why', expr('reason')),
      ]),
      state: {'why': null},
    );
    await tester.tap(find.text('salvar'));
    await tester.pumpAndSettle();
    expect(find.text('Salvo'), findsOneWidget);
    await tester.tap(find.text('Desfazer'));
    await tester.pumpAndSettle();
    expect(find.text('Salvo'), findsNothing);
    expect(s.read('why'), 'action');
    expect(s.errors, isEmpty);
  });

  testWidgets('showSnackBar com um nó snackBar: props, ação e visible', (
    tester,
  ) async {
    final s = await show(
      tester,
      _button('remover', [
        {
          'do': 'showSnackBar',
          'child': {
            'type': 'snackBar',
            'behavior': 'floating',
            'duration': 1000,
            'showCloseIcon': true,
            'backgroundColor': '#FF222222',
            'width': 300,
            'on': {
              'visible': [emit('visible')],
            },
            'slots': {
              'content': {
                'type': 'text',
                'data': expr("count + ' removidos'"),
              },
              'action': {
                'type': 'snackBarAction',
                'label': 'Desfazer',
                'textColor': '#FFFFFF00',
                'on': {
                  'pressed': [set('count', 0)],
                },
              },
            },
          },
          'as': 'reason',
        },
        set('why', expr('reason')),
      ]),
      state: {'count': 3, 'why': null},
    );
    await tester.tap(find.text('remover'));
    await tester.pumpAndSettle();
    final bar = tester.widget<SnackBar>(find.byType(SnackBar));
    expect(bar.behavior, SnackBarBehavior.floating);
    expect(bar.duration, const Duration(seconds: 1));
    expect(bar.showCloseIcon, isTrue);
    expect(bar.backgroundColor, const Color(0xFF222222));
    expect(bar.width, 300);
    expect(bar.action!.textColor, const Color(0xFFFFFF00));
    expect(find.text('3 removidos'), findsOneWidget);
    expect(s.names, ['visible']);
    await tester.tap(find.text('Desfazer'));
    await tester.pumpAndSettle();
    expect(s.read('count'), 0);
    expect(s.read('why'), 'action');
  });

  testWidgets('showSnackBar: timeout, hide, remove e clear', (tester) async {
    final s = await show(
      tester,
      {
        'type': 'column',
        'children': [
          _button('avisar', [
            {'do': 'showSnackBar', 'content': 'Oi', 'as': 'reason'},
            set('reasons', expr('reasons + [reason]')),
          ]),
          _button('esconder', [
            {'do': 'hideCurrentSnackBar'},
          ]),
          _button('remover', [
            {'do': 'removeCurrentSnackBar'},
          ]),
          _button('limpar', [
            {'do': 'clearSnackBars'},
          ]),
        ],
      },
      state: {'reasons': <Object?>[]},
    );
    await tester.tap(find.text('avisar'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Oi'), findsNothing);
    await tester.tap(find.text('avisar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('esconder'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('avisar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('remover'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('avisar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('limpar'));
    await tester.pumpAndSettle();
    expect(s.read('reasons'), ['timeout', 'hide', 'remove', 'hide']);
    expect(s.errors, isEmpty);
  });

  testWidgets('restart cancela a sequência e fecha o snack bar dela', (
    tester,
  ) async {
    await show(
      tester,
      {
        'type': 'textButton',
        'on': {
          'pressed': {
            'policy': 'restart',
            'do': [
              set('n', expr('n + 1')),
              {'do': 'showSnackBar', 'content': expr("'Oi ' + n")},
            ],
          },
        },
        'children': [label('avisar')],
      },
      state: {'n': 0},
    );
    await tester.tap(find.text('avisar'));
    await tester.pumpAndSettle();
    expect(find.text('Oi 1'), findsOneWidget);
    await tester.tap(find.text('avisar'));
    await tester.pumpAndSettle();
    expect(find.text('Oi 1'), findsNothing);
    expect(find.text('Oi 2'), findsOneWidget);
  });

  testWidgets('o snack bar na tela quando a árvore sai não falha ao '
      'cancelar a sequência', (tester) async {
    final s = Shown({
      'type': 'textButton',
      'on': {
        'pressed': [
          {'do': 'showSnackBar', 'content': 'Oi'},
        ],
      },
      'children': [label('avisar')],
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: TramaView(controller: s.controller)),
      ),
    );
    await tester.tap(find.text('avisar'));
    await tester.pumpAndSettle();
    expect(find.text('Oi'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    s.controller.dispose();
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(s.errors, isEmpty);
  });

  testWidgets('showSnackBar recusa conteúdo que não é snackBar', (
    tester,
  ) async {
    final s = await show(
      tester,
      _button('errado', [
        {'do': 'showSnackBar', 'child': label('solto')},
      ]),
    );
    await tester.tap(find.text('errado'));
    await tester.pumpAndSettle();
    expect(s.errors.single.message, contains('must be a "snackBar" node'));
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('snackBar desenhado no lugar é um SnackBar', (tester) async {
    await show(tester, {
      'type': 'snackBar',
      'slots': {'content': label('no lugar')},
    });
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text('no lugar'), findsOneWidget);
  });

  testWidgets('progresso: props de circular e linear', (tester) async {
    await show(tester, {
      'type': 'column',
      'children': [
        {
          'type': 'circularProgressIndicator',
          'value': 0.3,
          'strokeWidth': 6,
          'strokeAlign': 0,
          'strokeCap': 'round',
          'trackGap': 2,
          'color': '#FFFF0000',
          'backgroundColor': '#FF00FF00',
          'padding': 4,
          'constraints': {'minWidth': 50, 'minHeight': 50},
          'semanticsLabel': 'Carregando',
        },
        {
          'type': 'linearProgressIndicator',
          'value': 0.5,
          'minHeight': 8,
          'borderRadius': 4,
          'stopIndicatorColor': '#FF0000FF',
          'stopIndicatorRadius': 2,
          'trackGap': 3,
        },
      ],
    });
    final circle = one<CircularProgressIndicator>(tester);
    expect(circle.value, 0.3);
    expect(circle.strokeWidth, 6);
    expect(circle.strokeAlign, 0);
    expect(circle.strokeCap, StrokeCap.round);
    expect(circle.trackGap, 2);
    expect(circle.color, const Color(0xFFFF0000));
    expect(circle.backgroundColor, const Color(0xFF00FF00));
    expect(circle.padding, const EdgeInsets.all(4));
    expect(circle.constraints!.minWidth, 50);
    expect(circle.semanticsLabel, 'Carregando');
    final line = one<LinearProgressIndicator>(tester);
    expect(line.value, 0.5);
    expect(line.minHeight, 8);
    expect(line.borderRadius, BorderRadius.circular(4));
    expect(line.stopIndicatorColor, const Color(0xFF0000FF));
    expect(line.stopIndicatorRadius, 2);
    expect(line.trackGap, 3);
  });

  testWidgets('refreshIndicator segura até a sequência acabar; show', (
    tester,
  ) async {
    final s = await show(
      tester,
      {
        'type': 'column',
        'children': [
          _button('puxar', [
            {'do': 'show', 'target': 'pull'},
          ]),
          {
            'type': 'expanded',
            'children': [
              {
                'type': 'refreshIndicator',
                'id': 'pull',
                'displacement': 50,
                'edgeOffset': 2,
                'color': '#FFFF0000',
                'strokeWidth': 3,
                'triggerMode': 'anywhere',
                'on': {
                  'refresh': [set('count', expr('count + 1'))],
                },
                'children': [
                  {
                    'type': 'listView',
                    'physics': 'alwaysScrollable',
                    'children': [label('item')],
                  },
                ],
              },
            ],
          },
        ],
      },
      state: {'count': 0},
    );
    final indicator = one<RefreshIndicator>(tester);
    expect(indicator.displacement, 50);
    expect(indicator.edgeOffset, 2);
    expect(indicator.color, const Color(0xFFFF0000));
    expect(indicator.strokeWidth, 3);
    expect(indicator.triggerMode, RefreshIndicatorTriggerMode.anywhere);
    await tester.fling(find.text('item'), const Offset(0, 300), 1000);
    await tester.pumpAndSettle();
    expect(s.read('count'), 1);
    await tester.tap(find.text('puxar'));
    await tester.pumpAndSettle();
    expect(s.read('count'), 2);
    expect(s.errors, isEmpty);
  });

  testWidgets('refreshIndicator noSpinner informa o status', (tester) async {
    final s = await show(tester, {
      'type': 'refreshIndicator',
      'variant': 'noSpinner',
      'on': {
        'refresh': [emit('refresh')],
        'statusChange': [emit('status', expr('event'))],
      },
      'children': [
        {
          'type': 'listView',
          'physics': 'alwaysScrollable',
          'children': [label('item')],
        },
      ],
    });
    await tester.fling(find.text('item'), const Offset(0, 300), 1000);
    await tester.pumpAndSettle();
    expect(s.names, contains('refresh'));
    expect(s.data('status'), containsAll(['drag', 'armed', 'done']));
  });
}
