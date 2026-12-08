import 'dart:convert';

import 'package:test/test.dart';
import 'package:trama/trama.dart'
    show Severity, TramaDocument, basicCatalog, tramaValidate;
import 'package:trama/widgets.dart';
import 'package:trama_core/renderer.dart' as rt;

import 'support/inline_screen.dart';
import 'support/legacy_layout_specs.dart';

final _shown = state('shown', true);
final _tab = state('tab', 0);

Map<String, Object?> _root(Widget widget) =>
    InlineScreen(id: 'test/layout', build: () => widget).toJson()['root']!
        as Map<String, Object?>;

/// The JSON of [widget], with the keys in the order they were written.
String _ordered(Widget widget) => jsonEncode(_root(widget));

String _shape(ComponentSpec spec) => jsonEncode({
  'name': spec.name,
  'props': [
    for (final MapEntry(:key, :value) in spec.props.entries)
      [key, value.toJson()],
  ],
  'variants': [
    for (final MapEntry(key: name, value: props) in spec.variants.entries)
      [
        name,
        [
          for (final MapEntry(:key, :value) in props.entries)
            [key, value.toJson()],
        ],
      ],
  ],
  'events': spec.events.toList(),
  'answers': spec.answers.toList(),
  'slots': spec.slots.toList(),
  'listSlots': spec.listSlots.toList(),
  'locals': {
    for (final MapEntry(:key, :value) in spec.locals.entries)
      key: value.toList(),
  },
  'children': spec.children.name,
  'childTypes': spec.childTypes?.toList(),
  'parent': spec.parent?.toList(),
  'ancestor': spec.ancestor?.toList(),
  'methods': spec.methods.keys.toList(),
  'bind': spec.bind?.toJson(),
  'sensitive': spec.sensitive,
  'version': spec.version,
});

rt.TramaNode _node(Map<String, Object?> json) =>
    rt.DocumentCodec.node(json, 'root');

N _decode<N extends TramaWidget>(
  NodeDecoder<N> decode,
  Map<String, Object?> json,
) => rt.decodeNode(decode, _node(json));

