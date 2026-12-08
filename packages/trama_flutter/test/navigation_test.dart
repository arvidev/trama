import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trama/testing.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'support/plain_widgets.dart';

Map<String, Object?> _expr(String source) => {r'$': source};

Map<String, Object?> _text(Object? text) => {'type': 'text', 'data': text};

Map<String, Object?> _button(String label, List<Object?> tap) => {
  'type': 'filledButton',
  'on': {'pressed': tap},
  'children': [
    {'type': 'text', 'data': label},
  ],
};

Map<String, Object?> _column(List<Object?> children) => {
  'type': 'column',
  'children': children,
};

final _files = publishScreens('ns', {
  'a': {
    'sdui': 1,
    'id': 'ns/a',
    'state': {'color': '-', 'returned': '-', 'failure': '-'},
    'root': _column([
      _text(_expr(r"'color ${color}'")),
      _text(_expr(r"'returned ${returned}'")),
      _text(_expr(r"'failure ${failure}'")),
      _button('native', [
        {
          'do': 'push',
          'route': '/native',
          'arguments': {'from': 'a'},
          'as': 'r',
        },
        {'do': 'set', 'path': 'color', 'value': _expr("r ?? 'nothing'")},
      ]),
      _button('open b', [
        {
          'do': 'push',
          'screen': 'ns/b',
          'params': {'n': 2},
          'as': 'r',
        },
        {
          'do': 'set',
          'path': 'returned',
          'value': _expr("r == null ? 'nothing' : r.sum"),
        },
      ]),
      _button('swap', [
        {
          'do': 'pushReplacement',
          'screen': 'ns/b',
          'params': {'n': 9},
        },
      ]),
      _button('close a', [
        {
          'do': 'pop',
          'result': 'a',
          'onError': [
            {'do': 'set', 'path': 'failure', 'value': _expr('error.type')},
          ],
        },
      ]),
    ]),
  },
  'b': {
    'sdui': 1,
    'id': 'ns/b',
    'params': {
      'n': {'type': 'integer', 'required': true},
    },
    'root': _column([
      _text(_expr(r"'b ${params.n}'")),
      _button('close b', [
        {
          'do': 'pop',
          'result': {'sum': _expr('params.n + 1')},
        },
      ]),
      _button('c from b', [
        {'do': 'push', 'screen': 'ns/c'},
      ]),
    ]),
  },
  'c': {
    'sdui': 1,
    'id': 'ns/c',
    'state': {'failure': '-', 'can': '-', 'closed': '-'},
    'root': _column([
      _text('c'),
      _text(_expr(r"'failure ${failure}'")),
      _text(_expr(r"'can ${can}'")),
      _button('until a', [
        {'do': 'popUntil', 'until': 'ns/a'},
      ]),
      _button('until the first', [
        {'do': 'popUntil', 'until': 'first'},
      ]),
      _button('until missing', [
        {
          'do': 'popUntil',
          'until': 'ns/missing',
          'onError': [
            {'do': 'set', 'path': 'failure', 'value': _expr('error.type')},
          ],
        },
      ]),
      _button('login', [
        {
          'do': 'pushAndRemoveUntil',
          'screen': 'ns/b',
          'params': {'n': 0},
          'until': 'first',
        },
      ]),
      _button('receipt', [
        {
          'do': 'popAndPush',
          'route': '/native',
          'arguments': 'receipt',
          'result': 'swapped',
        },
      ]),
      _button('can go back', [
        {'do': 'canPop', 'as': 'r'},
        {'do': 'set', 'path': 'can', 'value': _expr('r')},
      ]),
      _button('maybe', [
        {'do': 'maybePop', 'result': 'maybe', 'as': 'r'},
      ]),
    ]),
  },
  'dialogs': {
    'sdui': 1,
    'id': 'ns/dialogs',
    'state': {'n': 0, 'r': '-'},
    'root': _column([
      _text(_expr(r"'n ${n}'")),
      _text(_expr(r"'r ${r}'")),
      _button('dialog', [
        {
          'do': 'showGeneralDialog',
          'barrierDismissible': true,
          'transitionDuration': 0,
          'child': _column([
            _text(_expr(r"'in dialog ${n}'")),
            _button('more', [
              {'do': 'set', 'path': 'n', 'value': _expr('n + 1')},
            ]),
            _button('ok', [
              {'do': 'pop', 'result': _expr('n * 10')},
            ]),
          ]),
          'as': 'x',
        },
        {'do': 'set', 'path': 'r', 'value': _expr("x ?? 'nothing'")},
      ]),
      _button('dialog screen', [
        {
          'do': 'showGeneralDialog',
          'screen': 'ns/b',
          'params': {'n': 1},
          'as': 'x',
        },
        {'do': 'set', 'path': 'r', 'value': _expr('x.sum')},
      ]),
      _button('dialog page', [
        {
          'do': 'showGeneralDialog',
          'route': '/page',
          'arguments': 'arg',
          'as': 'x',
        },
        {'do': 'set', 'path': 'r', 'value': _expr('x')},
      ]),
      _button('dialog that vanishes', [
        {
          'do': 'showGeneralDialog',
          'child': _text('will vanish'),
          'as': 'x',
        },
      ]),
      {
        'type': 'filledButton',
        'on': {
          'pressed': {
            'policy': 'restart',
            'do': [
              {
                'do': 'showGeneralDialog',
                'transitionDuration': 0,
                'child': _text('just one'),
              },
            ],
          },
        },
        'children': [_text('dialog restart')],
      },
    ]),
  },
  'guard': {
    'sdui': 1,
    'id': 'ns/guard',
    'state': {'dirty': false, 'requests': 0},
    'canPop': _expr('!dirty'),
    'on': {
      'popRequest': [
        {'do': 'set', 'path': 'requests', 'value': _expr('requests + 1')},
        {
          'do': 'if',
          'when': 'requests >= 2',
          'then': [
            {'do': 'return', 'value': true},
          ],
        },
      ],
    },
    'root': _column([
      _text(_expr(r"'requests ${requests}'")),
      _button('make dirty', [
        {'do': 'set', 'path': 'dirty', 'value': true},
      ]),
    ]),
  },
  'with_defer': {
    'sdui': 1,
    'id': 'ns/with_defer',
    'root': _column([
      _text('parent'),
      {
        'type': 'defer',
        'source': 'ns/b',
        'params': {'n': 7},
      },
    ]),
  },
  'lock': {
    'sdui': 1,
    'id': 'ns/lock',
    'canPop': false,
    'root': _text('locked'),
  },
});

