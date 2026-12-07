import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:test/test.dart';

import 'support/legacy_catalog.dart';

import 'package:trama_core/renderer.dart';
import 'package:trama_core/testing.dart';

import 'support/screen.dart';

enum _Escolha { sim }

Map<String, Object?> _expr(String source) => {r'$': source};

Map<String, Object?> _doc(
  Map<String, Object?> step, {
  Map<String, Object?> extra = const {},
}) => {
  'id': 'ns/origem',
  'state': {'n': 3, 'r': null, 'erro': null, 'fim': 0},
  'actions': {
    'a': [
      {
        ...step,
        'as': 'res',
        'onError': [
          {'do': 'set', 'path': 'erro', 'value': _expr('error')},
        ],
        'finally': [
          {'do': 'set', 'path': 'fim', 'value': _expr('fim + 1')},
        ],
      },
      {'do': 'set', 'path': 'r', 'value': _expr('res')},
      {'do': 'return', 'value': _expr('res')},
    ],
  },
  ...extra,
};

TestScreen _screen(
  Map<String, Object?> json, {
  void Function(TramaRegistry<void> registry)? setup,
}) => TestScreen(
  json,
  setup: (r) {
    r.use(sdkActions);
    setup?.call(r);
  },
);

Future<Object?> _run(TestScreen tela, FakeNavigator navigator) =>
    tela.session.run('a', context: navigator.context);

