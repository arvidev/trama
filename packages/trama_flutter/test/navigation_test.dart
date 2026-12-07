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
    'state': {'cor': '-', 'volta': '-', 'erro': '-'},
    'root': _column([
      _text(_expr(r"'cor ${cor}'")),
      _text(_expr(r"'volta ${volta}'")),
      _text(_expr(r"'erro ${erro}'")),
      _button('nativa', [
        {
          'do': 'push',
          'route': '/nativa',
          'arguments': {'de': 'a'},
          'as': 'r',
        },
        {'do': 'set', 'path': 'cor', 'value': _expr("r ?? 'nada'")},
      ]),
      _button('abrir b', [
        {
          'do': 'push',
          'screen': 'ns/b',
          'params': {'n': 2},
          'as': 'r',
        },
        {
          'do': 'set',
          'path': 'volta',
          'value': _expr("r == null ? 'nada' : r.soma"),
        },
      ]),
      _button('trocar', [
        {
          'do': 'pushReplacement',
          'screen': 'ns/b',
          'params': {'n': 9},
        },
      ]),
      _button('fechar a', [
        {
          'do': 'pop',
          'result': 'a',
          'onError': [
            {'do': 'set', 'path': 'erro', 'value': _expr('error.type')},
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
      _button('fechar b', [
        {
          'do': 'pop',
          'result': {'soma': _expr('params.n + 1')},
        },
      ]),
      _button('c de b', [
        {'do': 'push', 'screen': 'ns/c'},
      ]),
    ]),
  },
  'c': {
    'sdui': 1,
    'id': 'ns/c',
    'state': {'erro': '-', 'pode': '-', 'fechou': '-'},
    'root': _column([
      _text('c'),
      _text(_expr(r"'erro ${erro}'")),
      _text(_expr(r"'pode ${pode}'")),
      _button('até a', [
        {'do': 'popUntil', 'until': 'ns/a'},
      ]),
      _button('até a primeira', [
        {'do': 'popUntil', 'until': 'first'},
      ]),
      _button('até sumida', [
        {
          'do': 'popUntil',
          'until': 'ns/sumida',
          'onError': [
            {'do': 'set', 'path': 'erro', 'value': _expr('error.type')},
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
      _button('recibo', [
        {
          'do': 'popAndPush',
          'route': '/nativa',
          'arguments': 'recibo',
          'result': 'trocou',
        },
      ]),
      _button('pode voltar', [
        {'do': 'canPop', 'as': 'r'},
        {'do': 'set', 'path': 'pode', 'value': _expr('r')},
      ]),
      _button('talvez', [
        {'do': 'maybePop', 'result': 'talvez', 'as': 'r'},
      ]),
    ]),
  },
  'dialogos': {
    'sdui': 1,
    'id': 'ns/dialogos',
    'state': {'n': 0, 'r': '-'},
    'root': _column([
      _text(_expr(r"'n ${n}'")),
      _text(_expr(r"'r ${r}'")),
      _button('diálogo', [
        {
          'do': 'showGeneralDialog',
          'barrierDismissible': true,
          'transitionDuration': 0,
          'child': _column([
            _text(_expr(r"'no diálogo ${n}'")),
            _button('mais', [
              {'do': 'set', 'path': 'n', 'value': _expr('n + 1')},
            ]),
            _button('ok', [
              {'do': 'pop', 'result': _expr('n * 10')},
            ]),
          ]),
          'as': 'x',
        },
        {'do': 'set', 'path': 'r', 'value': _expr("x ?? 'nada'")},
      ]),
      _button('diálogo tela', [
        {
          'do': 'showGeneralDialog',
          'screen': 'ns/b',
          'params': {'n': 1},
          'as': 'x',
        },
        {'do': 'set', 'path': 'r', 'value': _expr('x.soma')},
      ]),
      _button('diálogo página', [
        {
          'do': 'showGeneralDialog',
          'route': '/pagina',
          'arguments': 'arg',
          'as': 'x',
        },
        {'do': 'set', 'path': 'r', 'value': _expr('x')},
      ]),
      _button('diálogo que some', [
        {
          'do': 'showGeneralDialog',
          'child': _text('vai sumir'),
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
                'child': _text('só um'),
              },
            ],
          },
        },
        'children': [_text('diálogo restart')],
      },
    ]),
  },
  'guarda': {
    'sdui': 1,
    'id': 'ns/guarda',
    'state': {'sujo': false, 'pedidos': 0},
    'canPop': _expr('!sujo'),
    'on': {
      'popRequest': [
        {'do': 'set', 'path': 'pedidos', 'value': _expr('pedidos + 1')},
        {
          'do': 'if',
          'when': 'pedidos >= 2',
          'then': [
            {'do': 'return', 'value': true},
          ],
        },
      ],
    },
    'root': _column([
      _text(_expr(r"'pedidos ${pedidos}'")),
      _button('sujar', [
        {'do': 'set', 'path': 'sujo', 'value': true},
      ]),
    ]),
  },
  'com_defer': {
    'sdui': 1,
    'id': 'ns/com_defer',
    'root': _column([
      _text('pai'),
      {
        'type': 'defer',
        'source': 'ns/b',
        'params': {'n': 7},
      },
    ]),
  },
  'trava': {
    'sdui': 1,
    'id': 'ns/trava',
    'canPop': false,
    'root': _text('travada'),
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
          label: 'voltar $title',
          onTap: () => Navigator.of(context).pop(result),
        ),
        if (onTrama != null)
          PlainButton(
            label: 'trama de $title',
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
        '/nativa' => plainRoute<Object?>(
          (_) => _Native(
            title: 'nativa',
            result: 'azul',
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
    title: 'início',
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

  testWidgets('trama abre rota nativa; o pop(valor) volta em as e muda o '
      'texto', (tester) async {
    final h = _Harness();
    await tester.pumpWidget(h.app(const TramaScreen('ns/a')));
    await tester.pumpAndSettle();
    expect(find.text('cor -'), findsOneWidget);

    await _tap(tester, 'nativa');
    expect(find.text('nativa {de: a}'), findsOneWidget);
    await _tap(tester, 'voltar nativa');

    expect(find.text('cor azul'), findsOneWidget);
    expect(h.navigations, ['push /nativa']);
    expect(h.observer.of<Navigated>().single.result, 'azul');
    expect(h.errors, isEmpty);
  });

  testWidgets('onRoute do TramaFlutter resolve a rota antes do pushNamed', (
    tester,
  ) async {
    final h = _Harness(
      onRoute: (settings) => settings.name == '/nativa'
          ? plainRoute<Object?>(
              (_) => const _Native(title: 'resolvida', result: 'rosa'),
            )
          : null,
    );
    await tester.pumpWidget(h.app(const TramaScreen('ns/a')));
    await tester.pumpAndSettle();
    await _tap(tester, 'nativa');
    expect(find.text('resolvida null'), findsOneWidget);
    await _tap(tester, 'voltar resolvida');
    expect(find.text('cor rosa'), findsOneWidget);
  });

  testWidgets('voltar pelo sistema na rota nativa devolve null', (
    tester,
  ) async {
    final h = _Harness();
    await tester.pumpWidget(h.app(const TramaScreen('ns/a')));
    await tester.pumpAndSettle();
    await _tap(tester, 'nativa');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('cor nada'), findsOneWidget);
  });

  testWidgets('trama abre trama com params; o pop(valor) volta para a '
      'primeira', (tester) async {
    final h = _Harness();
    await tester.pumpWidget(h.app(const TramaScreen('ns/a')));
    await tester.pumpAndSettle();

    await _tap(tester, 'abrir b');
    expect(find.text('b 2'), findsOneWidget);
    await _tap(tester, 'fechar b');

    expect(find.text('b 2'), findsNothing);
    expect(find.text('volta 3'), findsOneWidget);
    expect(h.navigations, ['push ns/b', 'pop {soma: 3}']);
    expect(h.observer.of<ScreenClosed>().map((e) => e.screen), ['ns/b']);
    expect(h.errors, isEmpty);
  });

  testWidgets('pageRoute do TramaFlutter monta a rota da TramaPage', (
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
    await _tap(tester, 'abrir b');
    expect(find.text('b 2'), findsOneWidget);
    expect(settings.single.name, 'ns/b');
    expect(settings.single.arguments, {'n': 2});
    await _tap(tester, 'fechar b');
    expect(find.text('volta 3'), findsOneWidget);
  });

  testWidgets('nativo empurra TramaPage e recebe o pop pelo Future do '
      'push', (tester) async {
    final h = _Harness();
    late BuildContext native;
    await tester.pumpWidget(
      h.app(
        Builder(
          builder: (context) {
            native = context;
            return const Text('nativo');
          },
        ),
      ),
    );
    final result = Navigator.of(native)
        .push(TramaPage.route('ns/b', params: {'n': 5}));
    await tester.pumpAndSettle();
    expect(find.text('b 5'), findsOneWidget);
    await _tap(tester, 'fechar b');
    expect(await result, {'soma': 6});
    expect(find.text('nativo'), findsOneWidget);

    final again = openTramaScreen(native, 'ns/b', params: {'n': 1});
    await tester.pumpAndSettle();
    await _tap(tester, 'fechar b');
    expect(await again, {'soma': 2});
  });

  testWidgets('cadeia nativa → trama → nativa → trama volta em ordem, com '
      'o botão voltar do sistema', (tester) async {
    final h = _Harness();
    await tester.pumpWidget(h.app(h.home()));
    expect(find.text('início null'), findsOneWidget);

    await _tap(tester, 'trama de início');
    expect(find.text('cor -'), findsOneWidget);

    await _tap(tester, 'nativa');
    expect(find.text('nativa {de: a}'), findsOneWidget);

    await _tap(tester, 'trama de nativa');
    expect(find.text('b 4'), findsOneWidget);

    await _tap(tester, 'fechar b');
    expect(find.text('nativa {de: a}'), findsOneWidget);
    expect(_received, [
      {'soma': 5},
    ]);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('cor nada'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('início null'), findsOneWidget);
    expect(_received, [
      {'soma': 5},
      null,
    ]);
    expect(h.navigations, ['push /nativa', 'pop {soma: 5}']);
    expect(h.errors, isEmpty);
  });

  testWidgets('pushReplacement troca a tela; quem abriu recebe null', (
    tester,
  ) async {
    final h = _Harness();
    await tester.pumpWidget(h.app(h.home()));
    await _tap(tester, 'trama de início');
    await _tap(tester, 'trocar');

    expect(find.text('b 9'), findsOneWidget);
    expect(find.text('cor -'), findsNothing);
    expect(_received, [null]);
    expect(h.observer.of<ScreenClosed>().map((e) => e.screen), ['ns/a']);

    await _tap(tester, 'fechar b');
    expect(find.text('início null'), findsOneWidget);
    expect(h.navigations, ['replace ns/b', 'pop {soma: 10}']);
  });

  testWidgets('pop na primeira rota é erro claro', (tester) async {
    final h = _Harness();
    await tester.pumpWidget(h.app(const TramaScreen('ns/a')));
    await tester.pumpAndSettle();
    await _tap(tester, 'fechar a');
    expect(find.text('erro action'), findsOneWidget);
    expect(find.text('cor -'), findsOneWidget);
  });

  testWidgets('filho de defer navega com o navegador da tela pai', (
    tester,
  ) async {
    final h = _Harness();
    late BuildContext native;
    await tester.pumpWidget(
      h.app(
        Builder(
          builder: (context) {
            native = context;
            return const Text('nativo');
          },
        ),
      ),
    );
    final result = openTramaScreen(native, 'ns/com_defer');
    await tester.pumpAndSettle();
    expect(find.text('pai'), findsOneWidget);
    expect(find.text('b 7'), findsOneWidget);
    await _tap(tester, 'fechar b');
    expect(find.text('nativo'), findsOneWidget);
    expect(await result, {'soma': 8});
  });

  testWidgets('TramaView embutida navega com o FlutterNavigator recebido', (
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
    await _tap(tester, 'abrir b');
    await _tap(tester, 'fechar b');
    expect(find.text('volta 3'), findsOneWidget);
    expect(controller.navigator, isA<FlutterNavigator>());
  });

  testWidgets('TramaView sem navegador navega sobre a própria rota (M6)', (
    tester,
  ) async {
    final h = _Harness();
    final document = TramaDocument.parse(
      jsonDecode(utf8.decode(_files['ns/files/a.json']!)) as Object,
    );
    final controller = h.trama.controller(document);
    addTearDown(controller.dispose);
    await tester.pumpWidget(h.app(TramaView(controller: controller)));
    await _tap(tester, 'abrir b');
    expect(find.text('b 2'), findsOneWidget);
    await _tap(tester, 'fechar b');
    expect(find.text('volta 3'), findsOneWidget);
    expect(controller.navigator, isA<FlutterNavigator>());
    expect(h.errors, isEmpty);
  });

  group('métodos do Navigator', () {
    Future<void> abrirC(WidgetTester tester, _Harness h) async {
      await tester.pumpWidget(h.app(h.home()));
      await _tap(tester, 'trama de início');
      await _tap(tester, 'abrir b');
      await _tap(tester, 'c de b');
      expect(find.text('c'), findsOneWidget);
    }

    testWidgets('popUntil por id de tela atravessa rotas trama', (
      tester,
    ) async {
      final h = _Harness();
      await abrirC(tester, h);
      await _tap(tester, 'até a');
      expect(find.text('cor -'), findsOneWidget);
      expect(find.text('volta nada'), findsOneWidget);
    });

    testWidgets('popUntil first volta à rota nativa inicial', (tester) async {
      final h = _Harness();
      await abrirC(tester, h);
      await _tap(tester, 'até a primeira');
      expect(find.text('início null'), findsOneWidget);
    });

    testWidgets('popUntil sem rota com o nome para na primeira e falha', (
      tester,
    ) async {
      final h = _Harness();
      await tester.pumpWidget(h.app(const TramaScreen('ns/c')));
      await tester.pumpAndSettle();
      await _tap(tester, 'até sumida');
      expect(find.text('erro route-match'), findsOneWidget);
    });

    testWidgets('pushAndRemoveUntil deixa só a primeira por baixo', (
      tester,
    ) async {
      final h = _Harness();
      await abrirC(tester, h);
      await _tap(tester, 'login');
      expect(find.text('b 0'), findsOneWidget);
      await _tap(tester, 'fechar b');
      expect(find.text('início null'), findsOneWidget);
    });

    testWidgets('popAndPush com rota nomeada', (tester) async {
      final h = _Harness();
      await abrirC(tester, h);
      await _tap(tester, 'recibo');
      expect(find.text('nativa recibo'), findsOneWidget);
      await _tap(tester, 'voltar nativa');
      expect(find.text('b 2'), findsOneWidget);
    });

    testWidgets('canPop e maybePop', (tester) async {
      final h = _Harness();
      await abrirC(tester, h);
      await _tap(tester, 'pode voltar');
      expect(find.text('pode true'), findsOneWidget);
      await _tap(tester, 'talvez');
      expect(find.text('b 2'), findsOneWidget);
      expect(h.errors, isEmpty);
    });

    testWidgets('maybePop respeita a guarda da tela', (tester) async {
      final h = _Harness();
      late BuildContext native;
      await tester.pumpWidget(
        h.app(
          Builder(
            builder: (context) {
              native = context;
              return const Text('nativo');
            },
          ),
        ),
      );
      unawaited(openTramaScreen(native, 'ns/trava'));
      await tester.pumpAndSettle();
      final navigator = FlutterNavigator(
        tester.element(find.text('travada')),
      );
      expect(await navigator.maybePop('x'), isTrue);
      await tester.pumpAndSettle();
      expect(find.text('travada'), findsOneWidget);
    });

    testWidgets('pages abre página Flutter dentro do pageRoute', (
      tester,
    ) async {
      final settings = <RouteSettings>[];
      final h = _Harness(
        pages: {
          '/nativa': (context, arguments) =>
              _Native(title: 'página $arguments', result: 'verde'),
        },
        pageRoute: (page, routeSettings) {
          settings.add(routeSettings);
          return plainRoute<Object?>((_) => page, routeSettings);
        },
      );
      await tester.pumpWidget(h.app(const TramaScreen('ns/a')));
      await tester.pumpAndSettle();
      await _tap(tester, 'nativa');
      expect(find.text('página {de: a} {de: a}'), findsOneWidget);
      expect(settings.single.name, '/nativa');
      await _tap(tester, 'voltar página {de: a}');
      expect(find.text('cor verde'), findsOneWidget);
    });

    testWidgets('onGenerateRoute abre tela trama pelo nome', (tester) async {
      final h = _Harness();
      late BuildContext native;
      await tester.pumpWidget(
        h.app(
          Builder(
            builder: (context) {
              native = context;
              return const Text('nativo');
            },
          ),
        ),
      );
      final result = Navigator.of(
        native,
      ).pushNamed<Object?>('ns/b', arguments: {'n': 3});
      await tester.pumpAndSettle();
      expect(find.text('b 3'), findsOneWidget);
      await _tap(tester, 'fechar b');
      expect(await result, {'soma': 4});
      expect(h.trama.onGenerateRoute(const RouteSettings(name: '/x')), isNull);
    });
  });

  group('navegador próprio', () {
    setUp(_RecordingNavigator.calls.clear);

    testWidgets('por namespace vence o do app', (tester) async {
      final h = _Harness(
        navigator: (context) => _RecordingNavigator('app', context),
        navigators: {'ns': (context) => _RecordingNavigator('ns', context)},
      );
      await tester.pumpWidget(h.app(const TramaScreen('ns/a')));
      await tester.pumpAndSettle();
      await _tap(tester, 'abrir b');
      await _tap(tester, 'fechar b');
      expect(find.text('volta 3'), findsOneWidget);
      expect(_RecordingNavigator.calls, ['ns push ns/b', 'ns pop {soma: 3}']);
    });

    testWidgets('do app quando o namespace não tem um', (tester) async {
      final h = _Harness(
        navigator: (context) => _RecordingNavigator('app', context),
        navigators: {'outro': (context) => _RecordingNavigator('x', context)},
      );
      await tester.pumpWidget(h.app(const TramaScreen('ns/a')));
      await tester.pumpAndSettle();
      await _tap(tester, 'abrir b');
      expect(_RecordingNavigator.calls, ['app push ns/b']);
    });

    testWidgets('TramaScreen(navigator:) vence todos', (tester) async {
      final h = _Harness(
        navigator: (context) => _RecordingNavigator('app', context),
      );
      await tester.pumpWidget(
        h.app(
          Builder(
            builder: (context) => TramaScreen(
              'ns/a',
              navigator: _RecordingNavigator('tela', context),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, 'abrir b');
      expect(_RecordingNavigator.calls.first, 'tela push ns/b');
    });

    testWidgets('TramaView sem navegador usa o do app', (tester) async {
      final h = _Harness(
        navigator: (context) => _RecordingNavigator('app', context),
      );
      final document = TramaDocument.parse(
        jsonDecode(utf8.decode(_files['ns/files/a.json']!)) as Object,
      );
      final controller = h.trama.controller(document);
      addTearDown(controller.dispose);
      await tester.pumpWidget(h.app(TramaView(controller: controller)));
      await _tap(tester, 'abrir b');
      expect(controller.navigator, isA<_RecordingNavigator>());
      expect(_RecordingNavigator.calls, ['app push ns/b']);
    });
  });

  group('showGeneralDialog', () {
    Future<_Harness> abrir(
      WidgetTester tester, {
      Map<String, TramaPageBuilder> pages = const {},
    }) async {
      final h = _Harness(pages: pages);
      await tester.pumpWidget(h.app(h.home()));
      await tester.pumpAndSettle();
      unawaited(
        Navigator.of(
          tester.element(find.text('início null')),
        ).push<Object?>(TramaPage.route('ns/dialogos', trama: h.trama)),
      );
      await tester.pumpAndSettle();
      expect(find.text('n 0'), findsOneWidget);
      return h;
    }

    testWidgets('child lê e escreve o estado da tela, e o pop fecha o '
        'diálogo com o valor', (tester) async {
      final h = await abrir(tester);
      await _tap(tester, 'diálogo');
      expect(find.text('no diálogo 0'), findsOneWidget);
      await _tap(tester, 'mais');
      expect(find.text('no diálogo 1'), findsOneWidget);
      expect(find.text('n 1'), findsOneWidget);
      await _tap(tester, 'ok');
      expect(find.text('no diálogo 1'), findsNothing);
      expect(find.text('r 10'), findsOneWidget);
      expect(find.text('n 1'), findsOneWidget);
      expect(h.navigations, ['present generalDialog', 'pop 10']);
      expect(h.errors, isEmpty);
    });

    testWidgets('a barreira fecha o diálogo com null', (tester) async {
      await abrir(tester);
      await _tap(tester, 'diálogo');
      await tester.tapAt(const Offset(790, 590));
      await tester.pumpAndSettle();
      expect(find.text('no diálogo 0'), findsNothing);
      expect(find.text('r nada'), findsOneWidget);
    });

    testWidgets('screen abre outra tela trama como diálogo', (tester) async {
      final h = await abrir(tester);
      await _tap(tester, 'diálogo tela');
      expect(find.text('b 1'), findsOneWidget);
      await _tap(tester, 'fechar b');
      expect(find.text('b 1'), findsNothing);
      expect(find.text('r 2'), findsOneWidget);
      expect(h.errors, isEmpty);
    });

    testWidgets('route abre página de pages como diálogo', (tester) async {
      await abrir(
        tester,
        pages: {
          '/pagina': (context, arguments) =>
              _Native(title: 'página $arguments', result: 'escolhida'),
        },
      );
      await _tap(tester, 'diálogo página');
      expect(find.text('página arg arg'), findsOneWidget);
      await _tap(tester, 'voltar página arg');
      expect(find.text('r escolhida'), findsOneWidget);
    });

    testWidgets('route fora de pages é erro', (tester) async {
      final h = await abrir(tester);
      await _tap(tester, 'diálogo página');
      expect(h.errors.single.message, contains('TramaFlutter.pages'));
    });

    testWidgets('descartar a tela fecha o diálogo aberto por ela', (
      tester,
    ) async {
      await abrir(tester);
      await _tap(tester, 'diálogo que some');
      expect(find.text('vai sumir'), findsOneWidget);
      final screen = tester.element(find.text('n 0'));
      final route = ModalRoute.of(screen)!;
      route.navigator!.removeRoute(route);
      await tester.pumpAndSettle();
      expect(find.text('vai sumir'), findsNothing);
    });

    testWidgets('restart antes do primeiro quadro fecha o diálogo '
        'cancelado', (tester) async {
      final h = await abrir(tester);
      final button = tester.widget<PlainButton>(
        find.ancestor(
          of: find.text('diálogo restart'),
          matching: find.byType(PlainButton),
        ),
      );
      button.onTap!();
      await tester.idle();
      button.onTap!();
      await tester.pumpAndSettle();
      expect(find.text('só um'), findsOneWidget);
      expect(h.errors, isEmpty);
    });

    testWidgets('sem presenter registrado é erro', (tester) async {
      final h = _Harness();
      final document = TramaDocument.parse(
        jsonDecode(utf8.decode(_files['ns/files/dialogos.json']!)) as Object,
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
      await _tap(tester, 'diálogo');
      expect(h.errors.single.message, contains('not a TramaPresenter'));
    });
  });

  group('guarda de saída', () {
    testWidgets('canPop falso bloqueia o voltar e o maybePop', (tester) async {
      final h = _Harness();
      late BuildContext native;
      await tester.pumpWidget(
        h.app(
          Builder(
            builder: (context) {
              native = context;
              return const Text('nativo');
            },
          ),
        ),
      );
      final result = openTramaScreen(native, 'ns/trava');
      await tester.pumpAndSettle();
      expect(find.text('travada'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('travada'), findsOneWidget);

      await Navigator.of(tester.element(find.text('travada'))).maybePop();
      await tester.pumpAndSettle();
      expect(find.text('travada'), findsOneWidget);

      Navigator.of(tester.element(find.text('travada'))).pop('forçado');
      await tester.pumpAndSettle();
      expect(await result, 'forçado');
    });

    testWidgets('canPop reativo e popRequest com return true fecha', (
      tester,
    ) async {
      final h = _Harness();
      late BuildContext native;
      await tester.pumpWidget(
        h.app(
          Builder(
            builder: (context) {
              native = context;
              return const Text('nativo');
            },
          ),
        ),
      );

      var result = openTramaScreen(native, 'ns/guarda');
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('nativo'), findsOneWidget);
      expect(await result, isNull);

      result = openTramaScreen(native, 'ns/guarda');
      await tester.pumpAndSettle();
      await _tap(tester, 'sujar');

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('pedidos 1'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('nativo'), findsOneWidget);
      expect(await result, isNull);
      expect(h.errors, isEmpty);
    });
  });
}
