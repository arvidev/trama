import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trama/export.dart' show sha256;
import 'package:trama_flutter/trama_flutter.dart';
import 'package:trama_core/renderer.dart'
    show ActionDefinition, ComponentDefinition, RegistryDefinitions;

import 'support/plain_widgets.dart';

Map<String, Object?> _expr(String source) => {r'$': source};

Map<String, Object?> _text(Object? text) => {'type': 'text', 'data': text};

Map<String, Object?> _button(String label, Object? tap, {String? when}) => {
  'type': 'filledButton',
  'if': ?when,
  'on': {'pressed': tap},
  'children': [
    {'type': 'text', 'data': label},
  ],
};

Map<String, Object?> _column(List<Object?> children) => {
  'type': 'column',
  'children': children,
};

Map<String, Object?> _doc(
  Map<String, Object?> root, {
  String? id,
  Map<String, Object?> state = const {},
  Map<String, Object?> on = const {},
  Map<String, Object?> extra = const {},
}) => {'sdui': 1, 'id': ?id, 'state': state, 'on': on, 'root': root, ...extra};

TramaDocument _parse(Map<String, Object?> json) => TramaDocument.parse(json);

List<int> _bytes(Object? json) => utf8.encode(jsonEncode(json));

Map<String, List<int>> _publish(String namespace, Map<String, Object?> docs) {
  final files = <String, List<int>>{};
  final screens = <Object?>[];
  for (final MapEntry(:key, :value) in docs.entries) {
    final bytes = _bytes(value);
    final file = 'files/$key.json';
    files['$namespace/$file'] = bytes;
    screens.add({
      'candidates': [
        {
          'bytes': bytes.length,
          'file': file,
          'hash': sha256(bytes),
          'requires': {
            'actions': <String, Object?>{},
            'components': <String, Object?>{},
            'expr': 1,
            'functions': <String, Object?>{},
            'sdui': 1,
          },
        },
      ],
      'id': '$namespace/$key',
      'source': 'lib/$key.dart',
    });
  }
  files['$namespace/manifest.json'] = _bytes({
    'manifest': 1,
    'namespace': namespace,
    'package': '${namespace}_screens',
    'screens': screens,
  });
  return files;
}

final class _Gate implements TramaSource {
  _Gate(this.inner);

  final TramaSource inner;
  Completer<void>? gate = Completer<void>();

  void open() {
    gate?.complete();
    gate = null;
  }

  @override
  Future<SourceResponse> read(SourceRequest request) async {
    await gate?.future;
    return inner.read(request);
  }
}

const _context = ActionSpec('t.context');
const _probe = ActionSpec('t.probe');
const _boom = ComponentSpec('t.boom');
const _late = ComponentSpec('t.late', props: {'x': Prop(PropType.string)});
const _bound = ComponentSpec('t.bound', bind: PropType.string);

final class _Hook implements SessionHook {
  @override
  Future<void> onSessionOpen(SessionOpening session) async {
    await Future<void>.delayed(Duration.zero);
    session.restore('x', 5);
  }
}

class _Root {
  _Root({
    void Function(TramaWidgets registry)? setup,
    TramaSource? remote,
    DeferResolver? defer,
    Widget? placeholder,
    ErrorBuilder? errorBuilder,
    UnknownBuilder? unknownBuilder,
    ErrorBuilder? nodeErrorBuilder,
    void Function(TramaError error)? onError,
    void Function(TramaEvent event)? onEvent,
  }) {
    final registry = TramaWidgets()..use(plainWidgets);
    setup?.call(registry);
    trama = TramaFlutter(
      registry: registry.freeze(),
      remote: remote,
      defer: defer,
      placeholder: placeholder,
      errorBuilder: errorBuilder,
      unknownBuilder: unknownBuilder,
      nodeErrorBuilder: nodeErrorBuilder,
      onError: (error) {
        errors.add(error);
        onError?.call(error);
      },
      onEvent: (event) {
        events.add(event);
        onEvent?.call(event);
      },
    );
  }

