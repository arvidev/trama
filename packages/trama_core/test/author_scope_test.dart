// These tests check the scopes of ForEach items, not keys: the ForEach has no
// key on purpose.
// ignore_for_file: trama_lint/missing_foreach_key

import 'package:test/test.dart';
import 'package:trama/widgets.dart';

import 'fixtures/author/harness.dart';

extension type Tarefa(Ref<Map<String, Object?>> ref) {
  Ref<int> get id => ref.field('id');
  Ref<String> get titulo => ref.field('titulo');
}

final tarefas = state<List<Map<String, Object?>>>('tarefas', [
  {'id': 1, 'titulo': 'um'},
  {'id': 2, 'titulo': 'dois'},
  {'id': 3, 'titulo': 'três'},
]);

Matcher _authorError(String fragment) => throwsA(
  isA<AuthorException>().having(
    (e) => e.message,
    'message',
    contains(fragment),
  ),
);

Screen _screen(Widget Function() build, {Action? onInit}) =>
    Screen(id: 'teste/escopo', build: build, onInit: onInit);

void main() {
  group('barreira de NamedAction (B2)', () {
    test('item de ForEach capturado na ação é erro que ensina o parâmetro', () {
      final screen = _screen(
        () => Column(
          children: [
            ForEach(
              tarefas,
              (t) => FilledButton(
                onPressed: NamedAction(
                  'remover',
                  build: (_) => tarefas.set(
                    tarefas.where((x) => Tarefa(x).id.neq(Tarefa(t).id)),
                  ),
                ),
                child: const Text('x'),
              ),
            ),
          ],
        ),
      );
      expect(
        screen.toJson,
        throwsA(
          isA<AuthorException>().having(
            (e) => e.message,
            'message',
            allOf(
              contains('ForEach item'),
              contains('action "remover"'),
              contains('Pass the value as a parameter'),
              contains("remover({'value': ...})"),
            ),
          ),
        ),
      );
    });

    test('passando por parâmetro, remover tira só o item tocado', () async {
      final remover = NamedAction(
        'remover',
        params: ['id'],
        build: (p) =>
            tarefas.set(tarefas.where((x) => Tarefa(x).id.neq(p<int>('id')))),
      );
      final screen = _screen(
        () => Column(
          children: [
            ForEach(
              tarefas,
              (t) => FilledButton(
                onPressed: remover({'id': Tarefa(t).id}),
                child: Text(Tarefa(t).titulo),
              ),
              key: (t) => Tarefa(t).id,
            ),
          ],
        ),
      );
      final json = screen.toJson();
      expect(json['actions'], {
        'remover': [
          {
            'do': 'set',
            'path': 'tarefas',
            'value': {r'$': 'filter(tarefas, _1 => _1.id != id)'},
          },
        ],
      });
      final tela = Tela(json);
      expect(tela.validate(), isEmpty);
      final botoes = tela.all((node) => node.type == 'filledButton');
      await tela.fire(botoes[1], 'tap');
      expect(
        [for (final t in tela.read('tarefas')! as List) (t as Map)['id']],
        [1, 3],
      );
      expect(tela.errors, isEmpty);
    });

    test('event dentro de NamedAction é erro; por parâmetro funciona', () {
      final texto = state('texto', '');
      final guardar = NamedAction('guardar', build: (_) => texto.set(event));
      expect(
        _screen(() => TextField(onChanged: guardar)).toJson,
        _authorError('"event" was used inside the action "guardar"'),
      );
      final porParametro = NamedAction(
        'guardar',
        params: ['valor'],
        build: (p) => texto.set(p('valor')),
      );
      final json = _screen(
        () => TextField(
          onChanged: porParametro({'valor': event}),
        ),
      ).toJson();
      expect(Tela(json).validate(), isEmpty);
    });

    test('NamedAction com o mesmo nome e corpos diferentes é erro', () {
      final n = state('n', 0);
      final um = NamedAction('mudar', build: (_) => n.set(1));
      final dois = NamedAction('mudar', build: (_) => n.set(2));
      expect(
        _screen(
          () => Row(
            children: [
              FilledButton(onPressed: um, child: null),
              FilledButton(onPressed: dois, child: null),
            ],
          ),
        ).toJson,
        _authorError('different bodies'),
      );
    });

    test('argumentos conferidos contra params', () {
      final n = state('n', 0);
      final somar = NamedAction(
        'somar',
        params: ['passo'],
        build: (p) => n.set(n + p<int>('passo')),
      );
      expect(
        _screen(() => FilledButton(onPressed: somar, child: null)).toJson,
        _authorError('missing [passo]'),
      );
      expect(
        _screen(
          () => FilledButton(
            onPressed: somar({'passo': 1, 'x': 2}),
            child: null,
          ),
        ).toJson,
        _authorError('unexpected [x]'),
      );
      final errada = NamedAction('errada', build: (p) => n.set(p<int>('y')));
      expect(
        _screen(() => FilledButton(onPressed: errada, child: null)).toJson,
        _authorError('does not declare the parameter "y"'),
      );
    });

    test('parâmetro com o nome de um estado é erro', () {
      final n = state('n', 0);
      final sombra = NamedAction(
        'sombra',
        params: ['n'],
        build: (p) => n.set(p<int>('n')),
      );
      expect(
        _screen(
          () => FilledButton(
            onPressed: sombra({'n': 1}),
            child: null,
          ),
        ).toJson,
        _authorError('hides the state'),
      );
    });
  });

  group('lambdas e ForEach', () {
    final xs = state('xs', [1, 2, 3]);
    final ys = state('ys', [2, 3, 4]);

    test('lambda aninhado não sombreia o de fora', () {
      final comuns = xs.where((x) => ys.any((y) => y.eq(x)));
      expect(comuns.source, 'filter(xs, _1 => any(ys, _2 => _2 == _1))');
      final json = _screen(() => Text(comuns.length, key: const Key('n')))
          .toJson();
      final tela = Tela(json);
      expect(tela.validate(), isEmpty);
      expect(tela.text('n'), 2);
    });

    test('lambda dentro de ForEach usa o nome seguinte ao do item', () {
      final json = _screen(
        () => Column(
          children: [ForEach(xs, (x) => Text(ys.where((y) => y > x).length))],
        ),
      ).toJson();
      final tela = Tela(json);
      expect(tela.validate(), isEmpty);
      expect(
        [
          for (final e in tela.all((n) => n.type == 'text'))
            tela.prop(e, 'data'),
        ],
        [3, 2, 1],
      );
      final column = (json['root']! as Map)['children'] as List;
      expect((column.single as Map)['data'], {
        r'$': 'len(filter(ys, _3 => _3 > _1))',
      });
    });

    test('ForEach aninhado lê o item de fora', () {
      final grupos = state('grupos', [
        {
          'nome': 'A',
          'itens': ['a1', 'a2'],
        },
        {
          'nome': 'B',
          'itens': ['b1'],
        },
      ]);
      final json = _screen(
        () => Column(
          children: [
            ForEach(
              grupos,
              (g) => Column(
                children: [
                  ForEach(
                    g['itens'].cast<List<String>>(),
                    (item) => Text('${g['nome']}: $item'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ).toJson();
      final tela = Tela(json);
      expect(tela.validate(), isEmpty);
      expect(
        [
          for (final e in tela.all((n) => n.type == 'text'))
            tela.prop(e, 'data'),
        ],
        ['A: a1', 'A: a2', 'B: b1'],
      );
      final inner =
          ((((json['root']! as Map)['children'] as List).single
                          as Map)['children']
                      as List)
                  .single
              as Map;
      expect(inner['for'], {'each': '_1.itens', 'as': '_3', 'index': '_4'});
      expect((inner['data'] as Map)[r'$'], r"'${_1.nome}: ${_3}'");
    });

    test('índice do ForEach.indexed', () {
      final json = _screen(
        () => Column(children: [ForEach.indexed(xs, (x, i) => Text('$i: $x'))]),
      ).toJson();
      final tela = Tela(json);
      expect(
        [
          for (final e in tela.all((n) => n.type == 'text'))
            tela.prop(e, 'data'),
        ],
        ['0: 1', '1: 2', '2: 3'],
      );
    });

    test('Ref de lambda usado fora dele é erro', () {
      Ref<int>? vazado;
      final filtro = xs.where((x) {
        vazado = x;
        return x > 1;
      });
      expect(filtro.source, 'filter(xs, _1 => _1 > 1)');
      expect(() => (vazado! + 1).source, _authorError('outside the scope'));
    });

    test('item de ForEach é gravável; parâmetro de ação não', () {
      final marcados = state('marcados', [
        {'ok': false},
      ]);
      final json = _screen(
        () => Column(
          children: [ForEach(marcados, (m) => Checkbox(bind: m.field('ok')))],
        ),
      ).toJson();
      expect(Tela(json).validate(), isEmpty);
      final escrever = NamedAction(
        'escrever',
        params: ['alvo'],
        build: (p) => p<int>('alvo').set(1),
      );
      expect(
        _screen(
          () => FilledButton(
            onPressed: escrever({'alvo': 1}),
            child: null,
          ),
        ).toJson,
        _authorError('cannot be written'),
      );
    });
  });

  group('event, error e result', () {
    final n = state('n', 0);
    const buscar = ActionSpec(
      'app.toast',
      args: {'message': Prop(PropType.string, required: true)},
    );

    test('event fora de handler é erro', () {
      expect(
        _screen(() => const Text('x'), onInit: n.set(event)).toJson,
        _authorError('"event" only exists'),
      );
    });

    test('error só em onError; result só nas ações seguintes', () async {
      final resposta = local<int>('resposta');
      final json = _screen(
        () => FilledButton(
          key: const Key('b'),
          onPressed: Do.all([
            HostAction(
              buscar,
              args: {'message': 'oi'},
              result: resposta,
              onError: n.set(error['message']),
            ),
            n.set(resposta.orElse(7)),
          ]),
          child: null,
        ),
      ).toJson();
      final tela = Tela(json);
      expect(tela.validate(), isEmpty);
      await tela.fire(tela.byId('b'), 'tap');
      expect(tela.toasts, ['oi']);

      expect(
        _screen(() => const Text('x'), onInit: n.set(error)).toJson,
        _authorError('onError'),
      );
      expect(
        _screen(
          () => const Text('x'),
          onInit: Do.all([
            n.set(resposta),
            HostAction(buscar, args: {'message': 'x'}, result: resposta),
          ]),
        ).toJson,
        _authorError('actions after the one'),
      );
    });
  });
}
