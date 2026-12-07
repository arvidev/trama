import 'package:test/test.dart';
import 'package:trama_core/renderer.dart';

import 'support/core_functions.dart';

TramaSession _session({
  Map<String, Object?> state = const {},
  Map<String, String> functions = const {},
  Map<String, Object?> env = const {},
}) => TramaSession(
  document: TramaDocument.parse(<String, Object?>{
    'sdui': 1,
    'state': state,
    'functions': functions,
    'root': <String, Object?>{'type': 'box'},
  }),
  env: env,
  functions: coreFunctionMap,
);

Object? _eval(
  String source, {
  Map<String, Object?> state = const {},
  Map<String, String> functions = const {},
  Map<String, Object?> env = const {},
  Map<String, Object?> locals = const {},
}) => _session(
  state: state,
  functions: functions,
  env: env,
).evaluate(TramaExpr.parse(source), const Scope.root().child(locals));

List<TramaPath> _deps(
  String source, {
  Map<String, Object?> state = const {},
  Map<String, String> functions = const {},
  Map<String, Object?> locals = const {},
}) {
  final tracker = Tracker();
  _session(state: state, functions: functions).evaluate(
    TramaExpr.parse(source),
    const Scope.root().child(locals),
    tracker: tracker,
  );
  return tracker.deps;
}

Matcher get _exprError => throwsA(isA<ExpressionException>());