void main() {
  group('push', () {
    test('tela com params devolve o valor do pop em as', () async {
      final navigator = FakeNavigator({
        'ns/detalhe': {'ok': true},
      });
      final tela = _screen(
        _doc({
          'do': 'push',
          'screen': 'ns/detalhe',
          'params': {'id': _expr('n'), 'fixo': 'x'},
        }),
      );
      expect(await _run(tela, navigator), {'ok': true});
      expect(tela.read('r.ok'), true);
      final request = navigator.requests.single as Push;
      final target = request.target as ScreenTarget;
      expect(target.id.value, 'ns/detalhe');
      expect(target.params, {'id': 3, 'fixo': 'x'});
      expect(request.context, same(navigator.context));
      expect(tela.read('fim'), 1);
    });

    test('rota com arguments', () async {
      final navigator = FakeNavigator({'/perfil': 2});
      final tela = _screen(
        _doc({
          'do': 'push',
          'route': '/perfil',
          'arguments': {'aba': _expr('n')},
        }),
      );
      expect(await _run(tela, navigator), 2);
      final target = (navigator.requests.single as Push).target as RouteTarget;
      expect(target.name, '/perfil');
      expect(target.arguments, {'aba': 3});
      expect(navigator.pushed, ['/perfil']);
    });

    test('resultado é normalizado para JSON antes de as', () async {
      final quando = DateTime.utc(2026, 1, 2);
      final navigator = FakeNavigator({
        '/escolha': {'e': _Escolha.sim, 'quando': quando},
      });
      final tela = _screen(_doc({'do': 'push', 'route': '/escolha'}));
      await _run(tela, navigator);
      expect(tela.read('r'), {'e': 'sim', 'quando': quando.toIso8601String()});
    });

    test('resultado que não é JSON vira erro action', () async {
      final navigator = FakeNavigator({'/x': Object()});
      final tela = _screen(_doc({'do': 'push', 'route': '/x'}));
      await _run(tela, navigator);
      expect(tela.read('erro.type'), 'action');
    });

    test('espera o usuário sem prazo', () {
      fakeAsync((async) {
        final volta = Completer<Object?>();
        final navigator = FakeNavigator()
          ..answer('ns/detalhe', (_) => volta.future);
        final tela = _screen(_doc({'do': 'push', 'screen': 'ns/detalhe'}));
        unawaited(_run(tela, navigator));
        async.elapse(const Duration(hours: 2));
        expect(tela.read('fim'), 0);
        expect(tela.read('erro'), isNull);
        volta.complete('feito');
        async.flushMicrotasks();
        expect(tela.read('r'), 'feito');
        expect(tela.read('fim'), 1);
      });
    });

    test('dispose durante a espera descarta o resultado e roda o finally', () {
      fakeAsync((async) {
        final volta = Completer<Object?>();
        final navigator = FakeNavigator()
          ..answer('ns/detalhe', (_) => volta.future);
        final tela = _screen(_doc({'do': 'push', 'screen': 'ns/detalhe'}));
        unawaited(_run(tela, navigator));
        async.flushMicrotasks();
        tela.session.dispose();
        volta.complete('tarde');
        async.flushMicrotasks();
        expect(tela.read('r'), isNull);
        expect(tela.read('fim'), 1);
        expect(tela.errors, isEmpty);
      });
    });

    test('sem navegador, erro claro', () async {
      final tela = _screen(_doc({'do': 'push', 'screen': 'ns/detalhe'}));
      await tela.run('a');
      expect(tela.read('erro.type'), 'action');
      expect(tela.read('erro.message'), contains('no navigator'));
    });

    for (final (name, step, message) in [
      ('sem alvo', <String, Object?>{'do': 'push'}, 'only one'),
      (
        'screen e route',
        <String, Object?>{'do': 'push', 'screen': 'ns/a', 'route': '/b'},
        'only one',
      ),
      (
        'id inválido',
        <String, Object?>{'do': 'push', 'screen': 'semnamespace'},
        'not a screen id',
      ),
      (
        'arguments com screen',
        <String, Object?>{'do': 'push', 'screen': 'ns/a', 'arguments': 1},
        '"arguments" goes with "route"',
      ),
      (
        'params com route',
        <String, Object?>{
          'do': 'push',
          'route': '/a',
          'params': {'x': 1},
        },
        '"params" goes with "screen"',
      ),
      (
        'until vazio',
        <String, Object?>{
          'do': 'pushAndRemoveUntil',
          'route': '/a',
          'until': '',
        },
        '"until"',
      ),
    ]) {
      test('em execução: $name', () async {
        final navigator = FakeNavigator();
        final tela = _screen(_doc(step));
        await _run(tela, navigator);
        expect(tela.read('erro.message'), contains(message));
        expect(navigator.requests, isEmpty);
      });
    }
  });

  group('demais métodos do Navigator', () {
    test('pushReplacement leva o result da rota substituída', () async {
      final navigator = FakeNavigator({'ns/b': 'b'});
      final tela = _screen(
        _doc({'do': 'pushReplacement', 'screen': 'ns/b', 'result': 7}),
      );
      expect(await _run(tela, navigator), 'b');
      final request = navigator.requests.single as PushReplacement;
      expect(request.result, 7);
      expect(request.target.name, 'ns/b');
    });

    test('pushAndRemoveUntil lê until como first ou nome', () async {
      final navigator = FakeNavigator();
      final tela = _screen({
        ..._doc({'do': 'pop'}),
        'actions': {
          'a': [
            {'do': 'pushAndRemoveUntil', 'route': '/x', 'until': 'first'},
            {'do': 'pushAndRemoveUntil', 'screen': 'ns/y', 'until': 'ns/home'},
          ],
        },
      });
      await _run(tela, navigator);
      final [first, named] = navigator.requests.cast<PushAndRemoveUntil>();
      expect(first.until, const RouteMatch.first());
      expect(first.until.isFirst, isTrue);
      expect(named.until, const RouteMatch.named('ns/home'));
      expect(navigator.pushed, ['/x', 'ns/y']);
    });

    test('popAndPush', () async {
      final navigator = FakeNavigator({'/recibo': 'ok'});
      final tela = _screen(
        _doc({'do': 'popAndPush', 'route': '/recibo', 'result': true}),
      );
      expect(await _run(tela, navigator), 'ok');
      expect((navigator.requests.single as PopAndPush).result, isTrue);
    });

    test('pop entrega o result e devolve null', () async {
      final navigator = FakeNavigator();
      final tela = _screen(
        _doc({
          'do': 'pop',
          'result': {'id': _expr('n')},
        }),
      );
      expect(await _run(tela, navigator), isNull);
      expect(navigator.popped, [
        {'id': 3},
      ]);
      expect(navigator.requests.single.context, same(navigator.context));
    });

    test('pop sem result fecha com null', () async {
      final navigator = FakeNavigator();
      final tela = _screen(_doc({'do': 'pop'}));
      await _run(tela, navigator);
      expect(navigator.popped, [null]);
    });

    test('maybePop devolve se fechou', () async {
      final navigator = FakeNavigator();
      final tela = _screen(_doc({'do': 'maybePop', 'result': 1}));
      expect(await _run(tela, navigator), isTrue);
      navigator.canPopValue = false;
      expect(await _run(tela, navigator), isFalse);
      expect((navigator.requests.last as MaybePop).result, 1);
    });

    test('popUntil e canPop', () async {
      final navigator = FakeNavigator();
      final tela = _screen({
        ..._doc({'do': 'pop'}),
        'actions': {
          'a': [
            {'do': 'popUntil', 'until': '/home'},
            {'do': 'canPop', 'as': 'pode'},
            {'do': 'return', 'value': _expr('pode')},
          ],
        },
      });
      expect(await _run(tela, navigator), isTrue);
      expect(
        (navigator.requests.single as PopUntil).until,
        const RouteMatch.named('/home'),
      );
      navigator.canPopValue = false;
      expect(await _run(tela, navigator), isFalse);
    });

    test('canPop sem navegador é erro', () async {
      final tela = _screen(_doc({'do': 'canPop'}));
      await tela.run('a');
      expect(tela.read('erro.message'), contains('no navigator'));
    });

    test('o navegador base implementa o resto com push e pop', () async {
      final base = _MinimalNavigator();
      await base.pushReplacement(const RouteTarget('/a'), result: 1);
      await base.popAndPush(const RouteTarget('/b'), result: 2);
      expect(await base.maybePop(3), isTrue);
      expect(base.calls, ['pop 1', 'push /a', 'pop 2', 'push /b', 'pop 3']);
      expect(
        () => base.popUntil(const RouteMatch.first()),
        throwsA(isA<ActionException>()),
      );
      expect(
        base.present(const Presentation('x', RouteTarget('/c'))),
        throwsA(isA<ActionException>()),
      );
    });

    test('RouteMatch', () {
      expect(RouteMatch.parse('first').isFirst, isTrue);
      expect(RouteMatch.parse('/a').name, '/a');
      expect(const RouteMatch.first().matches('/x', first: true), isTrue);
      expect(const RouteMatch.first().matches('/x', first: false), isFalse);
      expect(const RouteMatch.named('/x').matches('/x', first: false), isTrue);
      expect(const RouteMatch.named('/x').matches('/y', first: true), isFalse);
      expect('${const RouteMatch.first()}', 'first');
    });
  });

  group('showGeneralDialog', () {
    test('child vira NodeTarget com o escopo de quem chamou', () async {
      final navigator = FakeNavigator({'generalDialog': 'sim'});
      final tela = _screen(
        _doc({
          'do': 'showGeneralDialog',
          'child': {
            'type': 'text',
            'props': {'text': _expr('n')},
          },
          'barrierDismissible': true,
          'barrierLabel': 'Fechar',
        }),
        setup: (r) => r.use(coreFunctions),
      );
      expect(await _run(tela, navigator), 'sim');
      final presentation = (navigator.requests.single as Present).presentation;
      expect(presentation.type, 'generalDialog');
      expect(presentation.options, {
        'barrierDismissible': true,
        'barrierLabel': 'Fechar',
      });
      final content = presentation.content as NodeTarget;
      expect(content.node.node.type, 'text');
      expect(navigator.pushed, ['generalDialog']);
    });

    test('screen e route também servem de conteúdo', () async {
      final navigator = FakeNavigator();
      final tela = _screen({
        ..._doc({'do': 'pop'}),
        'actions': {
          'a': [
            {
              'do': 'showGeneralDialog',
              'screen': 'ns/x',
              'params': {'a': 1},
            },
            {'do': 'showGeneralDialog', 'route': '/y', 'arguments': 2},
          ],
        },
      });
      await _run(tela, navigator);
      final [screen, route] = [
        for (final request in navigator.requests.cast<Present>())
          request.presentation.content,
      ];
      expect((screen as ScreenTarget).params, {'a': 1});
      expect((route as RouteTarget).arguments, 2);
    });

    test('child junto com screen é erro', () async {
      final navigator = FakeNavigator();
      final tela = _screen(
        _doc({
          'do': 'showGeneralDialog',
          'child': {'type': 'box'},
          'screen': 'ns/x',
        }),
      );
      await _run(tela, navigator);
      expect(tela.read('erro.message'), contains('"child" (a node)'));
      expect(navigator.requests, isEmpty);
    });

    test('cancelar a sequência cancela a apresentação', () {
      fakeAsync((async) {
        final volta = Completer<Object?>();
        final navigator = FakeNavigator()
          ..answer('generalDialog', (_) => volta.future);
        final tela = _screen(
          _doc({'do': 'showGeneralDialog', 'route': '/x'}),
        );
        unawaited(_run(tela, navigator));
        async.flushMicrotasks();
        final presentation =
            (navigator.requests.single as Present).presentation;
        expect(presentation.cancellation.isCancelled, isFalse);
        tela.session.dispose();
        async.flushMicrotasks();
        expect(presentation.cancellation.isCancelled, isTrue);
      });
    });

    test('presentAction serve aos show* de um design system', () async {
      const spec = ActionSpec(
        'app.showSheet',
        args: {
          ...SdkActionSpecs.contentArgs,
          'isScrollControlled': Prop(PropType.boolean),
        },
      );
      final navigator = FakeNavigator({'sheet': 1});
      final tela = _screen(
        _doc({
          'do': 'app.showSheet',
          'route': '/x',
          'isScrollControlled': true,
        }),
        setup: (r) => r.action(presentAction(spec, 'sheet')),
      );
      expect(await _run(tela, navigator), 1);
      expect((navigator.requests.single as Present).presentation.options, {
        'isScrollControlled': true,
      });
    });
  });

  group('NavigationMiddleware', () {
    test('guarda bloqueia: onError recebe o tipo da guarda e o navegador '
        'não vê nada', () async {
      final navigator = FakeNavigator();
      final tela = _screen(
        _doc({'do': 'push', 'route': '/admin'}),
        setup: (r) => r.navigationMiddleware(
          NavigationMiddleware.of((request, next) {
            if (request case Push(target: RouteTarget(name: '/admin'))) {
              throw ActionException('sem permissão', type: 'guard');
            }
            return next(request);
          }),
        ),
      );
      await _run(tela, navigator);
      expect(tela.read('erro.type'), 'guard');
      expect(navigator.requests, isEmpty);
    });

    test('reescreve a rota e a tela', () async {
      final navigator = FakeNavigator({'/novo': 'n', 'ns/v2': 'v2'});
      final tela = _screen(
        {
          ..._doc({'do': 'push', 'route': '/velho'}),
          'actions': {
            'a': [
              {'do': 'push', 'route': '/velho', 'as': 'x'},
              {'do': 'push', 'screen': 'ns/v1', 'as': 'y'},
              {'do': 'return', 'value': _expr('[x, y]')},
            ],
          },
        },
        setup: (r) => r.navigationMiddleware(
          NavigationMiddleware.of(
            (request, next) => next(switch (request) {
              Push(target: RouteTarget(name: '/velho')) => request.copyWith(
                target: const RouteTarget('/novo'),
              ),
              Push(target: ScreenTarget(:final id)) when id.value == 'ns/v1' =>
                request.copyWith(target: ScreenTarget(ScreenId.parse('ns/v2'))),
              _ => request,
            }),
          ),
        ),
      );
      expect(await _run(tela, navigator), ['n', 'v2']);
      expect(navigator.pushed, ['/novo', 'ns/v2']);
    });

    test(
      'pop e Present também passam pelo pipeline, e o observador vê',
      () async {
        final seen = <String>[];
        final observer = RecordingObserver();
        final navigator = FakeNavigator();
        final tela = _screen(
          {
            ..._doc({'do': 'pop'}),
            'actions': {
              'a': [
                {'do': 'pop', 'result': 1},
                {'do': 'showGeneralDialog', 'route': '/x'},
              ],
            },
          },
          setup: (r) => r
            ..observer(observer)
            ..navigationMiddleware(
              NavigationMiddleware.of((request, next) {
                seen.add(request.action);
                return next(request);
              }),
            ),
        );
        await _run(tela, navigator);
        expect(seen, ['pop', 'present generalDialog']);
        expect(observer.of<Navigated>().first.request, isA<Pop>());
        expect(observer.of<Navigated>().last.request, isA<Present>());
      },
    );

    test('o pipeline é montado uma vez por navegador', () {
      final snapshot = (TramaRegistry<void>()..use(sdkActions)).freeze();
      final navigator = FakeNavigator();
      expect(
        snapshot.navigation(navigator),
        same(snapshot.navigation(navigator)),
      );
      expect(
        snapshot.navigation(navigator),
        isNot(same(snapshot.navigation(FakeNavigator()))),
      );
    });
  });

  group('presenters no registro', () {
    test('registra, recusa repetido e aceita override', () {
      final registry = TramaRegistry<void>()..presenter('sheet', 1);
      expect(() => registry.presenter('sheet', 2), throwsStateError);
      registry.presenter('sheet', 3, override: true);
      expect(registry.freeze().presenters, {'sheet': 3});
      expect(() => registry.presenter('', 1), throwsArgumentError);
    });
  });

  group('validação', () {
    List<(String, String)> issues(
      Map<String, Object?> step, {
      Map<String, Map<String, Prop>> screens = const {},
    }) => [
      for (final issue in tramaValidate(
        TramaDocument.parse({
          'sdui': 1,
          'state': {'n': 1, 'rota': '/a'},
          'root': {
            'type': 'button',
            'on': {
              'tap': [step],
            },
          },
        }),
        legacyCatalog,
        screens: screens,
      ))
        (issue.code, issue.path),
    ];

    test('navegações válidas', () {
      expect(issues({'do': 'push', 'screen': 'ns/a'}), isEmpty);
      expect(issues({'do': 'push', 'route': _expr('rota')}), isEmpty);
      expect(issues({'do': 'pop', 'result': _expr('n')}), isEmpty);
      expect(issues({'do': 'popUntil', 'until': 'first'}), isEmpty);
      expect(
        issues({
          'do': 'showGeneralDialog',
          'child': {'type': 'box'},
          'barrierColor': '#80000000',
        }),
        isEmpty,
      );
    });

    test('screen, route e child são exclusivos', () {
      expect(issues({'do': 'push'}), [('navigation-target', 'root.on.tap[0]')]);
      expect(issues({'do': 'push', 'screen': 'ns/a', 'route': '/a'}), [
        ('navigation-target', 'root.on.tap[0]'),
      ]);
      expect(
        issues({
          'do': 'push',
          'route': '/a',
          'params': {'x': 1},
        }),
        [('navigation-target', 'root.on.tap[0].params')],
      );
      expect(issues({'do': 'push', 'screen': 'ns/a', 'arguments': 1}), [
        ('navigation-target', 'root.on.tap[0].arguments'),
      ]);
      expect(
        issues({
          'do': 'showGeneralDialog',
          'child': {'type': 'box'},
          'route': '/a',
        }),
        [('navigation-target', 'root.on.tap[0]')],
      );
    });

    test('child só existe nos diálogos', () {
      expect(
        issues({
          'do': 'push',
          'child': {'type': 'box'},
        }),
        containsAll([
          ('navigation-target', 'root.on.tap[0]'),
          ('unknown-arg', 'root.on.tap[0].child'),
        ]),
      );
    });

    test('screen precisa ser id válido', () {
      expect(issues({'do': 'push', 'screen': 'Home'}), [
        ('invalid-screen', 'root.on.tap[0].screen'),
      ]);
    });

    test('until obrigatório e não vazio', () {
      expect(issues({'do': 'popUntil'}), [('missing-arg', 'root.on.tap[0]')]);
      expect(issues({'do': 'popUntil', 'until': ''}), [
        ('route-match', 'root.on.tap[0].until'),
      ]);
    });

    test('params conferidos com a tela alvo quando ela é conhecida', () {
      final screens = {
        'ns/detalhe': {
          'id': const Prop(PropType.integer, required: true),
          'aba': const Prop(PropType.string),
        },
      };
      expect(
        issues({
          'do': 'push',
          'screen': 'ns/detalhe',
          'params': {'id': _expr('n')},
        }, screens: screens),
        isEmpty,
      );
      expect(
        issues({
          'do': 'showGeneralDialog',
          'screen': 'ns/detalhe',
          'params': {'aba': 2, 'extra': true},
        }, screens: screens),
        unorderedEquals([
          ('screen-param-type', 'root.on.tap[0].params.aba'),
          ('screen-unknown-param', 'root.on.tap[0].params.extra'),
          ('screen-missing-param', 'root.on.tap[0].params'),
        ]),
      );
      expect(
        issues({'do': 'push', 'screen': 'ns/outra'}, screens: screens),
        isEmpty,
      );
    });

    test('Manifest.screenParams alimenta a conferência', () {
      final manifest = Manifest(
        namespace: 'ns',
        package: 'p',
        screens: [
          ManifestEntry(
            id: 'ns/detalhe',
            source: 'lib/detalhe.dart',
            candidates: const [],
            params: {'id': const Prop(PropType.integer, required: true)},
          ),
        ],
      );
      expect(
        issues({
          'do': 'pushReplacement',
          'screen': 'ns/detalhe',
        }, screens: manifest.screenParams),
        [('screen-missing-param', 'root.on.tap[0].params')],
      );
    });

    test('requires conta componentes, ações e funções do child', () {
      final document = TramaDocument.parse({
        'sdui': 1,
        'root': {
          'type': 'button',
          'on': {
            'tap': [
              {
                'do': 'showGeneralDialog',
                'child': {
                  'type': 'text',
                  'props': {'text': _expr('upper("a")')},
                  'on': {
                    'tap': [
                      {'do': 'pop', 'result': true},
                    ],
                  },
                },
              },
            ],
          },
        },
      });
      final requires = requirementsOf(document, legacyCatalog);
      expect(requires.components.keys, containsAll(['button', 'text']));
      expect(requires.actions.keys, containsAll(['showGeneralDialog', 'pop']));
      expect(requires.functions.keys, contains('upper'));
    });
  });

  group('guarda de saída', () {
    TestScreen guarded(Map<String, Object?> extra) => _screen({
      'state': {'sujo': false, 'perguntas': 0},
      ...extra,
    });

    test('sem canPop nem popRequest, a tela não guarda a saída', () async {
      final tela = guarded({});
      expect(tela.session.document.guardsPop, isFalse);
      expect(tela.session.canPop(), isNull);
      expect(await tela.session.requestPop(), isFalse);
    });

    test('canPop constante e por expressão reativa', () {
      expect(guarded({'canPop': false}).session.canPop(), isFalse);
      expect(guarded({'canPop': true}).session.canPop(), isTrue);
      final tela = guarded({'canPop': _expr('!sujo')});
      final tracker = Tracker();
      expect(tela.session.canPop(tracker: tracker), isTrue);
      tracker.close();
      var changed = 0;
      tela.session.subscribe(tracker.deps, () => changed++);
      tela.session.write('sujo', true);
      expect(changed, 1);
      expect(tela.session.canPop(), isFalse);
    });

    test('só popRequest: canPop vale false', () {
      final tela = guarded({
        'on': {
          'popRequest': [
            {'do': 'return', 'value': true},
          ],
        },
      });
      expect(tela.session.canPop(), isFalse);
    });

    test('popRequest com return true fecha; false ou nada mantém', () async {
      Future<bool> ask(List<Object?> steps) => guarded({
        'on': {'popRequest': steps},
      }).session.requestPop();
      expect(
        await ask([
          {'do': 'return', 'value': true},
        ]),
        isTrue,
      );
      expect(
        await ask([
          {'do': 'return', 'value': false},
        ]),
        isFalse,
      );
      expect(
        await ask([
          {'do': 'set', 'path': 'perguntas', 'value': 1},
        ]),
        isFalse,
      );
      expect(
        await ask([
          {
            'do': 'if',
            'when': 'perguntas > 0',
            'then': [
              {'do': 'return', 'value': true},
            ],
          },
        ]),
        isFalse,
      );
    });

    test('popRequest pode perguntar ao usuário por push', () async {
      final navigator = FakeNavigator({'ns/confirmar': true});
      final tela = guarded({
        'on': {
          'popRequest': [
            {'do': 'push', 'screen': 'ns/confirmar', 'as': 'ok'},
            {'do': 'return', 'value': _expr('ok')},
          ],
        },
      });
      expect(await tela.session.requestPop(context: navigator.context), isTrue);
      navigator.results['ns/confirmar'] = false;
      expect(
        await tela.session.requestPop(context: navigator.context),
        isFalse,
      );
    });

    test('pedido em andamento faz o segundo valer false', () async {
      final volta = Completer<Object?>();
      final navigator = FakeNavigator()
        ..answer('ns/confirmar', (_) => volta.future);
      final tela = guarded({
        'on': {
          'popRequest': [
            {'do': 'push', 'screen': 'ns/confirmar', 'as': 'ok'},
            {'do': 'return', 'value': _expr('ok')},
          ],
        },
      });
      final first = tela.session.requestPop(context: navigator.context);
      expect(
        await tela.session.requestPop(context: navigator.context),
        isFalse,
      );
      volta.complete(true);
      expect(await first, isTrue);
      expect(navigator.pushed, ['ns/confirmar']);
    });

    test('popRequest não vale em dispatch', () {
      final tela = guarded({
        'on': {
          'popRequest': [
            {'do': 'return', 'value': true},
          ],
        },
      });
      expect(() => tela.session.dispatch('popRequest'), throwsArgumentError);
    });

    test('codec e validação das chaves novas', () {
      expect(
        () => TramaDocument.parse({
          'sdui': 1,
          'canPop': 'sim',
          'root': {'type': 'box'},
        }),
        throwsA(
          isA<TramaFormatException>().having((e) => e.path, 'path', 'canPop'),
        ),
      );
      final document = TramaDocument.parse({
        'sdui': 1,
        'state': {'sujo': false},
        'canPop': _expr('!sujo && !outro'),
        'on': {
          'popRequest': [
            {'do': 'return', 'value': true},
          ],
        },
        'root': {'type': 'box'},
      });
      expect(document.guardsPop, isTrue);
      expect(
        [
          for (final issue in tramaValidate(document, legacyCatalog))
            (issue.code, issue.path),
        ],
        [('unknown-identifier', 'canPop')],
      );
    });
  });
}

final class _MinimalNavigator extends TramaNavigator {
  final List<String> calls = [];

  @override
  Future<Object?> push(
    NavigationTarget target, {
    ActionContext context = ActionContext.none,
  }) async {
    calls.add('push ${target.name}');
    return null;
  }

  @override
  void pop([Object? result, ActionContext context = ActionContext.none]) =>
      calls.add('pop $result');
}
