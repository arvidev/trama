import 'package:test/test.dart';
import 'package:trama_core/renderer.dart';

void main() {
  const root = Scope.root();

  group('lookup', () {
    test('procura do mais interno para o mais externo', () {
      final scope = root.child({'a': 1}).child({'b': 2}).child({'c': 3});
      expect(scope.lookup('a'), 1);
      expect(scope.lookup('b'), 2);
      expect(scope.lookup('c'), 3);
      expect(scope.has('a'), true);
    });

    test('nome ausente', () {
      final scope = root.child({'a': 1});
      expect(scope.lookup('x'), isNull);
      expect(scope.has('x'), false);
      expect(root.has('a'), false);
    });

    test('valor null conta como definido', () {
      final scope = root.child({'a': null});
      expect(scope.has('a'), true);
      expect(scope.lookup('a'), isNull);
    });
  });

  group('sombreamento', () {
    test('o mais interno vence', () {
      final outer = root.child({'a': 1, 'b': 'fora'});
      final inner = outer.child({'a': 2});
      expect(inner.lookup('a'), 2);
      expect(inner.lookup('b'), 'fora');
      expect(outer.lookup('a'), 1);
    });

    test('null sombreia valor de fora', () {
      final scope = root.child({'a': 1}).child({'a': null});
      expect(scope.lookup('a'), isNull);
    });
  });

  group('alias', () {
    test('devolve o caminho de origem', () {
      final scope = root.child(
        {'produto': 'x'},
        aliases: {
          'produto': ['state', 'itens', 0],
        },
      );
      expect(scope.alias('produto'), ['state', 'itens', 0]);
      expect(scope.child({'outro': 1}).alias('produto'), ['state', 'itens', 0]);
    });

    test('variável sem alias não tem caminho', () {
      final scope = root.child({'a': 1});
      expect(scope.alias('a'), isNull);
      expect(scope.alias('ausente'), isNull);
    });

    test('sombreamento sem alias esconde o alias de fora', () {
      final scope = root
          .child(
            {'p': 'x'},
            aliases: {
              'p': ['state', 'a'],
            },
          )
          .child({'p': 'y'});
      expect(scope.alias('p'), isNull);
    });

    test('caminho com alias é resolvido pela sessão', () {
      final session = TramaSession(
        document: TramaDocument.parse(<String, Object?>{
          'sdui': 1,
          'state': <String, Object?>{
            'itens': [
              {'nome': 'a'},
            ],
          },
          'root': <String, Object?>{'type': 'box'},
        }),
      );
      final scope = root.child(
        {'produto': session.read('itens[0]')},
        aliases: {
          'produto': ['state', 'itens', 0],
        },
      );
      expect(session.path(TramaExpr.parse('produto.nome'), scope), [
        'state',
        'itens',
        0,
        'nome',
      ]);
      expect(
        () => session.path(TramaExpr.parse('x'), root.child({'x': 1})),
        throwsA(isA<ExpressionException>()),
      );
    });
  });

  group('igualdade', () {
    test('mesmos valores primitivos são iguais', () {
      final a = root.child({'n': 1, 's': 'x', 'b': true, 'z': null});
      final b = root.child({'n': 1, 's': 'x', 'b': true, 'z': null});
      expect(a == b, true);
      expect(a.hashCode, b.hashCode);
    });

    test('mesma instância de lista ou mapa é igual', () {
      final lista = [1, 2];
      final mapa = {'a': 1};
      expect(
        root.child({'l': lista, 'm': mapa}) ==
            root.child({'l': lista, 'm': mapa}),
        true,
      );
    });

    test('listas e mapas iguais mas diferentes instâncias não são iguais', () {
      expect(
        root.child({
              'l': [1, 2],
            }) ==
            root.child({
              'l': [1, 2],
            }),
        false,
      );
      expect(
        root.child({
              'm': {'a': 1},
            }) ==
            root.child({
              'm': {'a': 1},
            }),
        false,
      );
    });

    test('valores ou nomes diferentes não são iguais', () {
      expect(root.child({'a': 1}) == root.child({'a': 2}), false);
      expect(root.child({'a': 1}) == root.child({'b': 1}), false);
      expect(root.child({'a': 1}) == root.child({'a': 1, 'b': 2}), false);
    });

    test('pais diferentes não são iguais', () {
      final p1 = root.child({
        'x': [1],
      });
      final p2 = root.child({
        'x': [1],
      });
      expect(p1.child({'a': 1}) == p2.child({'a': 1}), false);
      expect(p1.child({'a': 1}) == p1.child({'a': 1}), true);
    });

    test('aliases fazem parte da igualdade', () {
      final a = root.child(
        {'p': 1},
        aliases: {
          'p': ['state', 'a'],
        },
      );
      final b = root.child(
        {'p': 1},
        aliases: {
          'p': ['state', 'a'],
        },
      );
      final c = root.child(
        {'p': 1},
        aliases: {
          'p': ['state', 'b'],
        },
      );
      expect(a == b, true);
      expect(a == c, false);
      expect(a == root.child({'p': 1}), false);
    });

    test('raízes são iguais', () {
      expect(const Scope.root() == root, true);
    });
  });
}
