import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trama_flutter/trama_flutter.dart';
import 'package:trama_core/renderer.dart'
    show ComponentDefinition, RegistryDefinitions;

import 'support/plain_widgets.dart';

const _bar = ComponentSpec('t.bar', listSlots: {'actions'});

const _label = ComponentSpec(
  't.label',
  props: {'data': Prop(PropType.string)},
);

const _variants = ComponentSpec(
  't.variants',
  variants: {'tonal': {}, 'icon': {}},
);

const _image = ComponentSpec(
  't.image',
  slots: {'error'},
  locals: {
    'error': {'message'},
  },
);

const _scroller = ComponentSpec(
  't.scroller',
  methods: {
    'jumpTo': MethodSpec(args: {'offset': Prop(PropType.number)}),
  },
);

const _icon = ComponentSpec('t.icon', props: {'icon': Prop(PropType.icon)});

const _spans = ComponentSpec(
  't.spans',
  children: ChildPolicy.many,
  slots: {'head'},
);

const _span = ComponentSpec(
  't.span',
  props: {'text': Prop(PropType.string)},
  events: {'tap'},
  children: ChildPolicy.many,
  slots: {'icon'},
);

const _confirm = ComponentSpec('t.confirm', events: {'ask'});

const _star = IconData(0xe838, fontFamily: 'MaterialIcons');

final _answers = <Object?>[];

String _flatten(TramaConfig config) =>
    '${config.string('text') ?? ''}'
    '${config.children.map(_flatten).join()}';

final _calls = <Object?>[];
var _controllersCreated = 0;
var _controllersDisposed = 0;

void _widgets(TramaWidgets registry) => registry
  ..use(plainWidgets)
  ..component(
    ComponentDefinition(_bar, (c) => Row(children: c.slotList('actions'))),
  )
  ..component(
    ComponentDefinition(_label, (c) => Text(c.string('data') ?? '')),
  )
  ..component(
    ComponentDefinition(_variants, (c) => Text('variant ${c.variant}')),
  )
  ..component(
    ComponentDefinition(_image, (c) {
      final error = c.template('error');
      return LayoutBuilder(
        builder: (context, constraints) =>
            error?.build({'message': 'boom'}, const Text('the child')) ??
            const Text('no error slot'),
      );
    }),
  )
  ..component(
    ComponentDefinition(_scroller, (c) {
      final controller = c.keep(
        'scroll',
        () {
          _controllersCreated++;
          return ScrollController();
        },
        dispose: (controller) {
          _controllersDisposed++;
          controller.dispose();
        },
      );
      c.expose({
        'jumpTo': (args) {
          _calls.add(args['offset']);
          return controller.hasClients;
        },
      });
      return SizedBox(
        height: 100,
        child: ListView(
          controller: controller,
          children: [for (var i = 0; i < 30; i++) Text('row $i')],
        ),
      );
    }),
  )
  ..component(
    ComponentDefinition(_spans, (c) {
      final head = c.configs('head');
      final spans = c.configs('children');
      return Column(
        children: [
          Text('head ${head.map(_flatten).join()}'),
          Text('all ${spans.map(_flatten).join('|')}'),
          for (final span in spans)
            GestureDetector(
              onTap: span.handler('tap'),
              child: Text('tap ${span.key} ${span.type}'),
            ),
          ?spans.firstOrNull?.slot('icon'),
          Text(
            'icon configs '
            '${spans.firstOrNull?.configs('icon').map((icon) => '${icon.type}:${icon.string('data')}').join() ?? ''}'
            '${spans.firstOrNull?.configs('missing').length ?? ''}',
          ),
        ],
      );
    }),
  )
  ..component(
    ComponentDefinition(_span, (c) => Text('span ${c.string('text')}')),
  )
  ..component(
    ComponentDefinition(
      _confirm,
      (c) => GestureDetector(
        onTap: () async =>
            _answers.add(await c.dispatchForResult('ask', 'left')),
        child: const Text('ask'),
      ),
    ),
  )
  ..component(
    ComponentDefinition(
      _icon,
      (c) => Text(
        'icon ${TramaStyle.icon(c.value('icon'))?.codePoint ?? 'missing'}',
      ),
    ),
  );

Future<TramaController> _pump(
  WidgetTester tester,
  Map<String, Object?> root, {
  Map<String, Object?> state = const {},
  Map<String, Object?> actions = const {},
  List<TramaError>? errors,
}) async {
  final controller = TramaController(
    document: TramaDocument.parse({
      'sdui': 1,
      'state': state,
      'actions': actions,
      'root': root,
    }),
    registry: (TramaWidgets()..use(_widgets)).freeze(),
    onError: errors?.add,
  );
  await tester.pumpWidget(plainApp(home: TramaView(controller: controller)));
  return controller;
}

