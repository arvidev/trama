// The nodes of group (e), buttons and chips: the contract derived from
// `fromJson`, what `encode` writes, what `fromJson` reads back, and the
// round trip through a document.
//
// The ForEach of these tests repeat plain texts and are compared with the
// JSON they write: they have no key on purpose.
// ignore_for_file: trama_lint/missing_foreach_key

import 'dart:convert';

import 'package:test/test.dart';
import 'package:trama/trama.dart'
    show TramaDocument, basicCatalog, tramaValidate;
import 'package:trama_core/renderer.dart' as rt;
import 'package:trama/widgets.dart';

import 'support/inline_screen.dart';

final count = state('count', 0);
final marked = state('marked', false);
final choice = state<Object?>('choice', null);
final period = state<List<Object?>>('period', []);
final extras = state<List<Object?>>('extras', []);

/// The JSON a decoded value class or value holds, when it is a constant.
Object? _jsonOf(Object? value) => switch (rt.compiledPropOf(value)?.value) {
  rt.TramaConstant(:final value) => value,
  _ => null,
};

Map<String, Object?> _root(Widget widget) =>
    InlineScreen(id: 'test/buttons', build: () => widget).toJson()['root']!
        as Map<String, Object?>;

rt.TramaNode _node(Map<String, Object?> json) =>
    rt.DocumentCodec.node(json, 'root');

String _type(PropType type) {
  final json = type.toJson();
  if (json is String) return json;
  if (json is Map && json.length == 1) {
    final MapEntry(:key, :value) = json.entries.single;
    if (value is List) return '$key(${value.join('|')})';
    if (value is String) return '$key($value)';
  }
  return jsonEncode(json);
}

String _prop(Prop prop) => '${_type(prop.type)}${prop.required ? '!' : ''}';

/// The contract of [spec] in short: the props with their types (`!` when
/// required) in the order of the old generated spec, the props of each
/// variant, the types of the props only variants have, events, slots,
/// list slots, children, methods and `bind`.
Map<String, Object?> _summary(ComponentSpec spec) => {
  'props': {for (final e in spec.props.entries) e.key: _prop(e.value)},
  'variants': {
    for (final v in spec.variants.entries) v.key: v.value.keys.toList(),
  },
  'variantOnly': {
    for (final v in spec.variants.values)
      for (final e in v.entries)
        if (!spec.props.containsKey(e.key)) e.key: _prop(e.value),
  },
  'events': spec.events.toList(),
  'slots': spec.slots.toList(),
  'listSlots': spec.listSlots.toList(),
  'children': spec.children.name,
  'methods': spec.methods.keys.toList(),
  'bind': spec.bind == null ? 'none' : _type(spec.bind!),
};

