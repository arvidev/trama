import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';
import 'package:trama_components/material.dart';

void main() {
  group('Material 3 semantic tokens in materialComponents', () {
    test('materialColorTokens and materialTextStyles expose M3 roles', () {
      final light = ThemeData.light(useMaterial3: true);
      final colors = materialColorTokens(light.colorScheme);
      expect(colors['primary'], light.colorScheme.primary);
      expect(colors['onSurface'], light.colorScheme.onSurface);
      expect(colors['surfaceContainer'], light.colorScheme.surfaceContainer);
      expect(colors['error'], light.colorScheme.error);
      expect(colors['outline'], light.colorScheme.outline);

      final styles = materialTextStyles(light.textTheme);
      expect(styles['headlineMedium'], light.textTheme.headlineMedium);
      expect(styles['bodyLarge'], light.textTheme.bodyLarge);
      expect(styles['labelSmall'], light.textTheme.labelSmall);
    });

    testWidgets('adapts automatically between light and dark themes', (
      tester,
    ) async {
      final registry = (TramaWidgets()..use(materialComponents)).freeze();
      final doc = TramaDocument.parse({
        'sdui': 1,
        'root': {
          'type': 'container',
          'children': [
            {
              'type': 'column',
              'children': [
                {
                  'type': 'text',
                  'data': 'Hello',
                  'style': {'theme': 'headlineMedium', 'color': '@primary'},
                },
                {
                  'type': 'icon',
                  'icon': {'codePoint': 58873, 'fontFamily': 'MaterialIcons'},
                  'color': '@secondary',
                },
                {'type': 'divider', 'color': '@outlineVariant'},
              ],
            },
          ],
          'decoration': {
            'color': '@surfaceContainer',
            'border': {'color': '@outline'},
          },
        },
      });

      final lightTheme = ThemeData.from(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1565C0),
          brightness: Brightness.light,
        ),
      );
      final darkTheme = ThemeData.from(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1565C0),
          brightness: Brightness.dark,
        ),
      );

      Widget app(ThemeData theme) => TramaScope(
        trama: TramaFlutter(registry: registry),
        child: MaterialApp(
          theme: theme,
          home: Scaffold(body: TramaScreen.document(doc)),
        ),
      );

      await tester.pumpWidget(app(lightTheme));
      await tester.pump();

      final lightText = tester.widget<Text>(find.text('Hello'));
      final resolvedLightTheme = Theme.of(tester.element(find.text('Hello')));
      expect(lightText.style?.color, lightTheme.colorScheme.primary);
      expect(
        lightText.style?.fontSize,
        resolvedLightTheme.textTheme.headlineMedium?.fontSize,
      );
      expect(lightText.style?.fontSize, isNotNull);
      final lightIcon = tester.widget<Icon>(find.byType(Icon));
      expect(lightIcon.color, lightTheme.colorScheme.secondary);
      final lightDivider = tester.widget<Divider>(find.byType(Divider));
      expect(lightDivider.color, lightTheme.colorScheme.outlineVariant);

      await tester.pumpWidget(app(darkTheme));
      await tester.pumpAndSettle();

      final darkText = tester.widget<Text>(find.text('Hello'));
      expect(darkText.style?.color, darkTheme.colorScheme.primary);
      expect(darkText.style?.color, isNot(lightText.style?.color));
    });

    testWidgets(
      'TramaTheme overrides Material defaults and adds custom tokens',
      (
        tester,
      ) async {
        final registry = (TramaWidgets()..use(materialComponents)).freeze();
        final doc = TramaDocument.parse({
          'sdui': 1,
          'root': {
            'type': 'text',
            'data': 'Custom',
            'style': {'theme': 'hero', 'color': '@brand.accent'},
          },
        });

        await tester.pumpWidget(
          TramaScope(
            trama: TramaFlutter(registry: registry),
            child: TramaTheme(
              colors: const {'brand.accent': Color(0xFF00897B)},
              textStyles: const {
                'hero': TextStyle(fontSize: 34, fontWeight: FontWeight.w800),
              },
              child: MaterialApp(
                home: Scaffold(body: TramaScreen.document(doc)),
              ),
            ),
          ),
        );
        await tester.pump();

        final text = tester.widget<Text>(find.text('Custom'));
        expect(text.style?.color, const Color(0xFF00897B));
        expect(text.style?.fontSize, 34);
        expect(text.style?.fontWeight, FontWeight.w800);
      },
    );
  });
}
