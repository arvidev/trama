import 'package:test/test.dart';
import 'package:trama_core/export.dart' show generateCatalogSchema;
import 'package:trama_core/renderer.dart';
import 'package:trama_core/widgets.dart' as dsl;

import 'support/screen.dart';
import 'support/inline_screen.dart';
import 'support/spec_node.dart';

const _animateTo = MethodSpec(
  args: {
    'offset': Prop(PropType.number, required: true),
    'duration': Prop(PropType.duration),
    'curve': Prop(PropType.curve),
  },
);

const _list = ComponentSpec(
  'listView',
  props: {'padding': Prop(PropType.insets)},
  slots: {'separator'},
  listSlots: {'header'},
  children: ChildPolicy.many,
  methods: {'animateTo': _animateTo, 'jumpTo': MethodSpec()},
);

const _button = ComponentSpec(
  'filledButton',
  props: {'autofocus': Prop(PropType.boolean)},
  variants: {
    'icon': {
      'autofocus': Prop(PropType.boolean),
      'iconAlignment': Prop(PropType.oneOf(['start', 'end'])),
    },
  },
  slots: {'icon', 'label'},
  children: ChildPolicy.one,
);

const _text = ComponentSpec(
  'text',
  props: {
    'data': Prop(PropType.string),
    'style': Prop(PropType.textStyle),
  },
);

const _icon = ComponentSpec('icon', props: {'icon': Prop(PropType.icon)});

const _row = ComponentSpec('row', children: ChildPolicy.many);

const _expanded = ComponentSpec(
  'expanded',
  children: ChildPolicy.one,
  parent: {'row', 'column'},
);

const _group = ComponentSpec('radioGroup', children: ChildPolicy.one);

const _radio = ComponentSpec('radio', ancestor: {'radioGroup'});

const _tabBar = ComponentSpec(
  'tabBar',
  children: ChildPolicy.many,
  childTypes: {'tab'},
);

const _tab = ComponentSpec('tab');

const _dismissible = ComponentSpec(
  'dismissible',
  events: {'confirmDismiss', 'dismissed'},
  answers: {'confirmDismiss'},
);

const _image = ComponentSpec(
  'image',
  slots: {'error'},
  locals: {
    'error': {'error', 'stackTrace'},
  },
);

const _show = ActionSpec(
  'shop.show',
  args: {
    'child': Prop(PropType.node, required: true),
    'title': Prop(PropType.string),
  },
);

final _catalog = TramaCatalog.merge([
  coreCatalog,
  TramaCatalog(
    components: const [
      _list,
      _button,
      _text,
      _icon,
      _row,
      _expanded,
      _group,
      _radio,
      _tabBar,
      _tab,
      _image,
      _dismissible,
    ],
    actions: const [_show],
  ),
]);

List<String> _codes(Map<String, Object?> root, {Map<String, Object?>? extra}) {
  final document = TramaDocument.parse({'sdui': 1, 'root': root, ...?extra});
  return [for (final issue in tramaValidate(document, _catalog)) issue.code];
}