void main() {
  group('literais', () {
    test('números inteiros e decimais', () {
      expect(_eval('42'), 42);
      expect(_eval('42'), isA<int>());
      expect(_eval('1.5'), 1.5);
      expect(_eval('1.5'), isA<double>());
    });

    test('texto com aspas simples e duplas', () {
      expect(_eval("'olá'"), 'olá');
      expect(_eval('"olá"'), 'olá');
      expect(_eval("''"), '');
    });

    test('true, false e null', () {
      expect(_eval('true'), true);
      expect(_eval('false'), false);
      expect(_eval('null'), isNull);
    });

    test('lista e mapa', () {
      expect(_eval('[]'), <Object?>[]);
      expect(_eval('[1, "a", [2], null]'), [
        1,
        'a',
        [2],
        null,
      ]);
      expect(_eval('{}'), <String, Object?>{});
      expect(_eval("{a: 1, 'b c': 2, \"d\": [3]}"), {
        'a': 1,
        'b c': 2,
        'd': [3],
      });
    });

    test('mapa e lista com expressões dentro', () {
      expect(_eval('{total: x + 1, itens: [x, x * 2]}', state: {'x': 2}), {
        'total': 3,
        'itens': [2, 4],
      });
    });
  });

  group('precedência', () {
    test('multiplicação antes de soma', () {
      expect(_eval('2 + 3 * 4'), 14);
      expect(_eval('(2 + 3) * 4'), 20);
    });

    test('associatividade à esquerda', () {
      expect(_eval('10 - 2 - 3'), 5);
      expect(_eval('2 * 3 % 4'), 2);
      expect(_eval('16 / 4 / 2'), 2);
    });

    test('unário antes de binário', () {
      expect(_eval('-2 * 3'), -6);
      expect(_eval('--2'), 2);
      expect(_eval('!false && false'), false);
    });

    test('comparação antes de igualdade e igualdade antes de lógica', () {
      expect(_eval('1 + 2 == 3'), true);
      expect(_eval('1 < 2 == true'), true);
      expect(_eval('1 == 1 && 2 == 3'), false);
    });

    test('&& antes de ||', () {
      expect(_eval('true || false && false'), true);
      expect(_eval('(true || false) && false'), false);
    });

    test('?? abaixo de ||', () {
      expect(_eval('null ?? false || true'), true);
      expect(_eval('null ?? 1 + 1'), 2);
    });

    test('condicional abaixo de tudo e encadeável à direita', () {
      expect(_eval('1 > 2 ? 1 : 2 + 3'), 5);
      expect(_eval('false ? 1 : false ? 2 : 3'), 3);
      expect(_eval('true ? false ? 1 : 2 : 3'), 2);
      expect(_eval('null ?? true ? "s" : "n"'), 's');
    });
  });

  group('condicional e nulos', () {
    test('?: escolhe pelo valor de verdade', () {
      expect(_eval('x ? "sim" : "não"', state: {'x': 0}), 'sim');
      expect(_eval('x ? "sim" : "não"', state: {'x': ''}), 'sim');
      expect(_eval('x ? "sim" : "não"', state: {'x': null}), 'não');
      expect(_eval('x ? "sim" : "não"'), 'não');
    });

    test('?? só substitui null', () {
      expect(_eval('null ?? 1'), 1);
      expect(_eval('false ?? 1'), false);
      expect(_eval('0 ?? 1'), 0);
      expect(_eval("'' ?? 1"), '');
      expect(_eval('a ?? b ?? 3'), 3);
    });

    test('?? não avalia o lado direito quando não precisa', () {
      expect(_eval('1 ?? -"a"'), 1);
    });
  });

  group('lógica', () {
    test('só null e false são falsos', () {
      expect(_eval('0 && true'), true);
      expect(_eval("'' && true"), true);
      expect(_eval('[] && true'), true);
      expect(_eval('{} && true'), true);
      expect(_eval('null && true'), false);
      expect(_eval('false || null'), false);
      expect(_eval('null || 0'), true);
    });

    test('negação', () {
      expect(_eval('!null'), true);
      expect(_eval('!0'), false);
      expect(_eval("!''"), false);
      expect(_eval('!false'), true);
    });

    test('curto-circuito', () {
      expect(_eval('false && -"a"'), false);
      expect(_eval('true || -"a"'), true);
    });
  });

  group('aritmética', () {
    test('+ soma números', () {
      expect(_eval('1 + 2'), 3);
      expect(_eval('1 + 2'), isA<int>());
      expect(_eval('1.5 + 1'), 2.5);
    });

    test('+ concatena quando um dos lados é texto', () {
      expect(_eval("'a' + 'b'"), 'ab');
      expect(_eval("1 + '2'"), '12');
      expect(_eval("'n' + 2"), 'n2');
      expect(_eval("'v' + 1.0"), 'v1');
      expect(_eval("'v' + 1.5"), 'v1.5');
      expect(_eval("'x' + null"), 'x');
      expect(_eval("'x' + true"), 'xtrue');
    });

    test('/ é sempre decimal', () {
      expect(_eval('4 / 2'), 2.0);
      expect(_eval('4 / 2'), isA<double>());
      expect(_eval('7 / 2'), 3.5);
    });

    test('% e demais preservam inteiro', () {
      expect(_eval('7 % 3'), 1);
      expect(_eval('7 % 3'), isA<int>());
      expect(_eval('3 * 4'), isA<int>());
      expect(_eval('3 - 4'), isA<int>());
      expect(_eval('7.5 % 2'), 1.5);
    });

    test('divisão por zero é erro de expressão', () {
      expect(() => _eval('1 / 0'), _exprError);
      expect(() => _eval('1 % 0'), _exprError);
    });
  });

  group('comparação', () {
    test('números', () {
      expect(_eval('1 < 2'), true);
      expect(_eval('2 <= 2'), true);
      expect(_eval('3 > 2.5'), true);
      expect(_eval('2 >= 3'), false);
    });

    test('textos em ordem lexicográfica', () {
      expect(_eval("'abc' < 'abd'"), true);
      expect(_eval("'b' > 'a'"), true);
      expect(_eval("'a' <= 'a'"), true);
      expect(_eval("'a' >= 'b'"), false);
    });

    test('tipos diferentes é erro', () {
      expect(() => _eval("1 < 'a'"), _exprError);
      expect(() => _eval('null < 1'), _exprError);
    });
  });

  group('igualdade', () {
    test('primitivos', () {
      expect(_eval('1 == 1.0'), true);
      expect(_eval("'1' == 1"), false);
      expect(_eval('null == null'), true);
      expect(_eval('null != false'), true);
    });

    test('profunda para listas e mapas', () {
      expect(_eval('[1, [2, {a: 3}]] == [1, [2, {a: 3}]]'), true);
      expect(_eval('{a: 1, b: 2} == {b: 2, a: 1}'), true);
      expect(_eval('[1, 2] == [2, 1]'), false);
      expect(_eval('[1] != [1, 2]'), true);
      expect(_eval('{a: 1} == {a: 1, b: null}'), false);
      expect(
        _eval(
          'l == [1, {x: 2}]',
          state: {
            'l': [
              1,
              {'x': 2},
            ],
          },
        ),
        true,
      );
    });
  });

  group('acesso', () {
    const state = <String, Object?>{
      'user': {
        'name': 'Ana',
        'tags': ['a', 'b'],
      },
      'lista': [10, 20, 30],
      'nada': null,
      'mapa': {'1': 'um', 'chave': 'valor'},
    };

    test('membro e índice', () {
      expect(_eval('user.name', state: state), 'Ana');
      expect(_eval('user.tags[1]', state: state), 'b');
      expect(_eval('lista[0]', state: state), 10);
      expect(_eval("mapa['chave']", state: state), 'valor');
      expect(_eval('mapa[1]', state: state), 'um');
      expect(_eval("user['name']", state: state), 'Ana');
    });

    test('acesso em null devolve null', () {
      expect(_eval('nada.x', state: state), isNull);
      expect(_eval('nada.x.y', state: state), isNull);
      expect(_eval('nada[0]', state: state), isNull);
      expect(_eval('inexistente.a[2].b', state: state), isNull);
      expect(_eval('user.idade.valor', state: state), isNull);
    });

    test('índice fora da lista devolve null', () {
      expect(_eval('lista[3]', state: state), isNull);
      expect(_eval('lista[-1]', state: state), isNull);
      expect(_eval('lista[99].x', state: state), isNull);
    });

    test('length de lista, mapa e texto', () {
      expect(_eval('lista.length', state: state), 3);
      expect(_eval('user.length', state: state), 2);
      expect(_eval('user.name.length', state: state), 3);
      expect(_eval("'abcd'.length"), 4);
      expect(_eval('[].length'), 0);
      expect(_eval('{length: 7}.length'), 7);
    });

    test('raízes state e env', () {
      expect(_eval('state.lista[1]', state: state), 20);
      expect(_eval('env.locale', env: {'locale': 'pt'}), 'pt');
      expect(_eval('env.ausente', env: {'locale': 'pt'}), isNull);
    });

    test('variável local tem prioridade sobre o estado', () {
      expect(_eval('lista', state: state, locals: {'lista': 'local'}), 'local');
      expect(
        _eval(
          'item.nome',
          locals: {
            'item': {'nome': 'x'},
          },
        ),
        'x',
      );
    });

    test('acesso inválido é erro de tipo', () {
      expect(() => _eval('n.foo', state: {'n': 5}), _exprError);
      expect(() => _eval('n.length', state: {'n': 5}), _exprError);
      expect(() => _eval("lista['a']", state: state), _exprError);
      expect(() => _eval('n[0]', state: {'n': true}), _exprError);
    });
  });

  group('interpolação', () {
    test('simples', () {
      expect(_eval(r"'Olá, ${nome}!'", state: {'nome': 'Ana'}), 'Olá, Ana!');
      expect(_eval(r'"${1 + 1} itens"'), '2 itens');
      expect(_eval(r"'${x}'", state: {'x': 2.0}), '2');
      expect(_eval(r"'[${nada}]'"), '[]');
    });

    test('várias partes', () {
      expect(_eval(r"'${a}-${b}'", state: {'a': 1, 'b': 2}), '1-2');
    });

    test('aninhada', () {
      expect(_eval(r"'a${'b${'c'}d'}e'"), 'abcde');
      expect(
        _eval(r"'${ok ? 'sim ${n}' : 'não'}'", state: {'ok': true, 'n': 3}),
        'sim 3',
      );
    });

    test('com aspas e chaves dentro', () {
      expect(_eval(r"""'${"it's"}'"""), "it's");
      expect(_eval(r"""'${"}"}'"""), '}');
      expect(_eval(r"'${ {a: 1}.a }'"), '1');
      expect(_eval(r"'${upper('x')}'"), 'X');
    });
  });

  group('escapes', () {
    test('aspas, barra, nova linha e tab', () {
      expect(_eval(r"'it\'s'"), "it's");
      expect(_eval(r'"a\"b"'), 'a"b');
      expect(_eval(r"'a\\b'"), r'a\b');
      expect(_eval(r"'a\nb'"), 'a\nb');
      expect(_eval(r"'a\tb'"), 'a\tb');
    });

    test(r'\$ não interpola', () {
      expect(_eval(r"'\${x}'", state: {'x': 1}), r'${x}');
    });
  });

  group('lambdas', () {
    test('um parâmetro sem parênteses', () {
      final fn = _eval('x => x * 2');
      expect(fn, isA<TramaCallable>());
      expect((fn! as TramaCallable).call([3]), 6);
    });

    test('vários parâmetros', () {
      final fn = _eval('(a, b) => a + b')! as TramaCallable;
      expect(fn.call([1, 2]), 3);
      expect(fn.call(['a', 'b']), 'ab');
    });

    test('sem parâmetros', () {
      final fn = _eval('() => 42')! as TramaCallable;
      expect(fn.call([]), 42);
    });

    test('argumento ausente vira null', () {
      final fn = _eval('(a, b) => b ?? "nulo"')! as TramaCallable;
      expect(fn.call([1]), 'nulo');
    });

    test('lambda enxerga variáveis de fora', () {
      expect(_eval('map([1, 2], x => x + y)', locals: {'y': 10}), [11, 12]);
      expect(_eval('map([1, 2], x => x + y)', state: {'y': 5}), [6, 7]);
    });

    test('parâmetro sombreia estado', () {
      expect(_eval('map([1], x => x)', state: {'x': 99}), [1]);
    });

    test('lambda guardada em variável local é chamável', () {
      final fn = _eval('x => x + 1')! as TramaCallable;
      expect(_eval('f(1)', locals: {'f': fn}), 2);
    });
  });

  group('chamadas', () {
    test('função do documento', () {
      expect(_eval('soma(2, 3)', functions: {'soma': '(a, b) => a + b'}), 5);
    });

    test('função do documento enxerga estado e outras funções', () {
      expect(
        _eval(
          'total()',
          state: {
            'itens': [
              {'preco': 2, 'qtd': 3},
              {'preco': 1, 'qtd': 4},
            ],
          },
          functions: {
            'total': '() => sum(map(itens, i => linha(i)))',
            'linha': '(i) => i.preco * i.qtd',
          },
        ),
        10,
      );
    });

    test('função do documento não enxerga locais de quem chama', () {
      expect(
        _eval('f()', functions: {'f': '() => y'}, locals: {'y': 1}),
        isNull,
      );
    });

    test('ordem: local, depois documento, depois registro', () {
      expect(_eval("upper('a')", functions: {'upper': '(x) => "doc"'}), 'doc');
      final local = _eval('x => "local"')! as TramaCallable;
      expect(
        _eval(
          "upper('a')",
          functions: {'upper': '(x) => "doc"'},
          locals: {'upper': local},
        ),
        'local',
      );
    });

    test('função desconhecida é erro', () {
      expect(() => _eval('naoExiste(1)'), _exprError);
    });

    test('chamar local que não é função e não tem outra função é erro', () {
      expect(() => _eval('f(1)', locals: {'f': 1}), _exprError);
    });

    test(
      'local que não é lambda não esconde função do documento nem do registro',
      () {
        expect(_eval("upper('a')", locals: {'upper': 'texto'}), 'A');
        expect(
          _eval(
            'total()',
            functions: {'total': '() => 7'},
            locals: {'total': 1},
          ),
          7,
        );
      },
    );
  });

  group('erros de sintaxe', () {
    void invalid(String source) => expect(
      () => TramaExpr.parse(source),
      throwsA(
        isA<ExpressionException>().having((e) => e.source, 'source', source),
      ),
      reason: source,
    );

    test('expressão vazia', () {
      invalid('');
      invalid('   ');
    });

    test('token inesperado', () {
      invalid('1 2');
      invalid(')');
      invalid('a +');
      invalid('(1');
      invalid('[1,');
      invalid('a.');
      invalid('a.1');
      invalid('{1: 2}');
      invalid('1 ? 2');
      invalid('(a + b)(1)');
      invalid('#');
    });

    test('texto sem fechamento', () {
      invalid("'abc");
      invalid('"abc');
      invalid(r"'a\");
      invalid(r"'${a'");
      invalid(r"'${'a}'");
    });

    test('= sozinho', () {
      invalid('=');
      invalid('a = 1');
    });

    test('interpolação vazia', () {
      expect(() => TramaExpr.parse(r"'${}'"), _exprError);
    });
  });

  group('erros de tipo em tempo de execução', () {
    test('operadores com tipos errados', () {
      expect(() => _eval("-'a'"), _exprError);
      expect(() => _eval("'a' * 2"), _exprError);
      expect(() => _eval('true + 1'), _exprError);
      expect(() => _eval('null + 1'), _exprError);
      expect(() => _eval('[1] - [1]'), _exprError);
    });

    test('a exceção carrega a fonte da expressão', () {
      expect(
        () => _eval("-'a'"),
        throwsA(
          isA<ExpressionException>().having((e) => e.source, 'source', "-'a'"),
        ),
      );
    });

    test('erro dentro de função do registro vira erro de expressão', () {
      expect(() => _eval("round('x')"), _exprError);
    });
  });

  group('limite de profundidade', () {
    test('recursão sem fim lança erro de expressão', () {
      expect(
        () => _eval('f(0)', functions: {'f': '(n) => f(n + 1)'}),
        _exprError,
      );
    });

    test('recursão mútua sem fim lança erro de expressão', () {
      expect(
        () => _eval('a()', functions: {'a': '() => b()', 'b': '() => a()'}),
        _exprError,
      );
    });

    test('recursão através de lambda também é limitada', () {
      expect(
        () => _eval('f()', functions: {'f': '() => map([1], x => f())'}),
        _exprError,
      );
    });

    test('recursão finita dentro do limite funciona', () {
      expect(
        _eval('f(60)', functions: {'f': '(n) => n == 0 ? 0 : 1 + f(n - 1)'}),
        60,
      );
    });

    test('a profundidade volta a zero depois do erro', () {
      final session = _session(
        functions: {
          'f': '(n) => f(n + 1)',
          'g': '(n) => n == 0 ? 0 : g(n - 1)',
        },
      );
      expect(
        () => session.evaluate(TramaExpr.parse('f(0)'), TramaSession.rootScope),
        _exprError,
      );
      expect(
        session.evaluate(TramaExpr.parse('g(60)'), TramaSession.rootScope),
        0,
      );
    });
  });

  group('dependências', () {
    const state = <String, Object?>{
      'user': {'name': 'Ana'},
      'itens': [
        {'nome': 'a', 'preco': 1},
        {'nome': 'b', 'preco': 2},
      ],
      'i': 1,
    };

    test('registra o caminho mais longo lido', () {
      expect(_deps('user.name', state: state), [
        ['state', 'user', 'name'],
      ]);
      expect(_deps('itens[0].nome', state: state), [
        ['state', 'itens', 0, 'nome'],
      ]);
      expect(_deps("user['name']", state: state), [
        ['state', 'user', 'name'],
      ]);
    });

    test('caminho em valor ausente também é registrado', () {
      expect(_deps('perfil.foto.url', state: state), [
        ['state', 'perfil', 'foto', 'url'],
      ]);
    });

    test('raízes state e env', () {
      expect(_deps('state.user', state: state), [
        ['state', 'user'],
      ]);
      expect(_deps('env.locale'), [
        ['env', 'locale'],
      ]);
    });

    test('índice vindo do estado registra os dois caminhos', () {
      final deps = _deps('itens[i].nome', state: state);
      expect(deps, contains(equals(['state', 'i'])));
      expect(deps, contains(equals(['state', 'itens', 1, 'nome'])));
    });

    test('.length registra a coleção inteira', () {
      expect(_deps('itens.length', state: state), [
        ['state', 'itens'],
      ]);
      expect(_deps('user.length', state: state), [
        ['state', 'user'],
      ]);
      expect(_deps('user.name.length', state: state), [
        ['state', 'user', 'name'],
      ]);
    });

    test('funções de coleção registram a coleção inteira', () {
      expect(_deps('len(itens)', state: state), [
        ['state', 'itens'],
      ]);
      expect(_deps('map(itens, x => x.nome)', state: state), [
        ['state', 'itens'],
      ]);
      expect(_deps('sum(itens, x => x.preco)', state: state), [
        ['state', 'itens'],
      ]);
    });

    test('variáveis locais não registram nada', () {
      expect(
        _deps(
          'item.nome',
          locals: {
            'item': {'nome': 'x'},
          },
        ),
        isEmpty,
      );
      expect(_deps('map([1, 2], x => x + 1)'), isEmpty);
    });

    test('não repete caminhos', () {
      expect(_deps('user.name + user.name', state: state), [
        ['state', 'user', 'name'],
      ]);
    });

    test(
      'dependências lidas dentro de função do documento chegam a quem chamou',
      () {
        final deps = _deps(
          'total()',
          state: {...state, 'fator': 2},
          functions: {
            'total': '() => sum(map(itens, i => preco(i)))',
            'preco': '(i) => i.preco * fator',
          },
        );
        expect(deps, contains(equals(['state', 'itens'])));
        expect(deps, contains(equals(['state', 'fator'])));
      },
    );

    test('só o ramo avaliado do condicional é registrado', () {
      final deps = _deps('i == 1 ? user.name : itens', state: state);
      expect(deps, contains(equals(['state', 'i'])));
      expect(deps, contains(equals(['state', 'user', 'name'])));
      expect(deps, isNot(contains(equals(['state', 'itens']))));
    });

    test('tracker fechado não registra mais nada', () {
      final tracker = Tracker()..close();
      _session(state: state).evaluate(
        TramaExpr.parse('user.name'),
        TramaSession.rootScope,
        tracker: tracker,
      );
      expect(tracker.deps, isEmpty);
    });
  });

  group('TramaExpr', () {
    test('isPath e isLambda', () {
      expect(TramaExpr.parse('a.b[0].c').isPath, true);
      expect(TramaExpr.parse('a[i]').isPath, true);
      expect(TramaExpr.parse('a + b').isPath, false);
      expect(TramaExpr.parse('f(a)').isPath, false);
      expect(TramaExpr.parse('x => x').isLambda, true);
      expect(TramaExpr.parse('() => 1').isLambda, true);
      expect(TramaExpr.parse('(x)').isLambda, false);
    });

    test('visitCalls ignora parâmetros de lambda', () {
      final calls = <String>[];
      TramaExpr.parse('(f) => g(f(1), map(l, x => h(x)))')
          .visitCalls(calls.add);
      expect(calls, unorderedEquals(['g', 'map', 'h']));
    });

    test('grammarVersion é 1', () {
      expect(Protocol.grammarVersion, 1);
    });

    test('visitIdentifiers devolve as raízes livres', () {
      final roots = <String>[];
      TramaExpr.parse(
        r"a.b + c[d] + f(e) + app.fmt(g) + len(map(l, h => h.x + i)) + '${n}'",
      ).visitIdentifiers(roots.add);
      expect(roots, unorderedEquals(['a', 'c', 'd', 'e', 'g', 'l', 'i', 'n']));
    });

    test('visitIdentifiers ignora parâmetros de lambda só dentro do corpo', () {
      final roots = <String>[];
      TramaExpr.parse('x + map(l, x => x)').visitIdentifiers(roots.add);
      expect(roots, unorderedEquals(['x', 'l']));
    });

    test('visitCallArities informa o número de argumentos', () {
      final calls = <(String, int)>[];
      TramaExpr.parse('f(1, 2) + app.g() + h(x => k(x, 1, 2))')
          .visitCallArities((name, arity) => calls.add((name, arity)));
      expect(
        calls,
        unorderedEquals([('f', 2), ('app.g', 0), ('h', 1), ('k', 3)]),
      );
    });

    test('pathRoot é a raiz de um caminho', () {
      expect(TramaExpr.parse('a.b[0].c').pathRoot, 'a');
      expect(TramaExpr.parse('a').pathRoot, 'a');
      expect(TramaExpr.parse('a + b').pathRoot, isNull);
      expect(TramaExpr.parse('f(a)').pathRoot, isNull);
    });
  });

  group('chamadas com namespace', () {
    Object? eval(
      String source, {
      Map<String, Object?> state = const {},
      Map<String, Object?> locals = const {},
    }) => TramaSession(
      document: TramaDocument.parse(<String, Object?>{
        'sdui': 1,
        'state': state,
        'root': <String, Object?>{'type': 'box'},
      }),
      functions: {
        ...coreFunctionMap,
        'app.brl': (a) => 'R\$ ${a.first}',
        'ds.fmt.curto': (a) => 'curto:${a.length}',
      },
    ).evaluate(TramaExpr.parse(source), const Scope.root().child(locals));

    test('app.brl(x) chama a função registrada', () {
      expect(eval('app.brl(x)', state: {'x': 2}), r'R$ 2');
    });

    test('nome com vários segmentos', () {
      expect(eval('ds.fmt.curto(1, 2)'), 'curto:2');
    });

    test('vira CallNode com o nome completo', () {
      final calls = <String>[];
      TramaExpr.parse('upper(app.brl(1))').visitCalls(calls.add);
      expect(calls, ['upper', 'app.brl']);
    });

    test('acesso a membro sem chamada continua lendo o estado', () {
      expect(
        eval(
          'app.brl',
          state: {
            'app': {'brl': 'estado'},
          },
        ),
        'estado',
      );
    });

    test('variável local não é consultada para nome com ponto', () {
      final local = eval('x => "local"')! as TramaCallable;
      expect(eval('app.brl(1)', locals: {'app': local}), r'R$ 1');
      expect(eval('upper("a")', locals: {'upper': local}), 'local');
    });

    test('função com namespace desconhecida é erro', () {
      expect(() => eval('app.nada(1)'), _exprError);
    });

    test('chamada sobre índice ou expressão continua sendo erro', () {
      for (final source in [
        'a[0].f()',
        'a.b[0](1)',
        '(a + b).f()',
        "'x'.f()",
      ]) {
        expect(
          () => TramaExpr.parse(source),
          throwsA(isA<ExpressionException>()),
          reason: source,
        );
      }
    });
  });
}
