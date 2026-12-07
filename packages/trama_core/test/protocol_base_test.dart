import 'package:test/test.dart';
import 'package:trama_core/export.dart' show generateCatalogSchema;
import 'package:trama_core/renderer.dart';
import 'package:trama_core/widgets.dart' as dsl;

import 'support/screen.dart';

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
    icons: const ['refresh', 'brand.logo'],
  ),
]);

List<String> _codes(Map<String, Object?> root, {Map<String, Object?>? extra}) {
  final document = TramaDocument.parse({'sdui': 1, 'root': root, ...?extra});
  return [for (final issue in tramaValidate(document, _catalog)) issue.code];
}

void main() {
  group('PropType de valor', () {
    test('cada tipo aceita a forma JSON da seção 1.4 e recusa o resto', () {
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
        PropType.icon: (['refresh', 'brand.logo'], ['', 3]),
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
              'backgroundColor': {'default': '@primary', 'disabled': '#9E9E9E'},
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
            {'applyHeightToFirstAscent': false, 'leadingDistribution': 'even'},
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
            {'statusBarColor': '#00000000', 'statusBarIconBrightness': 'dark'},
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
          expect(type.accepts(json), isTrue, reason: '$type aceita $json');
        }
        for (final json in bad) {
          expect(type.accepts(json), isFalse, reason: '$type recusa $json');
        }
        expect(type.accepts(null), isTrue);
      });
    });

    test('toJson e fromJson vão e voltam, inclusive states', () {
      for (final type in PropType.named.values) {
        expect(PropType.fromJson(type.toJson()), same(type));
      }
      const states = PropType.states(PropType.number);
      expect(states.toJson(), {'states': 'number'});
      final read = PropType.fromJson(states.toJson());
      expect(read, isA<StatesType>());
      expect((read! as StatesType).value, same(PropType.number));
      expect(PropType.fromJson({'states': 'nada'}), isNull);
    });
  });

  group('leitor', () {
    test('variant, slot de lista e ids derivados', () {
      final document = TramaDocument.parse({
        'sdui': 1,
        'root': {
          'type': 'filledButton',
          'variant': 'icon',
          'slots': {
            'icon': {'type': 'icon', 'icon': 'refresh'},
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

    test('variant precisa ser texto e não vai com use', () {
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

    test('passo com target vira MethodStep; os outros guardam o JSON cru', () {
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
    });

    test('DocumentCodec.node lê um nó solto', () {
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

  group('validação', () {
    test('variante desconhecida e prop de outro construtor', () {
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

    test('forma do slot: lista em slot simples e nó em slot de lista', () {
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

    test('ancestor não é conferido dentro de templates', () {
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

    test('locais do builder valem só no slot que os declara', () {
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

    test('ícone fora dos conjuntos registrados é aviso', () {
      final document = TramaDocument.parse({
        'sdui': 1,
        'root': {'type': 'icon', 'icon': 'cart'},
      });
      final issues = tramaValidate(document, _catalog);
      expect(issues.single.code, 'unknown-icon');
      expect(issues.single.severity, Severity.warning);
      expect(_codes({'type': 'icon', 'icon': 'brand.logo'}), isEmpty);
    });

    test('return só nos eventos que respondem (answers)', () {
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

    test('métodos de nó: alvo, método e argumentos', () {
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

    test('argumento do tipo node é validado como nó, no escopo do passo', () {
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

  group('execução', () {
    test('MethodStep chama o método exposto pelo nó', () async {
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

    test('método que o nó não expõe e nó repetido falham', () async {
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
    });

    test('argumento node chega como NodeArgument, sem avaliar', () async {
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
    });
  });

  group('registro de ícones', () {
    test('conjuntos com e sem prefixo entram no catálogo', () {
      final registry = TramaRegistry<void>()
        ..icons(const IconSet({'refresh': 1, 'add': 2}))
        ..icons(const IconSet({'logo': 3}, prefix: 'brand'));
      final snapshot = registry.freeze();
      expect(snapshot.icons, {'refresh': 1, 'add': 2, 'brand.logo': 3});
      expect(snapshot.catalog.icons, {'refresh', 'add', 'brand.logo'});
    });

    test('nome repetido só com override', () {
      final registry = TramaRegistry<void>()
        ..icons(const IconSet({'refresh': 1}));
      expect(
        () => registry.icons(const IconSet({'refresh': 2})),
        throwsStateError,
      );
      registry.icons(const IconSet({'refresh': 2}), override: true);
      expect(registry.freeze().icons['refresh'], 2);
    });
  });

  group('DSL', () {
    test('variant, slot de lista, BuilderTemplate e BuilderChild', () {
      final screen = dsl.Screen(
        id: 'ns/base',
        build: () => dsl.Node(
          _list,
          listSlots: {
            'header': [
              const dsl.Node(_text, props: {'data': 'a'}),
              dsl.Node(
                _button,
                variant: 'icon',
                props: const {'iconAlignment': 'end'},
                slots: {
                  'icon': dsl.Node(
                    _image,
                    slots: {
                      'error': dsl.BuilderTemplate(
                        ['error', 'stackTrace'],
                        (locals) => dsl.Node(
                          _row,
                          children: [
                            dsl.Node(_text, props: {'data': locals[0]}),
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

    test('Return só nos eventos que respondem (answers)', () {
      Map<String, Object?> on(String event) => dsl.Screen(
        id: 'ns/answers',
        build: () => dsl.Node(
          _dismissible,
          on: {event: dsl.Return(true)},
        ),
      ).toJson();
      expect((on('confirmDismiss')['root']! as Map)['on'], {
        'confirmDismiss': [
          {'do': 'return', 'value': true},
        ],
      });
      expect(() => on('dismissed'), throwsA(isA<dsl.AuthorException>()));
    });

    test('parent e ancestor falham na geração', () {
      Map<String, Object?> build(dsl.Widget root) =>
          dsl.Screen(id: 'ns/x', build: () => root).toJson();
      expect(
        () => build(
          const dsl.Node(
            _list,
            children: [
              dsl.Node(
                _expanded,
                children: [dsl.Node(_text)],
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
        () => build(const dsl.Node(_row, children: [dsl.Node(_radio)])),
        throwsA(
          isA<dsl.AuthorException>().having(
            (e) => e.message,
            'message',
            contains('must be inside "radioGroup"'),
          ),
        ),
      );
      expect(
        () => build(const dsl.Node(_tabBar, children: [dsl.Node(_text)])),
        throwsA(isA<dsl.AuthorException>()),
      );
      expect(
        () => build(const dsl.Node(_button, variant: 'tonal')),
        throwsA(isA<dsl.AuthorException>()),
      );
    });
  });

  test('JSON Schema: variant, props das variantes e slot de lista', () {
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