void main() {
  setUp(() {
    _answers.clear();
    _calls.clear();
    _controllersCreated = 0;
    _controllersDisposed = 0;
  });

  testWidgets('list slot expands for and if of each item', (tester) async {
    final controller = await _pump(
      tester,
      {
        'type': 't.bar',
        'slots': {
          'actions': [
            {'type': 't.label', 'data': 'first'},
            {
              'type': 't.label',
              'for': 'items',
              'data': {r'$': 'item'},
            },
            {'type': 't.label', 'if': 'show', 'data': 'last'},
          ],
        },
      },
      state: {
        'items': ['a', 'b'],
        'show': false,
      },
    );
    expect(find.text('first'), findsOneWidget);
    expect(find.text('a'), findsOneWidget);
    expect(find.text('b'), findsOneWidget);
    expect(find.text('last'), findsNothing);
    controller.write('show', true);
    await tester.pump();
    expect(find.text('last'), findsOneWidget);
  });

  testWidgets('variant reaches the builder', (tester) async {
    await _pump(tester, {'type': 't.variants', 'variant': 'tonal'});
    expect(find.text('variant tonal'), findsOneWidget);
  });

  testWidgets('builder template sees the locals and the builderChild, and '
      'rebuilds with the state', (tester) async {
    final controller = await _pump(
      tester,
      {
        'type': 't.image',
        'slots': {
          'error': {
            'type': 'column',
            'children': [
              {
                'type': 't.label',
                'data': {r'$': r"'${message} ${count}'"},
              },
              {'type': 'builderChild'},
            ],
          },
        },
      },
      state: {'count': 1},
    );
    expect(find.text('boom 1'), findsOneWidget);
    expect(find.text('the child'), findsOneWidget);
    controller.write('count', 2);
    await tester.pump();
    expect(find.text('boom 2'), findsOneWidget);
  });

  testWidgets('missing template is null', (tester) async {
    await _pump(tester, {'type': 't.image'});
    expect(find.text('no error slot'), findsOneWidget);
  });

  testWidgets('builderChild outside a template shows nothing', (
    tester,
  ) async {
    final errors = <TramaError>[];
    await _pump(tester, {
      'type': 'column',
      'children': [
        {'type': 'builderChild'},
      ],
    }, errors: errors);
    expect(errors, isEmpty);
  });

  testWidgets('exposed methods, kept object and disposal on exit', (
    tester,
  ) async {
    final errors = <TramaError>[];
    final controller = await _pump(
      tester,
      {
        'type': 'column',
        'children': [
          {'type': 't.scroller', 'id': 'list', 'if': 'visible'},
          {'type': 't.label', 'data': 'x'},
        ],
      },
      state: {'visible': true, 'result': null},
      actions: {
        'go': [
          {'do': 'jumpTo', 'target': 'list', 'offset': 40, 'as': 'r'},
          {
            'do': 'set',
            'path': 'result',
            'value': {r'$': 'r'},
          },
        ],
      },
      errors: errors,
    );
    await controller.run('go');
    expect(_calls, [40]);
    expect(controller.read('result'), isTrue);

    controller.write('result', null);
    await tester.pump();
    expect(_controllersCreated, 1);

    controller.write('visible', false);
    await tester.pump();
    expect(_controllersDisposed, 1);
    await controller.run('go');
    expect(_calls, [40]);
    expect(errors.single.message, contains('not on screen'));
  });

  testWidgets('icon comes from the registered set', (tester) async {
    await _pump(tester, {
      'type': 'column',
      'children': [
        {
          'type': 't.icon',
          'icon': {'codePoint': _star.codePoint, 'fontFamily': 'MaterialIcons'},
        },
        {'type': 't.icon'},
      ],
    });
    expect(find.text('icon ${_star.codePoint}'), findsOneWidget);
    expect(find.text('icon missing'), findsOneWidget);
  });

  testWidgets('configs reads the nodes as data, with for, events and slots', (
    tester,
  ) async {
    final controller = await _pump(
      tester,
      {
        'type': 't.spans',
        'slots': {
          'head': {'type': 't.span', 'text': 'H'},
        },
        'children': [
          {
            'type': 't.span',
            'id': 'first',
            'text': 'a',
            'on': {
              'tap': [
                {
                  'do': 'set',
                  'path': 'taps',
                  'value': {r'$': 'taps + 1'},
                },
              ],
            },
            'slots': {
              'icon': {'type': 't.label', 'data': 'icon slot'},
            },
            'children': [
              {
                'type': 't.span',
                'for': 'items',
                'text': {r'$': 'item'},
              },
            ],
          },
          {
            'type': 't.span',
            'for': 'items',
            'text': {r'$': "item + '!'"},
            'on': {
              'tap': [
                {
                  'do': 'set',
                  'path': 'last',
                  'value': {r'$': 'item'},
                },
              ],
            },
          },
        ],
      },
      state: {
        'items': ['x', 'y'],
        'taps': 0,
        'last': '',
      },
    );
    expect(find.text('head H'), findsOneWidget);
    expect(find.text('all axy|x!|y!'), findsOneWidget);
    expect(find.text('icon slot'), findsOneWidget);
    expect(find.text('icon configs t.label:icon slot0'), findsOneWidget);
    await tester.tap(find.text('tap first t.span'));
    await tester.pump();
    expect(controller.read('taps'), 1);
    await tester.tap(find.textContaining('tap ').last);
    await tester.pump();
    expect(controller.read('last'), 'y');
    controller.write('items', ['z']);
    await tester.pump();
    expect(find.text('all az|z!'), findsOneWidget);
  });

  testWidgets('dispatchForResult returns the return of the sequence', (
    tester,
  ) async {
    await _pump(tester, {
      'type': 't.confirm',
      'on': {
        'ask': [
          {
            'do': 'return',
            'value': {r'$': "event == 'left'"},
          },
        ],
      },
    });
    await tester.tap(find.text('ask'));
    await tester.pump();
    expect(_answers, [true]);
  });
}
