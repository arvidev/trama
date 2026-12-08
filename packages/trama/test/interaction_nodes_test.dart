// The components of group (d) (animation, gestures and semantics) written
// as classes. `fixtures/interaction_nodes.json` holds what the generated
// classes and specs they replace gave: the contract (as `trama export
// --describe` writes it, plus the order of the props, events and slots) and
// the JSON of each sample of `support/interaction_samples.dart`.

import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:trama/trama.dart'
    show Severity, TramaDocument, basicCatalog, tramaValidate;
import 'package:trama/widgets.dart';
import 'package:trama_core/export.dart' show describeCatalog;
import 'package:trama_core/renderer.dart' as rt;

import 'support/inline_screen.dart';
import 'support/interaction_samples.dart';

final _fixture = jsonDecode(
  File('test/fixtures/interaction_nodes.json').readAsStringSync(),
) as Map<String, Object?>;

Map<String, Object?> _section(String name) =>
    _fixture[name]! as Map<String, Object?>;

Map<String, Object?> _screen(Widget Function() build) => InlineScreen(
  id: 'test/interaction',
  state: [open, count, label, items],
  build: build,
).toJson();

Map<String, Object?> _root(Widget Function() build) =>
    _screen(build)['root']! as Map<String, Object?>;

N _decode<N extends TramaWidget>(
  NodeDecoder<N> decode,
  Map<String, Object?> json,
) => rt.decodeNode(decode, rt.DocumentCodec.node(json, 'root'));

String? _event(Action? action) => (action as rt.NodeEvent?)?.name;

