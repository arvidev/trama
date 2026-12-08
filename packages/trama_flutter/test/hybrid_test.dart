import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trama_flutter/trama_flutter.dart';
import 'package:trama_core/renderer.dart'
    show ComponentDefinition, RegistryDefinitions;
import 'package:trama_flutter/src/component.dart' show TramaContext;

import 'support/plain_widgets.dart';

Map<String, Object?> _expr(String source) => {r'$': source};

Map<String, Object?> _text(Object? text) => {'type': 'text', 'data': text};

Map<String, Object?> _button(String label, List<Object?> tap) => {
  'type': 'filledButton',
  'on': {'pressed': tap},
  'children': [_text(label)],
};

Map<String, Object?> _column(List<Object?> children) => {
  'type': 'column',
  'children': children,
};

Map<String, Object?> _probe(String name, String path) => {
  'type': 'app.probe',
  'name': name,
  'value': _expr(path),
};

const _probeSpec = ComponentSpec(
  'app.probe',
  props: {
    'name': Prop(PropType.string, required: true),
    'value': Prop(PropType.any),
  },
  methods: {'ping': MethodSpec()},
);

final _builds = <String, int>{};

Widget _buildProbe(TramaContext c) {
  final name = c.string('name')!;
  _builds[name] = (_builds[name] ?? 0) + 1;
  c.expose({'ping': (args) => 'pong ${args['n']} from $name'});
  return Text('$name ${c.value('value')}');
}

Map<String, Object?> _cart(String id, {List<Object?> extra = const []}) => {
  'sdui': 1,
  'id': id,
  'state': {
    'cart': {'count': 0, 'note': '-'},
    'mine': 0,
  },
  'shared': ['cart'],
  'root': _column([
    _probe('$id count', 'cart.count'),
    _probe('$id note', 'cart.note'),
    _button('add $id', [
      {'do': 'set', 'path': 'cart.count', 'value': _expr('cart.count + 1')},
      {'do': 'set', 'path': 'mine', 'value': _expr('mine + 1')},
    ]),
    ...extra,
  ]),
};

final _files = publishScreens('hy', {
  'confirm': {
    'sdui': 1,
    'id': 'hy/confirm',
    'params': {
      'item': {'type': 'string', 'required': true},
    },
    'state': {
      'cart': {'count': 0},
    },
    'shared': ['cart'],
    'root': _column([
      _text(_expr(r"'remove ${params.item}? (${cart.count} in the cart)'")),
      _button('yes', [
        {'do': 'pop', 'result': true},
      ]),
    ]),
  },
  'items': _cart('hy/items'),
  'summary': _cart('hy/summary'),
});

TramaFlutter _trama({void Function(TramaEvent event)? onEvent}) => TramaFlutter(
  registry:
      (TramaWidgets()
            ..use(plainWidgets)
            ..component(const ComponentDefinition(_probeSpec, _buildProbe)))
          .freeze(),
  remote: MapSource(_files),
  onEvent: onEvent,
);

Widget _app(TramaFlutter trama, Widget home) => TramaScope(
  trama: trama,
  child: plainApp(home: home),
);

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

