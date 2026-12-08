// The builders of group (h) written as classes: a node written with the
// DSL renders through its builder, it rebuilds only when a value it reads
// changes, the snack bar action is read as data in the scope of its item,
// and the Material actions are registered class to class.

import 'dart:ui' show SemanticsRole;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trama/trama.dart';
import 'package:trama/widgets.dart' as t;
import 'package:trama_components/material.dart';
import 'package:trama_flutter/trama_flutter.dart';

Map<String, Object?> _expr(String source) => {r'$': source};

/// A screen of `materialComponents` (plus [setup]) in a `Scaffold`.
Future<TramaController> _pump(
  WidgetTester tester,
  Map<String, Object?> root, {
  Map<String, Object?> state = const {},
  void Function(TramaWidgets registry)? setup,
  List<TramaError>? errors,
}) async {
  final registry = TramaWidgets()..use(materialComponents);
  setup?.call(registry);
  final frozen = registry.freeze();
  final document = TramaDocument.parse({
    'sdui': 1,
    'state': state,
    'root': root,
  });
  expect(
    [
      for (final issue in tramaValidate(document, frozen.catalog))
        if (issue.severity == Severity.error) issue,
    ],
    isEmpty,
  );
  final controller = TramaController(
    document: document,
    registry: frozen,
    onError: errors?.add,
  );
  addTearDown(controller.dispose);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(body: TramaView(controller: controller)),
    ),
  );
  return controller;
}

/// A handler of `showDialog` that records the decoded action.
final class _RecordingDialog extends TramaActionHandler<ShowDialog> {
  _RecordingDialog(this.calls);

  final List<ShowDialog> calls;

  @override
  Object? handle(ShowDialog action, ActionCall call) {
    calls.add(action);
    return 'confirmed';
  }
}