void main() {
  group('derived specs', () {
    test('interactionNodes holds every component of the group', () {
      expect(
        [for (final decode in interactionNodes) specOf(decode).name],
        [
          'animatedContainer',
          'animatedCrossFade',
          'animatedOpacity',
          'animatedSize',
          'animatedSwitcher',
          'hero',
          'gestureDetector',
          'popScope',
          'semantics',
          'inkWell',
          'tooltip',
        ],
      );
      for (final decode in interactionNodes) {
        expect(
          basicCatalog.components[specOf(decode).name],
          same(specOf(decode)),
        );
      }
    });

    test('keep the contracts of the generated specs', () {
      final described =
          describeCatalog(
                TramaCatalog(
                  components: [
                    for (final decode in interactionNodes) specOf(decode),
                  ],
                ),
              )['components']!
              as Map<String, Object?>;
      expect(jsonEncode(described), jsonEncode(_section('specs')));
    });

    test('read the props, events and slots in the order of the old specs', () {
      final order = _section('order');
      for (final decode in interactionNodes) {
        final spec = specOf(decode);
        expect(
          [spec.props.keys.toList(), spec.events.toList(), spec.slots.toList()],
          order[spec.name],
          reason: spec.name,
        );
      }
    });

    test('children, slots, methods and required props', () {
      ComponentSpec spec(String name) => basicCatalog.components[name]!;
      expect(spec('animatedSwitcher').children, ChildPolicy.many);
      expect(spec('animatedCrossFade').children, ChildPolicy.none);
      expect(spec('animatedCrossFade').slots, {'firstChild', 'secondChild'});
      expect(spec('hero').children, ChildPolicy.one);
      expect(spec('hero').props['tag']!.required, isTrue);
      expect(spec('animatedOpacity').props['opacity']!.required, isTrue);
      expect(
        spec('animatedCrossFade').props['crossFadeState']!.type.accepts(
          'showSecond',
        ),
        isTrue,
      );
      expect(spec('inkWell').methods.keys, ['requestFocus', 'unfocus']);
      expect(spec('tooltip').slots, {'richMessage'});
      expect(spec('gestureDetector').events, hasLength(58));
      expect(spec('semantics').events, hasLength(21));
      expect(spec('semantics').variants, isEmpty);
    });
  });

  group('encode', () {
    final nodes = _section('nodes');
    interactionSamples.forEach((name, build) {
      test('$name writes the JSON of the generated class', () {
        expect(jsonEncode(_root(build)), jsonEncode(nodes[name]));
      });
    });

    test('every sample validates against basicCatalog', () {
      for (final MapEntry(key: name, value: build)
          in interactionSamples.entries) {
        final document = TramaDocument.parse(
          jsonDecode(jsonEncode(_screen(build))) as Object,
        );
        expect(
          [
            for (final issue in tramaValidate(document, basicCatalog))
              if (issue.severity == Severity.error) issue,
          ],
          isEmpty,
          reason: name,
        );
      }
    });

    test('AnimatedContainer refuses color together with decoration', () {
      expect(
        () => _root(
          () => const AnimatedContainer(
            color: Color(0xFF000000),
            decoration: BoxDecoration(),
            duration: Duration(milliseconds: 100),
          ),
        ),
        throwsA(
          isA<AuthorException>().having(
            (e) => e.message,
            'message',
            contains('color and decoration'),
          ),
        ),
      );
    });

    test('a ForEach is a child of animatedSwitcher, not of a one-child '
        'component', () {
      final switcher = _root(
        interactionSamples['AnimatedSwitcher with ForEach']!,
      );
      final children = switcher['children']! as List<Object?>;
      expect((children.single! as Map)['for'], isNotNull);
      expect(
        () => _root(
          () => PopScope(
            child: ForEach(items, (item) => Text('$item'), key: (item) => item),
          ),
        ),
        throwsA(isA<AuthorException>()),
      );
    });

    test('toJson of a widget alone', () {
      expect(
        const Semantics(
          label: 'Close',
          button: true,
          child: Text('x'),
        ).toJson(),
        {
          'type': 'semantics',
          'button': true,
          'label': 'Close',
          'children': [
            {'type': 'text', 'data': 'x'},
          ],
        },
      );
    });
  });

  group('decode', () {
    Map<String, Object?> node(String name) =>
        _section('nodes')[name]! as Map<String, Object?>;

    test('animatedContainer: values, expressions, the event and the child', () {
      final box = _decode(
        AnimatedContainer.fromJson,
        node('AnimatedContainer'),
      );
      expect(box.duration, const Duration(milliseconds: 300));
      expect(box.width!.value, 50);
      expect(() => box.height!.value, throwsStateError);
      expect(rt.compiledPropOf(box.height)!.type, PropType.number);
      expect(box.clipBehavior, Clip.hardEdge);
      expect(rt.compiledPropOf(box.constraints)!.type, PropType.constraints);
      expect(rt.compiledPropOf(box.transform)!.type, PropType.matrix4);
      expect(box.color, isNull);
      expect(box.decoration, isNotNull);
      expect(_event(box.onEnd), 'end');
      expect(box.child, isA<rt.NodeRef>());
    });

    test('animatedCrossFade: the required enum and the two slots', () {
      final fade = _decode(
        AnimatedCrossFade.fromJson,
        node('AnimatedCrossFade'),
      );
      expect(() => fade.crossFadeState.value, throwsStateError);
      expect(fade.reverseDuration, const Duration(milliseconds: 100));
      expect(fade.excludeBottomFocus, isFalse);
      expect((fade.firstChild as rt.NodeRef).slot, 'firstChild');
      expect((fade.secondChild as rt.NodeRef).slot, 'secondChild');
      final constant = _decode(AnimatedCrossFade.fromJson, {
        'type': 'animatedCrossFade',
        'crossFadeState': 'showSecond',
        'duration': 10,
      });
      expect(constant.crossFadeState.value, CrossFadeState.showSecond);
      expect(constant.firstChild, isA<NoWidget>());
    });

    test('animatedSwitcher reads its children, not a child', () {
      final switcher = _decode(
        AnimatedSwitcher.fromJson,
        node('AnimatedSwitcher with ForEach'),
      );
      expect(switcher.child, isNull);
      expect(switcher.children, isA<rt.NodeRefList>());
      expect(switcher.children, hasLength(1));
      expect(switcher.duration, const Duration(milliseconds: 100));
    });

    test('hero, popScope and animatedOpacity', () {
      final hero = _decode(Hero.fromJson, node('Hero'));
      expect(() => hero.tag.value, throwsStateError);
      expect(hero.transitionOnUserGestures, isTrue);
      expect(hero.child, isA<rt.NodeRef>());
      final pop = _decode(PopScope.fromJson, node('PopScope'));
      expect(_event(pop.onPopInvokedWithResult), 'popInvokedWithResult');
      final fade = _decode(AnimatedOpacity.fromJson, node('AnimatedOpacity'));
      expect(fade.alwaysIncludeSemantics, isTrue);
      expect(_event(fade.onEnd), 'end');
    });

    test('gestureDetector: enums, lists and the events', () {
      final gesture = _decode(
        GestureDetector.fromJson,
        node('GestureDetector'),
      );
      expect(gesture.behavior, HitTestBehavior.opaque);
      expect(gesture.dragStartBehavior, DragStartBehavior.down);
      expect(gesture.supportedDevices, {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
      });
      expect(gesture.trackpadScrollToScaleFactor, [0, -0.005]);
      expect(
        [
          _event(gesture.onTapDown),
          _event(gesture.onTap),
          _event(gesture.onDoubleTap),
          _event(gesture.onLongPressStart),
          _event(gesture.onPanUpdate),
          _event(gesture.onScaleEnd),
        ],
        [
          'tapDown',
          'tap',
          'doubleTap',
          'longPressStart',
          'panUpdate',
          'scaleEnd',
        ],
      );
      expect(gesture.onTapUp, isNull);
    });

    test('semantics: flags, enums, the locale and the events', () {
      final semantics = _decode(Semantics.fromJson, node('Semantics'));
      expect(semantics.container, isTrue);
      expect(semantics.checked, isNull);
      expect(semantics.headingLevel, 2);
      expect(semantics.sortKey, 1.5);
      expect(semantics.role, SemanticsRole.slider);
      expect(
        semantics.accessibilityFocusBlockType,
        AccessibilityFocusBlockType.blockNode,
      );
      expect(semantics.inputType, SemanticsInputType.search);
      expect(semantics.localeForSubtree, 'pt-BR');
      expect(semantics.controlsNodes, {'other'});
      expect(semantics.traversalParentIdentifier, 'parent');
      expect(_event(semantics.onSetText), 'setText');
      expect(_event(semantics.onCollapse), 'collapse');
    });

    test('inkWell and tooltip', () {
      final ink = _decode(InkWell.fromJson, node('InkWell'));
      expect(ink.hoverDuration, const Duration(milliseconds: 150));
      expect(
        switch (rt.compiledPropOf(ink.overlayColor)?.value) {
          rt.TramaConstant(:final value) => value,
          _ => null,
        },
        {
          'default': '#FF0000',
          'pressed': '#00FF00',
        },
      );
      expect(ink.borderRadius, isNotNull);
      expect(_event(ink.onHighlightChanged), 'highlightChanged');
      expect(ink.methods.keys, ['requestFocus', 'unfocus']);
      final tip = _decode(Tooltip.fromJson, node('Tooltip'));
      expect(tip.triggerMode, TooltipTriggerMode.tap);
      expect(tip.showDuration, const Duration(seconds: 2));
      expect(tip.richMessage, isNull);
      final rich = _decode(Tooltip.fromJson, node('Tooltip.richMessage'));
      expect((rich.richMessage! as rt.NodeRef).slot, 'richMessage');
      expect(rich.message, isNull);
    });

    test('a missing required prop reads as null', () {
      final fade = _decode(AnimatedOpacity.fromJson, {
        'type': 'animatedOpacity',
      });
      expect(fade.opacity.value, isNull);
      expect(fade.duration, Duration.zero);
      expect(fade.child, isNull);
      final pop = _decode(PopScope.fromJson, {'type': 'popScope'});
      expect(pop.child, isA<NoWidget>());
    });

    test('round trip: what encode writes decodes to the same values', () {
      const widget = Semantics(
        container: true,
        label: 'Volume',
        role: SemanticsRole.slider,
        sortKey: 1.5,
        localeForSubtree: 'pt-BR',
        child: Text('x'),
      );
      final semantics = _decode(Semantics.fromJson, widget.toJson());
      expect(semantics.container, isTrue);
      expect(semantics.label, 'Volume');
      expect(semantics.role, SemanticsRole.slider);
      expect(semantics.sortKey, 1.5);
      expect(semantics.localeForSubtree, 'pt-BR');
      expect(semantics.child, isA<rt.NodeRef>());
      final tooltip = _decode(
        Tooltip.fromJson,
        const Tooltip(
          message: 'Refresh',
          waitDuration: Duration(milliseconds: 500),
          triggerMode: TooltipTriggerMode.tap,
        ).toJson(),
      );
      expect(tooltip.message, 'Refresh');
      expect(tooltip.waitDuration, const Duration(milliseconds: 500));
      expect(tooltip.triggerMode, TooltipTriggerMode.tap);
      expect(tooltip.child, isNull);
    });

    test('a decoded node with an expression cannot be written back', () {
      final semantics = _decode(Semantics.fromJson, {
        'type': 'semantics',
        'enabled': {r'$': 'open'},
      });
      expect(semantics.toJson, throwsA(isA<AuthorException>()));
    });

    test('a decoded node of constants writes the same JSON back', () {
      final json = {
        'type': 'tooltip',
        'message': 'Refresh',
        'waitDuration': 500,
      };
      expect(_decode(Tooltip.fromJson, json).toJson(), json);
    });

    test('a decoded node with a child cannot be written back either', () {
      final hero = _decode(Hero.fromJson, node('Hero'));
      expect(hero.toJson, throwsA(isA<AuthorException>()));
    });
  });
}