class _Native extends StatelessWidget {
  const _Native({required this.title, this.result, this.onTrama});

  final String title;
  final Object? result;
  final Future<Object?> Function(BuildContext context)? onTrama;

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    return Column(
      children: [
        Text('$title $args'),
        PlainButton(
          label: 'back $title',
          onTap: () => Navigator.of(context).pop(result),
        ),
        if (onTrama != null)
          PlainButton(
            label: 'trama from $title',
            onTap: () async {
              final value = await onTrama!(context);
              if (context.mounted) _received.add(value);
            },
          ),
      ],
    );
  }
}

final _received = <Object?>[];

class _Harness {
  _Harness({
    TramaRouteResolver? onRoute,
    TramaPageRouteBuilder? pageRoute,
    Map<String, TramaPageBuilder> pages = const {},
    TramaNavigatorBuilder? navigator,
    Map<String, TramaNavigatorBuilder> navigators = const {},
    bool Function(String name)? allowNamedRoute,
  }) {
    trama = TramaFlutter(
      registry:
          (TramaWidgets()
                ..use(plainWidgets)
                ..observer(observer)
                ..navigationMiddleware(
                  NavigationMiddleware.of((request, next) {
                    navigations.add(switch (request) {
                      Push(:final target) => 'push ${target.name}',
                      PushReplacement(:final target) =>
                        'replace ${target.name}',
                      Pop(:final result) => 'pop $result',
                      Present(:final presentation) =>
                        'present ${presentation.type}',
                      _ => request.action,
                    });
                    return next(request);
                  }),
                ))
              .freeze(),
      remote: MapSource(_files),
      onError: errors.add,
      onRoute: onRoute,
      pageRoute: pageRoute,
      pages: pages,
      allowNamedRoute: allowNamedRoute,
      navigator: navigator,
      navigators: navigators,
    );
  }

