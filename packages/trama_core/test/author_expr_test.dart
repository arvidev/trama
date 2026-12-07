import 'dart:math';

import 'package:test/test.dart';
import 'package:trama_core/renderer.dart';
import 'package:trama/widgets.dart';

import 'fixtures/author/catalog.dart';
import 'fixtures/author/harness.dart';

import 'support/core_functions.dart';

final a = state('a', 1);
final b = state('b', 2);
final c = state('c', 3);
final nome = state('nome', 'Ana');
final ok = state('ok', true);
final itens = state('itens', [1, 2, 3]);
final talvez = state<String?>('talvez', null);
final lista = state<List<int>?>('lista', null);

Object? _eval(Expr<Object?> expr, [Map<String, Object?> state = const {}]) {
  final session = TramaSession(
    document: TramaDocument.parse({
      'sdui': 1,
      'state': {
        'a': 1,
        'b': 2,
        'c': 3,
        'nome': 'Ana',
        'ok': true,
        'itens': [1, 2, 3],
        ...state,
      },
      'root': {'type': 'container'},
    }),
    functions: coreFunctionMap,
  );
  return session.evaluate(TramaExpr.parse(expr.source), TramaSession.rootScope);
}

Matcher _authorError(String fragment) => throwsA(
  isA<AuthorException>().having(
    (e) => e.message,
    'message',
    contains(fragment),
  ),
);

Expr<Object?> _random(Random random, int depth) {
  final leaves = <Expr<Object?> Function()>[
    () => a,
    () => nome,
    () => lit(random.nextInt(2000) - 1000),
    () => lit((random.nextDouble() - 0.5) * pow(10, random.nextInt(30) - 15)),
    () => lit(random.nextBool()),
    () => lit(null),
    () => lit(
      ["it's", r'C:\dir', r'R$ 5', r'${x}', 'linha\nnova', ''][random.nextInt(
        6,
      )],
    ),
    () => itens,
    () => env['usuario'],
  ];
  if (depth == 0) return leaves[random.nextInt(leaves.length)]();
  Expr<Object?> sub() => _random(random, depth - 1);
  Expr<num> number() => sub().cast<num>();
  final shapes = <Expr<Object?> Function()>[
    () => number() + sub(),
    () => number() - number(),
    () => number() * sub(),
    () => number() / number(),
    () => number() % number(),
    () => -number(),
    () => number() < sub(),
    () => number() >= sub(),
    () => sub().eq(sub()),
    () => sub().neq(sub()),
    () => sub().and(sub()),
    () => sub().or(sub()),
    () => sub().not(),
    () => sub().orElse(sub()),
    () => when(sub(), sub(), sub()),
    () => concat(['x', sub(), r"'$", sub()]),
    () => sub()['campo'],
    () => sub()[0],
    () => sub()['com espaço'],
    () => sub()[sub()],
    () => invoke('app.brl', [sub()]),
    () => maxOf(sub(), sub()),
    () => sub().cast<String>().trim(),
    () => sub().cast<List<Object?>>().where((x) => x.eq(sub())),
    () => sub().cast<List<Object?>>().map(
      (x) => [
        x,
        sub(),
        {'k': x},
      ],
    ),
    () => itens.any((x) => itens.every((y) => x.cast<num>() < y)),
    () => lit({'a b': sub(), 'c': sub()}),
  ];
  return shapes[random.nextInt(shapes.length)]();
}

