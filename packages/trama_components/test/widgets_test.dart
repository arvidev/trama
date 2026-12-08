import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trama/trama.dart';
import 'package:trama/widgets.dart' as t;
import 'package:trama_components/widgets.dart';
import 'package:trama_flutter/trama_flutter.dart';

const _withoutMaterial = [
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
  'sliverFillRemaining',
  'sliverFixedExtentList',
  'sliverMainAxisGroup',
  'sliverSafeArea',
  'sliverVisibility',
  'pinnedHeaderSliver',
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

/// A design system's own button, written as a class.
final class _ButtonBuilder extends TramaBuilder<t.FilledButton> {
  const _ButtonBuilder();

  @override
  Widget build(BuildContext context, t.FilledButton node, TramaBuildScope s) =>
      GestureDetector(
        onTap: s.handler(node.onPressed),
        child: s.child(node.child),
      );
}

void main() {
  test('widgetComponents registers only the components without Material', () {
    final catalog = (TramaWidgets()..use(widgetComponents)).catalog;
    expect(catalog.components.keys, unorderedEquals(_withoutMaterial));
    for (final name in _withoutMaterial) {
      expect(
        catalog.components[name],
        same(basicCatalog.components[name]),
        reason: name,
      );
    }
  });

  test('the other names of the basicCatalog stay reserved for the DS', () {
    final registry = TramaWidgets()
      ..use(widgetComponents)
      ..node(t.FilledButton.fromJson, const _ButtonBuilder());
    expect(
      registry.catalog.components['filledButton'],
      same(basicCatalog.components['filledButton']),
    );
    expect(
      // The registry refuses another contract under a name of the basic
      // catalog.
      () => registry.node(
        _OtherTextField.fromJson,
        const _OtherTextFieldBuilder(),
      ),
      throwsArgumentError,
    );
  });

  test('the widgets.dart library does not import Material', () {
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

  testWidgets('draws text, column and tap in a WidgetsApp without Material', (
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

/// A `textField` with a contract of its own, which the registry refuses.
final class _OtherTextField extends t.TramaWidget {
  const _OtherTextField();

  factory _OtherTextField.fromJson(t.NodeReader r) => const _OtherTextField();

  // The name of trama on purpose: the test checks that the registry
  // refuses it.
  @override
  // ignore: trama_lint/app_name_needs_namespace
  String get type => 'textField';

  @override
  void encode(t.NodeWriter w) {}
}

final class _OtherTextFieldBuilder extends TramaBuilder<_OtherTextField> {
  const _OtherTextFieldBuilder();

  @override
  Widget build(BuildContext context, _OtherTextField node, TramaBuildScope s) =>
      const SizedBox();
}