  final observer = RecordingObserver();
  final errors = <TramaError>[];
  final navigations = <String>[];
  late final TramaFlutter trama;

  Widget app(Widget home) => TramaScope(
    trama: trama,
    child: plainApp(
      home: home,
      onGenerateRoute: (settings) => switch (settings.name) {
        '/native' => plainRoute<Object?>(
          (_) => _Native(
            title: 'native',
            result: 'blue',
            onTrama: (context) =>
                openTramaScreen(context, 'ns/b', params: {'n': 4}),
          ),
          settings,
        ),
        _ => trama.onGenerateRoute(settings),
      },
    ),
  );

  Widget home() => _Native(
    title: 'start',
    onTrama: (context) =>
        Navigator.of(context)
            .push<Object?>(TramaPage.route('ns/a', trama: trama)),
  );
}

/// Records every call and delegates to the [FlutterNavigator] of the
/// screen.
final class _RecordingNavigator extends TramaNavigator {
  _RecordingNavigator(this.tag, BuildContext context)
    : inner = FlutterNavigator(context);

  final String tag;
  final FlutterNavigator inner;
  static final calls = <String>[];

  @override
  Future<Object?> push(
    NavigationTarget target, {
    ActionContext context = ActionContext.none,
  }) {
    calls.add('$tag push ${target.name}');
    return inner.push(target, context: context);
  }

  @override
  void pop([Object? result, ActionContext context = ActionContext.none]) {
    calls.add('$tag pop $result');
    inner.pop(result, context);
  }
}

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

