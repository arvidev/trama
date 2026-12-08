// The builders of group (d) (animation, gestures and semantics) written as
// classes: what the older tests of animation_test.dart,
// interaction_test.dart and material_surfaces_test.dart do not cover.

import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trama/widgets.dart' as t;
import 'package:trama_components/material.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'support/harness.dart' as plain;
import 'support/material_harness.dart';

/// A builder of `tooltip` of a design system, swapped in by the class.
final class _BrandTooltip extends TramaBuilder<t.Tooltip> {
  const _BrandTooltip();

  @override
  Widget build(BuildContext context, t.Tooltip node, TramaBuildScope s) =>
      Text('brand ${s.text(node.message)}');
}

void main() {
  testWidgets('a node rebuilds only when a value it reads changes', (
    tester,
  ) async {
    final screen = await plain.plain(
      tester,
      {
        'type': 'column',
        'children': [
          {
            'type': 'animatedOpacity',
            'duration': 100,
            'opacity': expr('open ? 1 : 0.5'),
            'children': [label('fade')],
          },
          {'type': 'text', 'data': expr("'n ' + other")},
        ],
      },
      state: {'open': false, 'other': 0},
    );
    final first = plain.one<AnimatedOpacity>(tester);
    screen.controller.write('other', 1);
    await tester.pump();
    expect(find.text('n 1'), findsOneWidget);
    expect(plain.one<AnimatedOpacity>(tester), same(first));
    screen.controller.write('open', true);
    await tester.pump();
    final second = plain.one<AnimatedOpacity>(tester);
    expect(second, isNot(same(first)));
    expect(second.opacity, 1);
    await tester.pumpAndSettle();
  });

  testWidgets('animatedContainer: color tokens fall back to the Material '
      'theme', (tester) async {
    await show(tester, {
      'type': 'animatedContainer',
      'duration': 100,
      'width': 20,
      'height': 20,
      'color': '@primary',
      'transform': [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1],
      'clipBehavior': 'antiAlias',
    });
    final context = tester.element(find.byType(AnimatedContainer));
    final box = one<AnimatedContainer>(tester);
    expect(
      (box.decoration! as BoxDecoration).color,
      Theme.of(context).colorScheme.primary,
    );
    expect(box.clipBehavior, Clip.antiAlias);
    expect(box.transform, Matrix4.identity());
  });

  testWidgets('animatedCrossFade and animatedSwitcher use the defaults of '
      'Flutter for what the node leaves out', (tester) async {
    await plain.plain(tester, {
      'type': 'column',
      'children': [
        {
          'type': 'animatedCrossFade',
          'duration': 100,
          'crossFadeState': 'showSecond',
          'slots': {'secondChild': label('second')},
        },
        {'type': 'animatedSwitcher', 'duration': 100},
      ],
    });
    final fade = plain.one<AnimatedCrossFade>(tester);
    expect(fade.crossFadeState, CrossFadeState.showSecond);
    expect(fade.alignment, Alignment.topCenter);
    expect(fade.excludeBottomFocus, isTrue);
    expect(fade.clipBehavior, Clip.hardEdge);
    expect(fade.firstChild, isA<SizedBox>());
    expect(find.text('second'), findsOneWidget);
    final switcher = plain.one<AnimatedSwitcher>(tester);
    expect(switcher.child, isNull);
    expect(switcher.switchInCurve, Curves.linear);
  });

  testWidgets('hero: a node without tag (an invalid one) uses its id', (
    tester,
  ) async {
    final screen = plain.Plain({
      'type': 'hero',
      'id': 'cover',
      'children': [label('hero')],
    });
    expect(screen.issues.single.message, contains('"tag"'));
    await screen.pump(tester);
    expect(plain.one<Hero>(tester).tag, 'cover');
    expect(plain.one<Hero>(tester).curve, Curves.fastOutSlowIn);
  });

  testWidgets('semantics: the flags left out stay unset and setSelection '
      'gets the offsets', (tester) async {
    final handle = tester.ensureSemantics();
    final screen = await plain.plain(
      tester,
      {
        'type': 'semantics',
        'label': 'Name',
        'textField': true,
        'on': {
          'setSelection': [set('selection', expr('event'))],
        },
        'children': [label('field')],
      },
      state: {'selection': null},
    );
    final semantics = plain
        .all<Semantics>(tester)
        .firstWhere((widget) => widget.properties.label == 'Name');
    expect(semantics.properties.textField, isTrue);
    expect(semantics.properties.button, isNull);
    expect(semantics.properties.checked, isNull);
    expect(semantics.container, isFalse);
    semantics.properties.onSetSelection!(
      const TextSelection(baseOffset: 1, extentOffset: 3),
    );
    await tester.pump();
    expect(screen.read('selection'), {'baseOffset': 1, 'extentOffset': 3});
    handle.dispose();
  });

  testWidgets('tooltip: the message follows the state and the spans of '
      'richMessage fire their taps', (tester) async {
    final screen = await show(
      tester,
      {
        'type': 'row',
        'children': [
          {
            'type': 'tooltip',
            'message': expr("'Total ' + total"),
            'children': [label('total')],
          },
          {
            'type': 'tooltip',
            'slots': {
              'richMessage': {
                'type': 'textSpan',
                'text': 'Open ',
                'children': [
                  {
                    'type': 'textSpan',
                    'text': expr('name'),
                    'on': {
                      'tap': [emit('span')],
                    },
                  },
                ],
              },
            },
            'children': [label('rich')],
          },
        ],
      },
      state: {'total': 1, 'name': 'help'},
    );
    List<Tooltip> tips() =>
        tester.widgetList<Tooltip>(find.byType(Tooltip)).toList();
    expect(tips()[0].message, 'Total 1');
    screen.controller.write('total', 2);
    await tester.pump();
    expect(tips()[0].message, 'Total 2');
    final rich = tips()[1].richMessage! as TextSpan;
    expect(rich.toPlainText(), 'Open help');
    final span = rich.children!.single as TextSpan;
    (span.recognizer! as TapGestureRecognizer).onTap!();
    await tester.pump();
    expect(screen.names, ['span']);
    screen.controller.write('name', 'docs');
    await tester.pump();
    expect(tips()[1].richMessage!.toPlainText(), 'Open docs');
  });

  testWidgets('inkWell: unfocus by the key and highlightChanged', (
    tester,
  ) async {
    final screen = await show(tester, {
      'type': 'center',
      'children': [
        {
          'type': 'inkWell',
          'id': 'ink',
          'autofocus': true,
          'on': {
            'focusChange': [emit('focus', expr('event'))],
            'highlightChanged': [emit('highlight', expr('event'))],
            'tap': [emit('tap')],
          },
          'children': [label('ink')],
        },
      ],
    });
    await tester.pump();
    expect(screen.data('focus'), [true]);
    await screen.controller.call('ink', 'unfocus');
    await tester.pump();
    expect(screen.data('focus'), [true, false]);
    await tester.tap(find.text('ink'));
    await tester.pumpAndSettle();
    expect(screen.names, contains('tap'));
    expect(screen.data('highlight'), contains(true));
  });

  testWidgets('a design system swaps the builder of tooltip by its class', (
    tester,
  ) async {
    final registry =
        (TramaWidgets()
              ..use(materialComponents)
              ..node(t.Tooltip.fromJson, const _BrandTooltip(), override: true))
            .freeze();
    final controller = TramaController(
      document: TramaDocument.parse({
        'sdui': 1,
        'root': {
          'type': 'tooltip',
          'message': 'Refresh',
          'children': [label('x')],
        },
      }),
      registry: registry,
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(home: TramaView(controller: controller)),
    );
    expect(find.text('brand Refresh'), findsOneWidget);
    expect(find.byType(Tooltip), findsNothing);
  });
}
