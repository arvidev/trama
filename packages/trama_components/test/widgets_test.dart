import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trama/trama.dart';
import 'package:trama_components/widgets.dart';
import 'package:trama_flutter/trama_flutter.dart';

const _sem = [
  'align',
  'aspectRatio',
  'center',
  'clipOval',
  'clipRRect',
  'column',
  'constrainedBox',
  'container',
  'decoratedBox',
  'expanded',
  'fittedBox',
  'flexible',
  'fractionallySizedBox',
  'indexedStack',
  'layoutBuilder',
  'opacity',
  'padding',
  'positioned',
  'row',
  'safeArea',
  'sizedBox',
  'spacer',
  'stack',
  'transform',
  'visibility',
  'wrap',
  'icon',
  'image',
  'text',
  'textSpan',
  'customScrollView',
  'dismissible',
  'gridView',
  'listView',
  'pageView',
  'singleChildScrollView',
  'sliverGrid',
  'sliverList',
  'sliverPadding',
  'sliverToBoxAdapter',
  'animatedContainer',
  'animatedCrossFade',
  'animatedOpacity',
  'animatedSize',
  'animatedSwitcher',
  'hero',
  'gestureDetector',
  'popScope',
  'semantics',
  'radioGroup',
  'form',
  'formField',
  'defer',
  'builderChild',
  'hostSlot',
];

Widget _button(TramaContext c) =>
    GestureDetector(onTap: c.handler('pressed'), child: c.child);

void main() {
  test('widgetComponents registra só os componentes sem Material', () {
    final catalog = (TramaWidgets()..use(widgetComponents)).catalog;
    expect(catalog.components.keys, unorderedEquals(_sem));
    for (final name in _sem) {
      expect(
        catalog.components[name],
        same(basicCatalog.components[name]),
        reason: name,
      );
    }
  });

  test('os outros nomes do basicCatalog ficam reservados para o DS', () {
    final registry = TramaWidgets()
      ..use(widgetComponents)
      ..component(const ComponentDefinition(filledButtonSpec, _button));
    expect(
      registry.catalog.components['filledButton'],
      same(filledButtonSpec),
    );
    expect(registry.freeze().icons, isEmpty);
    expect(
      () => registry.component(
        // The registry must refuse a name of the basic catalog.
        // ignore: trama_lint/app_name_needs_namespace
        const ComponentDefinition(ComponentSpec('textField'), _button),
      ),
      throwsArgumentError,
    );
  });

  test('a biblioteca widgets.dart não importa Material', () {
    final files = [
      File('lib/widgets.dart'),
      ...Directory('lib/src/widgets')
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart')),
    ];
    for (final file in files) {
      final text = file.readAsStringSync();
      expect(text, isNot(contains('package:material_ui')), reason: file.path);
      expect(
        text,
        isNot(contains('package:flutter/material.dart')),
        reason: file.path,
      );
      expect(text, isNot(contains('src/material/')), reason: file.path);
    }
  });

  testWidgets('desenha texto, coluna e toque num WidgetsApp sem Material', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final events = <TramaEvent>[];
    final controller = TramaController(
      document: TramaDocument.parse({
        'sdui': 1,
        'state': {'n': 1},
        'root': {
          'type': 'column',
          'children': [
            {
              'type': 'text',
              'data': {r'$': "'n = ' + n"},
              'style': {'color': '@primary'},
            },
            {
              'type': 'semantics',
              'container': true,
              'label': 'Somar',
              'button': true,
              'children': [
                {
                  'type': 'gestureDetector',
                  'on': {
                    'tap': [
                      {
                        'do': 'set',
                        'path': 'n',
                        'value': {r'$': 'n + 1'},
                      },
                    ],
                  },
                  'children': [
                    {
                      'type': 'container',
                      'width': 40,
                      'height': 40,
                      'color': '#FF0000',
                    },
                  ],
                },
              ],
            },
          ],
        },
      }),
      registry: (TramaWidgets()..use(widgetComponents)).freeze(),
      onEvent: events.add,
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFF000000),
        builder: (context, _) => TramaTheme(
          colors: const {'primary': Color(0xFF123456)},
          child: TramaView(controller: controller),
        ),
      ),
    );
    expect(find.text('n = 1'), findsOneWidget);
    expect(
      tester.widget<Text>(find.text('n = 1')).style?.color,
      const Color(0xFF123456),
    );
    await tester.tap(find.bySemanticsLabel('Somar'));
    await tester.pump();
    expect(find.text('n = 2'), findsOneWidget);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}
