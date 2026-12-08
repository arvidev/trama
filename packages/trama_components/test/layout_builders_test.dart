import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trama/widgets.dart' as t;
import 'package:trama_components/src/components/layout.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'support/harness.dart';

/// Counts the builds of the builder it wraps, by node type.
final class _Counting<N extends t.TramaWidget> extends TramaBuilder<N> {
  const _Counting(this.inner, this.builds);

  final TramaBuilder<N> inner;
  final Map<String, int> builds;

  @override
  Widget build(BuildContext context, N node, TramaBuildScope s) {
    builds[node.type] = (builds[node.type] ?? 0) + 1;
    return inner.build(context, node, s);
  }
}

void main() {
  testWidgets('a node rebuilds only when a value it watches changes', (
    tester,
  ) async {
    final builds = <String, int>{};
    final screen = await plain(
      tester,
      {
        'type': 'column',
        'children': [
          {
            'type': 'opacity',
            'opacity': expr('level'),
            'children': [label('box')],
          },
          {
            'type': 'visibility',
            'visible': expr('shown'),
            'maintainSize': true,
            'maintainAnimation': true,
            'maintainState': true,
            'children': [label('kept')],
          },
          {
            'type': 'indexedStack',
            'index': expr('tab'),
            'children': [label('zero'), label('one')],
          },
        ],
      },
      state: {'level': 0.5, 'shown': true, 'tab': 0, 'other': 0},
      setup: (registry) => registry.nodes([
        TramaComponent(
          t.Opacity.fromJson,
          _Counting(const OpacityBuilder(), builds),
        ),
        TramaComponent(
          t.VisibilityNode.fromJson,
          _Counting(const VisibilityBuilder(), builds),
        ),
        TramaComponent(
          t.IndexedStack.fromJson,
          _Counting(const IndexedStackBuilder(), builds),
        ),
      ], override: true),
    );
    expect(builds, {'opacity': 1, 'visibility': 1, 'indexedStack': 1});

    screen.controller.write('other', 1);
    await tester.pump();
    expect(builds, {'opacity': 1, 'visibility': 1, 'indexedStack': 1});

    screen.controller.write('level', 1);
    await tester.pump();
    expect(builds, {'opacity': 2, 'visibility': 1, 'indexedStack': 1});
    expect(one<Opacity>(tester).opacity, 1);

    screen.controller.write('shown', false);
    await tester.pump();
    expect(builds, {'opacity': 2, 'visibility': 2, 'indexedStack': 1});
    expect(one<Visibility>(tester).visible, isFalse);

    screen.controller.write('tab', 1);
    await tester.pump();
    expect(builds, {'opacity': 2, 'visibility': 2, 'indexedStack': 2});
    expect(one<IndexedStack>(tester).index, 1);
  });

  testWidgets('defaults of Flutter for the props the node does not set', (
    tester,
  ) async {
    await plain(
      tester,
      {
        'type': 'column',
        'children': [
          {
            'type': 'stack',
            'children': [
              {
                'type': 'positioned',
                'variant': 'directional',
                'textDirection': 'ltr',
                'start': 2,
                'children': [label('directional')],
              },
              {
                'type': 'indexedStack',
                'children': [label('first'), label('second')],
              },
            ],
          },
          {
            'type': 'sizedBox',
            'width': 50,
            'children': [
              {
                'type': 'aspectRatio',
                'aspectRatio': -1,
                'children': [label('ratio')],
              },
            ],
          },
          {
            'type': 'opacity',
            'opacity': 3,
            'children': [label('opacity')],
          },
          {
            'type': 'clipRRect',
            'children': [label('rrect')],
          },
          {
            'type': 'row',
            'children': [
              {
                'type': 'expanded',
                'children': [label('expanded')],
              },
            ],
          },
          {
            'type': 'visibility',
            'variant': 'maintain',
            'children': [label('maintain')],
          },
          {
            'type': 'transform',
            'variant': 'scale',
            'scale': 2,
            'children': [label('scale')],
          },
        ],
      },
    );
    final positioned = one<Positioned>(tester);
    expect(positioned.left, 2);
    expect(positioned.right, isNull);
    expect(one<IndexedStack>(tester).index, 0);
    expect(one<AspectRatio>(tester).aspectRatio, 1);
    expect(one<Opacity>(tester).opacity, 1);
    final rrect = one<ClipRRect>(tester);
    expect(rrect.borderRadius, BorderRadius.zero);
    expect(rrect.clipBehavior, Clip.antiAlias);
    expect(one<Expanded>(tester).flex, 1);
    final maintain = one<Visibility>(tester);
    expect(maintain.visible, isTrue);
    expect(maintain.maintainState, isTrue);
    expect(one<Transform>(tester).transform, Matrix4.diagonal3Values(2, 2, 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('padding, center, sizedBox and its variants', (tester) async {
    await plain(tester, {
      'type': 'column',
      'children': [
        {
          'type': 'padding',
          'padding': [16, 8],
          'children': [label('padded')],
        },
        {
          'type': 'sizedBox',
          'width': 40,
          'height': 20,
          'children': [
            {
              'type': 'center',
              'widthFactor': 2,
              'children': [label('centered')],
            },
          ],
        },
        {
          'type': 'sizedBox',
          'variant': 'square',
          'dimension': 30,
          'children': [label('square')],
        },
        {
          'type': 'sizedBox',
          'variant': 'fromSize',
          'size': [10, 12],
          'children': [label('size')],
        },
        {'type': 'sizedBox', 'variant': 'shrink'},
      ],
    });
    expect(
      one<Padding>(tester).padding,
      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    );
    expect(one<Center>(tester).widthFactor, 2);
    final boxes = all<SizedBox>(tester);
    expect([boxes[0].width, boxes[0].height], [40, 20]);
    expect([boxes[1].width, boxes[1].height], [30, 30]);
    expect([boxes[2].width, boxes[2].height], [10, 12]);
    expect([boxes[3].width, boxes[3].height], [0, 0]);
  });

  testWidgets('layoutBuilder builds its template again when the constraints '
      'change', (tester) async {
    final screen = await plain(
      tester,
      {
        'type': 'center',
        'children': [
          {
            'type': 'row',
            'children': [
              {
                'type': 'visibility',
                'visible': expr('filler'),
                'children': [
                  {'type': 'sizedBox', 'width': 700},
                ],
              },
              {
                'type': 'expanded',
                'children': [
                  {
                    'type': 'layoutBuilder',
                    'children': [
                      {
                        'type': 'text',
                        'data': expr(
                          "constraints.maxWidth >= 200 ? 'wide' : 'narrow'",
                        ),
                      },
                    ],
                  },
                ],
              },
            ],
          },
        ],
      },
      state: {'filler': true},
    );
    expect(find.text('narrow'), findsOneWidget);
    screen.controller.write('filler', false);
    await tester.pump();
    expect(find.text('wide'), findsOneWidget);
  });

  testWidgets('container and decoratedBox read tokens of the TramaTheme', (
    tester,
  ) async {
    final screen = Plain({
      'type': 'column',
      'children': [
        {
          'type': 'container',
          'color': '@brand',
          'children': [label('container')],
        },
        {
          'type': 'decoratedBox',
          'decoration': {'color': '@brand'},
          'children': [label('decorated')],
        },
      ],
    });
    expect(screen.issues, isEmpty);
    addTearDown(screen.controller.dispose);
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFF000000),
        builder: (context, _) => TramaTheme(
          colors: const {'brand': Color(0xFF00FF00)},
          child: TramaView(controller: screen.controller),
        ),
      ),
    );
    expect(one<Container>(tester).color, const Color(0xFF00FF00));
    final decorated = tester.widget<DecoratedBox>(
      find
          .ancestor(
            of: find.text('decorated'),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    expect(
      (decorated.decoration as BoxDecoration).color,
      const Color(0xFF00FF00),
    );
  });
}
