import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/material_harness.dart';

/// The widgets whose class is [name]: the Cupertino ones, without importing
/// `cupertino_ui` here.
Finder _named(String name) => find.byWidgetPredicate(
  (widget) => widget.runtimeType.toString().split('<').first == name,
);

Map<String, Object?> _controls() => {
  'type': 'column',
  'children': [
    {
      'type': 'switch',
      'variant': 'adaptive',
      'bind': 'toggled',
      'applyCupertinoTheme': true,
    },
    {'type': 'checkbox', 'variant': 'adaptive', 'bind': 'checked'},
    {'type': 'slider', 'variant': 'adaptive', 'bind': 'volume', 'max': 10},
    {
      'type': 'radioGroup',
      'bind': 'plan',
      'children': [
        {
          'type': 'radio',
          'variant': 'adaptive',
          'value': 'monthly',
          'useCupertinoCheckmarkStyle': true,
        },
      ],
    },
    {'type': 'circularProgressIndicator', 'variant': 'adaptive'},
  ],
};

const _state = {
  'toggled': false,
  'checked': false,
  'volume': 2,
  'plan': null,
};

void main() {
  testWidgets(
    'adaptive variant: Cupertino controls on iOS, bound to state',
    (tester) async {
      final s = await show(tester, _controls(), state: _state);
      // Switch.adaptive paints the Cupertino switch itself; only the
      // adaptive constructor takes applyCupertinoTheme.
      expect(one<Switch>(tester).applyCupertinoTheme, isTrue);
      expect(_named('CupertinoCheckbox'), findsOneWidget);
      expect(_named('CupertinoSlider'), findsOneWidget);
      expect(_named('CupertinoRadio'), findsOneWidget);
      expect(_named('CupertinoActivityIndicator'), findsOneWidget);

      await tester.tap(find.byType(Switch));
      await tester.tap(_named('CupertinoCheckbox'));
      await tester.tap(_named('CupertinoRadio'));
      // The activity indicator never settles.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(s.read('toggled'), true);
      expect(s.read('checked'), true);
      expect(s.read('plan'), 'monthly');
      expect(s.errors, isEmpty);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets('adaptive variant: Material outside iOS and macOS', (
    tester,
  ) async {
    await show(tester, _controls(), state: _state);
    expect(_named('CupertinoCheckbox'), findsNothing);
    expect(_named('CupertinoSlider'), findsNothing);
    expect(_named('CupertinoRadio'), findsNothing);
    expect(_named('CupertinoActivityIndicator'), findsNothing);
    expect(find.byType(Switch), findsOneWidget);
    expect(find.byType(Slider), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets(
    'adaptive variant of list tiles',
    (tester) async {
      final s = await show(
        tester,
        {
          'type': 'column',
          'children': [
            {
              'type': 'switchListTile',
              'variant': 'adaptive',
              'applyCupertinoTheme': false,
              'bind': 'toggled',
              'slots': {'title': label('Alerts')},
            },
            {
              'type': 'checkboxListTile',
              'variant': 'adaptive',
              'bind': 'checked',
              'slots': {'title': label('Terms')},
            },
            {
              'type': 'radioGroup',
              'bind': 'plan',
              'children': [
                {
                  'type': 'radioListTile',
                  'variant': 'adaptive',
                  'value': 'yearly',
                  'slots': {'title': label('Yearly')},
                },
              ],
            },
          ],
        },
        state: _state,
      );
      expect(one<SwitchListTile>(tester).applyCupertinoTheme, isFalse);
      expect(_named('CupertinoCheckbox'), findsOneWidget);
      expect(_named('CupertinoRadio'), findsOneWidget);
      await tester.tap(find.text('Alerts'));
      await tester.tap(find.text('Terms'));
      await tester.tap(find.text('Yearly'));
      await tester.pumpAndSettle();
      expect(s.read('toggled'), true);
      expect(s.read('checked'), true);
      expect(s.read('plan'), 'yearly');
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
    'adaptive refreshIndicator holds the Cupertino indicator',
    (tester) async {
      final s = await show(
        tester,
        {
          'type': 'refreshIndicator',
          'variant': 'adaptive',
          'on': {
            'refresh': [set('pulled', true)],
          },
          'children': [
            {
              'type': 'listView',
              'physics': 'alwaysScrollable',
              'children': [label('item')],
            },
          ],
        },
        state: {'pulled': false},
      );
      final gesture = await tester.startGesture(
        tester.getCenter(find.text('item')),
      );
      for (var i = 0; i < 20; i++) {
        await gesture.moveBy(const Offset(0, 20));
        await tester.pump();
      }
      expect(_named('CupertinoActivityIndicator'), findsOneWidget);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(s.read('pulled'), true);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
    'showAdaptiveDialog with adaptive alertDialog: Cupertino on iOS',
    (tester) async {
      final s = await show(tester, {
        'type': 'textButton',
        'on': {
          'pressed': [
            {
              'do': 'showAdaptiveDialog',
              'child': {
                'type': 'alertDialog',
                'variant': 'adaptive',
                'insetAnimationDuration': 50,
                'insetAnimationCurve': 'easeIn',
                'slots': {
                  'title': label('Delete?'),
                  'actions': [
                    {
                      'type': 'textButton',
                      'on': {
                        'pressed': [
                          {'do': 'pop', 'result': true},
                        ],
                      },
                      'children': [label('Yes')],
                    },
                  ],
                },
              },
              'as': 'ok',
            },
            emit('finish', expr('ok')),
          ],
        },
        'children': [label('delete')],
      });
      await tester.tap(find.text('delete'));
      await tester.pumpAndSettle();
      expect(_named('CupertinoAlertDialog'), findsOneWidget);
      // The Cupertino barrier does not dismiss by default.
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(find.text('Delete?'), findsOneWidget);
      await tester.tap(find.text('Yes'));
      await tester.pumpAndSettle();
      expect(s.data('finish'), [true]);
      expect(s.errors, isEmpty);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets('showAdaptiveDialog outside iOS is the Material dialog', (
    tester,
  ) async {
    final s = await show(tester, {
      'type': 'textButton',
      'on': {
        'pressed': [
          {
            'do': 'showAdaptiveDialog',
            'child': {
              'type': 'alertDialog',
              'variant': 'adaptive',
              'insetPadding': 8,
              'slots': {'title': label('Delete?')},
            },
            'as': 'ok',
          },
          emit('finish', expr('ok')),
        ],
      },
      'children': [label('delete')],
    });
    await tester.tap(find.text('delete'));
    await tester.pumpAndSettle();
    expect(_named('CupertinoAlertDialog'), findsNothing);
    final dialog = find.byWidgetPredicate((widget) => widget is AlertDialog);
    expect(dialog, findsOneWidget);
    expect(
      tester.widget<AlertDialog>(dialog).insetPadding,
      const EdgeInsets.all(8),
    );
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.text('Delete?'), findsNothing);
    expect(s.data('finish'), [null]);
  });
}
