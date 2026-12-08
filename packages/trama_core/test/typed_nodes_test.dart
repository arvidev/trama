import 'package:test/test.dart';
import 'package:trama_core/export.dart' show generateCatalogSchema;
import 'package:trama_core/renderer.dart' as rt;
import 'package:trama_core/widgets.dart';

import 'support/inline_screen.dart';
import 'support/spec_node.dart';

/// A component written as a class, with one field of each kind.
final class Badge extends TramaWidget {
  const Badge(
    this.label, {
    super.key,
    this.count,
    this.color,
    this.align,
    this.onTap,
    this.leading,
    this.children = const [],
    this.bind,
    this.errorBuilder,
    this.validator,
  }) : _variant = null,
       icon = null;

  const Badge.icon(
    this.label, {
    super.key,
    this.icon,
    this.onTap,
    this.color,
  }) : count = null,
       align = null,
       leading = null,
       children = const [],
       bind = null,
       errorBuilder = null,
       validator = null,
       _variant = 'icon';

  factory Badge.fromJson(NodeReader r) {
    final variant = r.variant(const {'icon'});
    if (variant == 'icon') {
      return Badge.icon(
        r.requireText('label'),
        icon: r.slot('icon'),
        onTap: r.event('tap'),
        color: r.color('color'),
      );
    }
    return Badge(
      r.requireText('label'),
      count: r.integer('count'),
      color: r.color('color'),
      align: r.mainAxisAlignment('align'),
      onTap: r.event('tap'),
      leading: r.slot('leading'),
      children: r.children(),
      bind: r.bind<String?>(PropType.string),
      errorBuilder: r.template('error', _errorLocals),
      validator: r.lambda('validator', PropType.any, _valueLocals),
    );
  }

  static const _errorLocals = ['errorText'];
  static const _valueLocals = ['value'];

  final String? _variant;
  final String label;
  final Value<int>? count;
  final Color? color;
  final MainAxisAlignment? align;
  final Action? onTap;
  final Widget? leading;
  final Widget? icon;
  final List<Widget> children;
  final Ref<String?>? bind;
  final Widget Function(BuildContext context, Expr<Object?> errorText)?
  errorBuilder;
  final Object? Function(Expr<Object?> value)? validator;

  @override
  String get type => 'test.badge';

  @override
  int get version => 2;

  @override
  Set<String>? get parent => const {'column', 'test.badge'};

  @override
  void encode(NodeWriter w) => w
    ..variant(_variant)
    ..text('label', label)
    ..value('count', count)
    ..value('color', color)
    ..value('align', align)
    ..bind(bind)
    ..event('tap', onTap)
    ..slot('leading', leading)
    ..slot('icon', icon)
    ..template('error', errorBuilder, _errorLocals)
    ..lambda('validator', validator, _valueLocals)
    ..children(children);
}

/// A component whose children are a template of a single child, as
/// `LayoutBuilder.builder`.
final class Measured extends TramaWidget {
  const Measured({super.key, this.builder});

  factory Measured.fromJson(NodeReader r) =>
      Measured(builder: r.template('children', _locals, single: true));

  static const _locals = ['constraints'];

  final Widget Function(BuildContext context, Expr<Object?> constraints)?
  builder;

  @override
  String get type => 'test.measured';

  @override
  void encode(NodeWriter w) => w.template('children', builder, _locals);
}

/// A [Measured] that also reads plain children: the list wins.
final class MeasuredList extends TramaWidget {
  const MeasuredList({super.key, this.builder, this.children = const []});

  factory MeasuredList.fromJson(NodeReader r) => MeasuredList(
    builder: r.template('children', Measured._locals, single: true),
    children: r.children(),
  );

  final Widget Function(BuildContext context, Expr<Object?> constraints)?
  builder;
  final List<Widget> children;

  @override
  String get type => 'test.measuredList';

  @override
  void encode(NodeWriter w) => w
    ..template('children', builder, Measured._locals)
    ..children(children);
}

final class ShowToast extends TramaAction {
  ShowToast({required this.message, this.seconds, this.detail});

  factory ShowToast.fromJson(ArgsReader r) => ShowToast(
    message: r.requireText('message'),
    seconds: r.config.integer('seconds'),
    detail: r.node('detail'),
  );

  final String message;
  final int? seconds;
  final Widget? detail;

  @override
  String get name => 'test.toast';

  @override
  bool get sensitive => true;

  @override
  void encode(ArgsWriter w) => w
    ..text('message', message)
    ..config('seconds', seconds)
    ..node('detail', detail);
}

final class _ToastHandler extends rt.TramaActionHandler<ShowToast> {
  _ToastHandler(this.shown);

  final List<String> shown;

  @override
  Object? handle(ShowToast action, rt.ActionCall call) {
    shown.add('${action.message} ${action.seconds}');
    return 'ok';
  }
}

final _name = state('name', 'Ana');
final _items = state<List<Object?>>('items', ['a', 'b']);

