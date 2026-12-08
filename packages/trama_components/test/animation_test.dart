import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';

void main() {
  testWidgets('animatedContainer animates the change and fires end', (
    tester,
  ) async {
    final screen = await plain(
      tester,
      {
        'type': 'align',
        'alignment': 'topLeft',
        'children': [
          {
            'type': 'animatedContainer',
            'duration': 200,
            'curve': 'linear',
            'width': 50,
            'height': expr('open ? 200 : 100'),
            'decoration': {'color': '#FF0000'},
            'margin': 4,
            'on': {
              'end': [set('ended', expr('ended + 1'))],
            },
          },
        ],
      },
      state: {'open': false, 'ended': 0},
    );
    final box = find.byType(AnimatedContainer);
    expect(tester.getSize(box).height, 108);
    final widget = one<AnimatedContainer>(tester);
    expect(widget.duration, const Duration(milliseconds: 200));
    expect(widget.curve, Curves.linear);
    screen.controller.write('open', true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.getSize(box).height, closeTo(158, 1));
    await tester.pumpAndSettle();
    expect(tester.getSize(box).height, 208);
    expect(screen.read('ended'), 1);
  });

  testWidgets('animatedOpacity, animatedSize and animatedCrossFade', (
    tester,
  ) async {
    final screen = await plain(
      tester,
      {
        'type': 'column',
        'children': [
          {
            'type': 'animatedOpacity',
            'duration': 100,
            'opacity': expr('open ? 1 : 0.5'),
            'curve': 'easeIn',
            'alwaysIncludeSemantics': true,
            'on': {
              'end': [set('ended', expr('ended + 1'))],
            },
            'children': [label('fade')],
          },
          {
            'type': 'animatedSize',
            'duration': 100,
            'reverseDuration': 50,
            'alignment': 'topLeft',
            'clipBehavior': 'none',
            'children': [
              {
                'type': 'column',
                'mainAxisSize': 'min',
                'children': [
                  {'type': 'sizedBox', 'width': 10, 'height': 20},
                  {
                    'type': 'visibility',
                    'visible': expr('open'),
                    'children': [
                      {'type': 'sizedBox', 'width': 10, 'height': 60},
                    ],
                  },
                ],
              },
            ],
          },
          {
            'type': 'animatedCrossFade',
            'duration': 100,
            'crossFadeState': expr("open ? 'showSecond' : 'showFirst'"),
            'sizeCurve': 'easeOut',
            'slots': {
              'firstChild': label('first'),
              'secondChild': label('second'),
            },
          },
        ],
      },
      state: {'open': false, 'ended': 0},
    );
    final opacity = one<AnimatedOpacity>(tester);
    expect(opacity.opacity, 0.5);
    expect(opacity.curve, Curves.easeIn);
    expect(opacity.alwaysIncludeSemantics, isTrue);
    final size = all<AnimatedSize>(tester).first;
    expect(size.reverseDuration, const Duration(milliseconds: 50));
    expect(size.alignment, Alignment.topLeft);
    expect(size.clipBehavior, Clip.none);
    final fade = one<AnimatedCrossFade>(tester);
    expect(fade.crossFadeState, CrossFadeState.showFirst);
    expect(fade.sizeCurve, Curves.easeOut);
    screen.controller.write('open', true);
    await tester.pumpAndSettle();
    expect(one<AnimatedOpacity>(tester).opacity, 1);
    expect(screen.read('ended'), 1);
    expect(
      one<AnimatedCrossFade>(tester).crossFadeState,
      CrossFadeState.showSecond,
    );
    expect(tester.getSize(find.byType(AnimatedSize).first).height, 80);
  });

  testWidgets('animatedSwitcher switches between the branches of an if', (
    tester,
  ) async {
    final screen = await plain(
      tester,
      {
        'type': 'animatedSwitcher',
        'duration': 100,
        'children': [
          {'type': 'text', 'if': 'loading', 'data': 'loading'},
          {'type': 'text', 'if': '!loading', 'data': 'done'},
        ],
      },
      state: {'loading': true},
    );
    expect(find.text('loading'), findsOneWidget);
    screen.controller.write('loading', false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('loading'), findsOneWidget);
    expect(find.text('done'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('loading'), findsNothing);
  });

  testWidgets('animatedSwitcher swaps the child with a fade', (tester) async {
    final screen = await plain(
      tester,
      {
        'type': 'animatedSwitcher',
        'duration': 100,
        'switchInCurve': 'easeIn',
        'children': [
          {
            'type': 'text',
            'for': {'each': '[count]', 'key': 'item'},
            'data': expr("'n ' + item"),
          },
        ],
      },
      state: {'count': 1},
    );
    expect(one<AnimatedSwitcher>(tester).switchInCurve, Curves.easeIn);
    screen.controller.write('count', 2);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('n 1'), findsOneWidget);
    expect(find.text('n 2'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('n 1'), findsNothing);
    expect(find.text('n 2'), findsOneWidget);
  });

  testWidgets('hero with tag, curve and gesture', (tester) async {
    await plain(tester, {
      'type': 'hero',
      'tag': 'product-42',
      'transitionOnUserGestures': true,
      'curve': 'easeIn',
      'children': [label('hero')],
    });
    final hero = one<Hero>(tester);
    expect(hero.tag, 'product-42');
    expect(hero.transitionOnUserGestures, isTrue);
    expect(hero.curve, Curves.easeIn);
  });
}
