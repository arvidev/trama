import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';

void main() {
  testWidgets('simple boxes: each prop reaches the Flutter widget', (
    tester,
  ) async {
    await plain(tester, {
      'type': 'column',
      'children': [
        {
          'type': 'align',
          'alignment': 'bottomEnd',
          'widthFactor': 2,
          'heightFactor': 3,
          'children': [label('align')],
        },
        {
          'type': 'aspectRatio',
          'aspectRatio': 2,
          'children': [label('ratio')],
        },
        {
          'type': 'clipOval',
          'clipBehavior': 'hardEdge',
          'children': [label('oval')],
        },
        {
          'type': 'clipRRect',
          'borderRadius': 12,
          'clipBehavior': 'antiAliasWithSaveLayer',
          'children': [label('rrect')],
        },
        {
          'type': 'constrainedBox',
          'constraints': {'maxWidth': 120, 'minHeight': 10},
          'children': [label('constrained')],
        },
        {
          'type': 'decoratedBox',
          'decoration': {'color': '#FF0000', 'borderRadius': 4},
          'position': 'foreground',
          'children': [label('decorated')],
        },
        {
          'type': 'fittedBox',
          'fit': 'scaleDown',
          'alignment': 'centerLeft',
          'clipBehavior': 'hardEdge',
          'children': [label('fitted')],
        },
        {
          'type': 'fractionallySizedBox',
          'widthFactor': 0.5,
          'alignment': 'topCenter',
          'children': [label('fraction')],
        },
        {
          'type': 'opacity',
          'opacity': 0.25,
          'alwaysIncludeSemantics': true,
          'children': [label('opacity')],
        },
        {
          'type': 'safeArea',
          'top': false,
          'minimum': 8,
          'maintainBottomViewPadding': true,
          'children': [label('safe')],
        },
        {
          'type': 'wrap',
          'direction': 'vertical',
          'alignment': 'center',
          'spacing': 4,
          'runAlignment': 'end',
          'runSpacing': 6,
          'crossAxisAlignment': 'center',
          'textDirection': 'rtl',
          'verticalDirection': 'up',
          'clipBehavior': 'hardEdge',
          'children': [label('wrap')],
        },
      ],
    });
    final align = one<Align>(tester);
    expect(align.alignment, AlignmentDirectional.bottomEnd);
    expect(align.widthFactor, 2);
    expect(align.heightFactor, 3);
    expect(one<AspectRatio>(tester).aspectRatio, 2);
    expect(one<ClipOval>(tester).clipBehavior, Clip.hardEdge);
    final rrect = one<ClipRRect>(tester);
    expect(rrect.borderRadius, BorderRadius.circular(12));
    expect(rrect.clipBehavior, Clip.antiAliasWithSaveLayer);
    expect(
      tester
          .widget<ConstrainedBox>(
            find
                .ancestor(
                  of: find.text('constrained'),
                  matching: find.byType(ConstrainedBox),
                )
                .first,
          )
          .constraints,
      const BoxConstraints(maxWidth: 120, minHeight: 10),
    );
    final decorated = tester.widget<DecoratedBox>(
      find
          .ancestor(
            of: find.text('decorated'),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    expect(decorated.position, DecorationPosition.foreground);
    expect(
      (decorated.decoration as BoxDecoration).color,
      const Color(0xFFFF0000),
    );
    final fitted = one<FittedBox>(tester);
    expect(fitted.fit, BoxFit.scaleDown);
    expect(fitted.alignment, Alignment.centerLeft);
    expect(fitted.clipBehavior, Clip.hardEdge);
    final fraction = one<FractionallySizedBox>(tester);
    expect(fraction.widthFactor, 0.5);
    expect(fraction.alignment, Alignment.topCenter);
    final opacity = one<Opacity>(tester);
    expect(opacity.opacity, 0.25);
    expect(opacity.alwaysIncludeSemantics, isTrue);
    final safe = one<SafeArea>(tester);
    expect(safe.top, isFalse);
    expect(safe.left, isTrue);
    expect(safe.minimum, const EdgeInsets.all(8));
    expect(safe.maintainBottomViewPadding, isTrue);
    final wrap = one<Wrap>(tester);
    expect(wrap.direction, Axis.vertical);
    expect(wrap.alignment, WrapAlignment.center);
    expect(wrap.spacing, 4);
    expect(wrap.runAlignment, WrapAlignment.end);
    expect(wrap.runSpacing, 6);
    expect(wrap.crossAxisAlignment, WrapCrossAlignment.center);
    expect(wrap.textDirection, TextDirection.rtl);
    expect(wrap.verticalDirection, VerticalDirection.up);
    expect(wrap.clipBehavior, Clip.hardEdge);
    expect(tester.takeException(), isNull);
  });

  testWidgets('row, column and stack: direction and baseline', (tester) async {
    await plain(tester, {
      'type': 'column',
      'textDirection': 'rtl',
      'children': [
        {
          'type': 'row',
          'crossAxisAlignment': 'baseline',
          'textBaseline': 'alphabetic',
          'textDirection': 'ltr',
          'children': [label('a')],
        },
        {
          'type': 'stack',
          'textDirection': 'rtl',
          'children': [label('b')],
        },
      ],
    });
    expect(one<Column>(tester).textDirection, TextDirection.rtl);
    final row = one<Row>(tester);
    expect(row.textBaseline, TextBaseline.alphabetic);
    expect(row.textDirection, TextDirection.ltr);
    expect(one<Stack>(tester).textDirection, TextDirection.rtl);
  });

  testWidgets('indexedStack shows the child at index and follows the state', (
    tester,
  ) async {
    final screen = await plain(
      tester,
      {
        'type': 'indexedStack',
        'index': expr('tab'),
        'sizing': 'expand',
        'children': [label('zero'), label('one')],
      },
      state: {'tab': 1},
    );
    final stack = one<IndexedStack>(tester);
    expect(stack.index, 1);
    expect(stack.sizing, StackFit.expand);
    screen.controller.write('tab', 0);
    await tester.pump();
    expect(one<IndexedStack>(tester).index, 0);
  });

  testWidgets('positioned and its variants inside a stack', (tester) async {
    await plain(tester, {
      'type': 'stack',
      'children': [
        {
          'type': 'positioned',
          'top': 1,
          'right': 2,
          'width': 30,
          'children': [label('plain')],
        },
        {
          'type': 'positioned',
          'variant': 'fromRect',
          'rect': [10, 20, 110, 70],
          'children': [label('rect')],
        },
        {
          'type': 'positioned',
          'variant': 'fromRelativeRect',
          'rect': [1, 2, 3, 4],
          'children': [label('relative')],
        },
        {
          'type': 'positioned',
          'variant': 'fill',
          'left': 5,
          'children': [label('fill')],
        },
        {
          'type': 'positioned',
          'variant': 'directional',
          'textDirection': 'rtl',
          'start': 7,
          'top': 3,
          'children': [label('directional')],
        },
      ],
    });
    final positioned = all<Positioned>(tester);
    expect(positioned, hasLength(5));
    expect(
      [positioned[0].top, positioned[0].right, positioned[0].width],
      [1, 2, 30],
    );
    expect(
      [
        positioned[1].left,
        positioned[1].top,
        positioned[1].width,
        positioned[1].height,
      ],
      [10, 20, 100, 50],
    );
    expect(
      [positioned[2].left, positioned[2].top, positioned[2].right],
      [1, 2, 3],
    );
    expect([positioned[3].left, positioned[3].bottom], [5, 0]);
    expect([positioned[4].right, positioned[4].top], [7, 3]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('flexible and spacer split the row', (tester) async {
    await plain(tester, {
      'type': 'row',
      'children': [
        {
          'type': 'flexible',
          'flex': 2,
          'fit': 'tight',
          'children': [label('a')],
        },
        {'type': 'spacer', 'flex': 3},
      ],
    });
    final flexible = all<Flexible>(tester);
    expect(flexible.first.flex, 2);
    expect(flexible.first.fit, FlexFit.tight);
    expect(one<Spacer>(tester).flex, 3);
  });

  testWidgets('container: transform, foregroundDecoration and isAntiAlias', (
    tester,
  ) async {
    await plain(tester, {
      'type': 'container',
      'transform': [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 5, 6, 0, 1],
      'transformAlignment': 'center',
      'foregroundDecoration': {'color': '#330000FF'},
      'isAntiAlias': false,
      'children': [label('box')],
    });
    final container = one<Container>(tester);
    expect(container.transform, Matrix4.translationValues(5, 6, 0));
    expect(container.transformAlignment, Alignment.center);
    expect(
      (container.foregroundDecoration! as BoxDecoration).color,
      const Color(0x330000FF),
    );
    expect(container.isAntiAlias, isFalse);
  });

  testWidgets('transform: matrix and variants', (tester) async {
    await plain(tester, {
      'type': 'column',
      'children': [
        {
          'type': 'transform',
          'transform': [2, 0, 0, 0, 0, 2, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1],
          'origin': [1, 2],
          'transformHitTests': false,
          'filterQuality': 'high',
          'children': [label('matrix')],
        },
        {
          'type': 'transform',
          'variant': 'rotate',
          'angle': 0.5,
          'children': [label('rotate')],
        },
        {
          'type': 'transform',
          'variant': 'translate',
          'offset': [3, 4],
          'children': [label('translate')],
        },
        {
          'type': 'transform',
          'variant': 'scale',
          'scaleX': 2,
          'children': [label('scale')],
        },
        {
          'type': 'transform',
          'variant': 'flip',
          'flipX': true,
          'children': [label('flip')],
        },
      ],
    });
    final transforms = all<Transform>(tester);
    expect(transforms[0].transform, Matrix4.diagonal3Values(2, 2, 1));
    expect(transforms[0].origin, const Offset(1, 2));
    expect(transforms[0].transformHitTests, isFalse);
    expect(transforms[0].filterQuality, FilterQuality.high);
    expect(transforms[1].transform, Matrix4.rotationZ(0.5));
    expect(transforms[2].transform, Matrix4.translationValues(3, 4, 0));
    expect(transforms[3].transform, Matrix4.diagonal3Values(2, 1, 1));
    expect(transforms[4].transform, Matrix4.diagonal3Values(-1, 1, 1));
  });

  testWidgets('visibility: replacement, maintain and the variant', (
    tester,
  ) async {
    final screen = await plain(
      tester,
      {
        'type': 'column',
        'children': [
          {
            'type': 'visibility',
            'visible': expr('shown'),
            'slots': {'replacement': label('hidden')},
            'children': [label('shown')],
          },
          {
            'type': 'visibility',
            'visible': expr('shown'),
            'maintainState': true,
            'maintainAnimation': true,
            'maintainSize': true,
            'children': [label('kept')],
          },
          {
            'type': 'visibility',
            'variant': 'maintain',
            'visible': false,
            'children': [label('maintain')],
          },
        ],
      },
      state: {'shown': true},
    );
    expect(find.text('shown'), findsOneWidget);
    expect(find.text('hidden'), findsNothing);
    screen.controller.write('shown', false);
    await tester.pump();
    expect(find.text('shown'), findsNothing);
    expect(find.text('hidden'), findsOneWidget);
    final kept = all<Visibility>(tester)[1];
    expect(kept.maintainSize, isTrue);
    expect(kept.visible, isFalse);
    final maintain = all<Visibility>(tester)[2];
    expect(maintain.maintainState, isTrue);
    expect(maintain.maintainInteractivity, isTrue);
  });

  testWidgets('layoutBuilder: the model reads constraints', (tester) async {
    await plain(tester, {
      'type': 'center',
      'children': [
        {
          'type': 'sizedBox',
          'width': 300,
          'height': 100,
          'children': [
            {
              'type': 'layoutBuilder',
              'children': [
                {
                  'type': 'text',
                  'data': expr(
                    "constraints.maxWidth >= 600 ? 'wide' : "
                    r"'narrow ${constraints.maxWidth}'",
                  ),
                },
              ],
            },
          ],
        },
      ],
    });
    expect(find.text('narrow 300'), findsOneWidget);
  });
}