void main() {
  group('specOf', () {
    final spec = specOf(Badge.fromJson);

    test('derives the contract from fromJson', () {
      expect(spec.name, 'test.badge');
      expect(spec.version, 2);
      expect(spec.props.keys, [
        'label',
        'count',
        'color',
        'align',
        'validator',
      ]);
      expect(spec.props['label']!.required, isTrue);
      expect(spec.props['count']!.type, PropType.integer);
      expect(spec.props['color']!.type, PropType.color);
      expect(
        (spec.props['align']!.type as OneOfType).values,
        MainAxisAlignment.names,
      );
      expect(spec.variants.keys, ['icon']);
      expect(spec.variants['icon']!.keys, ['label', 'color']);
      expect(spec.events, {'tap'});
      expect(spec.slots, {'leading', 'error', 'icon'});
      expect(spec.locals, {
        'error': {'errorText'},
        'validator': {'value'},
      });
      expect(spec.children, ChildPolicy.many);
      expect(spec.bind, PropType.string);
      expect(spec.parent, {'column', 'test.badge'});
    });

    test('a single-child template keeps ChildPolicy.one', () {
      final measured = specOf(Measured.fromJson);
      expect(measured.children, ChildPolicy.one);
      expect(measured.locals, {
        'children': {'constraints'},
      });
      expect(specOf(MeasuredList.fromJson).children, ChildPolicy.many);
      final schema = generateCatalogSchema(
        TramaCatalog(components: [measured]),
      );
      final nodes =
          ((schema[r'$defs']! as Map)['node']! as Map)['oneOf']! as List;
      final node = nodes.cast<Map<String, Object?>>().firstWhere(
        (n) =>
            ((n['properties']! as Map)['type'] as Map?)?['const'] ==
            'test.measured',
      );
      expect(((node['properties']! as Map)['children']! as Map)['maxItems'], 1);
    });

    test('is cached by the decoder', () {
      expect(specOf(Badge.fromJson), same(spec));
    });

    test('feeds a catalog', () {
      final catalog = TramaCatalog(
        components: [specOf(Badge.fromJson)],
        actions: [actionSpecOf(ShowToast.fromJson)],
      );
      expect(catalog.components['test.badge'], same(spec));
      final action = catalog.actions['test.toast']!;
      expect(action.args.keys, ['message', 'seconds', 'detail']);
      expect(action.args['detail']!.type, PropType.node);
      expect(action.sensitive, isTrue);
    });
  });

  group('encode', () {
    test('writes the node as the generated classes did', () {
      expect(const Badge('Hi').toJson(), {
        'type': 'test.badge',
        'label': 'Hi',
      });
      expect(
        const Badge(
          'Hi',
          key: Key('b'),
          count: .literal(2),
          color: Color(0xFF2196F3),
          align: .center,
        ).toJson(),
        {
          'type': 'test.badge',
          'id': 'b',
          'label': 'Hi',
          'count': 2,
          'color': '#2196F3',
          'align': 'center',
        },
      );
      expect(const Badge.icon('Hi', icon: Badge('x')).toJson(), {
        'type': 'test.badge',
        'variant': 'icon',
        'label': 'Hi',
        'slots': {
          'icon': {'type': 'test.badge', 'label': 'x'},
        },
      });
    });

    test('writes expressions, events, bind, templates and lambdas', () {
      final root = InlineScreen(
        id: 'test/badge',
        build: () => Badge(
          'Hi $_name',
          bind: _name,
          onTap: _name.set(const .literal('Bia')),
          errorBuilder: (context, error) => Badge(error.asText),
          validator: (value) => value.eq(const .literal('')).not(),
          children: [
            ForEach(_items, (item) => Badge(item.asText), key: (item) => item),
          ],
        ),
      ).toJson()['root'];
      expect(root, {
        'type': 'test.badge',
        'bind': 'name',
        'label': {r'$': r"'Hi ${name}'"},
        'validator': {r'$': "!(value == '')"},
        'on': {
          'tap': [
            {'do': 'set', 'path': 'name', 'value': 'Bia'},
          ],
        },
        'slots': {
          'error': {
            'type': 'test.badge',
            'label': {r'$': 'errorText'},
          },
        },
        'children': [
          {
            'type': 'test.badge',
            'for': {'each': 'items', 'as': '_1', 'index': '_2', 'key': '_1'},
            'label': {r'$': '_1'},
          },
        ],
      });
    });

    test('checks the parent of the widget', () {
      expect(
        () => InlineScreen(
          id: 'test/badge',
          build: () => const SpecNode(
            ComponentSpec('test.box', children: ChildPolicy.many),
            children: [Badge('y')],
          ),
        ).toJson(),
        throwsA(isA<AuthorException>()),
      );
    });

    test('writes typed actions', () {
      final root = InlineScreen(
        id: 'test/badge',
        build: () => Badge(
          'x',
          onTap: ShowToast(
            message: 'Hi $_name',
            seconds: 3,
            detail: const Badge('d'),
          ).onErrorDo(_name.set(const .literal(''))),
        ),
      ).toJson()['root'];
      expect((root! as Map)['on'], {
        'tap': [
          {
            'do': 'test.toast',
            'message': {r'$': r"'Hi ${name}'"},
            'seconds': 3,
            'detail': {'type': 'test.badge', 'label': 'd'},
            'onError': [
              {'do': 'set', 'path': 'name', 'value': ''},
            ],
          },
        ],
      });
    });
  });

  group('decode', () {
    rt.TramaNode node(Map<String, Object?> json) =>
        rt.DocumentCodec.node(json, 'root');

    test('reads constants, expressions, children and handles', () {
      final badge = rt.decodeNode(
        Badge.fromJson,
        node({
          'type': 'test.badge',
          'label': 'Hi',
          'count': {r'$': 'n + 1'},
          'color': '#FF0000',
          'bind': 'name',
          'on': {
            'tap': [
              {'do': 'set', 'path': 'n', 'value': 1},
            ],
          },
          'validator': {r'$': 'value != null'},
          'slots': {
            'leading': {'type': 'test.badge', 'label': 'l'},
            'error': {'type': 'test.badge', 'label': 'e'},
          },
          'children': [
            {'type': 'test.badge', 'label': 'a'},
            {'type': 'test.badge', 'label': 'b'},
          ],
        }),
      );
      expect(badge.label, 'Hi');
      expect(() => badge.count!.value, throwsStateError);
      expect(rt.compiledPropOf(badge.count)!.type, PropType.integer);
      expect(rt.compiledPropOf(badge.color)!.value, isA<rt.TramaConstant>());
      expect(badge.align, isNull);
      expect(badge.onTap, isA<rt.NodeEvent>());
      expect((badge.onTap! as rt.NodeEvent).name, 'tap');
      expect((badge.leading! as rt.NodeRef).slot, 'leading');
      expect(badge.children, isA<rt.NodeRefList>());
      expect(badge.children, hasLength(2));
      expect(rt.compiledBindOf(badge.bind)!.source, 'name');
      final template = rt.templateOf(badge.errorBuilder);
      expect(template!.slot, 'error');
      expect(template.locals, ['errorText']);
      expect(rt.lambdaPropOf(badge.validator)!.locals, ['value']);
    });

    test('reads the variant', () {
      final badge = rt.decodeNode(
        Badge.fromJson,
        node({
          'type': 'test.badge',
          'variant': 'icon',
          'label': 'x',
          'slots': {
            'icon': {'type': 'test.badge', 'label': 'i'},
          },
        }),
      );
      expect(badge.icon, isA<rt.NodeRef>());
      expect(badge.children, isEmpty);
    });

    test('a missing required prop reads as empty', () {
      final badge = rt.decodeNode(
        Badge.fromJson,
        node({'type': 'test.badge'}),
      );
      expect(badge.label, '');
    });

    test('a decoded node cannot be written back', () {
      final badge = rt.decodeNode(
        Badge.fromJson,
        node({
          'type': 'test.badge',
          'label': 'x',
          'children': [
            {'type': 'test.badge', 'label': 'a'},
          ],
        }),
      );
      expect(badge.toJson, throwsA(isA<AuthorException>()));
    });

    test('round trip: what encode writes validates against the spec', () {
      final json = InlineScreen(
        id: 'test/badge',
        build: () => Badge(
          'Hi $_name',
          count: const .literal(1),
          align: .end,
          children: const [Badge.icon('x', icon: Badge('y'))],
        ),
      ).toJson();
      final issues = rt.tramaValidate(
        rt.TramaDocument.parse(json),
        TramaCatalog(components: [specOf(Badge.fromJson)]),
      );
      expect(issues, isEmpty);
    });
  });

  group('actions', () {
    test('registry.handler pairs the action and its handler', () async {
      final shown = <String>[];
      final snapshot =
          (rt.TramaRegistry<void>()
                ..handler(ShowToast.fromJson, _ToastHandler(shown)))
              .freeze();
      expect(snapshot.catalog.actions['test.toast']!.sensitive, isTrue);
      final session = rt.TramaSession(
        document: rt.TramaDocument.parse({
          'sdui': 1,
          'state': {'n': 2, 'out': null},
          'actions': {
            'go': [
              {
                'do': 'test.toast',
                'message': {r'$': "'n=' + n"},
                'seconds': {r'$': 'n'},
                'as': 'r',
              },
              {
                'do': 'set',
                'path': 'out',
                'value': {r'$': 'r'},
              },
            ],
          },
          'root': {'type': 'box'},
        }),
        actions: snapshot.actions,
      );
      await session.run('go');
      expect(shown, ['n=2 2']);
      expect(session.read('out'), 'ok');
    });
  });
}