  late final TramaFlutter trama;
  final errors = <TramaError>[];
  final events = <TramaEvent>[];

  Widget app(Widget home, {Map<String, WidgetBuilder> routes = const {}}) =>
      TramaScope(
        trama: trama,
        child: plainApp(
          home: home,
          onGenerateRoute: (settings) {
            final builder = routes[settings.name];
            return builder == null ? null : plainRoute(builder, settings);
          },
        ),
      );
}

class _Counter extends StatefulWidget {
  const _Counter({super.key, required this.child});

  final Widget child;

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  int bumps = 0;

  void bump() => setState(() => bumps++);

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text('bumps $bumps'),
      Expanded(child: widget.child),
    ],
  );
}

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

void main() {
  group('B1: on.init runs after the frame, without a hook', () {
    testWidgets('route push in init opens the route', (tester) async {
      final root = _Root();
      final document = _parse(
        _doc(
          _text(_expr(r"'volta ${r}'")),
          state: {'r': '-'},
          on: {
            'init': [
              {'do': 'push', 'route': '/next', 'as': 'res'},
              {'do': 'set', 'path': 'r', 'value': _expr('res')},
            ],
          },
        ),
      );
      await tester.pumpWidget(
        root.app(
          TramaScreen.document(document),
          routes: {
            '/next': (context) => GestureDetector(
              onTap: () => Navigator.of(context).pop('ok'),
              child: const Text('next page'),
            ),
          },
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('next page'), findsOneWidget);
      await _tap(tester, 'next page');
      expect(find.text('volta ok'), findsOneWidget);
      expect(root.errors, isEmpty);
    });

    testWidgets('app action in init uses the context (Overlay, MediaQuery)', (
      tester,
    ) async {
      Size? size;
      final root = _Root(
        setup: (r) => r.action(
          ActionDefinition(_context, (call) {
            final context = call.buildContext!;
            size = MediaQuery.sizeOf(context);
            Overlay.of(context)
                .insert(OverlayEntry(builder: (_) => const Text('toast')));
            return null;
          }),
        ),
      );
      final document = _parse(
        _doc(
          _text('home'),
          on: {
            'init': [
              {'do': 't.context'},
            ],
          },
        ),
      );
      await tester.pumpWidget(root.app(TramaScreen.document(document)));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(size, isNotNull);
      expect(find.text('toast'), findsOneWidget);
      expect(root.errors, isEmpty);
    });

    testWidgets('emit in init reaches onEvent outside the build', (
      tester,
    ) async {
      final counter = GlobalKey<_CounterState>();
      final root = _Root(onEvent: (_) => counter.currentState!.bump());
      final document = _parse(
        _doc(
          _text('home'),
          on: {
            'init': [
              {'do': 'emit', 'name': 'opened'},
            ],
          },
        ),
      );
      await tester.pumpWidget(
        root.app(_Counter(key: counter, child: TramaScreen.document(document))),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(root.events.single.name, 'opened');
      expect(find.text('bumps 1'), findsOneWidget);
    });

    testWidgets('with SessionHook the init still sees the restored value', (
      tester,
    ) async {
      final root = _Root(setup: (r) => r.sessionHook(_Hook()));
      final document = _parse(
        _doc(
          _text(_expr(r"'x ${x}'")),
          state: {'x': 0},
          on: {
            'init': [
              {'do': 'emit', 'name': 'init', 'data': _expr('x')},
            ],
          },
        ),
      );
      await tester.pumpWidget(root.app(TramaScreen.document(document)));
      await tester.pumpAndSettle();
      expect(root.events.single.data, 5);
      expect(find.text('x 5'), findsOneWidget);
    });

    testWidgets('the defer child also starts after the frame', (
      tester,
    ) async {
      final child = _doc(
        _text('child'),
        on: {
          'init': [
            {'do': 'push', 'route': '/next'},
          ],
        },
      );
      final root = _Root(defer: TramaDeferLoader((request) async => child));
      final document = _parse(
        _doc(
          _column([
            {'type': 'defer', 'source': 'x'},
          ]),
        ),
      );
      await tester.pumpWidget(
        root.app(
          TramaScreen.document(document),
          routes: {'/next': (_) => const Text('next page')},
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('next page'), findsOneWidget);
      expect(root.errors, isEmpty);
    });
  });

  testWidgets('B2: binding.set returns the value written by the middlewares', (
    tester,
  ) async {
    TramaBinding? binding;
    final root = _Root(
      setup: (r) => r
        ..component(
          ComponentDefinition(_bound, (c) {
            binding = c.binding;
            return const SizedBox();
          }),
        )
        ..stateMiddleware(
          StateMiddleware.of(
            (write, next) => write.value == 'veto'
                ? StateWrite.veto
                : next(write.withValue('${write.value}'.toUpperCase())),
          ),
        ),
    );
    await tester.pumpWidget(
      root.app(
        TramaScreen.document(
          _parse(_doc({'type': 't.bound', 'bind': 'v'}, state: {'v': 'a'})),
        ),
      ),
    );
    expect(binding!.set('abc'), 'ABC');
    expect(binding!.set('veto'), 'ABC');
    expect(root.errors, isEmpty);
  });

  group('I1: popRequest', () {
    testWidgets('pop + return true closes only the guarded screen', (
      tester,
    ) async {
      final root = _Root();
      final guarded = _parse(
        _doc(
          _text('guarded'),
          extra: {'canPop': false},
          on: {
            'popRequest': [
              {'do': 'pop', 'result': 'from back'},
              {'do': 'return', 'value': true},
            ],
          },
        ),
      );
      Object? result = 'pending';
      await tester.pumpWidget(
        root.app(
          Builder(
            builder: (context) => PlainButton(
              label: 'open middle',
              onTap: () => Navigator.of(context).push(
                plainRoute<void>(
                  (context) => PlainButton(
                    label: 'open guarded',
                    onTap: () async {
                      result = await Navigator.of(context).push<Object?>(
                        plainRoute((_) => TramaScreen.document(guarded)),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await _tap(tester, 'open middle');
      await _tap(tester, 'open guarded');
      expect(find.text('guarded'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('guarded'), findsNothing);
      expect(find.text('open guarded'), findsOneWidget);
      expect(result, 'from back');
      expect(root.errors, isEmpty);
    });

    testWidgets(
      'without a document guard, an app PopScope that blocks does not '
      'run the popRequest',
      (tester) async {
        final root = _Root();
        final document = _parse(
          _doc(
            _text('screen'),
            extra: {'canPop': true},
            on: {
              'popRequest': [
                {'do': 'emit', 'name': 'ran'},
                {'do': 'return', 'value': true},
              ],
            },
          ),
        );
        await tester.pumpWidget(
          root.app(
            Builder(
              builder: (context) => PlainButton(
                label: 'open',
                onTap: () => Navigator.of(context).push(
                  plainRoute<void>(
                    (_) => PopScope<Object?>(
                      canPop: false,
                      child: TramaScreen.document(document),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await _tap(tester, 'open');
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('screen'), findsOneWidget);
        expect(root.events, isEmpty);
      },
    );

    testWidgets(
      'maybePop with the popRequest still running does not run another',
      (
        tester,
      ) async {
        final gate = Completer<void>();
        var runs = 0;
        final root = _Root(
          setup: (r) => r.action(
            ActionDefinition(_probe, (call) async {
              runs++;
              await gate.future;
              return null;
            }),
          ),
        );
        final document = _parse(
          _doc(
            _text('guarded'),
            extra: {'canPop': false},
            on: {
              'popRequest': [
                {'do': 't.probe'},
                {'do': 'return', 'value': true},
              ],
            },
          ),
        );
        await tester.pumpWidget(
          root.app(
            Builder(
              builder: (context) => PlainButton(
                label: 'open',
                onTap: () => Navigator.of(
                  context,
                ).push(plainRoute<void>((_) => TramaScreen.document(document))),
              ),
            ),
          ),
        );
        await _tap(tester, 'open');
        final navigator = tester.state<NavigatorState>(find.byType(Navigator));
        await navigator.maybePop();
        await navigator.maybePop();
        await tester.pump();
        expect(runs, 1);
        gate.complete();
        await tester.pumpAndSettle();
        expect(find.text('guarded'), findsNothing);
        expect(find.text('open'), findsOneWidget);
      },
    );
  });

  group('I2: onError outside the build', () {
    testWidgets('expression error during the build', (tester) async {
      final counter = GlobalKey<_CounterState>();
      final root = _Root(onError: (_) => counter.currentState!.bump());
      final document = _parse(
        _doc(_text(_expr('n.foo.bar()')), state: {'n': 1}),
      );
      await tester.pumpWidget(
        root.app(_Counter(key: counter, child: TramaScreen.document(document))),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(root.errors.single.kind, ErrorKind.expression);
      expect(find.text('bumps 1'), findsOneWidget);
    });

    testWidgets('invalid parameter in TramaScreen.document', (tester) async {
      final counter = GlobalKey<_CounterState>();
      final root = _Root(onError: (_) => counter.currentState!.bump());
      final document = _parse({
        ..._doc(_text('x')),
        'params': {
          'id': {'type': 'integer', 'required': true},
        },
      });
      await tester.pumpWidget(
        root.app(_Counter(key: counter, child: TramaScreen.document(document))),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(root.errors.single.kind, ErrorKind.load);
      expect(find.text('bumps 1'), findsOneWidget);
    });
  });

  testWidgets(
    'I3: buildContext falls back to the screen context when the node leaves',
    (
      tester,
    ) async {
      final gate = Completer<void>();
      BuildContext? after;
      final root = _Root(
        setup: (r) => r.action(
          ActionDefinition(_probe, (call) async {
            await gate.future;
            after = call.buildContext;
            return null;
          }),
        ),
      );
      final document = _parse(
        _doc(
          _column([
            _button('pay', [
              {'do': 'set', 'path': 'busy', 'value': true},
              {'do': 't.probe'},
            ], when: '!busy'),
            _text('screen'),
          ]),
          state: {'busy': false},
        ),
      );
      await tester.pumpWidget(root.app(TramaScreen.document(document)));
      await tester.tap(find.text('pay'));
      await tester.pump();
      expect(find.text('pay'), findsNothing);
      gate.complete();
      await tester.pump();
      expect(after!.mounted, isTrue);
      expect(after, same(tester.element(find.byType(TramaView))));
    },
  );

  group('I4: children with a key', () {
    testWidgets('keyAt and indexOf follow the keys of the for', (tester) async {
      TramaChildren? children;
      const holder = ComponentSpec('t.holder', children: ChildPolicy.many);
      final root = _Root(
        setup: (r) => r.component(
          ComponentDefinition(holder, (c) {
            children = c.lazyChildren;
            return Column(children: c.children);
          }),
        ),
      );
      await tester.pumpWidget(
        root.app(
          TramaScreen.document(
            _parse(
              _doc(
                {
                  'type': 't.holder',
                  'children': [
                    {
                      'type': 'text',
                      'id': 'row',
                      'for': {'each': 'items', 'key': 'item'},
                      'data': _expr('item'),
                    },
                  ],
                },
                state: {
                  'items': ['a', 'b'],
                },
              ),
            ),
          ),
        ),
      );
      expect(children!.keyAt(1), 'row/b');
      expect(children!.indexOf(const ValueKey<String>('row/b')), 1);
      expect(children!.indexOf(const ValueKey<String>('row/z')), isNull);
      expect(children!.indexOf(const ValueKey<int>(1)), isNull);
    });
  });

  test('I6: start and end follow the text direction', () {
    final start = TramaStyle.alignment('centerStart')!;
    expect(start.resolve(TextDirection.ltr), Alignment.centerLeft);
    expect(start.resolve(TextDirection.rtl), Alignment.centerRight);
    expect(
      TramaStyle.alignment('topEnd')!.resolve(TextDirection.rtl),
      Alignment.topLeft,
    );
    expect(TramaStyle.alignment('topCenter'), Alignment.topCenter);
    expect(TramaStyle.alignment([0.5, -1]), const Alignment(0.5, -1));
  });

  group('I7: screen API', () {
    testWidgets('onController delivers the controller, null on reopen and '
        'nothing after the page leaves', (tester) async {
      final files = _publish('shop', {
        'screen': _doc(
          _text(_expr(r"'n ${n}'")),
          id: 'shop/screen',
          state: {'n': 0},
          on: {
            'ping': [
              {'do': 'set', 'path': 'n', 'value': _expr('n + 1')},
            ],
          },
        ),
        'other': _doc(_text('other'), id: 'shop/other'),
      });
      final root = _Root(remote: MapSource(files));
      final seen = <TramaController?>[];
      var page = true;
      var id = 'shop/screen';
      late StateSetter outer;
      await tester.pumpWidget(
        root.app(
          StatefulBuilder(
            builder: (context, setOuter) {
              outer = setOuter;
              if (!page) return const Text('fora');
              // The page of the documented pattern: setState in onController.
              return StatefulBuilder(
                builder: (context, setState) => TramaScreen(
                  id,
                  onController: (controller) =>
                      setState(() => seen.add(controller)),
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(seen, hasLength(1));
      await seen.single!.dispatch('ping');
      await tester.pump();
      expect(find.text('n 1'), findsOneWidget);

      outer(() => id = 'shop/other');
      await tester.pumpAndSettle();
      expect(find.text('other'), findsOneWidget);
      expect(seen, [isNotNull, isNull, isNotNull]);

      // The page goes away with the screen: no call after its dispose.
      outer(() => page = false);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(seen, hasLength(3));
    });

    testWidgets('TramaFlutter default placeholder and errorBuilder, also '
        'on the page opened by push', (tester) async {
      final gate = _Gate(
        MapSource(
          _publish('shop', {
            'a': _doc(
              _button('go', [
                {'do': 'push', 'screen': 'shop/b'},
              ]),
              id: 'shop/a',
            ),
            'b': _doc(_text('screen b'), id: 'shop/b'),
          }),
        ),
      );
      final root = _Root(
        remote: gate,
        placeholder: const Text('loading'),
        errorBuilder: (context, error) => const Text('failed'),
      );
      await tester.pumpWidget(root.app(const TramaScreen('shop/a')));
      expect(find.text('loading'), findsOneWidget);
      gate.open();
      await tester.pumpAndSettle();
      gate.gate = Completer<void>();
      await tester.tap(find.text('go'));
      await tester.pump();
      await tester.pump();
      expect(find.text('loading'), findsOneWidget);
      gate.open();
      await tester.pumpAndSettle();
      expect(find.text('screen b'), findsOneWidget);
    });

    testWidgets('TramaFlutter default errorBuilder', (tester) async {
      final root = _Root(
        remote: MapSource(const {}),
        errorBuilder: (context, error) => const Text('failed'),
      );
      await tester.pumpWidget(root.app(const TramaScreen('invalid')));
      await tester.pumpAndSettle();
      expect(find.text('failed'), findsOneWidget);
    });

    testWidgets('TramaPage.route and openTramaScreen accept placeholder and '
        'errorBuilder', (tester) async {
      final gate = _Gate(
        MapSource(
          _publish('shop', {'b': _doc(_text('screen b'), id: 'shop/b')}),
        ),
      );
      final root = _Root(remote: gate);
      late BuildContext native;
      await tester.pumpWidget(
        root.app(
          Builder(
            builder: (context) {
              native = context;
              return const Text('host page');
            },
          ),
        ),
      );
      unawaited(
        Navigator.of(native).push(
          TramaPage.route(
            'shop/b',
            trama: root.trama,
            placeholder: const Text('waiting b'),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('waiting b'), findsOneWidget);
      unawaited(
        openTramaScreen(
          native,
          'nothing',
          errorBuilder: (context, error) => const Text('no screen'),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('no screen'), findsOneWidget);
      gate.open();
      await tester.pumpAndSettle();
    });

    testWidgets('TramaFlutter unknownBuilder and nodeErrorBuilder', (
      tester,
    ) async {
      final root = _Root(
        setup: (r) => r.component(
          ComponentDefinition(_boom, (c) => throw StateError('boom')),
        ),
        unknownBuilder: (context, type) => Text('? $type'),
        nodeErrorBuilder: (context, error) => const Text('broke'),
      );
      await tester.pumpWidget(
        root.app(
          TramaScreen.document(
            _parse(
              _doc(
                _column([
                  {'type': 'x.nothing'},
                  {'type': 't.boom'},
                ]),
              ),
            ),
          ),
        ),
      );
      expect(find.text('? x.nothing'), findsOneWidget);
      expect(find.text('broke'), findsOneWidget);
    });

    testWidgets('TramaPage.documentRoute returns the pop', (tester) async {
      final root = _Root();
      final local = _parse(
        _doc(
          _button('confirm', [
            {'do': 'pop', 'result': 'yes'},
          ]),
          id: 'local/confirm',
        ),
      );
      late BuildContext native;
      await tester.pumpWidget(
        root.app(
          Builder(
            builder: (context) {
              native = context;
              return const Text('host page');
            },
          ),
        ),
      );
      final result = Navigator.of(native)
          .push(TramaPage.documentRoute(local, trama: root.trama));
      await tester.pumpAndSettle();
      await _tap(tester, 'confirm');
      expect(await result, 'yes');
      expect(find.text('host page'), findsOneWidget);
    });
  });

  testWidgets('M1: TramaScreen.json with an equal new map keeps the screen', (
    tester,
  ) async {
    final root = _Root();
    var label = 'more';
    Map<String, Object?> json() => _doc(
      _button(label, [
        {'do': 'set', 'path': 'n', 'value': _expr('n + 1')},
      ]),
      state: {'n': 0},
      on: {
        'init': [
          {'do': 'emit', 'name': 'opened'},
        ],
      },
    );
    late StateSetter rebuild;
    await tester.pumpWidget(
      root.app(
        StatefulBuilder(
          builder: (context, setState) {
            rebuild = setState;
            return TramaScreen.json(json());
          },
        ),
      ),
    );
    await tester.pump();
    await _tap(tester, 'more');
    rebuild(() {});
    await tester.pumpAndSettle();
    expect(root.events, hasLength(1));
    rebuild(() => label = 'other');
    await tester.pumpAndSettle();
    expect(find.text('other'), findsOneWidget);
    expect(root.events, hasLength(2));
  });

  testWidgets(
    'M2: replace that starts guarding the exit keeps the state of the '
    'nodes',
    (tester) async {
      final root = _Root();
      final open = _parse(
        _doc(
          _column([
            {'type': 'textField', 'id': 'field', 'bind': 'text'},
          ]),
          state: {'text': ''},
        ),
      );
      final guarded = _parse({
        ..._doc(
          _column([
            {'type': 'textField', 'id': 'field', 'bind': 'text'},
          ]),
          state: {'text': ''},
        ),
        'canPop': false,
      });
      final controller = root.trama.controller(open);
      addTearDown(controller.dispose);
      await tester.pumpWidget(root.app(TramaView(controller: controller)));
      await tester.enterText(find.byType(EditableText), 'draft');
      await tester.pump();
      final before = tester.state<EditableTextState>(find.byType(EditableText));
      controller.replace(guarded, keepState: true);
      await tester.pump();
      final after = tester.state<EditableTextState>(find.byType(EditableText));
      expect(after, same(before));
      expect(find.text('draft'), findsOneWidget);
    },
  );

  testWidgets(
    'M3: reading a prop after the build is a contract error in debug',
    (
      tester,
    ) async {
      final root = _Root(
        setup: (r) => r.component(
          ComponentDefinition(
            _late,
            (c) => LayoutBuilder(builder: (_, _) => Text(c.string('x') ?? '')),
          ),
        ),
      );
      await tester.pumpWidget(
        root.app(
          TramaScreen.document(_parse(_doc({'type': 't.late', 'x': 'a'}))),
        ),
      );
      expect(tester.takeException(), isA<AssertionError>());
    },
  );

  testWidgets('M4: pop does not make the TramaScreen depend on the route', (
    tester,
  ) async {
    final root = _Root();
    final document = _parse(
      _doc(
        _button('close', [
          {'do': 'pop'},
        ]),
      ),
    );
    late BuildContext native;
    await tester.pumpWidget(
      root.app(
        Builder(
          builder: (context) {
            native = context;
            return TramaScreen.document(document);
          },
        ),
      ),
    );
    await _tap(tester, 'close');
    expect(root.errors.single.kind, ErrorKind.action);
    final before = tester.widget(find.byType(TramaView));
    unawaited(
      Navigator.of(native).push(plainRoute<void>((_) => const Text('topo'))),
    );
    await tester.pumpAndSettle();
    final after = tester.widget(find.byType(TramaView, skipOffstage: false));
    expect(after, same(before));
  });

  test('M5: the default TramaPage route has no animation', () {
    final route = TramaPage.route('shop/a') as PageRouteBuilder<Object?>;
    expect(route.transitionDuration, Duration.zero);
    expect(route.reverseTransitionDuration, Duration.zero);
  });

  testWidgets(
    'M7: after the view leaves, the action does not receive a dead context',
    (
      tester,
    ) async {
      final calls = <BuildContext?>[];
      final root = _Root(
        setup: (r) => r.action(
          ActionDefinition(_probe, (call) {
            calls.add(call.buildContext);
            return null;
          }),
        ),
      );
      final controller = root.trama.controller(
        _parse(
          _doc(
            _text('x'),
            on: {
              'ping': [
                {'do': 't.probe'},
              ],
            },
          ),
        ),
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(root.app(TramaView(controller: controller)));
      await controller.dispatch('ping');
      await tester.pumpWidget(root.app(const Text('no screen')));
      await controller.dispatch('ping');
      expect(calls, hasLength(2));
      expect(calls.first, isNotNull);
      expect(calls.last, isNull);
    },
  );

  testWidgets('M10: replace reports the unknown component again', (
    tester,
  ) async {
    final root = _Root();
    final controller = root.trama.controller(
      _parse(_doc({'type': 'x.one', 'id': 'n'})),
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(root.app(TramaView(controller: controller)));
    controller.replace(_parse(_doc({'type': 'x.two', 'id': 'n'})));
    await tester.pump();
    expect(
      [for (final error in root.errors) error.message],
      ['unknown component "x.one"', 'unknown component "x.two"'],
    );
  });

  testWidgets('M11: retryDeferred loads again the defer that failed', (
    tester,
  ) async {
    var attempts = 0;
    final root = _Root(
      defer: TramaDeferLoader((request) async {
        attempts++;
        if (attempts == 1) throw StateError('fora do ar');
        return _doc(_text('promo'));
      }),
    );
    final controller = root.trama.controller(
      _parse(
        _doc(
          _column([
            {
              'type': 'defer',
              'source': 'promo/banner',
              'slots': {'error': _text('no promo')},
            },
          ]),
        ),
      ),
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(root.app(TramaView(controller: controller)));
    await tester.pumpAndSettle();
    expect(find.text('no promo'), findsOneWidget);
    controller.retryDeferred();
    await tester.pumpAndSettle();
    expect(find.text('promo'), findsOneWidget);
    expect(attempts, 2);
    controller.retryDeferred();
    await tester.pumpAndSettle();
    expect(attempts, 2);
  });
}