void main() {
  setUp(_received.clear);

  testWidgets(
    'trama opens a native route; pop(value) comes back in as and changes the '
    'text',
    (tester) async {
      final h = _Harness();
      await tester.pumpWidget(h.app(const TramaScreen('ns/a')));
      await tester.pumpAndSettle();
      expect(find.text('color -'), findsOneWidget);

      await _tap(tester, 'native');
      expect(find.text('native {from: a}'), findsOneWidget);
      await _tap(tester, 'back native');

      expect(find.text('color blue'), findsOneWidget);
      expect(h.navigations, ['push /native']);
      expect(h.observer.of<Navigated>().single.result, 'blue');
      expect(h.errors, isEmpty);
    },
  );

  testWidgets('TramaFlutter onRoute resolves the route before pushNamed', (
    tester,
  ) async {
    final h = _Harness(
      onRoute: (settings) => settings.name == '/native'
          ? plainRoute<Object?>(
              (_) => const _Native(title: 'resolved', result: 'pink'),
            )
          : null,
    );
    await tester.pumpWidget(h.app(const TramaScreen('ns/a')));
    await tester.pumpAndSettle();
    await _tap(tester, 'native');
    expect(find.text('resolved null'), findsOneWidget);
    await _tap(tester, 'back resolved');
    expect(find.text('color pink'), findsOneWidget);
  });

  group('allowNamedRoute', () {
    testWidgets('refuses a named route it does not allow', (tester) async {
      final asked = <String>[];
      final h = _Harness(
        allowNamedRoute: (name) {
          asked.add(name);
          return name == '/help';
        },
      );
      await tester.pumpWidget(h.app(const TramaScreen('ns/a')));
      await tester.pumpAndSettle();
      await _tap(tester, 'native');

      expect(find.text('native {from: a}'), findsNothing);
      expect(find.text('color -'), findsOneWidget);
      expect(asked, ['/native']);
      expect(h.errors, hasLength(1));
      expect(h.errors.single.message, contains('allowNamedRoute'));
    });

    testWidgets('opens a named route it allows', (tester) async {
      final h = _Harness(allowNamedRoute: const {'/native'}.contains);
      await tester.pumpWidget(h.app(const TramaScreen('ns/a')));
      await tester.pumpAndSettle();
      await _tap(tester, 'native');
      expect(find.text('native {from: a}'), findsOneWidget);
      await _tap(tester, 'back native');
      expect(find.text('color blue'), findsOneWidget);
      expect(h.errors, isEmpty);
    });

    testWidgets('does not apply to onRoute nor pages', (tester) async {
      final h = _Harness(
        allowNamedRoute: (_) => false,
        pages: {
          '/native': (context, arguments) =>
              const _Native(title: 'page', result: 'green'),
        },
      );
      await tester.pumpWidget(h.app(const TramaScreen('ns/a')));
      await tester.pumpAndSettle();
      await _tap(tester, 'native');
      expect(find.text('page {from: a}'), findsOneWidget);
      await _tap(tester, 'back page');
      expect(find.text('color green'), findsOneWidget);
      expect(h.errors, isEmpty);
    });
  });

  testWidgets('system back on the native route returns null', (
    tester,
  ) async {
    final h = _Harness();
    await tester.pumpWidget(h.app(const TramaScreen('ns/a')));
    await tester.pumpAndSettle();
    await _tap(tester, 'native');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('color nothing'), findsOneWidget);
  });

  testWidgets('trama opens trama with params; pop(value) goes back to the '
      'first', (tester) async {
    final h = _Harness();
    await tester.pumpWidget(h.app(const TramaScreen('ns/a')));
    await tester.pumpAndSettle();

    await _tap(tester, 'open b');
    expect(find.text('b 2'), findsOneWidget);
    await _tap(tester, 'close b');

    expect(find.text('b 2'), findsNothing);
    expect(find.text('returned 3'), findsOneWidget);
    expect(h.navigations, ['push ns/b', 'pop {sum: 3}']);
    expect(h.observer.of<ScreenClosed>().map((e) => e.screen), ['ns/b']);
    expect(h.errors, isEmpty);
  });

  testWidgets('TramaFlutter pageRoute builds the TramaPage route', (
    tester,
  ) async {
    final settings = <RouteSettings>[];
    final h = _Harness(
      pageRoute: (page, routeSettings) {
        settings.add(routeSettings);
        return plainRoute<Object?>((_) => page, routeSettings);
      },
    );
    await tester.pumpWidget(h.app(const TramaScreen('ns/a')));
    await tester.pumpAndSettle();
    await _tap(tester, 'open b');
    expect(find.text('b 2'), findsOneWidget);
    expect(settings.single.name, 'ns/b');
    expect(settings.single.arguments, {'n': 2});
    await _tap(tester, 'close b');
    expect(find.text('returned 3'), findsOneWidget);
  });

  testWidgets(
    'a host page pushes TramaPage and receives the pop through the push '
    'Future',
    (tester) async {
      final h = _Harness();
      late BuildContext native;
      await tester.pumpWidget(
        h.app(
          Builder(
            builder: (context) {
              native = context;
              return const Text('host page');
            },
          ),
        ),
      );
      final result = Navigator.of(native)
          .push(TramaPage.route('ns/b', params: {'n': 5}));
      await tester.pumpAndSettle();
      expect(find.text('b 5'), findsOneWidget);
      await _tap(tester, 'close b');
      expect(await result, {'sum': 6});
      expect(find.text('host page'), findsOneWidget);

      final again = openTramaScreen(native, 'ns/b', params: {'n': 1});
      await tester.pumpAndSettle();
      await _tap(tester, 'close b');
      expect(await again, {'sum': 2});
    },
  );

  testWidgets('chain native → trama → native → trama goes back in order, with '
      'the system back button', (tester) async {
    final h = _Harness();
    await tester.pumpWidget(h.app(h.home()));
    expect(find.text('start null'), findsOneWidget);

    await _tap(tester, 'trama from start');
    expect(find.text('color -'), findsOneWidget);

    await _tap(tester, 'native');
    expect(find.text('native {from: a}'), findsOneWidget);

    await _tap(tester, 'trama from native');
    expect(find.text('b 4'), findsOneWidget);

    await _tap(tester, 'close b');
    expect(find.text('native {from: a}'), findsOneWidget);
    expect(_received, [
      {'sum': 5},
    ]);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('color nothing'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('start null'), findsOneWidget);
    expect(_received, [
      {'sum': 5},
      null,
    ]);
    expect(h.navigations, ['push /native', 'pop {sum: 5}']);
    expect(h.errors, isEmpty);
  });

  testWidgets(
    'pushReplacement swaps the screen; whoever opened it receives null',
    (
      tester,
    ) async {
      final h = _Harness();
      await tester.pumpWidget(h.app(h.home()));
      await _tap(tester, 'trama from start');
      await _tap(tester, 'swap');

      expect(find.text('b 9'), findsOneWidget);
      expect(find.text('color -'), findsNothing);
      expect(_received, [null]);
      expect(h.observer.of<ScreenClosed>().map((e) => e.screen), ['ns/a']);

      await _tap(tester, 'close b');
      expect(find.text('start null'), findsOneWidget);
      expect(h.navigations, ['replace ns/b', 'pop {sum: 10}']);
    },
  );

  testWidgets('pop on the first route is a clear error', (tester) async {
    final h = _Harness();
    await tester.pumpWidget(h.app(const TramaScreen('ns/a')));
    await tester.pumpAndSettle();
    await _tap(tester, 'close a');
    expect(find.text('failure action'), findsOneWidget);
    expect(find.text('color -'), findsOneWidget);
  });

  testWidgets('defer child navigates with the navigator of the parent screen', (
    tester,
  ) async {
    final h = _Harness();
    late BuildContext native;
    await tester.pumpWidget(
      h.app(
        Builder(
          builder: (context) {
            native = context;
            return const Text('host page');
          },
        ),
      ),
    );
    final result = openTramaScreen(native, 'ns/with_defer');
    await tester.pumpAndSettle();
    expect(find.text('parent'), findsOneWidget);
    expect(find.text('b 7'), findsOneWidget);
    await _tap(tester, 'close b');
    expect(find.text('host page'), findsOneWidget);
    expect(await result, {'sum': 8});
  });

  testWidgets(
    'embedded TramaView navigates with the received FlutterNavigator',
    (
      tester,
    ) async {
      final h = _Harness();
      final document = TramaDocument.parse(
        jsonDecode(utf8.decode(_files['ns/files/a.json']!)) as Object,
      );
      final controller = h.trama.controller(document);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        h.app(
          Builder(
            builder: (context) => TramaView(
              controller: controller,
              navigator: FlutterNavigator(context),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, 'open b');
      await _tap(tester, 'close b');
      expect(find.text('returned 3'), findsOneWidget);
      expect(controller.navigator, isA<FlutterNavigator>());
    },
  );

  testWidgets(
    'TramaView without a navigator navigates over its own route (M6)',
    (
      tester,
    ) async {
      final h = _Harness();
      final document = TramaDocument.parse(
        jsonDecode(utf8.decode(_files['ns/files/a.json']!)) as Object,
      );
      final controller = h.trama.controller(document);
      addTearDown(controller.dispose);
      await tester.pumpWidget(h.app(TramaView(controller: controller)));
      await _tap(tester, 'open b');
      expect(find.text('b 2'), findsOneWidget);
      await _tap(tester, 'close b');
      expect(find.text('returned 3'), findsOneWidget);
      expect(controller.navigator, isA<FlutterNavigator>());
      expect(h.errors, isEmpty);
    },
  );

  group('Navigator methods', () {
    Future<void> openC(WidgetTester tester, _Harness h) async {
      await tester.pumpWidget(h.app(h.home()));
      await _tap(tester, 'trama from start');
      await _tap(tester, 'open b');
      await _tap(tester, 'c from b');
      expect(find.text('c'), findsOneWidget);
    }

    testWidgets('popUntil by screen id crosses trama routes', (
      tester,
    ) async {
      final h = _Harness();
      await openC(tester, h);
      await _tap(tester, 'until a');
      expect(find.text('color -'), findsOneWidget);
      expect(find.text('returned nothing'), findsOneWidget);
    });

    testWidgets('popUntil first goes back to the initial native route', (
      tester,
    ) async {
      final h = _Harness();
      await openC(tester, h);
      await _tap(tester, 'until the first');
      expect(find.text('start null'), findsOneWidget);
    });

    testWidgets(
      'popUntil with no route of that name stops at the first and fails',
      (
        tester,
      ) async {
        final h = _Harness();
        await tester.pumpWidget(h.app(const TramaScreen('ns/c')));
        await tester.pumpAndSettle();
        await _tap(tester, 'until missing');
        expect(find.text('failure route-match'), findsOneWidget);
      },
    );

    testWidgets('pushAndRemoveUntil leaves only the first one underneath', (
      tester,
    ) async {
      final h = _Harness();
      await openC(tester, h);
      await _tap(tester, 'login');
      expect(find.text('b 0'), findsOneWidget);
      await _tap(tester, 'close b');
      expect(find.text('start null'), findsOneWidget);
    });

    testWidgets('popAndPush with a named route', (tester) async {
      final h = _Harness();
      await openC(tester, h);
      await _tap(tester, 'receipt');
      expect(find.text('native receipt'), findsOneWidget);
      await _tap(tester, 'back native');
      expect(find.text('b 2'), findsOneWidget);
    });

    testWidgets('canPop and maybePop', (tester) async {
      final h = _Harness();
      await openC(tester, h);
      await _tap(tester, 'can go back');
      expect(find.text('can true'), findsOneWidget);
      await _tap(tester, 'maybe');
      expect(find.text('b 2'), findsOneWidget);
      expect(h.errors, isEmpty);
    });

    testWidgets('maybePop respects the screen guard', (tester) async {
      final h = _Harness();
      late BuildContext native;
      await tester.pumpWidget(
        h.app(
          Builder(
            builder: (context) {
              native = context;
              return const Text('host page');
            },
          ),
        ),
      );
      unawaited(openTramaScreen(native, 'ns/lock'));
      await tester.pumpAndSettle();
      final navigator = FlutterNavigator(
        tester.element(find.text('locked')),
      );
      expect(await navigator.maybePop('x'), isTrue);
      await tester.pumpAndSettle();
      expect(find.text('locked'), findsOneWidget);
    });

    testWidgets('pages opens a Flutter page inside the pageRoute', (
      tester,
    ) async {
      final settings = <RouteSettings>[];
      final h = _Harness(
        pages: {
          '/native': (context, arguments) =>
              _Native(title: 'page $arguments', result: 'green'),
        },
        pageRoute: (page, routeSettings) {
          settings.add(routeSettings);
          return plainRoute<Object?>((_) => page, routeSettings);
        },
      );
      await tester.pumpWidget(h.app(const TramaScreen('ns/a')));
      await tester.pumpAndSettle();
      await _tap(tester, 'native');
      expect(find.text('page {from: a} {from: a}'), findsOneWidget);
      expect(settings.single.name, '/native');
      await _tap(tester, 'back page {from: a}');
      expect(find.text('color green'), findsOneWidget);
    });

    testWidgets('onGenerateRoute opens a trama screen by name', (tester) async {
      final h = _Harness();
      late BuildContext native;
      await tester.pumpWidget(
        h.app(
          Builder(
            builder: (context) {
              native = context;
              return const Text('host page');
            },
          ),
        ),
      );
      final result = Navigator.of(
        native,
      ).pushNamed<Object?>('ns/b', arguments: {'n': 3});
      await tester.pumpAndSettle();
      expect(find.text('b 3'), findsOneWidget);
      await _tap(tester, 'close b');
      expect(await result, {'sum': 4});
      expect(h.trama.onGenerateRoute(const RouteSettings(name: '/x')), isNull);
    });
  });

  group('own navigator', () {
    setUp(_RecordingNavigator.calls.clear);

    testWidgets('per namespace wins over the app one', (tester) async {
      final h = _Harness(
        navigator: (context) => _RecordingNavigator('app', context),
        navigators: {'ns': (context) => _RecordingNavigator('ns', context)},
      );
      await tester.pumpWidget(h.app(const TramaScreen('ns/a')));
      await tester.pumpAndSettle();
      await _tap(tester, 'open b');
      await _tap(tester, 'close b');
      expect(find.text('returned 3'), findsOneWidget);
      expect(_RecordingNavigator.calls, ['ns push ns/b', 'ns pop {sum: 3}']);
    });

    testWidgets('the app one when the namespace has none', (tester) async {
      final h = _Harness(
        navigator: (context) => _RecordingNavigator('app', context),
        navigators: {'other': (context) => _RecordingNavigator('x', context)},
      );
      await tester.pumpWidget(h.app(const TramaScreen('ns/a')));
      await tester.pumpAndSettle();
      await _tap(tester, 'open b');
      expect(_RecordingNavigator.calls, ['app push ns/b']);
    });

    testWidgets('TramaScreen(navigator:) wins over all', (tester) async {
      final h = _Harness(
        navigator: (context) => _RecordingNavigator('app', context),
      );
      await tester.pumpWidget(
        h.app(
          Builder(
            builder: (context) => TramaScreen(
              'ns/a',
              navigator: _RecordingNavigator('screen', context),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, 'open b');
      expect(_RecordingNavigator.calls.first, 'screen push ns/b');
    });

    testWidgets('TramaView without a navigator uses the app one', (
      tester,
    ) async {
      final h = _Harness(
        navigator: (context) => _RecordingNavigator('app', context),
      );
      final document = TramaDocument.parse(
        jsonDecode(utf8.decode(_files['ns/files/a.json']!)) as Object,
      );
      final controller = h.trama.controller(document);
      addTearDown(controller.dispose);
      await tester.pumpWidget(h.app(TramaView(controller: controller)));
      await _tap(tester, 'open b');
      expect(controller.navigator, isA<_RecordingNavigator>());
      expect(_RecordingNavigator.calls, ['app push ns/b']);
    });
  });

  group('showGeneralDialog', () {
    Future<_Harness> openDialogs(
      WidgetTester tester, {
      Map<String, TramaPageBuilder> pages = const {},
    }) async {
      final h = _Harness(pages: pages);
      await tester.pumpWidget(h.app(h.home()));
      await tester.pumpAndSettle();
      unawaited(
        Navigator.of(
          tester.element(find.text('start null')),
        ).push<Object?>(TramaPage.route('ns/dialogs', trama: h.trama)),
      );
      await tester.pumpAndSettle();
      expect(find.text('n 0'), findsOneWidget);
      return h;
    }

    testWidgets('child reads and writes the screen state, and pop closes the '
        'dialog with the value', (tester) async {
      final h = await openDialogs(tester);
      await _tap(tester, 'dialog');
      expect(find.text('in dialog 0'), findsOneWidget);
      await _tap(tester, 'more');
      expect(find.text('in dialog 1'), findsOneWidget);
      expect(find.text('n 1'), findsOneWidget);
      await _tap(tester, 'ok');
      expect(find.text('in dialog 1'), findsNothing);
      expect(find.text('r 10'), findsOneWidget);
      expect(find.text('n 1'), findsOneWidget);
      expect(h.navigations, ['present generalDialog', 'pop 10']);
      expect(h.errors, isEmpty);
    });

    testWidgets('the barrier closes the dialog with null', (tester) async {
      await openDialogs(tester);
      await _tap(tester, 'dialog');
      await tester.tapAt(const Offset(790, 590));
      await tester.pumpAndSettle();
      expect(find.text('in dialog 0'), findsNothing);
      expect(find.text('r nothing'), findsOneWidget);
    });

    testWidgets('screen opens another trama screen as a dialog', (
      tester,
    ) async {
      final h = await openDialogs(tester);
      await _tap(tester, 'dialog screen');
      expect(find.text('b 1'), findsOneWidget);
      await _tap(tester, 'close b');
      expect(find.text('b 1'), findsNothing);
      expect(find.text('r 2'), findsOneWidget);
      expect(h.errors, isEmpty);
    });

    testWidgets('route opens a page from pages as a dialog', (tester) async {
      await openDialogs(
        tester,
        pages: {
          '/page': (context, arguments) =>
              _Native(title: 'page $arguments', result: 'chosen'),
        },
      );
      await _tap(tester, 'dialog page');
      expect(find.text('page arg arg'), findsOneWidget);
      await _tap(tester, 'back page arg');
      expect(find.text('r chosen'), findsOneWidget);
    });

    testWidgets('route outside pages is an error', (tester) async {
      final h = await openDialogs(tester);
      await _tap(tester, 'dialog page');
      expect(h.errors.single.message, contains('TramaFlutter.pages'));
    });

    testWidgets('discarding the screen closes the dialog it opened', (
      tester,
    ) async {
      await openDialogs(tester);
      await _tap(tester, 'dialog that vanishes');
      expect(find.text('will vanish'), findsOneWidget);
      final screen = tester.element(find.text('n 0'));
      final route = ModalRoute.of(screen)!;
      route.navigator!.removeRoute(route);
      await tester.pumpAndSettle();
      expect(find.text('will vanish'), findsNothing);
    });

    testWidgets('restart before the first frame closes the cancelled '
        'dialog', (tester) async {
      final h = await openDialogs(tester);
      final button = tester.widget<PlainButton>(
        find.ancestor(
          of: find.text('dialog restart'),
          matching: find.byType(PlainButton),
        ),
      );
      button.onTap!();
      await tester.idle();
      button.onTap!();
      await tester.pumpAndSettle();
      expect(find.text('just one'), findsOneWidget);
      expect(h.errors, isEmpty);
    });

    testWidgets('without a registered presenter is an error', (tester) async {
      final h = _Harness();
      final document = TramaDocument.parse(
        jsonDecode(utf8.decode(_files['ns/files/dialogs.json']!)) as Object,
      );
      final controller = TramaController(
        document: document,
        registry:
            (TramaWidgets()
                  ..use(plainWidgets)
                  ..presenter(
                    'generalDialog',
                    'not a presenter',
                    override: true,
                  ))
                .freeze(),
        onError: h.errors.add,
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(h.app(TramaView(controller: controller)));
      await _tap(tester, 'dialog');
      expect(h.errors.single.message, contains('not a TramaPresenter'));
    });
  });

  group('exit guard', () {
    testWidgets('canPop false blocks back and maybePop', (tester) async {
      final h = _Harness();
      late BuildContext native;
      await tester.pumpWidget(
        h.app(
          Builder(
            builder: (context) {
              native = context;
              return const Text('host page');
            },
          ),
        ),
      );
      final result = openTramaScreen(native, 'ns/lock');
      await tester.pumpAndSettle();
      expect(find.text('locked'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('locked'), findsOneWidget);

      await Navigator.of(tester.element(find.text('locked'))).maybePop();
      await tester.pumpAndSettle();
      expect(find.text('locked'), findsOneWidget);

      Navigator.of(tester.element(find.text('locked'))).pop('forced');
      await tester.pumpAndSettle();
      expect(await result, 'forced');
    });

    testWidgets('reactive canPop and popRequest with return true closes', (
      tester,
    ) async {
      final h = _Harness();
      late BuildContext native;
      await tester.pumpWidget(
        h.app(
          Builder(
            builder: (context) {
              native = context;
              return const Text('host page');
            },
          ),
        ),
      );

      var result = openTramaScreen(native, 'ns/guard');
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('host page'), findsOneWidget);
      expect(await result, isNull);

      result = openTramaScreen(native, 'ns/guard');
      await tester.pumpAndSettle();
      await _tap(tester, 'make dirty');

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('requests 1'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('host page'), findsOneWidget);
      expect(await result, isNull);
      expect(h.errors, isEmpty);
    });
  });
}
