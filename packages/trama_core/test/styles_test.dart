// The value classes of the styles and configuration objects of Flutter
// (shapes, constraints, themes, button styles, grid delegates...) and
// ByState: each one writes the JSON the builders already read, and the
// PropType of its props accepts it.

import 'package:test/test.dart';
import 'package:trama_core/renderer.dart' as rt;
import 'package:trama_core/widgets.dart';

import 'support/inline_screen.dart';

/// A component with a variable color, a configuration by state and a
/// shape, as the components of `package:trama` declare them.
final class _Probe extends TramaWidget {
  const _Probe({this.color, this.width, this.shape});

  factory _Probe.fromJson(NodeReader r) => _Probe(
    color: r.value<Color>('color', const PropType.states(PropType.color)),
    width: r.byState<double>('width', const PropType.states(PropType.number)),
    shape: r.shape('shape'),
  );

  final Value<Color>? color;
  final ByState<double>? width;
  final ShapeBorder? shape;

  @override
  String get type => 'test.probe';

  @override
  void encode(NodeWriter w) => w
    ..value('color', color)
    ..value('width', width)
    ..value('shape', shape);
}

final _selected = state('selected', false);
final _day = state('day', '2026-12-01');

Map<String, Object?> _root(Widget Function() build) =>
    InlineScreen(id: 'test/styles', build: build).toJson()['root']!
        as Map<String, Object?>;

/// The JSON [value] writes, checked against [type].
Object? _json(Object value, PropType type) {
  final json = rt.literalJsonOf(value);
  expect(type.accepts(json), isTrue, reason: '$type rejects $json');
  return json;
}