void main() {
  group('PropType of value', () {
    test(
      'each type accepts the JSON shape of section 1.4 and refuses the rest',
      () {
        final cases = <PropType, (List<Object?>, List<Object?>)>{
          PropType.alignment: (
            [
              'center',
              'topStart',
              'bottomRight',
              <Object?>[0.5, -1],
            ],
            [
              'middle',
              <Object?>[2, 0],
              3,
            ],
          ),
          PropType.duration: ([0, 300, 300.0], [-1, 1.5, '300']),
          PropType.curve: (['easeOut', 'fastOutSlowIn'], ['fast', 1]),
          PropType.textStyle: (
            [
              'titleMedium',
              {'fontSize': 14, 'fontWeight': 'bold', 'color': '@primary'},
              {'theme': 'bodyLarge', 'fontWeight': 600},
            ],
            [
              'huge',
              {'fontSize': 'big'},
              {'size': 14},
            ],
          ),
          PropType.boxDecoration: (
            [
              {
                'color': '#FFFFFF',
                'borderRadius': 12,
                'border': {'color': '#000000', 'width': 1},
                'boxShadow': [
                  {
                    'color': '#33000000',
                    'blurRadius': 4,
                    'offset': [0, 2],
                  },
                ],
                'gradient': {
                  'type': 'linear',
                  'colors': ['#FF0000', '#0000FF'],
                },
                'shape': 'rectangle',
              },
              {
                'border': {
                  'bottom': {'color': '#000000'},
                },
              },
            ],
            [
              {'radius': 12},
              {'shape': 'oval'},
              'red',
            ],
          ),
          PropType.shape: (
            [
              {'type': 'stadium'},
              {'type': 'roundedRectangle', 'borderRadius': 8, 'side': 1},
            ],
            [
              {'borderRadius': 8},
              {'type': 'blob'},
            ],
          ),
          PropType.borderRadius: (
            [
              8,
              {'topLeft': 8, 'bottomEnd': 4},
            ],
            [
              -1,
              {'top': 8},
            ],
          ),
          PropType.constraints: (
            [
              {'minWidth': 10, 'maxHeight': 100},
            ],
            [
              {'width': 10},
            ],
          ),
          PropType.offset: (
            [
              <Object?>[1, 2],
            ],
            [
              <Object?>[1],
              'x',
            ],
          ),
          PropType.size: (
            [
              <Object?>[10, 20],
            ],
            [
              <Object?>[10, 20, 30],
            ],
          ),
          PropType.icon: (
            [
              {'codePoint': 0xe5d5, 'fontFamily': 'MaterialIcons'},
              {
                'codePoint': 0xe092,
                'fontFamily': 'MaterialIcons',
                'matchTextDirection': true,
              },
              {'codePoint': 1, 'fontFamily': 'Brand', 'fontPackage': 'brand'},
            ],
            [
              'refresh',
              3,
              {'codePoint': -1},
              {'fontFamily': 'MaterialIcons'},
              {'codePoint': 1, 'name': 'add'},
            ],
          ),
          PropType.image: (['https://cdn.example.com/a.png'], [3]),
          PropType.dateTime: (
            ['2020-01-01', '2020-01-01T08:30:00Z'],
            ['01/01/2020', '2020-13-45x'],
          ),
          PropType.timeOfDay: (['08:30', '23:59'], ['24:00', '8:30']),
          PropType.locale: (['pt-BR', 'en'], ['pt BR', '']),
          PropType.buttonStyle: (
            [
              {
                'backgroundColor': {
                  'default': '@primary',
                  'disabled': '#9E9E9E',
                },
                'padding': [16, 8],
                'shape': {'type': 'stadium'},
              },
            ],
            [
              {'color': '@primary'},
              {
                'backgroundColor': {'pressed': 'red'},
              },
            ],
          ),
          PropType.inputDecoration: (
            [
              {
                'labelText': 'E-mail',
                'filled': true,
                'border': <String, Object?>{'type': 'outline'},
              },
            ],
            [
              {'label': 'E-mail'},
            ],
          ),
          const PropType.states(PropType.color): (
            [
              '#FF0000',
              {'default': '@primary', 'hovered': '#00FF00'},
            ],
            [
              {'default': 'red'},
            ],
          ),
          PropType.fontWeight: (['w600', 'bold', 700], ['heavy', 650, 1000]),
          PropType.matrix4: (
            [
              <Object?>[1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1],
            ],
            [
              <Object?>[1, 0, 0, 1],
              'identity',
            ],
          ),
          PropType.rect: (
            [
              <Object?>[0, 0, 10, 20],
            ],
            [
              <Object?>[0, 0, 10],
              {'left': 0},
            ],
          ),
          PropType.relativeRect: (
            [
              <Object?>[8, 8, 8, 8],
            ],
            [
              <Object?>[8, 'x', 8, 8],
            ],
          ),
          PropType.scrollPhysics: (
            ['bouncing', 'neverScrollable'],
            ['bouncy', 1],
          ),
          PropType.scrollCacheExtent: (
            [
              250,
              {'pixels': 250},
              {'viewport': 1.5},
            ],
            [
              -1,
              {'screens': 2},
              {'pixels': 1, 'viewport': 1},
            ],
          ),
          PropType.strutStyle: (
            [
              {'fontSize': 14, 'height': 1.2, 'forceStrutHeight': true},
            ],
            [
              {'size': 14},
            ],
          ),
          PropType.textHeightBehavior: (
            [
              {
                'applyHeightToFirstAscent': false,
                'leadingDistribution': 'even',
              },
            ],
            [
              {'leadingDistribution': 'odd'},
            ],
          ),
          PropType.shadows: (
            [
              [
                {
                  'color': '#33000000',
                  'offset': [1, 1],
                  'blurRadius': 2,
                },
              ],
            ],
            [
              [
                {'spreadRadius': 1},
              ],
              {'color': '#000000'},
            ],
          ),
          PropType.bytes: (['iVBORw0KGgo=', ''], ['not base64', 'abc']),
          PropType.gridDelegate: (
            [
              {'crossAxisCount': 2, 'mainAxisSpacing': 8},
              {'maxCrossAxisExtent': 180, 'childAspectRatio': 0.75},
            ],
            [
              {'mainAxisSpacing': 8},
              {'crossAxisCount': 2, 'maxCrossAxisExtent': 180},
              {'columns': 2},
            ],
          ),
          PropType.iconTheme: (
            [
              {'color': '#FF0000', 'size': 20, 'opacity': 0.5},
            ],
            [
              {'colour': '#FF0000'},
              {'size': 'big'},
            ],
          ),
          PropType.systemUiOverlayStyle: (
            [
              'light',
              'dark',
              {
                'statusBarColor': '#00000000',
                'statusBarIconBrightness': 'dark',
              },
            ],
            [
              'dim',
              {'statusBarIconBrightness': 'grey'},
            ],
          ),
          PropType.animationStyle: (
            [
              'noAnimation',
              {'duration': 300, 'curve': 'easeOut'},
            ],
            [
              'none',
              {'duration': -1},
              {'speed': 2},
            ],
          ),
          PropType.menuStyle: (
            [
              {
                'backgroundColor': '#FFFFFF',
                'elevation': {'default': 2, 'hovered': 4},
                'visualDensity': 'compact',
              },
            ],
            [
              {'colour': '#FFFFFF'},
              {'visualDensity': 'tiny'},
            ],
          ),
          PropType.chipAnimationStyle: (
            [
              {
                'enableAnimation': 'noAnimation',
                'selectAnimation': {'duration': 100},
              },
            ],
            [
              {'enableAnimation': 'none'},
              {'speed': 2},
            ],
          ),
          PropType.textInputFormatters: (
            [
              [
                {'type': 'digitsOnly'},
                {'type': 'lengthLimit', 'maxLength': 11},
              ],
              [
                {'type': 'allow', 'pattern': '[0-9.]'},
                {'type': 'deny', 'pattern': r'\s', 'replacementString': ''},
                {'type': 'singleLineFormatter'},
              ],
            ],
            [
              [
                {'type': 'mask'},
              ],
              [
                {'type': 'allow', 'pattern': '['},
              ],
              [
                {'type': 'lengthLimit', 'maxLength': 'ten'},
              ],
              {'type': 'digitsOnly'},
            ],
          ),
          PropType.node: (
            [
              {'type': 'text'},
              {'use': 'card'},
            ],
            [
              {'data': 'x'},
              'text',
            ],
          ),
        };
        cases.forEach((type, value) {
          final (good, bad) = value;
          for (final json in good) {
            expect(type.accepts(json), isTrue, reason: '$type accepts $json');
          }
          for (final json in bad) {
            expect(type.accepts(json), isFalse, reason: '$type refuses $json');
          }
          expect(type.accepts(null), isTrue);
        });
      },
    );

    test('toJson and fromJson round-trip, including states', () {
      for (final type in PropType.named.values) {
        expect(PropType.fromJson(type.toJson()), same(type));
      }
      const states = PropType.states(PropType.number);
      expect(states.toJson(), {'states': 'number'});
      final read = PropType.fromJson(states.toJson());
      expect(read, isA<StatesType>());
      expect((read! as StatesType).value, same(PropType.number));
      expect(PropType.fromJson({'states': 'nothing'}), isNull);
    });
  });

  group('reader', () {
    test('variant, list slot and derived ids', () {
      final document = TramaDocument.parse({
        'sdui': 1,
        'root': {
          'type': 'filledButton',
          'variant': 'icon',
          'slots': {
            'icon': {
              'type': 'icon',
              'icon': {'codePoint': 58837, 'fontFamily': 'MaterialIcons'},
            },
          },
        },
        'templates': {
          'bar': {
            'type': 'listView',
            'slots': {
              'header': [
                {'type': 'text', 'data': 'a'},
                {
                  'type': 'text',
                  'for': 'items',
                  'data': {r'$': 'item'},
                },
              ],
            },
          },
        },
      });
      expect(document.root.variant, 'icon');
      expect(document.root.props, isEmpty);
      final header = document.templates['bar']!.listSlots['header']!;
      expect(header, hasLength(2));
      expect(header[0].id, '@template.bar:header/0');
      expect(header[1].location, 'templates.bar.slots.header[1]');
      expect(header[1].repeat, isNotNull);
      final visited = <String>[];
      document.visitNodes((node) => visited.add(node.id));
      expect(visited, contains('@template.bar:header/1'));
    });

    test('variant must be text and does not go with use', () {
      expect(
        () => TramaDocument.parse({
          'sdui': 1,
          'root': {'type': 'text', 'variant': 3},
        }),
        throwsA(isA<TramaFormatException>()),
      );
      expect(
        () => TramaDocument.parse({
          'sdui': 1,
          'root': {'use': 'x', 'variant': 'a'},
          'templates': {
            'x': {'type': 'text'},
          },
        }),
        throwsA(isA<TramaFormatException>()),
      );
    });

    test(
      'a step with target becomes a MethodStep; the others keep the raw JSON',
      () {
        final document = TramaDocument.parse({
          'sdui': 1,
          'root': {'type': 'listView', 'id': 'orders'},
          'actions': {
            'top': [
              {
                'do': 'animateTo',
                'target': 'orders',
                'offset': 0,
                'duration': 300,
              },
              {
                'do': 'shop.show',
                'child': {
                  'type': 'text',
                  'data': {r'$': 'name'},
                },
              },
            ],
          },
        });
        final [method, call] = document.actions['top']!;
        expect(method, isA<MethodStep>());
        method as MethodStep;
        expect(method.target, 'orders');
        expect(method.name, 'animateTo');
        expect(method.args.keys, ['offset', 'duration']);
        call as CallStep;
        expect(call.rawArgs['child'], {
          'type': 'text',
          'data': {r'$': 'name'},
        });
        expect(
          () => TramaDocument.parse({
            'sdui': 1,
            'root': {'type': 'text'},
            'actions': {
              'a': [
                {'do': 'jumpTo', 'target': 3},
              ],
            },
          }),
          throwsA(isA<TramaFormatException>()),
        );
      },
    );

    test('DocumentCodec.node reads a loose node', () {
      final node = DocumentCodec.node({
        'type': 'row',
        'children': [
          {'type': 'text'},
        ],
      }, 'actions.a[0].child');
      expect(node.type, 'row');
      expect(node.id, '@actions.a[0].child');
      expect(node.children.single.location, 'actions.a[0].child.children[0]');
    });
  });

  group('validation', () {
    test('unknown variant and a prop of another constructor', () {
      expect(
        _codes({'type': 'filledButton', 'variant': 'tonal'}),
        ['unknown-variant'],
      );
      expect(
        _codes({'type': 'filledButton', 'iconAlignment': 'end'}),
        ['variant-prop'],
      );
      expect(
        _codes({
          'type': 'filledButton',
          'variant': 'icon',
          'iconAlignment': 'end',
        }),
        isEmpty,
      );
      expect(_codes({'type': 'text', 'variant': 'rich'}), ['unknown-variant']);
    });

    test('slot shape: a list in a simple slot and a node in a list slot', () {
      expect(
        _codes({
          'type': 'listView',
          'slots': {
            'header': {'type': 'text'},
            'separator': [
              {'type': 'text'},
            ],
          },
        }),
        ['slot-shape', 'slot-shape'],
      );
    });

    test('childTypes, parent e ancestor', () {
      expect(
        _codes({
          'type': 'tabBar',
          'children': [
            {'type': 'tab'},
            {'type': 'text'},
          ],
        }),
        ['child-type'],
      );
      expect(
        _codes({
          'type': 'listView',
          'children': [
            {
              'type': 'expanded',
              'children': [
                {'type': 'text'},
              ],
            },
          ],
        }),
        ['parent'],
      );
      expect(
        _codes({
          'type': 'row',
          'children': [
            {
              'type': 'expanded',
              'children': [
                {'type': 'radio'},
              ],
            },
          ],
        }),
        ['ancestor'],
      );
      expect(
        _codes({
          'type': 'radioGroup',
          'children': [
            {
              'type': 'row',
              'children': [
                {
                  'type': 'expanded',
                  'children': [
                    {'type': 'radio'},
                  ],
                },
              ],
            },
          ],
        }),
        isEmpty,
      );
    });

    test('ancestor is not checked inside templates', () {
      expect(
        _codes(
          {'use': 'r'},
          extra: {
            'templates': {
              'r': {'type': 'radio'},
            },
          },
        ),
        isEmpty,
      );
    });

    test('builder locals apply only in the slot that declares them', () {
      expect(
        _codes({
          'type': 'image',
          'slots': {
            'error': {
              'type': 'text',
              'data': {r'$': r"'${error} ${stackTrace}'"},
            },
          },
        }),
        isEmpty,
      );
      expect(
        _codes({
          'type': 'text',
          'data': {r'$': 'error'},
        }),
        ['unknown-identifier'],
      );
    });

    test('an icon is its code point, not a name', () {
      expect(
        _codes({
          'type': 'icon',
          'icon': {'codePoint': 58837, 'fontFamily': 'MaterialIcons'},
        }),
        isEmpty,
      );
      expect(_codes({'type': 'icon', 'icon': 'refresh'}), ['prop-type']);
    });

    test('return only in events that answer (answers)', () {
      List<String> on(String event) => _codes({
        'type': 'dismissible',
        'on': {
          event: [
            {'do': 'return', 'value': true},
          ],
        },
      });
      expect(on('confirmDismiss'), isEmpty);
      expect(on('dismissed'), ['return-outside-action']);
    });

    test('node methods: target, method and arguments', () {
      List<String> method(Map<String, Object?> step) => _codes(
        {'type': 'listView', 'id': 'orders'},
        extra: {
          'actions': {
            'a': [step],
          },
        },
      );
      expect(method({'do': 'jumpTo', 'target': 'orders'}), isEmpty);
      expect(method({'do': 'jumpTo', 'target': 'other'}), ['target-unknown']);
      expect(method({'do': 'scrollTo', 'target': 'orders'}), [
        'method-unknown',
      ]);
      expect(method({'do': 'animateTo', 'target': 'orders'}), ['missing-arg']);
      expect(
        method({
          'do': 'animateTo',
          'target': 'orders',
          'offset': 'top',
          'curve': 'wobble',
        }),
        ['arg-type', 'arg-type'],
      );
    });

    test('an argument of type node is validated as a node, in the scope of the step', () {
      List<String> show(Object? child) => _codes(
        {'type': 'text'},
        extra: {
          'state': {'name': 'Ana'},
          'actions': {
            'a': [
              {'do': 'shop.show', 'child': child},
            ],
          },
        },
      );
      expect(
        show({
          'type': 'text',
          'data': {r'$': 'name'},
        }),
        isEmpty,
      );
      expect(show({'type': 'nothing'}), ['unknown-component']);
      expect(
        show({
          'type': 'text',
          'data': {r'$': 'nobody'},
        }),
        ['unknown-identifier'],
      );
      expect(show({'kind': 'text'}), ['node-arg']);
    });
  });

  group('execution', () {
    test('MethodStep calls the method the node exposes', () async {
      final screen = TestScreen({
        'state': {'got': null},
        'actions': {
          'top': [
            {
              'do': 'animateTo',
              'target': 'orders',
              'offset': {r'$': '10 * 2'},
              'as': 'r',
            },
            {
              'do': 'set',
              'path': 'got',
              'value': {r'$': 'r'},
            },
          ],
          'missing': [
            {
              'do': 'jumpTo',
              'target': 'nobody',
              'onError': [
                {
                  'do': 'set',
                  'path': 'got',
                  'value': {r'$': 'error.type'},
                },
              ],
            },
          ],
        },
      });
      final calls = <Map<String, Object?>>[];
      final exposed = screen.session.exposeMethods('orders', {
        'animateTo': (args) {
          calls.add(args);
          return 'done';
        },
      });
      await screen.run('top');
      expect(calls, [
        {'offset': 20},
      ]);
      expect(screen.read('got'), 'done');
      await screen.run('missing');
      expect(screen.read('got'), 'target-unknown');

      exposed.remove();
      await screen.run('top');
      expect(screen.errors.single.message, contains('not on screen'));
    });

    test(
      'a method the node does not expose and a repeated node fail',
      () async {
        final screen = TestScreen({
          'state': {'got': null},
          'actions': {
            'a': [
              {
                'do': 'jumpTo',
                'target': 'orders',
                'onError': [
                  {
                    'do': 'set',
                    'path': 'got',
                    'value': {r'$': 'error.type'},
                  },
                ],
              },
            ],
          },
        });
        screen.session.exposeMethods('orders', {'animateTo': (_) => null});
        await screen.run('a');
        expect(screen.read('got'), 'method-unknown');
        screen.session.exposeMethods('orders', {'jumpTo': (_) => null});
        await screen.run('a');
        expect(screen.read('got'), 'target-unknown');
      },
    );

    test(
      'a node argument arrives as a NodeArgument, without evaluating',
      () async {
        NodeArgument? got;
        final screen = TestScreen(
          {
            'state': {'name': 'Ana'},
            'actions': {
              'a': [
                {
                  'do': 'shop.show',
                  'title': {r'$': 'name'},
                  'child': {
                    'type': 'text',
                    'data': {r'$': 'name'},
                  },
                },
              ],
            },
          },
          setup: (registry) => registry.action(
            ActionDefinition(_show, (call) {
              got = call.node('child');
              expect(call.string('title'), 'Ana');
              return null;
            }),
          ),
        );
        await screen.run('a');
        expect(screen.errors, isEmpty);
        expect(got!.node.type, 'text');
        expect(got!.node.props['data'], isA<TramaExprValue>());
        expect(got!.scope, isA<Scope>());
      },
    );
  });

  group('DSL', () {
    test('variant, list slot, BuilderTemplate and BuilderChild', () {
      final screen = InlineScreen(
        id: 'ns/base',
        build: () => SpecNode(
          _list,
          listSlots: {
            'header': [
              const SpecNode(_text, props: {'data': 'a'}),
              SpecNode(
                _button,
                variant: 'icon',
                props: const {'iconAlignment': 'end'},
                slots: {
                  'icon': SpecNode(
                    _image,
                    templates: {
                      'error': (
                        ['error', 'stackTrace'],
                        (dsl.Expr<Object?> error, dsl.Expr<Object?> stack) =>
                            SpecNode(
                              _row,
                              children: [
                                SpecNode(_text, props: {'data': error}),
                                const dsl.BuilderChild(),
                              ],
                            ),
                      ),
                    },
                  ),
                },
              ),
            ],
          },
        ),
      );
      final json = screen.toJson();
      expect(json['root'], {
        'type': 'listView',
        'slots': {
          'header': [
            {'type': 'text', 'data': 'a'},
            {
              'type': 'filledButton',
              'variant': 'icon',
              'iconAlignment': 'end',
              'slots': {
                'icon': {
                  'type': 'image',
                  'slots': {
                    'error': {
                      'type': 'row',
                      'children': [
                        {
                          'type': 'text',
                          'data': {r'$': 'error'},
                        },
                        {'type': 'builderChild'},
                      ],
                    },
                  },
                },
              },
            },
          ],
        },
      });
      final issues = tramaValidate(TramaDocument.parse(json), _catalog);
      expect(issues, isEmpty);
    });

    test('Return only in events that answer (answers)', () {
      Map<String, Object?> on(String event) => InlineScreen(
        id: 'ns/answers',
        build: () => SpecNode(
          _dismissible,
          on: {event: dsl.Return(const .literal(true))},
        ),
      ).toJson();
      expect((on('confirmDismiss')['root']! as Map)['on'], {
        'confirmDismiss': [
          {'do': 'return', 'value': true},
        ],
      });
      expect(() => on('dismissed'), throwsA(isA<dsl.AuthorException>()));
    });

    test('parent and ancestor fail at generation', () {
      Map<String, Object?> build(dsl.Widget root) =>
          InlineScreen(id: 'ns/x', build: () => root).toJson();
      expect(
        () => build(
          const SpecNode(
            _list,
            children: [
              SpecNode(
                _expanded,
                children: [SpecNode(_text)],
              ),
            ],
          ),
        ),
        throwsA(
          isA<dsl.AuthorException>().having(
            (e) => e.message,
            'message',
            contains('must be a child of "column" or "row"'),
          ),
        ),
      );
      expect(
        () => build(const SpecNode(_row, children: [SpecNode(_radio)])),
        throwsA(
          isA<dsl.AuthorException>().having(
            (e) => e.message,
            'message',
            contains('must be inside "radioGroup"'),
          ),
        ),
      );
      expect(
        () => build(const SpecNode(_tabBar, children: [SpecNode(_text)])),
        throwsA(isA<dsl.AuthorException>()),
      );
    });
  });

  test('JSON Schema: variant, variant props and list slot', () {
    final schema = generateCatalogSchema(_catalog);
    final nodes =
        ((schema[r'$defs']! as Map)['node']! as Map)['oneOf']! as List;
    Map<Object?, Object?> component(String name) =>
        nodes.cast<Map<Object?, Object?>>().firstWhere(
          (node) =>
              ((node['properties'] as Map?)?['type'] as Map?)?['const'] == name,
        );
    final button = component('filledButton')['properties']! as Map;
    expect(button['variant'], {
      'enum': ['icon'],
    });
    expect(button.containsKey('iconAlignment'), isTrue);
    final list = component('listView')['properties']! as Map;
    final slots = (list['slots']! as Map)['properties']! as Map;
    expect((slots['header']! as Map)['type'], 'array');
  });
}
