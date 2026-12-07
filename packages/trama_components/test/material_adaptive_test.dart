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
      'bind': 'ligado',
      'applyCupertinoTheme': true,
    },
    {'type': 'checkbox', 'variant': 'adaptive', 'bind': 'marcado'},
    {'type': 'slider', 'variant': 'adaptive', 'bind': 'volume', 'max': 10},
    {
      'type': 'radioGroup',
      'bind': 'plano',
      'children': [
        {
          'type': 'radio',
          'variant': 'adaptive',
          'value': 'mensal',
          'useCupertinoCheckmarkStyle': true,
        },
      ],
    },
    {'type': 'circularProgressIndicator', 'variant': 'adaptive'},
  ],
};

const _state = {
  'ligado': false,
  'marcado': false,
  'volume': 2,
  'plano': null,
};

void main() {
  testWidgets(
    'variante adaptive: controles de Cupertino no iOS, ligados ao estado',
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
      expect(s.read('ligado'), true);
      expect(s.read('marcado'), true);
      expect(s.read('plano'), 'mensal');
      expect(s.errors, isEmpty);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets('variante adaptive: Material fora do iOS e do macOS', (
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
    'variante adaptive dos list tiles',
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
              'bind': 'ligado',
              'slots': {'title': label('Avisos')},
            },
            {
              'type': 'checkboxListTile',
              'variant': 'adaptive',
              'bind': 'marcado',
              'slots': {'title': label('Termos')},
            },
            {
              'type': 'radioGroup',
              'bind': 'plano',
              'children': [
                {
                  'type': 'radioListTile',
                  'variant': 'adaptive',
                  'value': 'anual',
                  'slots': {'title': label('Anual')},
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
      await tester.tap(find.text('Avisos'));
      await tester.tap(find.text('Termos'));
      await tester.tap(find.text('Anual'));
      await tester.pumpAndSettle();
      expect(s.read('ligado'), true);
      expect(s.read('marcado'), true);
      expect(s.read('plano'), 'anual');
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
    'refreshIndicator adaptive segura o indicador de Cupertino',
    (tester) async {
      final s = await show(
        tester,
        {
          'type': 'refreshIndicator',
          'variant': 'adaptive',
          'on': {
            'refresh': [set('puxou', true)],
          },
          'children': [
            {
              'type': 'listView',
              'physics': 'alwaysScrollable',
              'children': [label('item')],
            },
          ],
        },
        state: {'puxou': false},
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
      expect(s.read('puxou'), true);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
    'showAdaptiveDialog com alertDialog adaptive: Cupertino no iOS',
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
                  'title': label('Excluir?'),
                  'actions': [
                    {
                      'type': 'textButton',
                      'on': {
                        'pressed': [
                          {'do': 'pop', 'result': true},
                        ],
                      },
                      'children': [label('Sim')],
                    },
                  ],
                },
              },
              'as': 'ok',
            },
            emit('fim', expr('ok')),
          ],
        },
        'children': [label('excluir')],
      });
      await tester.tap(find.text('excluir'));
      await tester.pumpAndSettle();
      expect(_named('CupertinoAlertDialog'), findsOneWidget);
      // The Cupertino barrier does not dismiss by default.
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(find.text('Excluir?'), findsOneWidget);
      await tester.tap(find.text('Sim'));
      await tester.pumpAndSettle();
      expect(s.data('fim'), [true]);
      expect(s.errors, isEmpty);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets('showAdaptiveDialog fora do iOS é o diálogo do Material', (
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
              'slots': {'title': label('Excluir?')},
            },
            'as': 'ok',
          },
          emit('fim', expr('ok')),
        ],
      },
      'children': [label('excluir')],
    });
    await tester.tap(find.text('excluir'));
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
    expect(find.text('Excluir?'), findsNothing);
    expect(s.data('fim'), [null]);
  });
}
