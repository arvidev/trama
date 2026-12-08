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
  testWidgets('alertDialog, dialog and simpleDialog drawn in place', (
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
              'semanticLabel': 'Confirmation',
              'titleTextStyle': {'fontSize': 21},
              'slots': {
                'icon': {
                  'type': 'icon',
                  'icon': {'codePoint': 59083, 'fontFamily': 'MaterialIcons'},
                },
                'title': label('Delete?'),
                'content': label('No going back.'),
                'actions': [label('No'), label('Yes')],
              },
            },
            {
              'type': 'dialog',
              'shape': {'type': 'roundedRectangle', 'borderRadius': 4},
              'alignment': 'topCenter',
              'insetAnimationDuration': 50,
              'constraints': {'maxWidth': 300},
              'children': [label('box')],
            },
            {
              'type': 'sizedBox',
              'height': 200,
              'children': [
                {
                  'type': 'dialog',
                  'variant': 'fullscreen',
                  'backgroundColor': '#FF101010',
                  'children': [label('full screen')],
                },
              ],
            },
            {
              'type': 'simpleDialog',
              'titlePadding': 8,
              'contentPadding': 4,
              'slots': {'title': label('Size')},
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
    expect(alert.semanticLabel, 'Confirmation');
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
    expect(find.text('full screen'), findsOneWidget);
    final simple = one<SimpleDialog>(tester);
    expect(simple.titlePadding, const EdgeInsets.all(8));
    expect(simple.contentPadding, const EdgeInsets.all(4));
    expect(one<SimpleDialogOption>(tester).padding, const EdgeInsets.all(6));
    await tester.tap(find.text('M'));
    await tester.pump();
    expect(s.data('size'), ['M']);
  });

  testWidgets('showDialog with child: pop returns the value to as', (
    tester,
  ) async {
    final s = await show(
      tester,
      _button('delete', [
        {
          'do': 'showDialog',
          'barrierDismissible': false,
          'barrierColor': '#80FF0000',
          'child': {
            'type': 'alertDialog',
            'slots': {
              'title': {
                'type': 'text',
                'data': expr("'Delete ' + name + '?'"),
              },
              'actions': [
                _button('cancel', [
                  {'do': 'pop', 'result': false},
                ]),
                _button('confirm', [
                  set('name', 'other'),
                  {'do': 'pop', 'result': true},
                ]),
              ],
            },
          },
          'as': 'ok',
        },
        set('result', expr('ok')),
      ]),
      state: {'name': 'order', 'result': null},
    );
    await tester.tap(find.text('delete'));
    await tester.pumpAndSettle();
    expect(find.text('Delete order?'), findsOneWidget);
    final barrier = tester
        .widgetList<ModalBarrier>(find.byType(ModalBarrier))
        .last;
    expect(barrier.dismissible, isFalse);
    expect(barrier.color, const Color(0x80FF0000));
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.text('Delete order?'), findsOneWidget);
    await tester.tap(find.text('confirm'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(s.read('result'), isTrue);
    expect(s.read('name'), 'other');
  });

  testWidgets('showModalBottomSheet with shape, handle and result', (
    tester,
  ) async {
    final s = await show(
      tester,
      _button('filter', [
        {
          'do': 'showModalBottomSheet',
          'showDragHandle': true,
          'isScrollControlled': true,
          'backgroundColor': '#FFEEEEEE',
          'shape': {'type': 'roundedRectangle', 'borderRadius': 16},
          'child': _button('apply', [
            {'do': 'pop', 'result': 'cheap'},
          ]),
          'as': 'chosen',
        },
        set('filter', expr('chosen')),
      ]),
      state: {'filter': null},
    );
    await tester.tap(find.text('filter'));
    await tester.pumpAndSettle();
    final sheet = tester.widget<BottomSheet>(find.byType(BottomSheet));
    expect(sheet.showDragHandle, isTrue);
    expect(sheet.backgroundColor, const Color(0xFFEEEEEE));
    expect(sheet.shape, isA<RoundedRectangleBorder>());
    await tester.tap(find.text('apply'));
    await tester.pumpAndSettle();
    expect(s.read('filter'), 'cheap');
  });

  testWidgets('showSnackBar with content and action: as receives the reason', (
    tester,
  ) async {
    final s = await show(
      tester,
      _button('save', [
        {
          'do': 'showSnackBar',
          'content': 'Saved',
          'action': 'Undo',
          'as': 'reason',
        },
        set('why', expr('reason')),
      ]),
      state: {'why': null},
    );
    await tester.tap(find.text('save'));
    await tester.pumpAndSettle();
    expect(find.text('Saved'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Saved'), findsNothing);
    expect(s.read('why'), 'action');
    expect(s.errors, isEmpty);
  });

  testWidgets('showSnackBar with a snackBar node: props, action and visible', (
    tester,
  ) async {
    final s = await show(
      tester,
      _button('remove', [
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
                'data': expr("count + ' removed'"),
              },
              'action': {
                'type': 'snackBarAction',
                'label': 'Undo',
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
    await tester.tap(find.text('remove'));
    await tester.pumpAndSettle();
    final bar = tester.widget<SnackBar>(find.byType(SnackBar));
    expect(bar.behavior, SnackBarBehavior.floating);
    expect(bar.duration, const Duration(seconds: 1));
    expect(bar.showCloseIcon, isTrue);
    expect(bar.backgroundColor, const Color(0xFF222222));
    expect(bar.width, 300);
    expect(bar.action!.textColor, const Color(0xFFFFFF00));
    expect(find.text('3 removed'), findsOneWidget);
    expect(s.names, ['visible']);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(s.read('count'), 0);
    expect(s.read('why'), 'action');
  });

  testWidgets('showSnackBar: timeout, hide, remove and clear', (tester) async {
    final s = await show(
      tester,
      {
        'type': 'column',
        'children': [
          _button('notify', [
            {'do': 'showSnackBar', 'content': 'Hi', 'as': 'reason'},
            set('reasons', expr('reasons + [reason]')),
          ]),
          _button('conceal', [
            {'do': 'hideCurrentSnackBar'},
          ]),
          _button('remove', [
            {'do': 'removeCurrentSnackBar'},
          ]),
          _button('clear', [
            {'do': 'clearSnackBars'},
          ]),
        ],
      },
      state: {'reasons': <Object?>[]},
    );
    await tester.tap(find.text('notify'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Hi'), findsNothing);
    await tester.tap(find.text('notify'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('conceal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('notify'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('remove'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('notify'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('clear'));
    await tester.pumpAndSettle();
    expect(s.read('reasons'), ['timeout', 'hide', 'remove', 'hide']);
    expect(s.errors, isEmpty);
  });

  testWidgets('restart cancels the sequence and closes its snack bar', (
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
              {'do': 'showSnackBar', 'content': expr("'Hi ' + n")},
            ],
          },
        },
        'children': [label('notify')],
      },
      state: {'n': 0},
    );
    await tester.tap(find.text('notify'));
    await tester.pumpAndSettle();
    expect(find.text('Hi 1'), findsOneWidget);
    await tester.tap(find.text('notify'));
    await tester.pumpAndSettle();
    expect(find.text('Hi 1'), findsNothing);
    expect(find.text('Hi 2'), findsOneWidget);
  });

  testWidgets('a snack bar on screen when the tree leaves does not fail when '
      'cancelling the sequence', (tester) async {
    final s = Shown({
      'type': 'textButton',
      'on': {
        'pressed': [
          {'do': 'showSnackBar', 'content': 'Hi'},
        ],
      },
      'children': [label('notify')],
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: TramaView(controller: s.controller)),
      ),
    );
    await tester.tap(find.text('notify'));
    await tester.pumpAndSettle();
    expect(find.text('Hi'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    s.controller.dispose();
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(s.errors, isEmpty);
  });

  testWidgets('showSnackBar rejects content that is not a snackBar', (
    tester,
  ) async {
    final s = await show(
      tester,
      _button('wrong', [
        {'do': 'showSnackBar', 'child': label('loose')},
      ]),
    );
    await tester.tap(find.text('wrong'));
    await tester.pumpAndSettle();
    expect(s.errors.single.message, contains('must be a "snackBar" node'));
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('a snackBar drawn in place is a SnackBar', (tester) async {
    await show(tester, {
      'type': 'snackBar',
      'slots': {'content': label('in place')},
    });
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text('in place'), findsOneWidget);
  });

  testWidgets('progress: circular and linear props', (tester) async {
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
          'semanticsLabel': 'Loading',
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
    expect(circle.semanticsLabel, 'Loading');
    final line = one<LinearProgressIndicator>(tester);
    expect(line.value, 0.5);
    expect(line.minHeight, 8);
    expect(line.borderRadius, BorderRadius.circular(4));
    expect(line.stopIndicatorColor, const Color(0xFF0000FF));
    expect(line.stopIndicatorRadius, 2);
    expect(line.trackGap, 3);
  });

  testWidgets('refreshIndicator holds until the sequence ends; show', (
    tester,
  ) async {
    final s = await show(
      tester,
      {
        'type': 'column',
        'children': [
          _button('pull', [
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
    await tester.tap(find.text('pull'));
    await tester.pumpAndSettle();
    expect(s.read('count'), 2);
    expect(s.errors, isEmpty);
  });

  testWidgets('refreshIndicator noSpinner reports the status', (tester) async {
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
