import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'support/plain_widgets.dart';

class _Resolver implements DeferResolver {
  _Resolver(this.load);

  final Future<List<Object?>> Function(List<DeferRequest> requests) load;

  @override
  Future<List<Object?>> resolve(List<DeferRequest> requests) => load(requests);
}

DeferResolver bySource(
  Future<Map<String, Object?>> Function(List<DeferRequest> requests) load,
) => _Resolver((requests) async {
  final found = await load(requests);
  return [for (final request in requests) found[request.source]];
});

class Harness {
  Harness(
    Map<String, Object?> json, {
    Map<String, Object?> env = const {},
    DeferResolver? loader,
    void Function(TramaWidgets registry)? setup,
  }) {
    registry
      ..use(plainWidgets)
      ..component(
        ComponentDefinition(probe, (c) {
          final name = c.string('name') ?? c.id;
          builds[name] = (builds[name] ?? 0) + 1;
          return Text(c.string('text') ?? '');
        }),
      );
    setup?.call(registry);
    controller = TramaController(
      document: TramaDocument.parse(json),
      registry: registry.freeze(),
      env: env,
      onError: errors.add,
      onEvent: events.add,
      defer: loader,
    );
  }

  final registry = TramaWidgets();
  final errors = <TramaError>[];
  final events = <TramaEvent>[];
  final builds = <String, int>{};
  late final TramaController controller;

  Future<void> pump(WidgetTester tester) =>
      tester.pumpWidget(plainApp(home: TramaView(controller: controller)));
}

const probe = ComponentSpec(
  't.probe',
  props: {'name': Prop(PropType.string), 'text': Prop(PropType.string)},
);

const quebrado = ComponentSpec('t.quebrado');

Widget _quebra(TramaContext c) => throw StateError('boom');

Map<String, Object?> doc(
  Map<String, Object?> root, {
  Map<String, Object?> state = const {},
  Map<String, Object?> extra = const {},
}) => {'sdui': 1, 'state': state, 'root': root, ...extra};

Map<String, Object?> expr(String source) => {r'$': source};

