import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trama/export.dart' show sha256;
import 'package:trama_flutter/trama_flutter.dart';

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
  group('B1: on.init roda depois do quadro, sem gancho', () {
    testWidgets('push de rota no init abre a rota', (tester) async {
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

    testWidgets('ação do app no init usa o contexto (Overlay, MediaQuery)', (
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

    testWidgets('emit no init chega ao onEvent fora do build', (tester) async {
      final counter = GlobalKey<_CounterState>();
      final root = _Root(onEvent: (_) => counter.currentState!.bump());
      final document = _parse(
        _doc(
          _text('home'),
          on: {
            'init': [
              {'do': 'emit', 'name': 'aberta'},
            ],
          },
        ),
      );
      await tester.pumpWidget(
        root.app(_Counter(key: counter, child: TramaScreen.document(document))),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(root.events.single.name, 'aberta');
      expect(find.text('bumps 1'), findsOneWidget);
    });

    testWidgets('com SessionHook o init ainda vê o valor restaurado', (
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

    testWidgets('o filho de defer também começa depois do quadro', (
      tester,
    ) async {
      final child = _doc(
        _text('filho'),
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

  testWidgets('B2: binding.set devolve o valor gravado pelos middlewares', (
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
    testWidgets('pop + return true fecha só a tela guardada', (tester) async {
      final root = _Root();
      final guarded = _parse(
        _doc(
          _text('guardada'),
          extra: {'canPop': false},
          on: {
            'popRequest': [
              {'do': 'pop', 'result': 'do voltar'},
              {'do': 'return', 'value': true},
            ],
          },
        ),
      );
      Object? result = 'pendente';
      await tester.pumpWidget(
        root.app(
          Builder(
            builder: (context) => PlainButton(
              label: 'abrir meio',
              onTap: () => Navigator.of(context).push(
                plainRoute<void>(
                  (context) => PlainButton(
                    label: 'abrir guardada',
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
      await _tap(tester, 'abrir meio');
      await _tap(tester, 'abrir guardada');
      expect(find.text('guardada'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('guardada'), findsNothing);
      expect(find.text('abrir guardada'), findsOneWidget);
      expect(result, 'do voltar');
      expect(root.errors, isEmpty);
    });

    testWidgets('sem guarda do documento, um PopScope do app que bloqueia não '
        'roda o popRequest', (tester) async {
      final root = _Root();
      final document = _parse(
        _doc(
          _text('tela'),
          extra: {'canPop': true},
          on: {
            'popRequest': [
              {'do': 'emit', 'name': 'rodou'},
              {'do': 'return', 'value': true},
            ],
          },
        ),
      );
      await tester.pumpWidget(
        root.app(
          Builder(
            builder: (context) => PlainButton(
              label: 'abrir',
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
      await _tap(tester, 'abrir');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('tela'), findsOneWidget);
      expect(root.events, isEmpty);
    });

    testWidgets('maybePop com o popRequest ainda rodando não roda outro', (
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
          _text('guardada'),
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
              label: 'abrir',
              onTap: () => Navigator.of(
                context,
              ).push(plainRoute<void>((_) => TramaScreen.document(document))),
            ),
          ),
        ),
      );
      await _tap(tester, 'abrir');
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      await navigator.maybePop();
      await navigator.maybePop();
      await tester.pump();
      expect(runs, 1);
      gate.complete();
      await tester.pumpAndSettle();
      expect(find.text('guardada'), findsNothing);
      expect(find.text('abrir'), findsOneWidget);
    });
  });

  group('I2: onError fora do build', () {
    testWidgets('erro de expressão durante o build', (tester) async {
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

    testWidgets('parâmetro inválido em TramaScreen.document', (tester) async {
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

  testWidgets('I3: buildContext cai no contexto da tela quando o nó sai', (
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
          _button('pagar', [
            {'do': 'set', 'path': 'busy', 'value': true},
            {'do': 't.probe'},
          ], when: '!busy'),
          _text('tela'),
        ]),
        state: {'busy': false},
      ),
    );
    await tester.pumpWidget(root.app(TramaScreen.document(document)));
    await tester.tap(find.text('pagar'));
    await tester.pump();
    expect(find.text('pagar'), findsNothing);
    gate.complete();
    await tester.pump();
    expect(after!.mounted, isTrue);
    expect(after, same(tester.element(find.byType(TramaView))));
  });

  group('I4: filhos com chave', () {
    testWidgets('keyAt e indexOf seguem as chaves do for', (tester) async {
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

  test('I6: start e end seguem a direção do texto', () {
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

  group('I7: API da tela', () {
    testWidgets('onController entrega o controlador, null ao reabrir e '
        'nada depois que a página sai', (tester) async {
      final files = _publish('loja', {
        'tela': _doc(
          _text(_expr(r"'n ${n}'")),
          id: 'loja/tela',
          state: {'n': 0},
          on: {
            'ping': [
              {'do': 'set', 'path': 'n', 'value': _expr('n + 1')},
            ],
          },
        ),
        'outra': _doc(_text('outra'), id: 'loja/outra'),
      });
      final root = _Root(remote: MapSource(files));
      final seen = <TramaController?>[];
      var page = true;
      var id = 'loja/tela';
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

      outer(() => id = 'loja/outra');
      await tester.pumpAndSettle();
      expect(find.text('outra'), findsOneWidget);
      expect(seen, [isNotNull, isNull, isNotNull]);

      // The page goes away with the screen: no call after its dispose.
      outer(() => page = false);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(seen, hasLength(3));
    });

    testWidgets('placeholder e errorBuilder padrão do TramaFlutter, também '
        'na página aberta por push', (tester) async {
      final gate = _Gate(
        MapSource(
          _publish('loja', {
            'a': _doc(
              _button('ir', [
                {'do': 'push', 'screen': 'loja/b'},
              ]),
              id: 'loja/a',
            ),
            'b': _doc(_text('tela b'), id: 'loja/b'),
          }),
        ),
      );
      final root = _Root(
        remote: gate,
        placeholder: const Text('carregando'),
        errorBuilder: (context, error) => const Text('falhou'),
      );
      await tester.pumpWidget(root.app(const TramaScreen('loja/a')));
      expect(find.text('carregando'), findsOneWidget);
      gate.open();
      await tester.pumpAndSettle();
      gate.gate = Completer<void>();
      await tester.tap(find.text('ir'));
      await tester.pump();
      await tester.pump();
      expect(find.text('carregando'), findsOneWidget);
      gate.open();
      await tester.pumpAndSettle();
      expect(find.text('tela b'), findsOneWidget);
    });

    testWidgets('errorBuilder padrão do TramaFlutter', (tester) async {
      final root = _Root(
        remote: MapSource(const {}),
        errorBuilder: (context, error) => const Text('falhou'),
      );
      await tester.pumpWidget(root.app(const TramaScreen('inválido')));
      await tester.pumpAndSettle();
      expect(find.text('falhou'), findsOneWidget);
    });

    testWidgets('TramaPage.route e openTramaScreen aceitam placeholder e '
        'errorBuilder', (tester) async {
      final gate = _Gate(
        MapSource(_publish('loja', {'b': _doc(_text('tela b'), id: 'loja/b')})),
      );
      final root = _Root(remote: gate);
      late BuildContext native;
      await tester.pumpWidget(
        root.app(
          Builder(
            builder: (context) {
              native = context;
              return const Text('nativo');
            },
          ),
        ),
      );
      unawaited(
        Navigator.of(native).push(
          TramaPage.route(
            'loja/b',
            trama: root.trama,
            placeholder: const Text('esperando b'),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('esperando b'), findsOneWidget);
      unawaited(
        openTramaScreen(
          native,
          'nada',
          errorBuilder: (context, error) => const Text('sem tela'),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('sem tela'), findsOneWidget);
      gate.open();
      await tester.pumpAndSettle();
    });

    testWidgets('unknownBuilder e nodeErrorBuilder do TramaFlutter', (
      tester,
    ) async {
      final root = _Root(
        setup: (r) => r.component(
          ComponentDefinition(_boom, (c) => throw StateError('boom')),
        ),
        unknownBuilder: (context, type) => Text('? $type'),
        nodeErrorBuilder: (context, error) => const Text('quebrou'),
      );
      await tester.pumpWidget(
        root.app(
          TramaScreen.document(
            _parse(
              _doc(
                _column([
                  {'type': 'x.nada'},
                  {'type': 't.boom'},
                ]),
              ),
            ),
          ),
        ),
      );
      expect(find.text('? x.nada'), findsOneWidget);
      expect(find.text('quebrou'), findsOneWidget);
    });

    testWidgets('TramaPage.documentRoute devolve o pop', (tester) async {
      final root = _Root();
      final local = _parse(
        _doc(
          _button('confirmar', [
            {'do': 'pop', 'result': 'sim'},
          ]),
          id: 'local/confirmar',
        ),
      );
      late BuildContext native;
      await tester.pumpWidget(
        root.app(
          Builder(
            builder: (context) {
              native = context;
              return const Text('nativo');
            },
          ),
        ),
      );
      final result = Navigator.of(native)
          .push(TramaPage.documentRoute(local, trama: root.trama));
      await tester.pumpAndSettle();
      await _tap(tester, 'confirmar');
      expect(await result, 'sim');
      expect(find.text('nativo'), findsOneWidget);
    });
  });

  testWidgets('M1: TramaScreen.json com mapa novo igual mantém a tela', (
    tester,
  ) async {
    final root = _Root();
    var label = 'mais';
    Map<String, Object?> json() => _doc(
      _button(label, [
        {'do': 'set', 'path': 'n', 'value': _expr('n + 1')},
      ]),
      state: {'n': 0},
      on: {
        'init': [
          {'do': 'emit', 'name': 'aberta'},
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
    await _tap(tester, 'mais');
    rebuild(() {});
    await tester.pumpAndSettle();
    expect(root.events, hasLength(1));
    rebuild(() => label = 'outro');
    await tester.pumpAndSettle();
    expect(find.text('outro'), findsOneWidget);
    expect(root.events, hasLength(2));
  });

  testWidgets('M2: replace que passa a guardar a saída mantém o estado dos '
      'nós', (tester) async {
    final root = _Root();
    final open = _parse(
      _doc(
        _column([
          {'type': 'textField', 'id': 'campo', 'bind': 'texto'},
        ]),
        state: {'texto': ''},
      ),
    );
    final guarded = _parse({
      ..._doc(
        _column([
          {'type': 'textField', 'id': 'campo', 'bind': 'texto'},
        ]),
        state: {'texto': ''},
      ),
      'canPop': false,
    });
    final controller = root.trama.controller(open);
    addTearDown(controller.dispose);
    await tester.pumpWidget(root.app(TramaView(controller: controller)));
    await tester.enterText(find.byType(EditableText), 'rascunho');
    await tester.pump();
    final before = tester.state<EditableTextState>(find.byType(EditableText));
    controller.replace(guarded, keepState: true);
    await tester.pump();
    final after = tester.state<EditableTextState>(find.byType(EditableText));
    expect(after, same(before));
    expect(find.text('rascunho'), findsOneWidget);
  });

  testWidgets('M3: ler prop depois do build é erro de contrato em debug', (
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
  });

  testWidgets('M4: pop não faz a TramaScreen depender da rota', (
    tester,
  ) async {
    final root = _Root();
    final document = _parse(
      _doc(
        _button('fechar', [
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
    await _tap(tester, 'fechar');
    expect(root.errors.single.kind, ErrorKind.action);
    final before = tester.widget(find.byType(TramaView));
    unawaited(
      Navigator.of(native).push(plainRoute<void>((_) => const Text('topo'))),
    );
    await tester.pumpAndSettle();
    final after = tester.widget(find.byType(TramaView, skipOffstage: false));
    expect(after, same(before));
  });

  test('M5: a rota padrão da TramaPage não tem animação', () {
    final route = TramaPage.route('loja/a') as PageRouteBuilder<Object?>;
    expect(route.transitionDuration, Duration.zero);
    expect(route.reverseTransitionDuration, Duration.zero);
  });

  testWidgets('M7: depois que a view sai, a ação não recebe contexto morto', (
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
    await tester.pumpWidget(root.app(const Text('sem tela')));
    await controller.dispatch('ping');
    expect(calls, hasLength(2));
    expect(calls.first, isNotNull);
    expect(calls.last, isNull);
  });

  testWidgets('M10: replace reporta de novo o componente desconhecido', (
    tester,
  ) async {
    final root = _Root();
    final controller = root.trama.controller(
      _parse(_doc({'type': 'x.um', 'id': 'n'})),
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(root.app(TramaView(controller: controller)));
    controller.replace(_parse(_doc({'type': 'x.dois', 'id': 'n'})));
    await tester.pump();
    expect(
      [for (final error in root.errors) error.message],
      ['unknown component "x.um"', 'unknown component "x.dois"'],
    );
  });

  testWidgets('M11: retryDeferred carrega de novo o defer que falhou', (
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
              'slots': {'error': _text('sem promo')},
            },
          ]),
        ),
      ),
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(root.app(TramaView(controller: controller)));
    await tester.pumpAndSettle();
    expect(find.text('sem promo'), findsOneWidget);
    controller.retryDeferred();
    await tester.pumpAndSettle();
    expect(find.text('promo'), findsOneWidget);
    expect(attempts, 2);
    controller.retryDeferred();
    await tester.pumpAndSettle();
    expect(attempts, 2);
  });
}