void main() {
  testWidgets('nodes written with the DSL render through their builders', (
    tester,
  ) async {
    await _pump(
      tester,
      const t.Column(
        children: [
          t.Card.outlined(
            margin: const .all(12),
            clipBehavior: t.Clip.antiAlias,
            child: t.ListTile(
              title: t.Text('Order 42'),
              subtitle: t.Text('Paid'),
              dense: true,
              visualDensity: .compact,
              style: const .literal(t.ListTileStyle.drawer),
            ),
          ),
          t.Divider(height: 9, thickness: 2),
          t.LinearProgressIndicator(value: const .literal(0.25), minHeight: 6),
          t.CircularProgressIndicator.adaptive(strokeWidth: 5),
          t.SimpleDialog(
            title: t.Text('Size'),
            children: [t.SimpleDialogOption(child: t.Text('M'))],
          ),
        ],
      ).toJson(),
    );
    final card = tester.widget<Card>(find.byType(Card));
    expect(card.margin, const EdgeInsets.all(12));
    expect(card.clipBehavior, Clip.antiAlias);
    final tile = tester.widget<ListTile>(find.byType(ListTile));
    expect(tile.dense, isTrue);
    expect(tile.visualDensity, VisualDensity.compact);
    expect(tile.style, ListTileStyle.drawer);
    expect(tile.focusNode, isNotNull);
    expect(find.text('Order 42'), findsOneWidget);
    expect(find.text('Paid'), findsOneWidget);
    expect(tester.widget<Divider>(find.byType(Divider)).height, 9);
    final linear = tester.widget<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator),
    );
    expect(linear.value, 0.25);
    expect(linear.minHeight, 6);
    expect(find.text('Size'), findsOneWidget);
    expect(find.byType(SimpleDialogOption), findsOneWidget);
  });

  testWidgets('a node rebuilds only when a value it reads changes', (
    tester,
  ) async {
    final controller = await _pump(
      tester,
      {
        'type': 'column',
        'children': [
          {'type': 'linearProgressIndicator', 'value': _expr('progress')},
          {
            'type': 'listTile',
            'selected': _expr('selected'),
            'slots': {
              'title': {'type': 'text', 'data': 'Tile'},
            },
          },
          {'type': 'text', 'data': _expr('other')},
        ],
      },
      state: {'progress': 0.5, 'selected': false, 'other': 'a'},
    );
    LinearProgressIndicator bar() => tester.widget<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator),
    );
    ListTile tile() => tester.widget<ListTile>(find.byType(ListTile));
    final firstBar = bar();
    final firstTile = tile();

    controller.write('other', 'b');
    await tester.pump();
    expect(find.text('b'), findsOneWidget);
    expect(bar(), same(firstBar));
    expect(tile(), same(firstTile));

    controller.write('progress', 0.75);
    await tester.pump();
    expect(bar(), isNot(same(firstBar)));
    expect(bar().value, 0.75);
    expect(tile(), same(firstTile));

    controller.write('selected', true);
    await tester.pump();
    expect(tile().selected, isTrue);
  });

  testWidgets('the action of a snack bar is read in the scope of its item', (
    tester,
  ) async {
    final controller = await _pump(
      tester,
      {
        'type': 'snackBar',
        'duration': 1500,
        'behavior': 'floating',
        'slots': {
          'content': {'type': 'text', 'data': 'Removed'},
          'action': {
            'type': 'snackBarAction',
            'label': _expr("'Undo ' + n"),
            'textColor': '#FF00FF00',
            'on': {
              'pressed': [
                {'do': 'set', 'path': 'n', 'value': _expr('n + 1')},
              ],
            },
          },
        },
      },
      state: {'n': 1},
    );
    var bar = tester.widget<SnackBar>(find.byType(SnackBar));
    expect(bar.duration, const Duration(milliseconds: 1500));
    expect(bar.behavior, SnackBarBehavior.floating);
    expect(bar.action!.label, 'Undo 1');
    expect(bar.action!.textColor, const Color(0xFF00FF00));
    bar.action!.onPressed();
    await tester.pump();
    expect(controller.read('n'), 2);
    bar = tester.widget<SnackBar>(find.byType(SnackBar));
    expect(bar.action!.label, 'Undo 2');
  });

  testWidgets('a slot that is not a snackBarAction gives no action', (
    tester,
  ) async {
    await _pump(tester, {
      'type': 'snackBar',
      'slots': {
        'content': {'type': 'text', 'data': 'Saved'},
        'action': {'type': 'text', 'data': 'not an action'},
      },
    });
    expect(tester.widget<SnackBar>(find.byType(SnackBar)).action, isNull);
  });

  testWidgets('simpleDialogOption and listTile fire their events', (
    tester,
  ) async {
    final controller = await _pump(
      tester,
      {
        'type': 'column',
        'children': [
          {
            'type': 'simpleDialogOption',
            'on': {
              'pressed': [
                {'do': 'set', 'path': 'chosen', 'value': 'M'},
              ],
            },
            'children': [
              {'type': 'text', 'data': 'M'},
            ],
          },
          {
            'type': 'listTile',
            'on': {
              'longPress': [
                {'do': 'set', 'path': 'held', 'value': true},
              ],
            },
            'slots': {
              'title': {'type': 'text', 'data': 'Hold'},
            },
          },
        ],
      },
      state: {'chosen': null, 'held': false},
    );
    await tester.tap(find.text('M'));
    await tester.longPress(find.text('Hold'));
    await tester.pump();
    expect(controller.read('chosen'), 'M');
    expect(controller.read('held'), isTrue);
  });

  testWidgets('dialog: the variant fullscreen and the semantics role', (
    tester,
  ) async {
    await _pump(tester, {
      'type': 'column',
      'children': [
        {
          'type': 'dialog',
          'variant': 'fullscreen',
          'insetAnimationDuration': 300,
          'children': [
            {'type': 'text', 'data': 'Full'},
          ],
        },
      ],
    });
    final dialog = tester.widget<Dialog>(find.byType(Dialog));
    expect(dialog.insetAnimationDuration, const Duration(milliseconds: 300));
    expect(dialog.semanticsRole, SemanticsRole.dialog);
    expect(find.text('Full'), findsOneWidget);
  });

  testWidgets('a Material action is registered class to class', (
    tester,
  ) async {
    final calls = <ShowDialog>[];
    final controller = await _pump(
      tester,
      {
        'type': 'textButton',
        'on': {
          'pressed': [
            {
              'do': 'showDialog',
              'child': {
                'type': 'alertDialog',
                'slots': {
                  'title': {'type': 'text', 'data': 'Delete?'},
                },
              },
              'barrierDismissible': false,
              'barrierLabel': _expr("'Close ' + n"),
              'as': 'answer',
            },
            {'do': 'set', 'path': 'result', 'value': _expr('answer')},
          ],
        },
        'children': [
          {'type': 'text', 'data': 'Delete'},
        ],
      },
      state: {'n': 7, 'result': null},
      setup: (registry) => registry.handler(
        ShowDialog.fromJson,
        _RecordingDialog(calls),
        override: true,
      ),
    );
    await tester.tap(find.text('Delete'));
    await tester.pump();
    final action = calls.single;
    expect(action.barrierDismissible, isFalse);
    expect(action.barrierLabel, 'Close 7');
    expect(nodeArgumentOf(action.child)?.node.type, 'alertDialog');
    expect(controller.read('result'), 'confirmed');
  });

  testWidgets('showSnackBar with the shortcut content and action', (
    tester,
  ) async {
    final controller = await _pump(
      tester,
      {
        'type': 'textButton',
        'on': {
          'pressed': [
            {
              'do': 'showSnackBar',
              'content': _expr("'Saved ' + n"),
              'action': 'Undo',
              'as': 'why',
            },
            {'do': 'set', 'path': 'closed', 'value': _expr('why')},
          ],
        },
        'children': [
          {'type': 'text', 'data': 'Save'},
        ],
      },
      state: {'n': 3, 'closed': null},
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Saved 3'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(controller.read('closed'), 'action');
  });
}