/// The contracts the generator wrote for these components, which the
/// specs derived from `fromJson` keep.
const _specs = <String, Map<String, Object?>>{
  'elevatedButton': {
    'props': {
      'style': 'buttonStyle',
      'autofocus': 'boolean',
      'clipBehavior': 'oneOf(none|hardEdge|antiAlias|antiAliasWithSaveLayer)',
      'isSelected': 'boolean',
      'enabled': 'boolean',
    },
    'variants': {
      'icon': [
        'style',
        'autofocus',
        'clipBehavior',
        'isSelected',
        'iconAlignment',
        'enabled',
      ],
    },
    'variantOnly': {'iconAlignment': 'oneOf(start|end)'},
    'events': ['pressed', 'longPress', 'hover', 'focusChange'],
    'slots': ['icon', 'label'],
    'listSlots': [],
    'children': 'one',
    'methods': ['requestFocus', 'unfocus'],
    'bind': 'none',
  },
  'filledButton': {
    'props': {
      'style': 'buttonStyle',
      'autofocus': 'boolean',
      'clipBehavior': 'oneOf(none|hardEdge|antiAlias|antiAliasWithSaveLayer)',
      'enabled': 'boolean',
    },
    'variants': {
      'icon': [
        'style',
        'autofocus',
        'clipBehavior',
        'enabled',
        'iconAlignment',
      ],
      'tonal': ['style', 'autofocus', 'clipBehavior', 'enabled'],
      'tonalIcon': [
        'style',
        'autofocus',
        'clipBehavior',
        'enabled',
        'iconAlignment',
      ],
    },
    'variantOnly': {'iconAlignment': 'oneOf(start|end)'},
    'events': ['pressed', 'longPress', 'hover', 'focusChange'],
    'slots': ['icon', 'label'],
    'listSlots': [],
    'children': 'one',
    'methods': ['requestFocus', 'unfocus'],
    'bind': 'none',
  },
  'floatingActionButton': {
    'props': {
      'tooltip': 'string',
      'foregroundColor': 'color',
      'backgroundColor': 'color',
      'focusColor': 'color',
      'hoverColor': 'color',
      'splashColor': 'color',
      'heroTag': 'any',
      'elevation': 'number',
      'focusElevation': 'number',
      'hoverElevation': 'number',
      'highlightElevation': 'number',
      'disabledElevation': 'number',
      'mini': 'boolean',
      'shape': 'shape',
      'clipBehavior': 'oneOf(none|hardEdge|antiAlias|antiAliasWithSaveLayer)',
      'autofocus': 'boolean',
      'materialTapTargetSize': 'oneOf(padded|shrinkWrap)',
      'isExtended': 'boolean',
      'enableFeedback': 'boolean',
      'enabled': 'boolean',
    },
    'variants': {
      'small': [
        'tooltip',
        'foregroundColor',
        'backgroundColor',
        'focusColor',
        'hoverColor',
        'splashColor',
        'heroTag',
        'elevation',
        'focusElevation',
        'hoverElevation',
        'highlightElevation',
        'disabledElevation',
        'shape',
        'clipBehavior',
        'autofocus',
        'materialTapTargetSize',
        'enableFeedback',
        'enabled',
      ],
      'large': [
        'tooltip',
        'foregroundColor',
        'backgroundColor',
        'focusColor',
        'hoverColor',
        'splashColor',
        'heroTag',
        'elevation',
        'focusElevation',
        'hoverElevation',
        'highlightElevation',
        'disabledElevation',
        'shape',
        'clipBehavior',
        'autofocus',
        'materialTapTargetSize',
        'enableFeedback',
        'enabled',
      ],
      'extended': [
        'tooltip',
        'foregroundColor',
        'backgroundColor',
        'focusColor',
        'hoverColor',
        'heroTag',
        'elevation',
        'focusElevation',
        'hoverElevation',
        'splashColor',
        'highlightElevation',
        'disabledElevation',
        'shape',
        'isExtended',
        'materialTapTargetSize',
        'clipBehavior',
        'autofocus',
        'extendedIconLabelSpacing',
        'extendedPadding',
        'extendedTextStyle',
        'enableFeedback',
        'enabled',
      ],
    },
    'variantOnly': {
      'extendedIconLabelSpacing': 'number',
      'extendedPadding': 'insets',
      'extendedTextStyle': 'textStyle',
    },
    'events': ['pressed'],
    'slots': ['icon', 'label'],
    'listSlots': [],
    'children': 'one',
    'methods': ['requestFocus', 'unfocus'],
    'bind': 'none',
  },
  'iconButton': {
    'props': {
      'iconSize': 'number',
      'visualDensity':
          'oneOf(standard|comfortable|compact|adaptivePlatformDensity)',
      'padding': 'insets',
      'alignment': 'alignment',
      'splashRadius': 'number',
      'color': 'color',
      'focusColor': 'color',
      'hoverColor': 'color',
      'highlightColor': 'color',
      'splashColor': 'color',
      'disabledColor': 'color',
      'autofocus': 'boolean',
      'tooltip': 'string',
      'enableFeedback': 'boolean',
      'constraints': 'constraints',
      'style': 'buttonStyle',
      'isSelected': 'boolean',
      'enabled': 'boolean',
    },
    'variants': {
      'filled': [
        'iconSize',
        'visualDensity',
        'padding',
        'alignment',
        'splashRadius',
        'color',
        'focusColor',
        'hoverColor',
        'highlightColor',
        'splashColor',
        'disabledColor',
        'autofocus',
        'tooltip',
        'enableFeedback',
        'constraints',
        'style',
        'isSelected',
        'enabled',
      ],
      'filledTonal': [
        'iconSize',
        'visualDensity',
        'padding',
        'alignment',
        'splashRadius',
        'color',
        'focusColor',
        'hoverColor',
        'highlightColor',
        'splashColor',
        'disabledColor',
        'autofocus',
        'tooltip',
        'enableFeedback',
        'constraints',
        'style',
        'isSelected',
        'enabled',
      ],
      'outlined': [
        'iconSize',
        'visualDensity',
        'padding',
        'alignment',
        'splashRadius',
        'color',
        'focusColor',
        'hoverColor',
        'highlightColor',
        'splashColor',
        'disabledColor',
        'autofocus',
        'tooltip',
        'enableFeedback',
        'constraints',
        'style',
        'isSelected',
        'enabled',
      ],
    },
    'variantOnly': {},
    'events': ['pressed', 'hover', 'longPress'],
    'slots': ['selectedIcon', 'icon'],
    'listSlots': [],
    'children': 'none',
    'methods': ['requestFocus', 'unfocus'],
    'bind': 'none',
  },
  'outlinedButton': {
    'props': {
      'style': 'buttonStyle',
      'autofocus': 'boolean',
      'clipBehavior': 'oneOf(none|hardEdge|antiAlias|antiAliasWithSaveLayer)',
      'enabled': 'boolean',
    },
    'variants': {
      'icon': [
        'style',
        'autofocus',
        'clipBehavior',
        'iconAlignment',
        'enabled',
      ],
    },
    'variantOnly': {'iconAlignment': 'oneOf(start|end)'},
    'events': ['pressed', 'longPress', 'hover', 'focusChange'],
    'slots': ['icon', 'label'],
    'listSlots': [],
    'children': 'one',
    'methods': ['requestFocus', 'unfocus'],
    'bind': 'none',
  },
  'popupMenuButton': {
    'props': {
      'initialValue': 'any',
      'tooltip': 'string',
      'elevation': 'number',
      'shadowColor': 'color',
      'surfaceTintColor': 'color',
      'padding': 'insets',
      'menuPadding': 'insets',
      'borderRadius': 'borderRadius',
      'splashRadius': 'number',
      'iconSize': 'number',
      'offset': 'offset',
      'enabled': 'boolean',
      'shape': 'shape',
      'color': 'color',
      'iconColor': 'color',
      'enableFeedback': 'boolean',
      'constraints': 'constraints',
      'position': 'oneOf(over|under)',
      'clipBehavior': 'oneOf(none|hardEdge|antiAlias|antiAliasWithSaveLayer)',
      'useRootNavigator': 'boolean',
      'popUpAnimationStyle': 'animationStyle',
      'style': 'buttonStyle',
      'requestFocus': 'boolean',
    },
    'variants': {},
    'variantOnly': {},
    'events': ['opened', 'selected', 'canceled'],
    'slots': ['icon'],
    'listSlots': ['items'],
    'children': 'one',
    'methods': ['showButtonMenu'],
    'bind': 'any',
  },
  'popupMenuDivider': {
    'props': {
      'height': 'number',
      'thickness': 'number',
      'indent': 'number',
      'endIndent': 'number',
      'radius': 'borderRadius',
      'color': 'color',
    },
    'variants': {},
    'variantOnly': {},
    'events': [],
    'slots': [],
    'listSlots': [],
    'children': 'none',
    'methods': [],
    'bind': 'none',
  },
  'popupMenuItem': {
    'props': {
      'value': 'any',
      'enabled': 'boolean',
      'height': 'number',
      'padding': 'insets',
      'textStyle': 'textStyle',
      'labelTextStyle': 'states(textStyle)',
    },
    'variants': {},
    'variantOnly': {},
    'events': ['tap'],
    'slots': [],
    'listSlots': [],
    'children': 'one',
    'methods': [],
    'bind': 'none',
  },
  'segmentedButton': {
    'props': {
      'selected': 'list',
      'multiSelectionEnabled': 'boolean',
      'emptySelectionAllowed': 'boolean',
      'expandedInsets': 'insets',
      'style': 'buttonStyle',
      'showSelectedIcon': 'boolean',
      'direction': 'oneOf(horizontal|vertical)',
      'enabled': 'boolean',
    },
    'variants': {},
    'variantOnly': {},
    'events': ['selectionChanged'],
    'slots': ['selectedIcon'],
    'listSlots': ['segments'],
    'children': 'none',
    'methods': [],
    'bind': 'list',
  },
  'buttonSegment': {
    'props': {'value': 'any!', 'tooltip': 'string', 'enabled': 'boolean'},
    'variants': {},
    'variantOnly': {},
    'events': [],
    'slots': ['icon', 'label'],
    'listSlots': [],
    'children': 'none',
    'methods': [],
    'bind': 'none',
  },
  'textButton': {
    'props': {
      'style': 'buttonStyle',
      'autofocus': 'boolean',
      'clipBehavior': 'oneOf(none|hardEdge|antiAlias|antiAliasWithSaveLayer)',
      'isSemanticButton': 'boolean',
      'enabled': 'boolean',
    },
    'variants': {
      'icon': [
        'style',
        'autofocus',
        'clipBehavior',
        'iconAlignment',
        'enabled',
      ],
    },
    'variantOnly': {'iconAlignment': 'oneOf(start|end)'},
    'events': ['pressed', 'longPress', 'hover', 'focusChange'],
    'slots': ['icon', 'label'],
    'listSlots': [],
    'children': 'one',
    'methods': ['requestFocus', 'unfocus'],
    'bind': 'none',
  },
  'actionChip': {
    'props': {
      'labelStyle': 'textStyle',
      'labelPadding': 'insets',
      'pressElevation': 'number',
      'tooltip': 'string',
      'side': 'borderSide',
      'shape': 'shape',
      'clipBehavior': 'oneOf(none|hardEdge|antiAlias|antiAliasWithSaveLayer)',
      'autofocus': 'boolean',
      'color': 'states(color)',
      'backgroundColor': 'color',
      'disabledColor': 'color',
      'padding': 'insets',
      'visualDensity':
          'oneOf(standard|comfortable|compact|adaptivePlatformDensity)',
      'materialTapTargetSize': 'oneOf(padded|shrinkWrap)',
      'elevation': 'number',
      'shadowColor': 'color',
      'surfaceTintColor': 'color',
      'iconTheme': 'iconTheme',
      'avatarBoxConstraints': 'constraints',
      'chipAnimationStyle': 'chipAnimationStyle',
      'enabled': 'boolean',
    },
    'variants': {
      'elevated': [
        'labelStyle',
        'labelPadding',
        'pressElevation',
        'tooltip',
        'side',
        'shape',
        'clipBehavior',
        'autofocus',
        'color',
        'backgroundColor',
        'disabledColor',
        'padding',
        'visualDensity',
        'materialTapTargetSize',
        'elevation',
        'shadowColor',
        'surfaceTintColor',
        'iconTheme',
        'avatarBoxConstraints',
        'chipAnimationStyle',
        'enabled',
      ],
    },
    'variantOnly': {},
    'events': ['pressed'],
    'slots': ['avatar', 'label'],
    'listSlots': [],
    'children': 'none',
    'methods': ['requestFocus', 'unfocus'],
    'bind': 'none',
  },
  'chip': {
    'props': {
      'labelStyle': 'textStyle',
      'labelPadding': 'insets',
      'deleteIconColor': 'color',
      'deleteButtonTooltipMessage': 'string',
      'side': 'borderSide',
      'shape': 'shape',
      'clipBehavior': 'oneOf(none|hardEdge|antiAlias|antiAliasWithSaveLayer)',
      'autofocus': 'boolean',
      'color': 'states(color)',
      'backgroundColor': 'color',
      'padding': 'insets',
      'visualDensity':
          'oneOf(standard|comfortable|compact|adaptivePlatformDensity)',
      'materialTapTargetSize': 'oneOf(padded|shrinkWrap)',
      'elevation': 'number',
      'shadowColor': 'color',
      'surfaceTintColor': 'color',
      'iconTheme': 'iconTheme',
      'avatarBoxConstraints': 'constraints',
      'deleteIconBoxConstraints': 'constraints',
      'chipAnimationStyle': 'chipAnimationStyle',
    },
    'variants': {},
    'variantOnly': {},
    'events': ['deleted'],
    'slots': ['avatar', 'label', 'deleteIcon'],
    'listSlots': [],
    'children': 'none',
    'methods': ['requestFocus', 'unfocus'],
    'bind': 'none',
  },
  'choiceChip': {
    'props': {
      'labelStyle': 'textStyle',
      'labelPadding': 'insets',
      'pressElevation': 'number',
      'selected': 'boolean',
      'selectedColor': 'color',
      'disabledColor': 'color',
      'tooltip': 'string',
      'side': 'borderSide',
      'shape': 'shape',
      'clipBehavior': 'oneOf(none|hardEdge|antiAlias|antiAliasWithSaveLayer)',
      'autofocus': 'boolean',
      'color': 'states(color)',
      'backgroundColor': 'color',
      'padding': 'insets',
      'visualDensity':
          'oneOf(standard|comfortable|compact|adaptivePlatformDensity)',
      'materialTapTargetSize': 'oneOf(padded|shrinkWrap)',
      'elevation': 'number',
      'shadowColor': 'color',
      'surfaceTintColor': 'color',
      'iconTheme': 'iconTheme',
      'selectedShadowColor': 'color',
      'showCheckmark': 'boolean',
      'checkmarkColor': 'color',
      'avatarBorder': 'shape',
      'avatarBoxConstraints': 'constraints',
      'chipAnimationStyle': 'chipAnimationStyle',
      'enabled': 'boolean',
    },
    'variants': {
      'elevated': [
        'labelStyle',
        'labelPadding',
        'pressElevation',
        'selected',
        'selectedColor',
        'disabledColor',
        'tooltip',
        'side',
        'shape',
        'clipBehavior',
        'autofocus',
        'color',
        'backgroundColor',
        'padding',
        'visualDensity',
        'materialTapTargetSize',
        'elevation',
        'shadowColor',
        'surfaceTintColor',
        'iconTheme',
        'selectedShadowColor',
        'showCheckmark',
        'checkmarkColor',
        'avatarBorder',
        'avatarBoxConstraints',
        'chipAnimationStyle',
        'enabled',
      ],
    },
    'variantOnly': {},
    'events': ['selected'],
    'slots': ['avatar', 'label'],
    'listSlots': [],
    'children': 'none',
    'methods': ['requestFocus', 'unfocus'],
    'bind': 'boolean',
  },
  'filterChip': {
    'props': {
      'labelStyle': 'textStyle',
      'labelPadding': 'insets',
      'selected': 'boolean',
      'deleteIconColor': 'color',
      'deleteButtonTooltipMessage': 'string',
      'pressElevation': 'number',
      'disabledColor': 'color',
      'selectedColor': 'color',
      'tooltip': 'string',
      'side': 'borderSide',
      'shape': 'shape',
      'clipBehavior': 'oneOf(none|hardEdge|antiAlias|antiAliasWithSaveLayer)',
      'autofocus': 'boolean',
      'color': 'states(color)',
      'backgroundColor': 'color',
      'padding': 'insets',
      'visualDensity':
          'oneOf(standard|comfortable|compact|adaptivePlatformDensity)',
      'materialTapTargetSize': 'oneOf(padded|shrinkWrap)',
      'elevation': 'number',
      'shadowColor': 'color',
      'surfaceTintColor': 'color',
      'iconTheme': 'iconTheme',
      'selectedShadowColor': 'color',
      'showCheckmark': 'boolean',
      'checkmarkColor': 'color',
      'avatarBorder': 'shape',
      'avatarBoxConstraints': 'constraints',
      'deleteIconBoxConstraints': 'constraints',
      'chipAnimationStyle': 'chipAnimationStyle',
      'enabled': 'boolean',
    },
    'variants': {
      'elevated': [
        'labelStyle',
        'labelPadding',
        'selected',
        'deleteIconColor',
        'deleteButtonTooltipMessage',
        'pressElevation',
        'disabledColor',
        'selectedColor',
        'tooltip',
        'side',
        'shape',
        'clipBehavior',
        'autofocus',
        'color',
        'backgroundColor',
        'padding',
        'visualDensity',
        'materialTapTargetSize',
        'elevation',
        'shadowColor',
        'surfaceTintColor',
        'iconTheme',
        'selectedShadowColor',
        'showCheckmark',
        'checkmarkColor',
        'avatarBorder',
        'avatarBoxConstraints',
        'deleteIconBoxConstraints',
        'chipAnimationStyle',
        'enabled',
      ],
    },
    'variantOnly': {},
    'events': ['selected', 'deleted'],
    'slots': ['avatar', 'label', 'deleteIcon'],
    'listSlots': [],
    'children': 'none',
    'methods': ['requestFocus', 'unfocus'],
    'bind': 'boolean',
  },
  'inputChip': {
    'props': {
      'labelStyle': 'textStyle',
      'labelPadding': 'insets',
      'selected': 'boolean',
      'isEnabled': 'boolean',
      'deleteIconColor': 'color',
      'deleteButtonTooltipMessage': 'string',
      'pressElevation': 'number',
      'disabledColor': 'color',
      'selectedColor': 'color',
      'tooltip': 'string',
      'side': 'borderSide',
      'shape': 'shape',
      'clipBehavior': 'oneOf(none|hardEdge|antiAlias|antiAliasWithSaveLayer)',
      'autofocus': 'boolean',
      'color': 'states(color)',
      'backgroundColor': 'color',
      'padding': 'insets',
      'visualDensity':
          'oneOf(standard|comfortable|compact|adaptivePlatformDensity)',
      'materialTapTargetSize': 'oneOf(padded|shrinkWrap)',
      'elevation': 'number',
      'shadowColor': 'color',
      'surfaceTintColor': 'color',
      'iconTheme': 'iconTheme',
      'selectedShadowColor': 'color',
      'showCheckmark': 'boolean',
      'checkmarkColor': 'color',
      'avatarBorder': 'shape',
      'avatarBoxConstraints': 'constraints',
      'deleteIconBoxConstraints': 'constraints',
      'chipAnimationStyle': 'chipAnimationStyle',
    },
    'variants': {},
    'variantOnly': {},
    'events': ['selected', 'deleted', 'pressed'],
    'slots': ['avatar', 'label', 'deleteIcon'],
    'listSlots': [],
    'children': 'none',
    'methods': ['requestFocus', 'unfocus'],
    'bind': 'boolean',
  },
};