void main() {
  testWidgets('renderiza texto a partir do estado', (tester) async {
    final h = Harness(
      doc(
        {'type': 'text', 'data': expr(r"'Olá, ${nome}'")},
        state: {'nome': 'Ana'},
      ),
    );
    await h.pump(tester);
    expect(find.text('Olá, Ana'), findsOneWidget);
    expect(h.errors, isEmpty);
  });

  testWidgets('toque executa ação e condição passa a valer', (tester) async {
    final h = Harness(
      doc(
        {
          'type': 'column',
          'children': [
            {'type': 'text', 'data': expr("'total ' + n")},
            {
              'type': 'filledButton',
              'on': {
                'pressed': {'do': 'set', 'path': 'n', 'value': expr('n + 1')},
              },
              'children': [
                {'type': 'text', 'data': 'mais'},
              ],
            },
            {'type': 'text', 'if': 'n >= 2', 'data': 'chegou'},
          ],
        },
        state: {'n': 0},
      ),
    );
    await h.pump(tester);
    expect(find.text('total 0'), findsOneWidget);
    expect(find.text('chegou'), findsNothing);

    await tester.tap(find.text('mais'));
    await tester.pump();
    expect(find.text('total 1'), findsOneWidget);
    expect(find.text('chegou'), findsNothing);

    await tester.tap(find.text('mais'));
    await tester.pump();
    expect(find.text('total 2'), findsOneWidget);
    expect(find.text('chegou'), findsOneWidget);
  });

  testWidgets('só o nó que leu o caminho reconstrói', (tester) async {
    final h = Harness(
      doc(
        {
          'type': 'column',
          'children': [
            {'type': 't.probe', 'name': 'a', 'text': expr('a')},
            {'type': 't.probe', 'name': 'b', 'text': expr('b')},
            {'type': 't.probe', 'name': 'fixo', 'text': 'fixo'},
          ],
        },
        state: {'a': 'A1', 'b': 'B1'},
      ),
    );
    await h.pump(tester);
    expect(h.builds, {'a': 1, 'b': 1, 'fixo': 1});

    h.controller.write('a', 'A2');
    await tester.pump();
    expect(find.text('A2'), findsOneWidget);
    expect(h.builds, {'a': 2, 'b': 1, 'fixo': 1});

    h.controller.write('a', 'A2');
    await tester.pump();
    expect(h.builds['a'], 2);
  });

  testWidgets('repetição reconstrói só o item alterado', (tester) async {
    final h = Harness(
      doc(
        {
          'type': 'column',
          'children': [
            {
              'type': 't.probe',
              'for': {'each': 'itens', 'key': 'item.id'},
              'name': expr("'item' + item.id"),
              'text': expr(r"'${index}: ${item.nome}'"),
            },
          ],
        },
        state: {
          'itens': [
            {'id': 1, 'nome': 'um'},
            {'id': 2, 'nome': 'dois'},
          ],
        },
      ),
    );
    await h.pump(tester);
    expect(find.text('0: um'), findsOneWidget);
    expect(find.text('1: dois'), findsOneWidget);

    h.controller.write('itens[1].nome', 'DOIS');
    await tester.pump();
    expect(find.text('1: DOIS'), findsOneWidget);
    expect(h.builds, {'item1': 1, 'item2': 2});

    h.controller.write('itens[2]', {'id': 3, 'nome': 'três'});
    await tester.pump();
    expect(find.text('2: três'), findsOneWidget);
    expect(h.builds, {'item1': 1, 'item2': 2, 'item3': 1});
    expect(h.errors, isEmpty);
  });

  testWidgets('chave de item repetida é reportada', (tester) async {
    final h = Harness(
      doc(
        {
          'type': 'column',
          'children': [
            {
              'type': 'text',
              'for': {'each': 'itens', 'key': 'item.id'},
              'data': expr('item.nome'),
            },
          ],
        },
        state: {
          'itens': [
            {'id': 1, 'nome': 'um'},
            {'id': 1, 'nome': 'outro'},
          ],
        },
      ),
    );
    await h.pump(tester);
    expect(find.text('um'), findsOneWidget);
    expect(find.text('outro'), findsOneWidget);
    expect(h.errors.single.kind, ErrorKind.build);
    expect(tester.takeException(), isNull);
  });

  testWidgets('input com bind escreve e lê o estado', (tester) async {
    final h = Harness(
      doc(
        {
          'type': 'column',
          'children': [
            {
              'type': 'textField',
              'bind': 'form.email',
              'on': {
                'changed': {
                  'do': 'emit',
                  'name': 'digitou',
                  'data': expr('event'),
                },
              },
            },
            {'type': 'text', 'data': expr("'eco: ' + form.email")},
          ],
        },
        state: {
          'form': {'email': 'a@b'},
        },
      ),
    );
    await h.pump(tester);
    expect(find.text('eco: a@b'), findsOneWidget);

    await tester.enterText(find.byType(EditableText), 'novo@x');
    await tester.pump();
    expect(h.controller.read('form.email'), 'novo@x');
    expect(find.text('eco: novo@x'), findsOneWidget);
    expect(h.events.single.data, 'novo@x');

    h.controller.write('form.email', 'servidor@x');
    await tester.pump();
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).controller.text,
      'servidor@x',
    );
  });

  testWidgets('bind dentro de repetição e template escreve na origem', (
    tester,
  ) async {
    final h = Harness(
      doc(
        {
          'type': 'column',
          'children': [
            {
              'for': {'each': 'tarefas', 'as': 't', 'key': 't.id'},
              'use': 'linha',
              'with': {'tarefa': expr('t')},
            },
            {
              'type': 'text',
              'data': expr("'feitas: ' + len(filter(tarefas, x => x.feita))"),
            },
          ],
        },
        state: {
          'tarefas': [
            {'id': 1, 'feita': false},
            {'id': 2, 'feita': false},
          ],
        },
        extra: {
          'templates': {
            'linha': {'type': 'checkbox', 'bind': 'tarefa.feita'},
          },
        },
      ),
    );
    await h.pump(tester);
    expect(find.text('feitas: 0'), findsOneWidget);

    await tester.tap(find.byType(PlainCheckbox).last);
    await tester.pump();
    expect(h.controller.read('tarefas[1].feita'), true);
    expect(h.controller.read('tarefas[0].feita'), false);
    expect(find.text('feitas: 1'), findsOneWidget);
    expect(
      tester.widget<PlainCheckbox>(find.byType(PlainCheckbox).last).value,
      true,
    );
    expect(h.errors, isEmpty);
  });

  testWidgets('componente desconhecido usa fallback e reporta', (tester) async {
    final h = Harness(
      doc({
        'type': 'column',
        'children': [
          {
            'type': 'grafico3d',
            'fallback': {'type': 'text', 'data': 'sem gráfico'},
          },
          {'type': 'holograma'},
          {'type': 'text', 'data': 'resto'},
        ],
      }),
    );
    await h.pump(tester);
    expect(find.text('sem gráfico'), findsOneWidget);
    expect(find.text('resto'), findsOneWidget);
    expect(find.textContaining('holograma'), findsOneWidget);
    expect(
      h.errors.map((e) => e.kind),
      everyElement(ErrorKind.unknownComponent),
    );
    expect(h.errors, hasLength(2));
    expect(
      [
        for (final issue in h.controller.validate())
          (issue.code, issue.path, issue.severity),
      ],
      [
        ('unknown-component', 'root.children[0]', Severity.warning),
        ('unknown-component', 'root.children[1]', Severity.error),
      ],
    );
  });

  testWidgets('erro ao construir fica contido no nó', (tester) async {
    final h = Harness(
      doc({
        'type': 'column',
        'children': [
          {'type': 't.quebrado'},
          {'type': 'text', 'data': 'vizinho'},
        ],
      }),
      setup: (registry) =>
          registry.component(const ComponentDefinition(quebrado, _quebra)),
    );
    await h.pump(tester);
    expect(find.text('vizinho'), findsOneWidget);
    expect(h.errors.single.kind, ErrorKind.build);
    expect(tester.takeException(), isNull);
  });

  testWidgets('erro de expressão vira null e o resto segue', (tester) async {
    final h = Harness(
      doc(
        {
          'type': 'column',
          'children': [
            {'type': 'text', 'data': expr('nome * 2')},
            {'type': 'text', 'data': 'ok'},
          ],
        },
        state: {'nome': 'Ana'},
      ),
    );
    await h.pump(tester);
    expect(find.text('ok'), findsOneWidget);
    expect(h.errors.single.kind, ErrorKind.expression);
    expect(h.errors.single.nodeId, '@root/0');
  });

  testWidgets('init roda uma vez e ação do host recebe o contexto', (
    tester,
  ) async {
    final contexts = <Object?>[];
    final h = Harness(
      doc(
        {'type': 'text', 'data': expr("'v' + versao")},
        state: {'versao': 0},
        extra: {
          'on': {
            'init': [
              {'do': 'set', 'path': 'versao', 'value': 7},
              {'do': 't.registrar'},
            ],
          },
        },
      ),
      setup: (registry) => registry.action(
        ActionDefinition(const ActionSpec('t.registrar'), (call) {
          contexts.add(call.buildContext);
          return null;
        }),
      ),
    );
    await h.pump(tester);
    await tester.pump();
    expect(find.text('v7'), findsOneWidget);
    expect(contexts.single, isA<BuildContext>());

    await h.pump(tester);
    await tester.pump();
    expect(contexts, hasLength(1));
  });

  testWidgets('ação assíncrona do host alimenta a seguinte', (tester) async {
    final gate = Completer<Object?>();
    final h = Harness(
      doc(
        {
          'type': 'column',
          'children': [
            {
              'type': 'filledButton',
              'on': {
                'pressed': [
                  {'do': 'set', 'path': 'carregando', 'value': true},
                  {'do': 't.buscar', 'as': 'r'},
                  {'do': 'set', 'path': 'saldo', 'value': expr('r.saldo')},
                  {'do': 'set', 'path': 'carregando', 'value': false},
                ],
              },
              'children': [
                {'type': 'text', 'data': 'buscar'},
              ],
            },
            {'type': 'circularProgressIndicator', 'if': 'carregando'},
            {'type': 'text', 'data': expr("'saldo ' + (saldo ?? '-')")},
          ],
        },
        state: {'carregando': false, 'saldo': null},
      ),
      setup: (registry) => registry.action(
        ActionDefinition(const ActionSpec('t.buscar'), (call) => gate.future),
      ),
    );
    await h.pump(tester);
    await tester.tap(find.text('buscar'));
    await tester.pump();
    expect(find.byType(PlainProgress), findsOneWidget);
    expect(find.text('saldo -'), findsOneWidget);

    gate.complete({'saldo': 42});
    await tester.pump();
    await tester.pump();
    expect(find.byType(PlainProgress), findsNothing);
    expect(find.text('saldo 42'), findsOneWidget);
  });

  testWidgets('env atualiza a tela e replace troca o documento', (
    tester,
  ) async {
    final h = Harness(
      doc({'type': 'text', 'data': expr("'oi ' + env.usuario.nome")}),
      env: {
        'usuario': {'nome': 'Ana'},
      },
    );
    await h.pump(tester);
    expect(find.text('oi Ana'), findsOneWidget);

    h.controller.setEnv('usuario', {'nome': 'Bia'});
    await tester.pump();
    expect(find.text('oi Bia'), findsOneWidget);

    h.controller.replace(
      TramaDocument.parse(doc({'type': 'text', 'data': 'nova tela'})),
    );
    await tester.pump();
    expect(find.text('nova tela'), findsOneWidget);
    expect(find.text('oi Bia'), findsNothing);
  });

  testWidgets('slots e lista preguiçosa', (tester) async {
    final h = Harness(
      doc({
        'type': 'listView',
        'children': [
          {
            'type': 't.cartao',
            'for': 'range(200)',
            'slots': {
              'titulo': {'type': 'text', 'data': expr("'linha ' + item")},
            },
          },
        ],
      }),
      setup: (registry) => registry.component(
        ComponentDefinition(
          const ComponentSpec('t.cartao', slots: {'titulo'}),
          (c) => SizedBox(height: 100, child: c.slot('titulo')),
        ),
      ),
    );
    await h.pump(tester);
    expect(find.text('linha 0'), findsOneWidget);
    expect(find.text('linha 199'), findsNothing);
    expect(tester.widgetList(find.byType(Text)).length, lessThan(30));
  });

  testWidgets('assinaturas são canceladas ao desmontar', (tester) async {
    final h = Harness(
      doc(
        {
          'type': 'column',
          'children': [
            {'type': 'text', 'data': expr('a')},
            {'type': 'text', 'if': 'b', 'data': 'b'},
          ],
        },
        state: {'a': 'x', 'b': true},
      ),
    );
    await h.pump(tester);
    expect(h.controller.subscriptionCount, 2);

    await tester.pumpWidget(const SizedBox());
    expect(h.controller.subscriptionCount, 0);
  });

  group('defer', () {
    Map<String, Object?> screen() => doc(
      extra: {'id': 'exemplo/home'},
      {
        'type': 'column',
        'children': [
          {'type': 'text', 'data': 'topo'},
          for (final source in ['ofertas', 'extrato'])
            {
              'type': 'defer',
              'source': source,
              'slots': {
                'placeholder': {
                  'type': 'container',
                  'height': 80,
                  'children': [
                    {'type': 'text', 'data': 'carregando $source'},
                  ],
                },
                'error': {'type': 'text', 'data': 'falhou $source'},
              },
            },
        ],
      },
    );

    testWidgets('carrega em lote e troca o placeholder', (tester) async {
      final calls = <List<String>>[];
      final gate = Completer<void>();
      final h = Harness(
        screen(),
        loader: bySource((requests) async {
          calls.add([for (final request in requests) request.source]);
          await gate.future;
          return {
            for (final request in requests)
              request.source: doc(
                {
                  'type': 'filledButton',
                  'on': {
                    'pressed': {
                      'do': 'set',
                      'path': 'n',
                      'value': expr('n + 1'),
                    },
                  },
                  'children': [
                    {'type': 'text', 'data': expr("'${request.source} ' + n")},
                  ],
                },
                state: {'n': 0},
              ),
          };
        }),
      );
      await h.pump(tester);
      expect(find.text('topo'), findsOneWidget);
      expect(find.text('carregando ofertas'), findsOneWidget);
      expect(find.text('carregando extrato'), findsOneWidget);
      expect(tester.getSize(find.byType(Container).first).height, 80);

      gate.complete();
      await tester.pump();
      await tester.pump();
      expect(calls, [
        ['ofertas', 'extrato'],
      ]);
      expect(find.text('carregando ofertas'), findsNothing);
      expect(find.text('ofertas 0'), findsOneWidget);
      expect(find.text('extrato 0'), findsOneWidget);

      await tester.tap(find.text('ofertas 0'));
      await tester.pump();
      expect(find.text('ofertas 1'), findsOneWidget);
      expect(find.text('extrato 0'), findsOneWidget);
      expect(h.errors, isEmpty);
    });

    testWidgets('falha mostra o slot de erro e reporta', (tester) async {
      final h = Harness(
        screen(),
        loader: bySource(
          (requests) async => {
            'ofertas': doc({'type': 'text', 'data': 'ofertas ok'}),
          },
        ),
      );
      await h.pump(tester);
      await tester.pump();
      await tester.pump();
      expect(find.text('ofertas ok'), findsOneWidget);
      expect(find.text('falhou extrato'), findsOneWidget);
      expect(h.errors.single.kind, ErrorKind.defer);
      expect(h.errors.single.documentId, 'exemplo/home');
      expect(h.errors.single.nodeId, '@root/2');
    });

    testWidgets('erros nos filhos saem com o id do documento filho', (
      tester,
    ) async {
      final h = Harness(
        screen(),
        loader: bySource(
          (requests) async => {
            'ofertas': doc(
              {'type': 't.nada'},
              extra: {'id': 'ofertas/destaque'},
            ),
            'extrato': doc({'type': 't.nada'}),
          },
        ),
      );
      await h.pump(tester);
      await tester.pump();
      await tester.pump();
      expect(
        [for (final error in h.errors) (error.kind, error.documentId)],
        unorderedEquals([
          (ErrorKind.unknownComponent, 'ofertas/destaque'),
          (ErrorKind.unknownComponent, 'extrato'),
        ]),
      );
    });

    testWidgets('filho acompanha o env do pai e solta ao sair', (tester) async {
      final h = Harness(
        doc({
          'type': 'column',
          'children': [
            {'type': 'text', 'data': expr("'pai ' + env.usuario.nome")},
            {'type': 'defer', 'source': 'ofertas'},
          ],
        }),
        env: {
          'usuario': {'nome': 'Ana'},
          'saldo': 10,
        },
        loader: bySource(
          (requests) async => {
            'ofertas': doc({
              'type': 'column',
              'children': [
                {
                  'type': 't.probe',
                  'name': 'nome',
                  'text': expr("'filho ' + env.usuario.nome"),
                },
                {
                  'type': 't.probe',
                  'name': 'saldo',
                  'text': expr("'saldo ' + env.saldo"),
                },
              ],
            }),
          },
        ),
      );
      await h.pump(tester);
      await tester.pump();
      await tester.pump();
      expect(find.text('filho Ana'), findsOneWidget);
      final saldoBuilds = h.builds['saldo'];

      h.controller.setEnv('usuario', {'nome': 'Bia'});
      await tester.pump();
      expect(find.text('pai Bia'), findsOneWidget);
      expect(find.text('filho Bia'), findsOneWidget);
      expect(h.builds['saldo'], saldoBuilds);

      h.controller.setEnv('saldo', 25);
      await tester.pump();
      expect(find.text('saldo 25'), findsOneWidget);

      h.controller.replace(
        TramaDocument.parse(doc({'type': 'text', 'data': 'fim'})),
      );
      await tester.pump();
      expect(h.controller.subscriptionCount, 0);
      h.controller.setEnv('saldo', 30);
      await tester.pump();
      expect(h.errors, isEmpty);
    });
  });

  testWidgets('erros de nó saem com o id do documento', (tester) async {
    final h = Harness(
      doc(
        {
          'type': 'column',
          'children': [
            {'type': 't.nada'},
            {'type': 't.quebrado'},
            {'type': 'text', 'data': expr('1 / x.y')},
          ],
        },
        extra: {'id': 'exemplo/contador'},
      ),
      setup: (registry) =>
          registry.component(const ComponentDefinition(quebrado, _quebra)),
    );
    await h.pump(tester);
    expect(
      [for (final error in h.errors) (error.kind, error.documentId)],
      [
        (ErrorKind.unknownComponent, 'exemplo/contador'),
        (ErrorKind.build, 'exemplo/contador'),
        (ErrorKind.expression, 'exemplo/contador'),
      ],
    );
  });

  group('contrato do componente em debug', () {
    const spec = ComponentSpec(
      't.cartao',
      props: {'titulo': Prop(PropType.string)},
      events: {'tap'},
      slots: {'rodape'},
    );

    Future<Object?> render(
      WidgetTester tester,
      Widget Function(TramaContext c) builder,
    ) async {
      final h = Harness(
        doc({
          'type': 't.cartao',
          'titulo': 'Olá',
          'slots': {
            'rodape': {'type': 'text', 'data': 'rodapé'},
          },
        }),
        setup: (registry) =>
            registry.component(ComponentDefinition(spec, builder)),
      );
      await h.pump(tester);
      expect(h.errors, isEmpty);
      return tester.takeException();
    }

    Matcher violation(String fragment) => isA<AssertionError>().having(
      (e) => '${e.message}',
      'message',
      allOf(contains('"t.cartao"'), contains(fragment)),
    );

    testWidgets('lendo só o declarado não dispara', (tester) async {
      final error = await render(
        tester,
        (c) => GestureDetector(
          onTap: c.handler('tap'),
          child: Column(
            children: [Text(c.string('titulo') ?? ''), ?c.slot('rodape')],
          ),
        ),
      );
      expect(error, isNull);
      expect(find.text('Olá'), findsOneWidget);
      expect(find.text('rodapé'), findsOneWidget);
    });

    testWidgets('prop não declarada', (tester) async {
      final error = await render(
        tester,
        (c) => Text(c.string('subtitulo') ?? ''),
      );
      expect(error, violation('the prop "subtitulo"'));
    });

    testWidgets('evento não declarado', (tester) async {
      final error = await render(
        tester,
        (c) => GestureDetector(
          onLongPress: c.handler('longPress'),
          child: const Text('x'),
        ),
      );
      expect(error, violation('the event "longPress"'));
    });

    testWidgets('slot não declarado', (tester) async {
      final error = await render(
        tester,
        (c) => c.slot('topo') ?? const SizedBox(),
      );
      expect(error, violation('the slot "topo"'));
    });

    testWidgets('bind sem bind no spec', (tester) async {
      final error = await render(tester, (c) => Text('${c.binding?.value}'));
      expect(error, violation('the bind'));
    });
  });

  group('concorrência e cancelamento', () {
    Map<String, Object?> botao(Object? tap) => doc(
      {
        'type': 'column',
        'children': [
          {
            'type': 'filledButton',
            'on': {'pressed': tap},
            'children': [
              {'type': 'text', 'data': 'pagar'},
            ],
          },
          {'type': 'text', 'data': expr("'pagos ' + pagos")},
        ],
      },
      state: {'pagos': 0, 'carregando': false},
    );

    List<Object?> pagar() => [
      {'do': 'set', 'path': 'carregando', 'value': true},
      {
        'do': 't.pagar',
        'finally': {'do': 'set', 'path': 'carregando', 'value': false},
      },
      {'do': 'set', 'path': 'pagos', 'value': expr('pagos + 1')},
    ];

    testWidgets('toque duplo com drop paga uma vez', (tester) async {
      final gates = <Completer<Object?>>[];
      final h = Harness(
        botao(pagar()),
        setup: (registry) => registry.action(
          ActionDefinition(const ActionSpec('t.pagar'), (call) {
            final gate = Completer<Object?>();
            gates.add(gate);
            return gate.future;
          }),
        ),
      );
      await h.pump(tester);
      await tester.tap(find.text('pagar'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text('pagar'));
      await tester.pump();
      expect(gates, hasLength(1));
      expect(h.controller.read('carregando'), true);

      gates.single.complete(null);
      await tester.pump();
      await tester.pump();
      expect(find.text('pagos 1'), findsOneWidget);
      expect(h.controller.read('carregando'), false);

      await tester.tap(find.text('pagar'));
      await tester.pump();
      gates.last.complete(null);
      await tester.pump();
      await tester.pump();
      expect(gates, hasLength(2));
      expect(find.text('pagos 2'), findsOneWidget);
      expect(h.errors, isEmpty);
    });

    testWidgets('policy queue no JSON paga cada toque, em ordem', (
      tester,
    ) async {
      final gates = <Completer<Object?>>[];
      final h = Harness(
        botao({'do': pagar(), 'policy': 'queue'}),
        setup: (registry) => registry.action(
          ActionDefinition(const ActionSpec('t.pagar'), (call) {
            final gate = Completer<Object?>();
            gates.add(gate);
            return gate.future;
          }),
        ),
      );
      await h.pump(tester);
      await tester.tap(find.text('pagar'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text('pagar'));
      await tester.pump();
      gates.single.complete(null);
      await tester.pump();
      expect(gates, hasLength(2));
      gates.last.complete(null);
      await tester.pump();
      expect(find.text('pagos 2'), findsOneWidget);
    });

    testWidgets('sair da tela cancela a ação, roda o finally e cala o erro', (
      tester,
    ) async {
      final gate = Completer<Object?>();
      ActionCall? recebida;
      final h = Harness(
        botao([
          ...pagar(),
          {'do': 'emit', 'name': 'pago'},
        ]),
        setup: (registry) => registry.action(
          ActionDefinition(const ActionSpec('t.pagar'), (call) {
            recebida = call;
            return gate.future;
          }),
        ),
      );
      await h.pump(tester);
      await tester.tap(find.text('pagar'));
      await tester.pump();
      expect(recebida!.isCancelled, false);
      expect(recebida!.buildContext, isA<BuildContext>());

      await tester.pumpWidget(const SizedBox());
      h.controller.dispose();
      await tester.pump();
      expect(recebida!.isCancelled, true);
      gate.completeError(StateError('cancelado'));
      await tester.pump();
      expect(h.controller.read('carregando'), false);
      expect(h.controller.read('pagos'), 0);
      expect(h.events, isEmpty);
      expect(h.errors, isEmpty);
    });

    testWidgets('dispatch do app roda on.<nome> da tela', (tester) async {
      final h = Harness(
        doc(
          {'type': 'text', 'data': expr("'saldo ' + saldo")},
          state: {'saldo': 0},
          extra: {
            'on': {
              'saldo.atualizado': {
                'do': 'set',
                'path': 'saldo',
                'value': expr('event'),
              },
            },
          },
        ),
      );
      await h.pump(tester);
      await h.controller.dispatch('saldo.atualizado', 30);
      await tester.pump();
      expect(find.text('saldo 30'), findsOneWidget);
      await h.controller.dispatch('outro', 1);
      expect(h.errors, isEmpty);
    });
  });

  testWidgets('dois defer com o mesmo source e params diferentes', (
    tester,
  ) async {
    final h = Harness(
      doc({
        'type': 'column',
        'children': [
          for (final mes in [1, 2])
            {
              'type': 'defer',
              'source': 'fatura',
              'params': {'mes': mes},
            },
        ],
      }),
      loader: TramaDeferLoader(
        (request) async =>
            doc({'type': 'text', 'data': 'fatura ${request.params['mes']}'}),
      ),
    );
    await h.pump(tester);
    await tester.pump();
    await tester.pump();
    expect(find.text('fatura 1'), findsOneWidget);
    expect(find.text('fatura 2'), findsOneWidget);
    expect(h.errors, isEmpty);
  });
}