void main() {
  group('derived specs', () {
    final legacy = <NodeDecoder, ComponentSpec>{
      Align.fromJson: legacyAlignSpec,
      AspectRatio.fromJson: legacyAspectRatioSpec,
      Center.fromJson: legacyCenterSpec,
      ClipOval.fromJson: legacyClipOvalSpec,
      ClipRRect.fromJson: legacyClipRRectSpec,
      ConstrainedBox.fromJson: legacyConstrainedBoxSpec,
      Container.fromJson: legacyContainerSpec,
      DecoratedBox.fromJson: legacyDecoratedBoxSpec,
      Expanded.fromJson: legacyExpandedSpec,
      FittedBox.fromJson: legacyFittedBoxSpec,
      Flexible.fromJson: legacyFlexibleSpec,
      FractionallySizedBox.fromJson: legacyFractionallySizedBoxSpec,
      IndexedStack.fromJson: legacyIndexedStackSpec,
      LayoutBuilder.fromJson: legacyLayoutBuilderSpec,
      Opacity.fromJson: legacyOpacitySpec,
      Padding.fromJson: legacyPaddingSpec,
      Positioned.fromJson: legacyPositionedSpec,
      Row.fromJson: legacyRowSpec,
      SafeArea.fromJson: legacySafeAreaSpec,
      SizedBox.fromJson: legacySizedBoxSpec,
      Spacer.fromJson: legacySpacerSpec,
      Stack.fromJson: legacyStackSpec,
      Transform.fromJson: legacyTransformSpec,
      VisibilityNode.fromJson: legacyVisibilitySpec,
      Wrap.fromJson: legacyWrapSpec,
    };
    legacy.forEach((decode, spec) {
      test('${spec.name} has the props, variants, slots and rules of the '
          'generated spec, in the same order', () {
        expect(_shape(specOf(decode)), _shape(spec));
        expect(basicCatalog.components[spec.name], same(specOf(decode)));
      });
    });

    test('layoutBuilder: locals of the children template and a single '
        'templated child', () {
      final spec = specOf(LayoutBuilder.fromJson);
      expect(spec.props, isEmpty);
      expect(spec.locals, {
        'children': {'constraints'},
      });
      expect(spec.children, ChildPolicy.one);
      expect(basicCatalog.components['layoutBuilder'], same(spec));
    });
  });

  group('encode', () {
    test('single-child boxes write their props in the order of Flutter', () {
      expect(
        _ordered(
          const Container(
            alignment: Alignment.center,
            padding: .all(8),
            color: Color(0xFF112233),
            isAntiAlias: false,
            foregroundDecoration: BoxDecoration(
              color: Color(0x33000000),
            ),
            width: 1.5,
            height: 20,
            constraints: BoxConstraints(minHeight: 4),
            margin: .symmetric(horizontal: 2),
            transform: [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1],
            transformAlignment: Alignment.topLeft,
            clipBehavior: Clip.none,
            child: Text('c'),
          ),
        ),
        jsonEncode({
          'type': 'container',
          'alignment': 'center',
          'padding': 8,
          'color': '#112233',
          'isAntiAlias': false,
          'foregroundDecoration': {'color': '#33000000'},
          'width': 1.5,
          'height': 20,
          'constraints': {'minHeight': 4},
          'margin': [2, 0],
          'transform': [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1],
          'transformAlignment': 'topLeft',
          'clipBehavior': 'none',
          'children': [
            {'type': 'text', 'data': 'c'},
          ],
        }),
      );
      expect(
        _root(
          const DecoratedBox(
            decoration: BoxDecoration(color: Color(0xFFFFF3E0)),
            position: DecorationPosition.foreground,
          ),
        ),
        {
          'type': 'decoratedBox',
          'decoration': {'color': '#FFF3E0'},
          'position': 'foreground',
        },
      );
      expect(
        _root(
          const Align(
            alignment: AlignmentDirectional.bottomEnd,
            widthFactor: 1.5,
            heightFactor: 2,
          ),
        ),
        {
          'type': 'align',
          'alignment': 'bottomEnd',
          'widthFactor': 1.5,
          'heightFactor': 2,
        },
      );
      expect(
        _root(
          const SafeArea(
            top: false,
            minimum: .all(8),
            maintainBottomViewPadding: true,
            child: Text('c'),
          ),
        ),
        {
          'type': 'safeArea',
          'top': false,
          'minimum': 8,
          'maintainBottomViewPadding': true,
          'children': [
            {'type': 'text', 'data': 'c'},
          ],
        },
      );
    });

    test('flex children, stacks and wraps', () {
      expect(
        _root(
          const Row(
            mainAxisAlignment: .spaceBetween,
            textBaseline: TextBaseline.alphabetic,
            spacing: 1.5,
            children: [
              Expanded(flex: 2, child: Text('a')),
              Flexible(fit: FlexFit.tight, child: Text('b')),
              Spacer(flex: 3),
            ],
          ),
        ),
        {
          'type': 'row',
          'mainAxisAlignment': 'spaceBetween',
          'textBaseline': 'alphabetic',
          'spacing': 1.5,
          'children': [
            {
              'type': 'expanded',
              'flex': 2,
              'children': [
                {'type': 'text', 'data': 'a'},
              ],
            },
            {
              'type': 'flexible',
              'fit': 'tight',
              'children': [
                {'type': 'text', 'data': 'b'},
              ],
            },
            {'type': 'spacer', 'flex': 3},
          ],
        },
      );
      expect(
        _root(
          IndexedStack(
            sizing: StackFit.expand,
            index: _tab,
            children: const [Text('a'), Text('b')],
          ),
        ),
        {
          'type': 'indexedStack',
          'sizing': 'expand',
          'index': {r'$': 'tab'},
          'children': [
            {'type': 'text', 'data': 'a'},
            {'type': 'text', 'data': 'b'},
          ],
        },
      );
      expect(
        _ordered(
          const Wrap(
            direction: Axis.vertical,
            alignment: WrapAlignment.center,
            spacing: 1.5,
            runAlignment: WrapAlignment.end,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            textDirection: TextDirection.rtl,
            verticalDirection: VerticalDirection.up,
            clipBehavior: Clip.hardEdge,
          ),
        ),
        jsonEncode({
          'type': 'wrap',
          'direction': 'vertical',
          'alignment': 'center',
          'spacing': 1.5,
          'runAlignment': 'end',
          'runSpacing': 6,
          'crossAxisAlignment': 'center',
          'textDirection': 'rtl',
          'verticalDirection': 'up',
          'clipBehavior': 'hardEdge',
        }),
      );
    });

    test('named constructors write the variant and their own props', () {
      expect(
        _ordered(
          const Stack(
            children: [
              Positioned(top: 1.5, right: 3, child: Text('a')),
              Positioned.fromRect(rect: [0, 0, 10, 10], child: Text('b')),
              Positioned.fill(left: 1, child: Text('c')),
              Positioned.directional(
                textDirection: TextDirection.rtl,
                start: 1,
                top: 2,
                end: 1.5,
                child: Text('d'),
              ),
            ],
          ),
        ),
        jsonEncode({
          'type': 'stack',
          'children': [
            {
              'type': 'positioned',
              'top': 1.5,
              'right': 3,
              'children': [
                {'type': 'text', 'data': 'a'},
              ],
            },
            {
              'type': 'positioned',
              'variant': 'fromRect',
              'rect': [0, 0, 10, 10],
              'children': [
                {'type': 'text', 'data': 'b'},
              ],
            },
            {
              'type': 'positioned',
              'variant': 'fill',
              'left': 1,
              'children': [
                {'type': 'text', 'data': 'c'},
              ],
            },
            {
              'type': 'positioned',
              'variant': 'directional',
              'top': 2,
              'textDirection': 'rtl',
              'start': 1,
              'end': 1.5,
              'children': [
                {'type': 'text', 'data': 'd'},
              ],
            },
          ],
        }),
      );
      expect(
        _root(
          const Column(
            children: [
              SizedBox.shrink(),
              SizedBox.fromSize(size: [1, 2]),
              SizedBox.square(dimension: 1.5),
              SizedBox.expand(child: Text('x')),
            ],
          ),
        )['children'],
        [
          {'type': 'sizedBox', 'variant': 'shrink'},
          {
            'type': 'sizedBox',
            'variant': 'fromSize',
            'size': [1, 2],
          },
          {
            'type': 'sizedBox',
            'variant': 'square',
            'dimension': 1.5,
          },
          {
            'type': 'sizedBox',
            'variant': 'expand',
            'children': [
              {'type': 'text', 'data': 'x'},
            ],
          },
        ],
      );
      expect(
        _ordered(
          const Column(
            children: [
              Transform.rotate(angle: 1.5, child: Text('a')),
              Transform.translate(offset: [3, 4], child: Text('b')),
              Transform.scale(scaleX: 2, origin: [0, 0], scale: 1.5),
              Transform.flip(
                flipX: true,
                filterQuality: FilterQuality.high,
              ),
            ],
          ),
        ),
        jsonEncode({
          'type': 'column',
          'children': [
            {
              'type': 'transform',
              'variant': 'rotate',
              'angle': 1.5,
              'children': [
                {'type': 'text', 'data': 'a'},
              ],
            },
            {
              'type': 'transform',
              'variant': 'translate',
              'offset': [3, 4],
              'children': [
                {'type': 'text', 'data': 'b'},
              ],
            },
            {
              'type': 'transform',
              'variant': 'scale',
              'origin': [0, 0],
              'scale': 1.5,
              'scaleX': 2,
            },
            {
              'type': 'transform',
              'variant': 'flip',
              'filterQuality': 'high',
              'flipX': true,
            },
          ],
        }),
      );
    });

    test('Visibility writes an if, or the visibility node when it keeps '
        'something', () {
      expect(
        _root(
          Column(
            children: [
              Visibility(visible: _shown, child: const Text('if')),
              const Visibility(visible: .literal(false), child: Text('never')),
              Visibility(
                visible: _shown,
                replacement: const Text('else'),
                child: const Text('a'),
              ),
              Visibility(
                visible: _shown,
                maintainSize: true,
                child: const Text('b'),
              ),
              Visibility.maintain(visible: _shown, child: const Text('c')),
            ],
          ),
        )['children'],
        [
          {'type': 'text', 'if': 'shown', 'data': 'if'},
          {
            'type': 'visibility',
            'visible': {r'$': 'shown'},
            'slots': {
              'replacement': {'type': 'text', 'data': 'else'},
            },
            'children': [
              {'type': 'text', 'data': 'a'},
            ],
          },
          {
            'type': 'visibility',
            'visible': {r'$': 'shown'},
            'maintainSize': true,
            'children': [
              {'type': 'text', 'data': 'b'},
            ],
          },
          {
            'type': 'visibility',
            'variant': 'maintain',
            'visible': {r'$': 'shown'},
            'children': [
              {'type': 'text', 'data': 'c'},
            ],
          },
        ],
      );
    });

    test(
      'LayoutBuilder writes its builder as the template of the children',
      () {
        expect(
          _root(
            LayoutBuilder(
              builder: (context, constraints) =>
                  Text('${constraints['maxWidth']}'),
            ),
          ),
          {
            'type': 'layoutBuilder',
            'children': [
              {
                'type': 'text',
                'data': {r'$': r"'${constraints.maxWidth}'"},
              },
            ],
          },
        );
      },
    );

    test('what the nodes write validates against the basic catalog', () {
      final json = InlineScreen(
        id: 'test/layout',
        build: () => Column(
          children: [
            const Container(
              padding: .all(8),
              width: 10,
              child: Center(child: Text('a')),
            ),
            const Stack(
              children: [
                Positioned.directional(
                  textDirection: TextDirection.ltr,
                  start: 1,
                  child: Text('b'),
                ),
                Positioned.fill(child: Text('c')),
              ],
            ),
            const Row(
              children: [Expanded(flex: 2, child: Text('d'))],
            ),
            const Transform.rotate(angle: 0.1, child: Text('e')),
            Visibility(
              visible: _shown,
              maintainSize: true,
              maintainAnimation: true,
              maintainState: true,
              child: const Text('f'),
            ),
            LayoutBuilder(
              builder: (context, constraints) =>
                  Text('${constraints['maxWidth']}'),
            ),
          ],
        ),
      ).toJson();
      final errors = [
        for (final issue in tramaValidate(
          TramaDocument.parse(json),
          basicCatalog,
        ))
          if (issue.severity == Severity.error) issue,
      ];
      expect(errors, isEmpty);
    });
  });

  group('decode', () {
    test('configuration reads as it is, and an expression in it as null', () {
      final container = _decode(Container.fromJson, {
        'type': 'container',
        'width': 10,
        'height': {r'$': 'size'},
        'isAntiAlias': false,
        'clipBehavior': 'hardEdge',
        'children': [
          {'type': 'text', 'data': 'c'},
        ],
      });
      expect(container.width, 10);
      expect(container.height, isNull);
      expect(container.isAntiAlias, isFalse);
      expect(container.clipBehavior, Clip.hardEdge);
      expect(container.child, isA<rt.NodeRef>());
      expect(container.padding, isNull);
      expect(container.color, isNull);
    });

    test('the variant picks the named constructor', () {
      final directional = _decode(Positioned.fromJson, {
        'type': 'positioned',
        'variant': 'directional',
        'textDirection': 'rtl',
        'start': 4,
        'children': [
          {'type': 'text', 'data': 'c'},
        ],
      });
      expect(directional.variant, 'directional');
      expect(directional.textDirection, TextDirection.rtl);
      expect(directional.start, 4);
      expect(directional.left, isNull);
      expect(directional.child, isA<rt.NodeRef>());

      final rect = _decode(Positioned.fromJson, {
        'type': 'positioned',
        'variant': 'fromRect',
        'rect': [0, 0, 10, 10],
      });
      expect(rect.variant, 'fromRect');
      expect(rect.rect, [0, 0, 10, 10]);
      expect(rect.child, isA<NoWidget>());

      final square = _decode(SizedBox.fromJson, {
        'type': 'sizedBox',
        'variant': 'square',
        'dimension': 40,
      });
      expect(square.variant, 'square');
      expect(square.dimension, 40);
      expect(square.width, isNull);

      final scale = _decode(Transform.fromJson, {
        'type': 'transform',
        'variant': 'scale',
        'scaleX': 2,
      });
      expect(scale.variant, 'scale');
      expect(scale.scaleX, 2);
      expect(scale.transform, isNull);

      final plain = _decode(Transform.fromJson, {
        'type': 'transform',
        'transform': [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1],
      });
      expect(plain.variant, isNull);
      expect(plain.transform, hasLength(16));

      final maintain = _decode(VisibilityNode.fromJson, {
        'type': 'visibility',
        'variant': 'maintain',
        'visible': {r'$': 'shown'},
        'children': [
          {'type': 'text', 'data': 'c'},
        ],
      });
      expect(maintain.variant, 'maintain');
      expect(() => maintain.visible!.value, throwsStateError);
      expect(maintain.replacement, isNull);
    });

    test('slots, children and the template of layoutBuilder', () {
      final visibility = _decode(VisibilityNode.fromJson, {
        'type': 'visibility',
        'visible': false,
        'maintainSize': true,
        'slots': {
          'replacement': {'type': 'text', 'data': 'r'},
        },
        'children': [
          {'type': 'text', 'data': 'c'},
        ],
      });
      expect(visibility.variant, isNull);
      expect(visibility.visible!.value, isFalse);
      expect(visibility.maintainSize, isTrue);
      expect(visibility.replacement, isA<rt.NodeRef>());

      final stack = _decode(Stack.fromJson, {
        'type': 'stack',
        'fit': 'expand',
        'children': [
          {'type': 'text', 'data': 'a'},
          {'type': 'text', 'data': 'b'},
        ],
      });
      expect(stack.fit, StackFit.expand);
      expect(stack.children, isA<rt.NodeRefList>());

      final builder = _decode(LayoutBuilder.fromJson, {
        'type': 'layoutBuilder',
        'children': [
          {'type': 'text', 'data': 'w'},
        ],
      });
      expect(rt.templateOf(builder.builder), isNotNull);
    });

    test('a round trip gives the typed fields back', () {
      N roundTrip<N extends TramaWidget>(
        NodeDecoder<N> decode,
        Widget widget,
      ) => rt.decodeNode(decode, rt.DocumentCodec.node(_root(widget), 'root'));

      final container = roundTrip(
        Container.fromJson,
        const Container(
          width: 10,
          isAntiAlias: false,
          constraints: BoxConstraints(minHeight: 4),
          transform: [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1],
          clipBehavior: Clip.hardEdge,
        ),
      );
      expect(container.width, 10);
      expect(container.isAntiAlias, isFalse);
      expect(
        switch (rt.compiledPropOf(container.constraints)?.value) {
          rt.TramaConstant(:final value) => value,
          _ => null,
        },
        {'minHeight': 4},
      );
      expect(container.transform, hasLength(16));
      expect(container.clipBehavior, Clip.hardEdge);

      final stack = roundTrip(
        IndexedStack.fromJson,
        IndexedStack(sizing: StackFit.expand, index: _tab),
      );
      expect(stack.sizing, StackFit.expand);
      expect(() => stack.index!.value, throwsStateError);

      final opacity = roundTrip(
        Opacity.fromJson,
        const Opacity(opacity: .literal(0.5), alwaysIncludeSemantics: true),
      );
      expect(opacity.opacity.value, 0.5);
      expect(opacity.alwaysIncludeSemantics, isTrue);

      final visibility = roundTrip(
        VisibilityNode.fromJson,
        Visibility(
          visible: _shown,
          maintainSize: true,
          maintainAnimation: true,
          maintainState: true,
          child: const Text('c'),
        ),
      );
      expect(() => visibility.visible!.value, throwsStateError);
      expect(visibility.maintainSize, isTrue);
      expect(visibility.maintainSemantics, isNull);

      final positioned = roundTrip(
        Positioned.fromJson,
        const Positioned.fromRect(rect: [0, 0, 10, 10], child: Text('c')),
      );
      expect(positioned.variant, 'fromRect');
      expect(positioned.rect, [0, 0, 10, 10]);
    });

    test('a required value class absent from the node reads as the default '
        'of the builder', () {
      final padding = _decode(Padding.fromJson, {'type': 'padding'});
      expect(rt.literalJsonOf(padding.padding), 0);
      final box = _decode(DecoratedBox.fromJson, {'type': 'decoratedBox'});
      expect(rt.literalJsonOf(box.decoration), isEmpty);
    });
  });
}