void main() {
  group('operadores e métodos', () {
    final cases = <String, Expr<Object?>>{
      'a == 1': a.eq(1),
      'a != b': a.neq(b),
      'ok && a > 0': ok.and(a > 0),
      'ok || false': ok.or(false),
      '!ok': ok.not(),
      "talvez ?? 'x'": talvez.orElse('x'),
      'a + 1': a + 1,
      'a - b': a - b,
      'a * 2': a * 2,
      'a / 2': a / 2,
      'a % 2': a % 2,
      '-a': -a,
      'a < b': a < b,
      'a <= b': a <= b,
      'a > b': a > b,
      'a >= b': a >= b,
      "nome + '!'": nome + '!',
      'len(nome)': nome.length,
      'isEmpty(nome)': nome.isEmpty,
      'isNotEmpty(talvez)': talvez.isNotEmpty,
      'trim(nome)': nome.trim(),
      'upper(nome)': nome.toUpperCase(),
      'lower(nome)': nome.toLowerCase(),
      "contains(nome, 'n')": nome.contains('n'),
      'len(itens)': itens.length,
      'isEmpty(lista)': lista.isEmpty,
      'isNotEmpty(itens)': itens.isNotEmpty,
      'filter(itens, _1 => _1 > 1)': itens.where((x) => x > 1),
      'map(itens, _1 => _1 * 2)': itens.map((x) => x * 2),
      'any(itens, _1 => _1 == 2)': itens.any((x) => x.eq(2)),
      'all(itens, _1 => _1 > 0)': itens.every((x) => x > 0),
      'find(itens, _1 => _1 > 1)': itens.firstWhere((x) => x > 1),
      'append(itens, 4)': itens.append(4),
      'removeAt(itens, 0)': itens.removeAt(0),
      "a > 1 ? 'muitos' : 'um'": when(a > 1, 'muitos', 'um'),
      r"'${a} de ${b}'": concat([a, ' de ', b]),
      'app.brl(a)': invoke('app.brl', [a]),
      '[1, a]': lit([1, a]),
      "{x: 1, 'y z': a}": lit({'x': 1, 'y z': a}),
      'max(0, a - 1)': maxOf(0, a - 1),
      'min(a, b)': minOf(a, b),
      'env.usuario.nome': env['usuario']['nome'],
      'itens[0]': itens[0],
      "env['a-b']": env['a-b'],
      'itens[a]': itens[a],
      'env.x': env.field<String>('x'),
      'a + b * c': raw<num>('a+b*c'),
      "'#9E9E9E'": lit(const Color(0xFF9E9E9E)),
      "ok ? 'center' : 'start'": when(
        ok,
        MainAxisAlignment.center,
        MainAxisAlignment.start,
      ),
    };
    cases.forEach((expected, expr) {
      test(expected, () => expect(expr.source, expected));
    });
  });

  group('precedência', () {
    final cases = <String, Expr<Object?>>{
      '(a + b) * c': (a + b) * c,
      'a + b * c': a + b * c,
      'a - (b - c)': a - (b - c),
      'a - b - c': a - b - c,
      '!(ok && ok)': ok.and(ok).not(),
      '-(a + 1)': -(a + 1),
      '(ok ? a : b) + 1': when<num>(ok, a, b) + 1,
      'ok ? a : ok ? b : c': when(ok, a, when(ok, b, c)),
      '(ok ? a : b) ? 1 : 2': when(when(ok, a, b), 1, 2),
      'a ?? b ?? c': a.orElse(b).orElse(c),
      'a ?? (b ?? c)': a.orElse(b.orElse(c)),
      'a == 1 && b == 2 || ok': a.eq(1).and(b.eq(2)).or(ok),
      'a == 1 && (b == 2 || ok)': a.eq(1).and(b.eq(2).or(ok)),
      '(a + 1).x': (a + 1)['x'],
      '(-1).x': lit(-1)['x'],
      'a - -1': a - -1,
      '--a': -(-a),
      'a < b == ok': (a < b).eq(ok),
      'filter(itens, _1 => _1 > a + 1)': itens.where((x) => x > a + 1),
    };
    cases.forEach((expected, expr) {
      test(expected, () => expect(expr.source, expected));
    });

    test('a avaliação respeita a precedência impressa', () {
      expect(_eval((a + b) * c), 9);
      expect(_eval(a - (b - c)), 2);
      expect(_eval(a - b - c), -4);
      expect(_eval(-(a + 1)), -2);
      expect(_eval(when<num>(ok, a, b) + 1), 2);
    });
  });

  group('literais', () {
    final numbers = <String, num>{
      '0.0000001': 1e-7,
      '0.00000015': 1.5e-7,
      '1000000000000000000000.0': 1e21,
      '24': 24.0,
      '-3': -3,
      '0.1': 0.1,
      '-2.5': -2.5,
      '0': -0.0,
      '9007199254740993': 9007199254740993,
    };
    numbers.forEach((expected, value) {
      test('número $value', () {
        final expr = lit(value);
        expect(expr.source, expected);
        expect(_eval(expr), value == -0.0 ? 0 : value);
      });
    });

    test('NaN e infinito são erro', () {
      expect(() => lit(double.nan).source, _authorError('NaN'));
      expect(() => lit(double.infinity).source, _authorError('infinity'));
      expect(() => a + double.negativeInfinity, _authorError('infinity'));
    });

    final texts = [
      "it's",
      r'C:\dir\novo',
      r'R$ 5',
      r'${valor}',
      r'R$ ${valor}',
      'duas\nlinhas\tcom tab',
      '"aspas"',
      '',
    ];
    for (final text in texts) {
      test('texto ${text.replaceAll('\n', r'\n')}', () {
        final expr = lit(text);
        expect(_eval(expr), text);
        expect(raw<String>(expr.source).source, expr.source);
      });
    }

    test('escape de aspas, barra e cifrão', () {
      expect(lit(r"it's \ $").source, r"'it\'s \\ \$'");
    });
  });

  test('ida e volta: imprimir, analisar e reimprimir dá o mesmo texto', () {
    final random = Random(20261118);
    for (var i = 0; i < 600; i++) {
      final expr = _random(random, 1 + random.nextInt(4));
      final printed = expr.source;
      expect(() => TramaExpr.parse(printed), returnsNormally, reason: printed);
      expect(raw<Object?>(printed).source, printed, reason: printed);
    }
  });

  group('defesas', () {
    test('== lança StateError pedindo .eq()', () {
      // This test checks that "==" throws, so it uses it on purpose.
      // ignore: trama_lint/avoid_expr_equality
      expect(() => a == b, throwsA(isA<StateError>()));
      expect(
        // ignore: trama_lint/avoid_expr_equality
        () => nome == 'Ana',
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('.eq()'),
          ),
        ),
      );
    });

    test('hashCode é por identidade', () {
      expect(a.hashCode, identityHashCode(a));
      expect((a + 1).hashCode == (a + 1).hashCode, isFalse);
    });

    test('toString devolve marcador, não o texto', () {
      expect(a.toString(), isNot(contains('a')));
      expect(a.toString(), a.toString());
    });

    test('interpolação nativa vira expressão de interpolação', () {
      expect(lit('Olá, $nome!').source, r"'Olá, ${nome}!'");
      expect(concat(['Olá, $nome', '!']).source, r"'Olá, ${nome}!'");
      expect(
        when(a.eq(1), '1 clique', '$a cliques').source,
        r"a == 1 ? '1 clique' : '${a} cliques'",
      );
    });

    test('interpolação em Text avalia certo numa TramaSession real', () {
      final contador = state('contador', 2);
      final screen = Screen(
        id: 'teste/interpolacao',
        build: () => Column(
          children: [
            Text('Olá, $nome!', key: const Key('ola')),
            Text('Valor: ${brl(contador * 1.5)}', key: const Key('valor')),
          ],
        ),
      );
      final json = screen.toJson();
      final root = json['root']! as Map<String, Object?>;
      final children = root['children']! as List<Object?>;
      expect((children[0]! as Map)['data'], {r'$': r"'Olá, ${nome}!'"});
      expect((children[1]! as Map)['data'], {
        r'$': r"'Valor: ${app.brl(contador * 1.5)}'",
      });
      final tela = Tela(json);
      expect(tela.validate(), isEmpty);
      expect(tela.text('ola'), 'Olá, Ana!');
      expect(tela.text('valor'), r'Valor: R$ 3,00');
    });

    test('marcador em posição que não aceita expressão é erro', () {
      Map<String, Object?> gerar(Widget widget) =>
          Screen(id: 'teste/marcador', build: () => widget).toJson();
      expect(() => gerar(Text('x', key: Key('$nome'))), _authorError('Key'));
      expect(
        () => gerar(FilledButton(onPressed: Emit('ev$nome'), child: null)),
        _authorError('Emit event name'),
      );
      expect(() => state('s$nome', 1), _authorError('state name'));
      expect(
        () => NamedAction('x$a', build: (_) => Do.nothing),
        _authorError('action name'),
      );
      expect(
        () => Screen(id: 'a/$nome', build: () => const Text('x')),
        _authorError('screen id'),
      );
      expect(() => a.field<int>('$b').source, _authorError('field'));
      expect(() => lit({'$a': 1}).source, _authorError('map key'));
    });

    test('raw passa pela gramática real', () {
      expect(raw<num>('a +  b').source, 'a + b');
      expect(
        raw<Object?>('map(itens, x => x * 2)').source,
        'map(itens, _1 => _1 * 2)',
      );
      expect(() => raw<Object?>('a +'), _authorError('raw'));
      expect(() => raw<Object?>('_1.id').source, _authorError('symbolic'));
    });

    test('state com null exige tipo explícito', () {
      expect(() => state('erro', null), _authorError('state<String?>'));
      expect(state<String?>('erro', null).initial, isNull);
      expect(() => state('env', 1), _authorError('invalid'));
      expect(() => state('_x', 1), _authorError('invalid'));
    });

    test('extensões valem para tipos anuláveis', () {
      expect(talvez.isEmpty.source, 'isEmpty(talvez)');
      expect(talvez.trim().source, 'trim(talvez)');
      expect(lista.length.source, 'len(lista)');
      expect(lista.where((x) => x > 1).source, 'filter(lista, _1 => _1 > 1)');
    });
  });
}