void main() {
  group('derived specs', () {
    test('every node of the group is in basicCatalog with its spec', () {
      expect([for (final d in buttonNodes) specOf(d).name], [..._specs.keys]);
      for (final decode in buttonNodes) {
        final spec = specOf(decode);
        expect(basicCatalog.components[spec.name], same(spec));
      }
    });

    for (final MapEntry(key: name, value: expected) in _specs.entries) {
      test('$name keeps the props, events, slots and variants', () {
        final decode = buttonNodes.firstWhere((d) => specOf(d).name == name);
        expect(_summary(specOf(decode)), expected);
      });
    }

    test('a prop a variant shares with the base has the same type', () {
      for (final decode in buttonNodes) {
        final spec = specOf(decode);
        for (final variant in spec.variants.values) {
          for (final MapEntry(:key, :value) in variant.entries) {
            final base = spec.props[key];
            if (base != null) {
              expect(_prop(value), _prop(base), reason: '${spec.name}.$key');
            }
          }
        }
      }
    });
  });

  group('encode', () {
    test('ElevatedButton.icon: variant, expressions, enums and slots', () {
      expect(
        _root(
          ElevatedButton.icon(
            key: const Key('save'),
            onPressed: Do.set(count, count + const .literal(1)),
            style: const ButtonStyle(backgroundColor: .all(Color(0xFF00FF00))),
            clipBehavior: Clip.antiAlias,
            isSelected: marked,
            iconAlignment: IconAlignment.end,
            enabled: const .literal(false),
            icon: const Icon(Icons.add),
            label: Text('Saved $count'),
          ),
        ),
        {
          'type': 'elevatedButton',
          'variant': 'icon',
          'id': 'save',
          'style': {'backgroundColor': '#00FF00'},
          'clipBehavior': 'antiAlias',
          'isSelected': {r'$': 'marked'},
          'iconAlignment': 'end',
          'enabled': false,
          'on': {
            'pressed': [
              {
                'do': 'set',
                'path': 'count',
                'value': {r'$': 'count + 1'},
              },
            ],
          },
          'slots': {
            'icon': {
              'type': 'icon',
              'icon': {'codePoint': 57415, 'fontFamily': 'MaterialIcons'},
            },
            'label': {
              'type': 'text',
              'data': {r'$': r"'Saved ${count}'"},
            },
          },
        },
      );
    });

    test('OutlinedButton and TextButton write their child', () {
      expect(
        _root(
          OutlinedButton(
            onLongPress: Do.set(marked, const .literal(true)),
            autofocus: true,
            child: const Text('Cancel'),
          ),
        ),
        {
          'type': 'outlinedButton',
          'autofocus': true,
          'on': {
            'longPress': [
              {'do': 'set', 'path': 'marked', 'value': true},
            ],
          },
          'children': [
            {'type': 'text', 'data': 'Cancel'},
          ],
        },
      );
      expect(
        _root(const TextButton(isSemanticButton: false, child: Text('More'))),
        {
          'type': 'textButton',
          'isSemanticButton': false,
          'children': [
            {'type': 'text', 'data': 'More'},
          ],
        },
      );
    });

    test('FloatingActionButton.extended writes its props in order', () {
      final json = _root(
        FloatingActionButton.extended(
          tooltip: 'New',
          heroTag: 'fab',
          splashColor: const Color(0xFF000000),
          isExtended: true,
          extendedIconLabelSpacing: 4,
          extendedPadding: const EdgeInsets.all(8),
          onPressed: Do.set(count, const .literal(1)),
          icon: const Icon(Icons.add),
          label: const Text('New'),
          enabled: const .literal(true),
        ),
      );
      expect(json.keys, [
        'type',
        'variant',
        'tooltip',
        'splashColor',
        'heroTag',
        'isExtended',
        'extendedIconLabelSpacing',
        'extendedPadding',
        'enabled',
        'on',
        'slots',
      ]);
      expect(json['variant'], 'extended');
      expect(json['isExtended'], true);
      expect(json['extendedPadding'], 8);
    });

    test('IconButton.filledTonal writes the icons as slots', () {
      expect(
        _root(
          IconButton.filledTonal(
            visualDensity: .compact,
            padding: const EdgeInsets.all(4),
            tooltip: 'Favorite',
            isSelected: marked,
            onPressed: Do.set(marked, const .literal(true)),
            selectedIcon: const Icon(Icons.favorite),
            icon: const Icon(Icons.favorite_border),
          ),
        ),
        {
          'type': 'iconButton',
          'variant': 'filledTonal',
          'visualDensity': 'compact',
          'padding': 4,
          'tooltip': 'Favorite',
          'isSelected': {r'$': 'marked'},
          'on': {
            'pressed': [
              {'do': 'set', 'path': 'marked', 'value': true},
            ],
          },
          'slots': {
            'selectedIcon': {
              'type': 'icon',
              'icon': {'codePoint': 57947, 'fontFamily': 'MaterialIcons'},
            },
            'icon': {
              'type': 'icon',
              'icon': {'codePoint': 57948, 'fontFamily': 'MaterialIcons'},
            },
          },
        },
      );
    });

    test('PopupMenuButton runs itemBuilder once into the list slot', () {
      var calls = 0;
      final json = _root(
        PopupMenuButton(
          bind: choice,
          tooltip: 'Sort',
          offset: const [0, 8],
          position: PopupMenuPosition.under,
          onSelected: Do.set(count, const .literal(1)),
          itemBuilder: (context) {
            calls++;
            return [
              const PopupMenuItem(
                value: .literal('price'),
                child: Text('Price'),
              ),
              const PopupMenuDivider(height: 4),
              ForEach(
                extras,
                (extra) =>
                    PopupMenuItem(value: extra, child: Text(extra.asText)),
              ),
            ];
          },
        ),
      );
      expect(calls, 1);
      expect(json, {
        'type': 'popupMenuButton',
        'bind': 'choice',
        'tooltip': 'Sort',
        'offset': [0, 8],
        'position': 'under',
        'on': {
          'selected': [
            {'do': 'set', 'path': 'count', 'value': 1},
          ],
        },
        'slots': {
          'items': [
            {
              'type': 'popupMenuItem',
              'value': 'price',
              'children': [
                {'type': 'text', 'data': 'Price'},
              ],
            },
            {'type': 'popupMenuDivider', 'height': 4},
            {
              'type': 'popupMenuItem',
              'for': {'each': 'extras', 'as': '_1', 'index': '_2'},
              'value': {r'$': '_1'},
              'children': [
                {
                  'type': 'text',
                  'data': {r'$': '_1'},
                },
              ],
            },
          ],
        },
      });
    });

    test('PopupMenuButton with no items writes an empty list slot', () {
      expect(
        _root(
          PopupMenuButton(
            itemBuilder: (_) => const [],
            child: const Text('Menu'),
          ),
        ),
        {
          'type': 'popupMenuButton',
          'slots': {'items': <Object?>[]},
          'children': [
            {'type': 'text', 'data': 'Menu'},
          ],
        },
      );
    });

    test('SegmentedButton writes bind and the segments', () {
      expect(
        _root(
          SegmentedButton(
            bind: period,
            multiSelectionEnabled: true,
            direction: Axis.vertical,
            segments: [
              const ButtonSegment(value: .literal('day'), label: Text('Day')),
              ButtonSegment(
                value: const .literal('week'),
                tooltip: 'Week',
                enabled: marked,
                icon: const Icon(Icons.today),
              ),
            ],
          ),
        ),
        {
          'type': 'segmentedButton',
          'bind': 'period',
          'multiSelectionEnabled': true,
          'direction': 'vertical',
          'slots': {
            'segments': [
              {
                'type': 'buttonSegment',
                'value': 'day',
                'slots': {
                  'label': {'type': 'text', 'data': 'Day'},
                },
              },
              {
                'type': 'buttonSegment',
                'value': 'week',
                'tooltip': 'Week',
                'enabled': {r'$': 'marked'},
                'slots': {
                  'icon': {
                    'type': 'icon',
                    'icon': {'codePoint': 58986, 'fontFamily': 'MaterialIcons'},
                  },
                },
              },
            ],
          },
        },
      );
    });

    test('the chips write their props, events, slots and bind', () {
      expect(
        _root(
          ActionChip.elevated(
            label: const Text('Share'),
            color: const .byState({
              .selected: Color.token('primary'),
            }, orElse: Color(0xFF000000)),
            chipAnimationStyle: const ChipAnimationStyle(
              enableAnimation: AnimationStyle.noAnimation,
            ),
            onPressed: Do.set(count, const .literal(1)),
          ),
        ),
        {
          'type': 'actionChip',
          'variant': 'elevated',
          'color': {'default': '#000000', 'selected': '@primary'},
          'chipAnimationStyle': {'enableAnimation': 'noAnimation'},
          'on': {
            'pressed': [
              {'do': 'set', 'path': 'count', 'value': 1},
            ],
          },
          'slots': {
            'label': {'type': 'text', 'data': 'Share'},
          },
        },
      );
      expect(
        _root(
          Chip(
            label: const Text('Ana'),
            deleteButtonTooltipMessage: 'Remove',
            onDeleted: Do.set(count, const .literal(0)),
            deleteIcon: const Icon(Icons.close),
          ),
        ),
        {
          'type': 'chip',
          'deleteButtonTooltipMessage': 'Remove',
          'on': {
            'deleted': [
              {'do': 'set', 'path': 'count', 'value': 0},
            ],
          },
          'slots': {
            'label': {'type': 'text', 'data': 'Ana'},
            'deleteIcon': {
              'type': 'icon',
              'icon': {'codePoint': 57706, 'fontFamily': 'MaterialIcons'},
            },
          },
        },
      );
      expect(
        _root(
          ChoiceChip(
            label: const Text('M'),
            selected: choice.eq(const .literal('M')),
            onSelected: Do.set(choice, const .literal('M')),
            showCheckmark: false,
          ),
        ),
        {
          'type': 'choiceChip',
          'selected': {r'$': "choice == 'M'"},
          'showCheckmark': false,
          'on': {
            'selected': [
              {'do': 'set', 'path': 'choice', 'value': 'M'},
            ],
          },
          'slots': {
            'label': {'type': 'text', 'data': 'M'},
          },
        },
      );
      expect(
        _root(
          FilterChip.elevated(
            bind: marked,
            label: const Text('Open'),
            onDeleted: Do.set(count, const .literal(3)),
          ),
        ),
        {
          'type': 'filterChip',
          'variant': 'elevated',
          'bind': 'marked',
          'on': {
            'deleted': [
              {'do': 'set', 'path': 'count', 'value': 3},
            ],
          },
          'slots': {
            'label': {'type': 'text', 'data': 'Open'},
          },
        },
      );
      expect(
        _root(
          InputChip(
            bind: marked,
            isEnabled: const .literal(false),
            label: const Text('ana@example.com'),
            onPressed: Do.set(count, const .literal(5)),
          ),
        ),
        {
          'type': 'inputChip',
          'bind': 'marked',
          'isEnabled': false,
          'on': {
            'pressed': [
              {'do': 'set', 'path': 'count', 'value': 5},
            ],
          },
          'slots': {
            'label': {'type': 'text', 'data': 'ana@example.com'},
          },
        },
      );
    });
  });

  group('decode', () {
    test('ElevatedButton reads the variant, values, events and slots', () {
      final button = rt.decodeNode(
        ElevatedButton.fromJson,
        _node({
          'type': 'elevatedButton',
          'variant': 'icon',
          'iconAlignment': 'end',
          'isSelected': {r'$': 'marked'},
          'on': {
            'pressed': [
              {'do': 'set', 'path': 'count', 'value': 1},
            ],
          },
          'slots': {
            'icon': {
              'type': 'icon',
              'icon': {'codePoint': 57415, 'fontFamily': 'MaterialIcons'},
            },
            'label': {'type': 'text', 'data': 'New'},
          },
        }),
      );
      expect(button.variant, 'icon');
      expect(button.iconAlignment, IconAlignment.end);
      expect(() => button.isSelected!.value, throwsStateError);
      expect((button.onPressed! as rt.NodeEvent).name, 'pressed');
      expect((button.icon! as rt.NodeRef).slot, 'icon');
      expect((button.label! as rt.NodeRef).slot, 'label');
      expect(button.child, isNull);
      expect(button.enabled, isNull);
    });

    test('FloatingActionButton reads each constructor', () {
      for (final variant in [null, 'small', 'large', 'extended']) {
        final fab = rt.decodeNode(
          FloatingActionButton.fromJson,
          _node({
            'type': 'floatingActionButton',
            'variant': ?variant,
            'tooltip': 'New',
            'mini': true,
            'extendedIconLabelSpacing': 4,
          }),
        );
        expect(fab.variant, variant);
        expect(fab.tooltip, 'New');
        expect(fab.mini, variant == null ? isTrue : isNull);
        expect(
          fab.extendedIconLabelSpacing,
          variant == 'extended' ? 4.0 : isNull,
        );
      }
    });

    test('PopupMenuButton keeps the decoded items for the builder', () {
      final menu = rt.decodeNode(
        PopupMenuButton.fromJson,
        _node({
          'type': 'popupMenuButton',
          'bind': 'choice',
          'slots': {
            'items': [
              {'type': 'popupMenuItem', 'value': 'a'},
              {'type': 'popupMenuDivider'},
            ],
          },
        }),
      );
      expect(menu.items, isA<rt.NodeRefList>());
      expect(menu.items, hasLength(2));
      expect(rt.compiledBindOf(menu.bind)!.source, 'choice');
      expect(
        const PopupMenuButton(itemBuilder: _noItems).items,
        isNull,
        reason: 'a widget a screen builds gives itemBuilder',
      );
    });

    test('ButtonSegment reads its required value', () {
      final segment = rt.decodeNode(
        ButtonSegment.fromJson,
        _node({'type': 'buttonSegment', 'value': 'day', 'enabled': false}),
      );
      expect(segment.value.value, 'day');
      expect(segment.enabled!.value, isFalse);
      final missing = rt.decodeNode(
        ButtonSegment.fromJson,
        _node({'type': 'buttonSegment'}),
      );
      expect(missing.value.value, isNull);
    });

    test('the chips read selected, bind and the delete events', () {
      final chip = rt.decodeNode(
        FilterChip.fromJson,
        _node({
          'type': 'filterChip',
          'variant': 'elevated',
          'bind': 'marked',
          'color': {'default': '#FF000000'},
          'on': {
            'deleted': [
              {'do': 'set', 'path': 'count', 'value': 0},
            ],
          },
          'slots': {
            'label': {'type': 'text', 'data': 'Open'},
          },
        }),
      );
      expect(chip.variant, 'elevated');
      expect(rt.compiledBindOf(chip.bind)!.source, 'marked');
      expect(_jsonOf(chip.color), {'default': '#FF000000'});
      expect((chip.onDeleted! as rt.NodeEvent).name, 'deleted');
      expect(chip.onSelected, isNull);
      expect((chip.label as rt.NodeRef).slot, 'label');
    });
  });

  group('decode round trip', () {
    N roundTrip<N extends TramaWidget>(NodeDecoder<N> decode, Widget widget) =>
        rt.decodeNode(decode, _node(_root(widget)));

    test('variable, text and configuration props come back typed', () {
      final fab = roundTrip(
        FloatingActionButton.fromJson,
        const FloatingActionButton(
          tooltip: 'New',
          heroTag: 'fab',
          elevation: 2,
          mini: true,
          shape: StadiumBorder(),
          clipBehavior: Clip.hardEdge,
          enabled: .literal(false),
          child: Icon(Icons.add),
        ),
      );
      expect(fab.tooltip, 'New');
      expect(fab.heroTag, 'fab');
      expect(fab.elevation, 2);
      expect(fab.mini, isTrue);
      expect(_jsonOf(fab.shape), {'type': 'stadium'});
      expect(fab.clipBehavior, Clip.hardEdge);
      expect(fab.enabled!.value, isFalse);

      final button = roundTrip(
        IconButton.fromJson,
        IconButton(
          iconSize: 20,
          visualDensity: .compact,
          tooltip: count.asText,
          constraints: const BoxConstraints(minWidth: 40),
          style: const ButtonStyle(backgroundColor: .all(Color(0xFF00FF00))),
          isSelected: marked,
          icon: const Icon(Icons.add),
        ),
      );
      expect(button.iconSize, 20);
      expect(button.visualDensity, VisualDensity.compact);
      expect(rt.compiledPropOf(button.tooltip), isNotNull);
      expect(_jsonOf(button.constraints), {'minWidth': 40});
      expect(_jsonOf(button.style), {'backgroundColor': '#00FF00'});
      expect(() => button.isSelected!.value, throwsStateError);

      final chip = roundTrip(
        InputChip.fromJson,
        InputChip(
          selected: marked,
          isEnabled: const .literal(true),
          deleteButtonTooltipMessage: 'Remove',
          pressElevation: 4,
          color: const .byState({}, orElse: Color(0xFF000000)),
          avatarBoxConstraints: const BoxConstraints(maxWidth: 24),
          chipAnimationStyle: const ChipAnimationStyle(
            enableAnimation: AnimationStyle.noAnimation,
          ),
          label: const Text('a'),
        ),
      );
      expect(() => chip.selected!.value, throwsStateError);
      expect(chip.isEnabled!.value, isTrue);
      expect(chip.deleteButtonTooltipMessage, 'Remove');
      expect(chip.pressElevation, 4);
      expect(_jsonOf(chip.color), {'default': '#000000'});
      expect(_jsonOf(chip.avatarBoxConstraints), {'maxWidth': 24});
      expect(_jsonOf(chip.chipAnimationStyle), {
        'enableAnimation': 'noAnimation',
      });

      final segmented = roundTrip(
        SegmentedButton.fromJson,
        SegmentedButton(
          selected: period,
          multiSelectionEnabled: true,
          segments: const [
            ButtonSegment(
              value: .literal('d'),
              tooltip: 'Day',
              label: Text('d'),
            ),
          ],
        ),
      );
      expect(() => segmented.selected!.value, throwsStateError);
      expect(segmented.multiSelectionEnabled, isTrue);
      expect(segmented.segments, hasLength(1));
    });
  });

  test('round trip: what encode writes validates and decodes back', () {
    final json = InlineScreen(
      id: 'test/buttons',

      build: () => Column(
        children: [
          ElevatedButton(
            onPressed: Do.set(count, const .literal(1)),
            child: const Text('a'),
          ),
          const FilledButton.tonal(child: Text('b')),
          const FloatingActionButton.small(child: Icon(Icons.add)),
          const IconButton.outlined(icon: Icon(Icons.add)),
          const OutlinedButton.icon(label: Text('c')),
          PopupMenuButton(
            bind: choice,
            itemBuilder: (context) => [
              const PopupMenuItem(value: .literal('x'), child: Text('x')),
              const PopupMenuDivider(),
            ],
          ),
          SegmentedButton(
            bind: period,
            segments: const [
              ButtonSegment(value: .literal('d'), label: Text('d')),
            ],
          ),
          TextButton.icon(label: Text('n $count')),
          ActionChip(
            label: const Text('e'),
            onPressed: Do.set(count, const .literal(2)),
          ),
          const Chip(label: Text('f')),
          ChoiceChip(
            label: const Text('g'),
            selected: choice.eq(const .literal('g')),
          ),
          FilterChip(bind: marked, label: const Text('h')),
          InputChip(bind: marked, label: const Text('i')),
        ],
      ),
    ).toJson();
    final document = TramaDocument.parse(
      jsonDecode(jsonEncode(json)) as Object,
    );
    expect(tramaValidate(document, basicCatalog), isEmpty);
    final children = document.root.children;
    final decoded = [
      for (final (i, decode) in <NodeDecoder<TramaWidget>>[
        ElevatedButton.fromJson,
        FilledButton.fromJson,
        FloatingActionButton.fromJson,
        IconButton.fromJson,
        OutlinedButton.fromJson,
        PopupMenuButton.fromJson,
        SegmentedButton.fromJson,
        TextButton.fromJson,
        ActionChip.fromJson,
        Chip.fromJson,
        ChoiceChip.fromJson,
        FilterChip.fromJson,
        InputChip.fromJson,
      ].indexed)
        rt.decodeNode(decode, children[i]),
    ];
    expect(
      [for (final node in decoded) node.type],
      [
        for (final child in children) child.type,
      ],
    );
    expect((decoded[1] as FilledButton).variant, 'tonal');
    expect((decoded[2] as FloatingActionButton).variant, 'small');
    expect((decoded[3] as IconButton).variant, 'outlined');
    expect((decoded[4] as OutlinedButton).variant, 'icon');
    expect((decoded[5] as PopupMenuButton).items, hasLength(2));
    expect((decoded[6] as SegmentedButton).segments, hasLength(1));
    expect((decoded[7] as TextButton).variant, 'icon');
    expect((decoded[11] as FilterChip).bind, isNotNull);
  });
}

List<Widget> _noItems(BuildContext context) => const [];