void main() {
  group('ByState', () {
    test('is the map by state of the protocol, default first', () {
      expect(
        _json(
          const ByState<Color>({
            WidgetState.pressed: Color(0xFF1B5E20),
            WidgetState.disabled: Color.token('outline'),
          }, orElse: Color(0xFF2E7D32)),
          const PropType.states(PropType.color),
        ),
        {'default': '#2E7D32', 'pressed': '#1B5E20', 'disabled': '@outline'},
      );
      expect(
        _json(
          const ByState<double>({}, orElse: 3),
          const PropType.states(PropType.number),
        ),
        {'default': 3},
      );
      expect(
        _json(
          const ByState({
            WidgetState.selected: IconData(57686, fontFamily: 'MaterialIcons'),
          }),
          const PropType.states(PropType.icon),
        ),
        {
          'selected': {'codePoint': 57686, 'fontFamily': 'MaterialIcons'},
        },
      );
    });

    test('all is the value itself, for every state', () {
      expect(
        _json(
          const ByState<double>.all(2),
          const PropType.states(PropType.number),
        ),
        2,
      );
    });

    test('every state of WidgetState is a state of the protocol', () {
      for (final state in WidgetState.values) {
        expect(StatesType.states, contains(state.name));
      }
    });

    test('a Value prop takes a color, a state or .byState', () {
      expect(
        _root(() => const _Probe(color: Color(0xFF000000)))['color'],
        '#000000',
      );
      expect(
        _root(() => _Probe(color: _selected.cast<Color>()))['color'],
        {r'$': 'selected'},
      );
      expect(
        _root(
          () => const _Probe(
            color: .byState({
              .selected: Color.token('primary'),
            }, orElse: Color(0xFF9E9E9E)),
          ),
        )['color'],
        {'default': '#9E9E9E', 'selected': '@primary'},
      );
    });

    test('a configuration by state is .all or a map by state', () {
      expect(_root(() => const _Probe(width: .all(2)))['width'], 2);
      expect(
        _root(
          () => const _Probe(width: ByState({.selected: 2}, orElse: 1)),
        )['width'],
        {'default': 1, 'selected': 2},
      );
    });

    test('a value by state inside .when is a map of the expression', () {
      final json = _root(
        () => _Probe(
          color: .when(
            _selected,
            then: const .byState({.pressed: Color(0xFF000000)}),
            orElse: const Color(0xFFFFFFFF),
          ),
        ),
      )['color'];
      expect(json, isA<Map<String, Object?>>());
      expect((json! as Map)[r'$'], contains('pressed'));
    });

    test('with no state and no orElse it is an AuthorException', () {
      expect(
        () => _root(() => const _Probe(width: ByState({}))),
        throwsA(isA<AuthorException>()),
      );
    });

    test('the decoded node keeps the JSON for the builder', () {
      final node = rt.decodeNode(
        _Probe.fromJson,
        rt.DocumentCodec.node({
          'type': 'test.probe',
          'color': {'default': '#000000', 'selected': '@primary'},
          'width': 2,
          'shape': {'type': 'circle'},
        }, 'root'),
      );
      Object? constant(Object? value) =>
          switch (rt.compiledPropOf(value)?.value) {
            rt.TramaConstant(:final value) => value,
            _ => null,
          };
      expect(constant(node.color), {
        'default': '#000000',
        'selected': '@primary',
      });
      expect(constant(node.width), 2);
      expect(constant(node.shape), {'type': 'circle'});
    });

    test('value of a decoded node: a class, a number or a StateError', () {
      final node = rt.decodeNode(
        _Probe.fromJson,
        rt.DocumentCodec.node({
          'type': 'test.probe',
          'color': {'default': '#000000', 'selected': '@primary'},
          'width': 2,
          'shape': {'type': 'circle'},
        }, 'root'),
      );
      expect(node.shape!.value, same(node.shape));
      expect(node.width!.value, 2.0);
      expect(
        () => node.color!.value,
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('s.raw'),
          ),
        ),
      );
    });
  });

  group('shapes', () {
    test('each shape writes its type, side and radius', () {
      expect(
        _json(
          const RoundedRectangleBorder(borderRadius: .circular(16)),
          PropType.shape,
        ),
        {'type': 'roundedRectangle', 'borderRadius': 16},
      );
      expect(_json(const StadiumBorder(), PropType.shape), {
        'type': 'stadium',
      });
      expect(
        _json(
          const CircleBorder(side: BorderSide(color: Color(0xFF000000))),
          PropType.shape,
        ),
        {
          'type': 'circle',
          'side': {'color': '#000000'},
        },
      );
      expect(
        _json(
          const ContinuousRectangleBorder(borderRadius: .circular(28)),
          PropType.shape,
        ),
        {'type': 'continuousRectangle', 'borderRadius': 28},
      );
      expect(
        _json(
          const BeveledRectangleBorder(
            side: BorderSide(width: 2),
            borderRadius: .only(topLeft: 8),
          ),
          PropType.shape,
        ),
        {
          'type': 'beveledRectangle',
          'side': {'width': 2},
          'borderRadius': {'topLeft': 8},
        },
      );
    });

    test('.of binds a shape to the state', () {
      final shape = state<Object?>('shape', null);
      expect(rt.literalJsonOf(ShapeBorder.of(shape.cast())), isNull);
      expect(
        _root(() => _Probe(shape: ShapeBorder.of(shape.cast())))['shape'],
        {r'$': 'shape'},
      );
    });
  });

  group('the other classes', () {
    test('BoxConstraints', () {
      expect(
        _json(
          const BoxConstraints(minWidth: 40, maxHeight: 300),
          PropType.constraints,
        ),
        {'minWidth': 40, 'maxHeight': 300},
      );
      expect(
        _json(
          const BoxConstraints.tightFor(width: 24, height: 24),
          PropType.constraints,
        ),
        {'minWidth': 24, 'maxWidth': 24, 'minHeight': 24, 'maxHeight': 24},
      );
      expect(
        _json(BoxConstraints.loose(const Size(10, 20)), PropType.constraints),
        {'maxWidth': 10, 'maxHeight': 20},
      );
    });

    test('IconThemeData, with its shadows', () {
      expect(
        _json(
          const IconThemeData(
            color: Color(0xFFFFFFFF),
            size: 20,
            opacity: 0.5,
            shadows: [Shadow(offset: Offset(1, 2), blurRadius: 3)],
          ),
          PropType.iconTheme,
        ),
        {
          'color': '#FFFFFF',
          'size': 20,
          'opacity': 0.5,
          'shadows': [
            {
              'offset': [1, 2],
              'blurRadius': 3,
            },
          ],
        },
      );
    });

    test('AnimationStyle and noAnimation', () {
      expect(
        _json(
          const AnimationStyle(
            duration: Duration(milliseconds: 300),
            reverseDuration: Duration.zero,
            curve: Curves.easeOut,
          ),
          PropType.animationStyle,
        ),
        {'duration': 300, 'reverseDuration': 0, 'curve': 'easeOut'},
      );
      expect(
        _json(AnimationStyle.noAnimation, PropType.animationStyle),
        'noAnimation',
      );
    });

    test('ChipAnimationStyle', () {
      expect(
        rt.literalJsonOf(
          const ChipAnimationStyle(
            enableAnimation: AnimationStyle.noAnimation,
            selectAnimation: AnimationStyle(
              duration: Duration(milliseconds: 100),
            ),
          ),
        ),
        {
          'enableAnimation': 'noAnimation',
          'selectAnimation': {'duration': 100},
        },
      );
    });

    test('StrutStyle and TextHeightBehavior', () {
      expect(
        _json(
          const StrutStyle(
            fontSize: 14,
            height: 1.2,
            leadingDistribution: TextLeadingDistribution.even,
            fontWeight: FontWeight.w600,
            forceStrutHeight: true,
          ),
          PropType.strutStyle,
        ),
        {
          'fontSize': 14,
          'height': 1.2,
          'leadingDistribution': 'even',
          'fontWeight': 'w600',
          'forceStrutHeight': true,
        },
      );
      expect(
        _json(
          const TextHeightBehavior(applyHeightToFirstAscent: false),
          PropType.textHeightBehavior,
        ),
        {'applyHeightToFirstAscent': false},
      );
    });

    test('ButtonStyle, with its fields by state', () {
      expect(
        _json(
          const ButtonStyle(
            backgroundColor: ByState({
              .pressed: Color(0xFF1B5E20),
            }, orElse: Color(0xFF2E7D32)),
            elevation: .all(2),
            padding: .all(.symmetric(horizontal: 24)),
            minimumSize: .all(Size(64, 40)),
            shape: .all(StadiumBorder()),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            animationDuration: Duration(milliseconds: 200),
            alignment: Alignment.center,
            iconAlignment: IconAlignment.end,
          ),
          PropType.buttonStyle,
        ),
        {
          'backgroundColor': {'default': '#2E7D32', 'pressed': '#1B5E20'},
          'elevation': 2,
          'padding': [24, 0],
          'minimumSize': [64, 40],
          'shape': {'type': 'stadium'},
          'tapTargetSize': 'shrinkWrap',
          'animationDuration': 200,
          'alignment': 'center',
          'iconAlignment': 'end',
        },
      );
    });

    test('MenuStyle', () {
      expect(
        _json(
          const MenuStyle(
            elevation: .all(4),
            backgroundColor: .all(Color.token('surface')),
            visualDensity: VisualDensity.compact,
          ),
          PropType.menuStyle,
        ),
        {
          'backgroundColor': '@surface',
          'elevation': 4,
          'visualDensity': 'compact',
        },
      );
    });

    test('InputDecorationTheme and the input borders', () {
      expect(
        _json(
          const InputDecorationTheme(
            filled: true,
            isDense: true,
            floatingLabelBehavior: FloatingLabelBehavior.always,
            contentPadding: .all(8),
            border: OutlineInputBorder(borderRadius: .circular(12)),
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(width: 2),
            ),
            disabledBorder: InputBorder.none,
            constraints: BoxConstraints(maxWidth: 320),
          ),
          PropType.inputDecoration,
        ),
        {
          'floatingLabelBehavior': 'always',
          'isDense': true,
          'contentPadding': 8,
          'filled': true,
          'border': {'type': 'outline', 'borderRadius': 12},
          'focusedBorder': {
            'type': 'underline',
            'borderSide': {'width': 2},
          },
          'disabledBorder': {'type': 'none'},
          'constraints': {'maxWidth': 320},
        },
      );
    });

    test('the grid delegates', () {
      expect(
        _json(
          const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 8,
          ),
          PropType.gridDelegate,
        ),
        {'crossAxisCount': 2, 'mainAxisSpacing': 8},
      );
      expect(
        _json(
          const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 180,
            childAspectRatio: 0.75,
          ),
          PropType.gridDelegate,
        ),
        {'maxCrossAxisExtent': 180, 'childAspectRatio': 0.75},
      );
    });

    test('ScrollCacheExtent', () {
      expect(
        _json(
          const ScrollCacheExtent.pixels(200),
          PropType.scrollCacheExtent,
        ),
        {'pixels': 200},
      );
      expect(
        _json(
          const ScrollCacheExtent.viewport(0.5),
          PropType.scrollCacheExtent,
        ),
        {'viewport': 0.5},
      );
    });

    test('DateTimeRange', () {
      expect(
        _json(
          const DateTimeRange(
            start: .literal('2026-12-01'),
            end: .literal('2026-12-04'),
          ),
          PropType.map,
        ),
        {'start': '2026-12-01', 'end': '2026-12-04'},
      );
      expect(
        rt.literalJsonOf(DateTimeRange(start: _day, end: _day)),
        isNull,
      );
    });

    test('SystemUiOverlayStyle: the constants and the fields', () {
      expect(
        _json(SystemUiOverlayStyle.light, PropType.systemUiOverlayStyle),
        'light',
      );
      expect(
        _json(
          const SystemUiOverlayStyle(
            statusBarColor: Color(0x00000000),
            statusBarIconBrightness: Brightness.dark,
            systemNavigationBarContrastEnforced: false,
          ),
          PropType.systemUiOverlayStyle,
        ),
        {
          'statusBarColor': '#00000000',
          'statusBarIconBrightness': 'dark',
          'systemNavigationBarContrastEnforced': false,
        },
      );
    });

    test('the text input formatters', () {
      expect(
        [
          for (final formatter in [
            FilteringTextInputFormatter.digitsOnly,
            FilteringTextInputFormatter.singleLineFormatter,
            FilteringTextInputFormatter.allow(RegExp('[a-z]')),
            const FilteringTextInputFormatter.deny(' ', replacementString: '-'),
            const LengthLimitingTextInputFormatter(11),
          ])
            rt.literalJsonOf(formatter),
        ],
        [
          {'type': 'digitsOnly'},
          {'type': 'singleLineFormatter'},
          {'type': 'allow', 'pattern': '[a-z]'},
          {'type': 'deny', 'pattern': ' ', 'replacementString': '-'},
          {'type': 'lengthLimit', 'maxLength': 11},
        ],
      );
    });

    test('a list of value classes is read back item by item', () {
      final node = rt.decodeNode(
        _Shadows.fromJson,
        rt.DocumentCodec.node({
          'type': 'test.shadows',
          'shadows': [
            {'blurRadius': 2},
          ],
        }, 'root'),
      );
      expect(
        [
          for (final shadow in node.shadows!)
            switch (rt.compiledPropOf(shadow)?.value) {
              rt.TramaConstant(:final value) => value,
              _ => null,
            },
        ],
        [
          {'blurRadius': 2},
        ],
      );
      expect(
        specOf(_Shadows.fromJson).props['shadows']!.type,
        PropType.shadows,
      );
      expect(
        _root(
          () => const _Shadows(shadows: [Shadow(color: Color(0xFF000000))]),
        )['shadows'],
        [
          {'color': '#000000'},
        ],
      );
    });
  });
}

/// A component with a list of value classes, as the `shadows` of an icon.
final class _Shadows extends TramaWidget {
  const _Shadows({this.shadows});

  factory _Shadows.fromJson(NodeReader r) =>
      _Shadows(shadows: r.wires('shadows', PropType.shadows, Shadow.of));

  final List<Shadow>? shadows;

  @override
  String get type => 'test.shadows';

  @override
  void encode(NodeWriter w) => w.config('shadows', shadows);
}