void main() {
  setUp(_builds.clear);

  group('a Flutter page opens a trama screen as a dialog', () {
    testWidgets('showTramaGeneralDialog gives back the value of pop', (
      tester,
    ) async {
      late BuildContext page;
      await tester.pumpWidget(
        _app(
          _trama(),
          Builder(
            builder: (context) {
              page = context;
              return const Text('native page');
            },
          ),
        ),
      );
      final result = showTramaGeneralDialog(
        page,
        'hy/confirm',
        params: {'item': 'coffee'},
        barrierColor: const Color(0x80000000),
        transitionDuration: Duration.zero,
      );
      await tester.pumpAndSettle();
      expect(find.text('remove coffee? (0 in the cart)'), findsOneWidget);
      expect(find.text('native page'), findsOneWidget);

      await _tap(tester, 'yes');
      expect(await result, isTrue);
      expect(find.text('remove coffee? (0 in the cart)'), findsNothing);
    });

    testWidgets('the barrier dismisses it with null', (tester) async {
      late BuildContext page;
      await tester.pumpWidget(
        _app(
          _trama(),
          Builder(
            builder: (context) {
              page = context;
              return const SizedBox.expand();
            },
          ),
        ),
      );
      final result = showTramaGeneralDialog(
        page,
        'hy/confirm',
        params: {'item': 'tea'},
        barrierDismissible: true,
      );
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(790, 590));
      await tester.pumpAndSettle();
      expect(await result, isNull);
    });

    testWidgets('a type without a presenter is a FlutterError', (
      tester,
    ) async {
      late BuildContext page;
      await tester.pumpWidget(
        _app(
          _trama(),
          Builder(
            builder: (context) {
              page = context;
              return const SizedBox();
            },
          ),
        ),
      );
      expect(
        () => presentTramaScreen(page, 'modalBottomSheet', 'hy/confirm'),
        throwsA(
          isA<FlutterError>().having(
            (error) => error.message,
            'message',
            contains('registry.presenter'),
          ),
        ),
      );
    });

    testWidgets('the dialog sees the TramaSharedScope of the page', (
      tester,
    ) async {
      final checkout = TramaSharedState({
        'cart': {'count': 3},
      });
      late BuildContext page;
      await tester.pumpWidget(
        _app(
          _trama(),
          TramaSharedScope(
            state: checkout,
            child: Builder(
              builder: (context) {
                page = context;
                return const SizedBox();
              },
            ),
          ),
        ),
      );
      unawaited(
        showTramaGeneralDialog(page, 'hy/confirm', params: {'item': 'milk'}),
      );
      await tester.pumpAndSettle();
      expect(find.text('remove milk? (3 in the cart)'), findsOneWidget);
    });
  });

  group('a trama fragment inside a Flutter page', () {
    testWidgets('watch shows the state in native widgets and follows it', (
      tester,
    ) async {
      final screen = ValueNotifier<TramaController?>(null);
      addTearDown(screen.dispose);
      await tester.pumpWidget(
        _app(
          _trama(),
          Column(
            children: [
              TramaScreen(
                'hy/items',
                onController: (value) => screen.value = value,
              ),
              ValueListenableBuilder<TramaController?>(
                valueListenable: screen,
                builder: (context, controller, _) => controller == null
                    ? const Text('loading')
                    : ValueListenableBuilder<Object?>(
                        valueListenable: controller.watch('cart.count'),
                        builder: (context, count, _) => Text('native $count'),
                      ),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      final controller = screen.value!;
      expect(find.text('native 0'), findsOneWidget);
      expect(
        controller.watch('cart.count'),
        same(controller.watch('cart.count')),
      );

      await _tap(tester, 'add hy/items');
      expect(find.text('native 1'), findsOneWidget);
      controller.write('cart.count', 7);
      await tester.pump();
      expect(find.text('native 7'), findsOneWidget);
      expect(find.text('hy/items count 7'), findsOneWidget);
    });

    testWidgets('a watch listens only while it has listeners', (tester) async {
      final trama = _trama();
      final document = TramaDocument.parse(_cart('hy/items'));
      final controller = trama.controller(document);
      addTearDown(controller.dispose);
      final before = controller.subscriptionCount;
      final watch = controller.watch('mine');
      expect(controller.subscriptionCount, before);
      final seen = <Object?>[];
      void listener() => seen.add(watch.value);
      watch.addListener(listener);
      expect(controller.subscriptionCount, before + 1);
      controller.write('mine', 2);
      controller.write('cart.count', 5);
      watch.removeListener(listener);
      controller.write('mine', 3);
      expect(seen, [2]);
      expect(watch.value, 3);
      expect(controller.subscriptionCount, before);
    });

    testWidgets('onEvent and events hear the emit of the fragment', (
      tester,
    ) async {
      final app = <String>[];
      final page = <String>[];
      final stream = <String>[];
      final emitting = TramaDocument.parse({
        'sdui': 1,
        'id': 'hy/emitter',
        'root': _button('emit', [
          {
            'do': 'emit',
            'name': 'cart.checkout',
            'data': {'total': 9},
          },
        ]),
      });
      StreamSubscription<TramaEvent>? subscription;
      await tester.pumpWidget(
        _app(
          _trama(onEvent: (event) => app.add(event.name)),
          TramaScreen.document(
            emitting,
            onEvent: (event) => page.add('${event.name} ${event.data}'),
            onController: (controller) {
              subscription = controller?.events.listen(
                (event) => stream.add(event.name),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, 'emit');
      expect(app, ['cart.checkout']);
      expect(page, ['cart.checkout {total: 9}']);
      expect(stream, ['cart.checkout']);
      // The future of cancel belongs to the root zone: awaiting it here
      // would leave the fake clock of the test.
      unawaited(subscription?.cancel());
    });

    testWidgets('events closes when the controller is disposed', (
      tester,
    ) async {
      final controller = _trama().controller(
        TramaDocument.parse(_cart('hy/items')),
      );
      var done = false;
      controller.events.listen(null, onDone: () => done = true);
      controller.dispose();
      await tester.pump();
      expect(done, isTrue);
    });

    testWidgets('call runs a method a node of the fragment exposes', (
      tester,
    ) async {
      TramaController? controller;
      await tester.pumpWidget(
        _app(
          _trama(),
          TramaScreen.document(
            TramaDocument.parse({
              'sdui': 1,
              'id': 'hy/list',
              'root': {
                'type': 'app.probe',
                'id': 'list',
                'name': 'list',
              },
            }),
            onController: (value) => controller = value,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        await controller!.call('list', 'ping', {'n': 1}),
        'pong 1 from list',
      );
      await expectLater(
        controller!.call('nothing', 'ping'),
        throwsA(isA<ActionException>()),
      );
    });
  });

  group('fragments sharing a TramaSharedState', () {
    Future<TramaSharedState> pumpPage(WidgetTester tester) async {
      final checkout = TramaSharedState();
      await tester.pumpWidget(
        _app(
          _trama(),
          TramaSharedScope(
            state: checkout,
            child: Column(
              children: [
                const TramaScreen('hy/summary'),
                ValueListenableBuilder<Object?>(
                  valueListenable: checkout.watch('cart.count'),
                  builder: (context, count, _) => Text('badge $count'),
                ),
                const TramaScreen('hy/items'),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return checkout;
    }

    testWidgets('a write in one fragment shows in the other and in the '
        'page', (tester) async {
      final checkout = await pumpPage(tester);
      expect(find.text('hy/summary count 0'), findsOneWidget);
      expect(find.text('badge 0'), findsOneWidget);

      await _tap(tester, 'add hy/items');
      expect(find.text('hy/summary count 1'), findsOneWidget);
      expect(find.text('hy/items count 1'), findsOneWidget);
      expect(find.text('badge 1'), findsOneWidget);
      expect(checkout.read('cart.count'), 1);

      checkout.write('cart.note', 'gift');
      await tester.pump();
      expect(find.text('hy/summary note gift'), findsOneWidget);
      expect(find.text('hy/items note gift'), findsOneWidget);
    });

    testWidgets('only the nodes that read the path rebuild, in every '
        'fragment', (tester) async {
      await pumpPage(tester);
      _builds.clear();
      await _tap(tester, 'add hy/summary');
      expect(_builds, {'hy/summary count': 1, 'hy/items count': 1});
    });

    testWidgets('keys not listed in shared stay in each fragment', (
      tester,
    ) async {
      final checkout = await pumpPage(tester);
      await _tap(tester, 'add hy/items');
      expect(checkout.contains('mine'), isFalse);
    });

    testWidgets('without the scope the fragment keeps the keys local', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          _trama(),
          const Column(
            children: [TramaScreen('hy/summary'), TramaScreen('hy/items')],
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, 'add hy/items');
      expect(find.text('hy/items count 1'), findsOneWidget);
      expect(find.text('hy/summary count 0'), findsOneWidget);
    });

    testWidgets('another shared state opens the screens again', (
      tester,
    ) async {
      final trama = _trama();
      Widget pageOf(TramaSharedState state) => TramaScope(
        trama: trama,
        child: plainApp(
          home: TramaSharedScope(
            state: state,
            child: const TramaScreen('hy/items'),
          ),
        ),
      );
      await tester.pumpWidget(
        pageOf(
          TramaSharedState({
            'cart': {'count': 1, 'note': '-'},
          }),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('hy/items count 1'), findsOneWidget);
      await tester.pumpWidget(
        pageOf(
          TramaSharedState({
            'cart': {'count': 2, 'note': '-'},
          }),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('hy/items count 2'), findsOneWidget);
    });
  });

  group('a Flutter widget inside a trama screen', () {
    final slotted = TramaDocument.parse({
      'sdui': 1,
      'id': 'hy/slotted',
      'state': {'open': false},
      'root': _column([
        _text('top'),
        {
          'type': 'hostSlot',
          'name': 'promo',
          'children': [_text('no promo')],
        },
        {'type': 'hostSlot', 'name': 'empty'},
        _button('dialog', [
          {
            'do': 'showGeneralDialog',
            'child': {'type': 'hostSlot', 'name': 'promo'},
          },
        ]),
      ]),
    });

    testWidgets('the page fills the slot by name', (tester) async {
      await tester.pumpWidget(
        _app(
          _trama(),
          TramaScreen.document(
            slotted,
            hostSlots: {'promo': const Text('native promo')},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('native promo'), findsOneWidget);
      expect(find.text('no promo'), findsNothing);

      await _tap(tester, 'dialog');
      expect(find.text('native promo'), findsNWidgets(2));
    });

    testWidgets('without the slot, the child of the node shows', (
      tester,
    ) async {
      await tester.pumpWidget(_app(_trama(), TramaScreen.document(slotted)));
      await tester.pumpAndSettle();
      expect(find.text('no promo'), findsOneWidget);
      expect(find.text('top'), findsOneWidget);
    });

    testWidgets('slots of an outer screen do not leak into an inner one', (
      tester,
    ) async {
      final trama = _trama();
      final controller = trama.controller(slotted);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _app(
          trama,
          TramaView(
            controller: controller,
            hostSlots: {
              'promo': TramaScreen.document(
                TramaDocument.parse({
                  'sdui': 1,
                  'id': 'hy/inner',
                  'root': {
                    'type': 'hostSlot',
                    'name': 'empty',
                    'children': [_text('inner fallback')],
                  },
                }),
              ),
              'empty': const Text('outer empty'),
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('outer empty'), findsOneWidget);
      expect(find.text('inner fallback'), findsOneWidget);
    });
  });
}
