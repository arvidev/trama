// The deprecated TramaInspectorObserver keeps working until 1.0.
// ignore_for_file: deprecated_member_use_from_same_package

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trama_flutter/src/devtools/agent.dart';
import 'package:trama_flutter/src/inspector.dart'
    show inspectorEntryText, inspectorLoadText;
import 'package:trama_flutter/trama_flutter.dart';

import 'support/plain_widgets.dart';

/// An observation the SDK does not have yet, as a future minor would add.
final class _FutureObservation extends TramaObservation {
  const _FutureObservation({super.screen});
}

void main() {
  group('TramaInspectorObserver', () {
    test('records an observation it does not know by its type name', () {
      final observer = TramaInspectorObserver();
      addTearDown(observer.dispose);

      observer.observe(const _FutureObservation(screen: 'shop/home'));

      final entry = observer.entries.single;
      expect(entry.observation, isA<_FutureObservation>());
      expect(entry.summary, '_FutureObservation');
      expect(observer.errors, isEmpty);
    });

    test('retains up to maxEntries, filters errors and clears', () {
      final observer = TramaInspectorObserver(maxEntries: 3);
      addTearDown(observer.dispose);

      observer
        ..observe(const ScreenOpened(screen: 'shop/home'))
        ..observe(
          const StateChanged(screen: 'shop/home', path: 'count', value: 1),
        )
        ..observe(
          const ErrorReported(
            TramaError(kind: ErrorKind.expression, message: 'bad expr'),
            screen: 'shop/home',
          ),
        )
        ..observe(
          const ActionCompleted(
            screen: 'shop/home',
            name: 'shop.pay',
            duration: Duration(milliseconds: 12),
          ),
        );

      expect(observer.entries, hasLength(3));
      expect(observer.entries.first.observation, isA<StateChanged>());
      expect(observer.entries.last.summary, contains('action ok shop.pay'));
      expect(observer.errors, hasLength(1));
      expect(observer.errors.single.summary, contains('bad expr'));

      observer.clear();
      expect(observer.entries, isEmpty);
      expect(observer.errors, isEmpty);
    });

    test('rejects non-positive maxEntries', () {
      expect(() => TramaInspectorObserver(maxEntries: 0), throwsArgumentError);
    });
  });

  testWidgets('TramaFlutter.report gives onError the redacted error', (
    tester,
  ) async {
    final errors = <TramaError>[];
    final trama = TramaFlutter(
      registry: (TramaWidgets()..use(plainWidgets)).freeze(),
      onError: errors.add,
    );
    trama.report(
      const TramaError(
        kind: ErrorKind.load,
        message: 'refused Bearer abc.def.ghi',
      ),
    );
    await tester.pump();
    expect(errors.single.message, 'refused [REDACTED]');
    expect(errors.single.kind, ErrorKind.load);
  });

  group('TramaInspector and TramaInspectorOverlay', () {
    setUp(TramaDevToolsAgent.reset);
    tearDown(TramaDevToolsAgent.reset);

    testWidgets('reads load, actions and state from the DevTools agent', (
      tester,
    ) async {
      final registry = (TramaWidgets()..use(plainWidgets)).freeze();
      final document = TramaDocument.parse({
        'sdui': 1,
        'id': 'demo/counter',
        'state': {'count': 1},
        'params': {
          'user': {'type': 'string', 'required': true},
        },
        'root': {
          'type': 'column',
          'id': 'root-col',
          'children': [
            {
              'type': 'text',
              'id': 'label',
              'data': {r'$': r"'Count: ${count}'"},
            },
            {
              'type': 'filledButton',
              'on': {
                'pressed': [
                  {
                    'do': 'set',
                    'path': 'count',
                    'value': {r'$': 'count + 1'},
                  },
                ],
              },
              'children': [
                {'type': 'text', 'data': '+'},
              ],
            },
            {'id': 'oops', 'type': 'x.nope'},
          ],
        },
      });
      final controller = TramaController(
        document: document,
        registry: registry,
        params: const {'user': 'Ada'},
        env: const {'locale': 'en'},
        onError: (_) {},
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: TramaInspectorOverlay(
            controller: controller,
            enabled: true,
            child: TramaView(controller: controller),
          ),
        ),
      );
      await tester.pump();

      // Overlay starts collapsed with floating toggle pill.
      expect(find.byKey(const Key('trama-inspector-toggle')), findsOneWidget);
      expect(find.byType(TramaInspector), findsNothing);

      // Open it: the Load tab first; this screen was not loaded.
      await tester.tap(find.byKey(const Key('trama-inspector-toggle')));
      await tester.pump();
      expect(find.byType(TramaInspector), findsOneWidget);
      expect(find.textContaining('No load recorded'), findsOneWidget);

      // State, live.
      await tester.tap(find.byKey(const Key('trama-inspector-tab-state')));
      await tester.pump();
      expect(find.textContaining('"count": 1'), findsOneWidget);
      expect(find.textContaining('"user": "Ada"'), findsOneWidget);
      controller.write('count', 7);
      await tester.pump();
      expect(find.textContaining('"count": 7'), findsOneWidget);

      // What ran: the step of the button and the state it wrote.
      await tester.tap(find.text('+'));
      await tester.pump();
      await tester.tap(find.byKey(const Key('trama-inspector-tab-actions')));
      await tester.pump();
      expect(
        find.textContaining('set  root.children[1].on.pressed[0]'),
        findsOneWidget,
      );
      expect(find.textContaining('state count = 8 (step)'), findsOneWidget);
      expect(find.textContaining('state count = 7 (app)'), findsOneWidget);

      // Errors show in the list, and in the tab label.
      expect(find.text('Actions (1 errors)'), findsOneWidget);
      expect(
        find.textContaining('unknown component "x.nope" #oops'),
        findsOneWidget,
      );

      // Close panel.
      await tester.tap(find.byKey(const Key('trama-inspector-close')));
      await tester.pump();
      expect(find.byType(TramaInspector), findsNothing);
    });

    test('the Load tab reads time, origin, 304, candidate and stages', () {
      expect(
        inspectorLoadText({
          'screen': 'shop/cart',
          'duration': 312000,
          'origin': 'remote',
          'notModified': true,
          'manifestOrigin': 'memory',
          'manifestAge': 40000000,
          'candidates': [
            {'file': 'files/cart.v4.json', 'selected': false},
            {'file': 'files/cart.v3.json', 'selected': true},
          ],
          'stages': {'manifest': 0, 'fetch': 188000, 'parse': 41000},
          'attempts': [
            {'origin': 'cache', 'path': 'x', 'error': 'gone'},
          ],
        }),
        [
          'shop/cart  312 ms',
          'file remote (304)',
          'manifest memory (40 s old)',
          'candidate files/cart.v3.json',
          'manifest 0.0 ms · fetch 188 ms · parse 41 ms',
          '1 origin(s) failed before',
        ],
      );
      expect(
        inspectorEntryText({
          'kind': 'service',
          'service': 'api',
          'method': 'GET',
          'path': '/pay',
          'status': 500,
          'duration': 12000,
        }),
        endsWith('api GET /pay  500  12 ms'),
      );
      expect(
        inspectorEntryText({
          'kind': 'step',
          'name': 'set',
          'location': 'on.go[0]',
          'duration': 0,
          'status': 'ok',
          'source': {'file': 'lib/screens/pay.dart', 'line': 12},
        }),
        endsWith('set  on.go[0]  0.0 ms  ok  (lib/screens/pay.dart:12)'),
      );
    });

    testWidgets('masks sensitive state, params, env and timeline', (
      tester,
    ) async {
      final registry =
          (TramaWidgets()
                ..use(plainWidgets)
                ..redactKeys([
                  ...RedactKey.defaults,
                  const RedactKey.contains('email'),
                ]))
              .freeze();
      final document = TramaDocument.parse({
        'sdui': 1,
        'id': 'demo/login',
        'state': {
          'password': 'hunter2',
          'draft': 'kept-secret',
          'user': {'name': 'Ada', 'userEmail': 'ada@example.com'},
          'header': 'Bearer abc.def.ghi',
        },
        'sensitive': ['draft'],
        'params': {
          'pin': {'type': 'string', 'sensitive': true},
          'tab': {'type': 'string'},
        },
        'root': {'type': 'text', 'data': 'login'},
      });
      final controller = TramaController(
        document: document,
        registry: registry,
        params: const {'pin': '9876', 'tab': 'home'},
        env: const {'sessionToken': 'env-secret', 'locale': 'en'},
        onError: (_) {},
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: TramaInspector(controller: controller),
        ),
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('trama-inspector-tab-state')));
      await tester.pump();

      String shown() => tester
          .widgetList<Text>(find.byType(Text))
          .map((text) => text.data ?? '')
          .join('\n');

      final state = shown();
      for (final secret in [
        'hunter2',
        'kept-secret',
        'ada@example.com',
        'abc.def.ghi',
        '9876',
        'env-secret',
      ]) {
        expect(state, isNot(contains(secret)), reason: secret);
      }
      expect(state, contains('"name": "Ada"'));
      expect(state, contains('"tab": "home"'));
      expect(state, contains('"locale": "en"'));
      expect(state, contains('[REDACTED]'));
      expect(controller.stateSnapshot['password'], 'hunter2');

      controller.write('draft', 'new-secret');
      await tester.pump();
      expect(shown(), isNot(contains('new-secret')));
      await tester.tap(find.byKey(const Key('trama-inspector-tab-actions')));
      await tester.pump();
      final actions = shown();
      expect(actions, contains('state draft = [REDACTED] (app)'));
      expect(actions, isNot(contains('9876')));
    });

    testWidgets('enabled: false adds zero overlay overhead', (tester) async {
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: TramaInspectorOverlay(
            enabled: false,
            child: Text('plain child'),
          ),
        ),
      );
      expect(find.text('plain child'), findsOneWidget);
      expect(find.byKey(const Key('trama-inspector-toggle')), findsNothing);
      expect(find.byType(Stack), findsNothing);
    });
  });
}
