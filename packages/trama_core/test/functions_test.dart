import 'package:test/test.dart';
import 'package:trama_core/renderer.dart';

import 'support/core_functions.dart';

final _session = TramaSession(
  document: TramaDocument.parse(<String, Object?>{
    'sdui': 1,
    'root': <String, Object?>{'type': 'box'},
  }),
  functions: coreFunctionMap,
);

Object? _eval(String source, [Map<String, Object?> locals = const {}]) =>
    _session.evaluate(
      TramaExpr.parse(source),
      const Scope.root().child(locals),
    );

Matcher get _exprError => throwsA(isA<ExpressionException>());

void main() {
  test('todas as funções do design estão registradas', () {
    const names = [
      'str',
      'upper',
      'lower',
      'trim',
      'contains',
      'startsWith',
      'endsWith',
      'replace',
      'split',
      'join',
      'num',
      'int',
      'round',
      'floor',
      'ceil',
      'abs',
      'min',
      'max',
      'clamp',
      'len',
      'isEmpty',
      'isNotEmpty',
      'map',
      'filter',
      'find',
      'any',
      'all',
      'sum',
      'sort',
      'reverse',
      'first',
      'last',
      'take',
      'skip',
      'range',
      'keys',
      'values',
      'append',
      'removeAt',
      'put',
      'merge',
    ];
    expect(coreFunctionMap.keys, containsAll(names));
  });

  group('texto', () {
    test('str', () {
      expect(_eval('str(1)'), '1');
      expect(_eval('str(1.0)'), '1');
      expect(_eval('str(1.25)'), '1.25');
      expect(_eval('str(null)'), '');
      expect(_eval('str(true)'), 'true');
    });

    test('upper, lower e trim', () {
      expect(_eval("upper('ação')"), 'AÇÃO');
      expect(_eval("lower('ABC')"), 'abc');
      expect(_eval("trim('  x  ')"), 'x');
      expect(_eval('upper(null)'), '');
    });

    test('contains em texto, lista e mapa', () {
      expect(_eval("contains('banana', 'nan')"), true);
      expect(_eval("contains('banana', 'x')"), false);
      expect(_eval('contains([1, [2]], [2])'), true);
      expect(_eval('contains([1, 2], 3)'), false);
      expect(_eval("contains({a: 1}, 'a')"), true);
      expect(_eval("contains({a: 1}, 'b')"), false);
      expect(_eval("contains(null, 'a')"), false);
      expect(() => _eval('contains(1, 1)'), _exprError);
    });

    test('startsWith e endsWith', () {
      expect(_eval("startsWith('trama', 'tr')"), true);
      expect(_eval("startsWith('trama', 'am')"), false);
      expect(_eval("endsWith('trama', 'ma')"), true);
      expect(_eval("endsWith('trama', 'tr')"), false);
    });

    test('replace troca todas as ocorrências', () {
      expect(_eval("replace('a-b-c', '-', '+')"), 'a+b+c');
    });

    test('split e join', () {
      expect(_eval("split('a,b,c', ',')"), ['a', 'b', 'c']);
      expect(_eval("join(['a', 'b'], '-')"), 'a-b');
      expect(_eval('join([1, 2.0, null])'), '12');
      expect(_eval("join(null, ',')"), '');
      expect(() => _eval("join('ab', ',')"), _exprError);
    });
  });

  group('número', () {
    test('num', () {
      expect(_eval("num('1,5')"), 1.5);
      expect(_eval("num('1.5')"), 1.5);
      expect(_eval("num(' 42 ')"), 42);
      expect(_eval('num(7)'), 7);
      expect(_eval("num('abc')"), isNull);
      expect(_eval('num(null)'), isNull);
      expect(_eval('num(true)'), isNull);
    });

    test('int', () {
      expect(_eval('int(3.9)'), 3);
      expect(_eval('int(-3.9)'), -3);
      expect(_eval("int('3,7')"), 3);
      expect(_eval("int('x')"), isNull);
      expect(_eval('int(2.5)'), isA<int>());
    });

    test('round', () {
      expect(_eval('round(2.5)'), 3);
      expect(_eval('round(2.4)'), 2);
      expect(_eval('round(1.2345, 2)'), 1.23);
      expect(_eval('round(1.235, 1)'), 1.2);
      expect(() => _eval("round('a')"), _exprError);
    });

    test('floor, ceil e abs', () {
      expect(_eval('floor(1.7)'), 1);
      expect(_eval('floor(-1.2)'), -2);
      expect(_eval('ceil(1.2)'), 2);
      expect(_eval('abs(-3)'), 3);
      expect(_eval('abs(-1.5)'), 1.5);
      expect(() => _eval('abs(null)'), _exprError);
    });

    test('min e max com argumentos ou lista', () {
      expect(_eval('min(3, 1, 2)'), 1);
      expect(_eval('max(3, 1, 2)'), 3);
      expect(_eval('min([4, 2, 9])'), 2);
      expect(_eval('max([4, 2, 9])'), 9);
      expect(_eval('min([])'), isNull);
      expect(_eval('max()'), isNull);
      expect(() => _eval("min(1, 'a')"), _exprError);
    });

    test('clamp', () {
      expect(_eval('clamp(5, 0, 3)'), 3);
      expect(_eval('clamp(-1, 0, 3)'), 0);
      expect(_eval('clamp(2, 0, 3)'), 2);
      expect(() => _eval('clamp(null, 0, 3)'), _exprError);
    });
  });

  group('coleção', () {
    const pessoas = <String, Object?>{
      'pessoas': [
        {'nome': 'Bia', 'idade': 30},
        {'nome': 'Ana', 'idade': 20},
        {'nome': 'Caio', 'idade': 25},
      ],
    };

    test('len, isEmpty e isNotEmpty', () {
      expect(_eval('len([1, 2])'), 2);
      expect(_eval("len('abc')"), 3);
      expect(_eval('len({a: 1})'), 1);
      expect(_eval('len(null)'), 0);
      expect(_eval('isEmpty(null)'), true);
      expect(_eval('isEmpty([])'), true);
      expect(_eval("isEmpty('')"), true);
      expect(_eval('isNotEmpty([0])'), true);
      expect(_eval('isNotEmpty({})'), false);
      expect(() => _eval('len(5)'), _exprError);
    });

    test('map com item e índice', () {
      expect(_eval('map([1, 2], x => x * 10)'), [10, 20]);
      expect(_eval('map([5, 6], (x, i) => i)'), [0, 1]);
      expect(_eval('map(null, x => x)'), <Object?>[]);
      expect(() => _eval('map([1], 1)'), _exprError);
      expect(() => _eval('map(1, x => x)'), _exprError);
    });

    test('filter', () {
      expect(_eval('filter([1, 2, 3, 4], x => x % 2 == 0)'), [2, 4]);
      expect(_eval('filter([0, null, false, 1], x => x)'), [0, 1]);
      expect(_eval('filter(null, x => true)'), <Object?>[]);
    });

    test('find', () {
      expect(_eval('find(pessoas, p => p.idade < 25).nome', pessoas), 'Ana');
      expect(_eval('find(pessoas, p => p.idade > 99)', pessoas), isNull);
      expect(_eval('find(null, p => true)'), isNull);
    });

    test('any e all', () {
      expect(_eval('any([1, 2], x => x > 1)'), true);
      expect(_eval('any([1, 2], x => x > 5)'), false);
      expect(_eval('any(null, x => true)'), false);
      expect(_eval('all([1, 2], x => x > 0)'), true);
      expect(_eval('all([1, 2], x => x > 1)'), false);
      expect(_eval('all([], x => false)'), true);
    });

    test('sum', () {
      expect(_eval('sum([1, 2, 3])'), 6);
      expect(_eval('sum([1.5, 1])'), 2.5);
      expect(_eval('sum(pessoas, p => p.idade)', pessoas), 75);
      expect(_eval('sum([1, null, 2])'), 3);
      expect(_eval('sum(null)'), 0);
      expect(_eval('sum([])'), 0);
      expect(() => _eval("sum(['a'])"), _exprError);
    });

    test('sort sem chave', () {
      expect(_eval('sort([3, 1, 2])'), [1, 2, 3]);
      expect(_eval("sort(['b', 'a'])"), ['a', 'b']);
      expect(_eval('sort([2, null, 1])'), [1, 2, null]);
      expect(_eval('sort(null)'), <Object?>[]);
      expect(() => _eval("sort([1, 'a'])"), _exprError);
    });

    test('sort com chave', () {
      expect(_eval('map(sort(pessoas, p => p.idade), p => p.nome)', pessoas), [
        'Ana',
        'Caio',
        'Bia',
      ]);
      expect(_eval('map(sort(pessoas, p => p.nome), p => p.idade)', pessoas), [
        20,
        30,
        25,
      ]);
    });

    test('sort não altera a lista original', () {
      final original = [3, 1, 2];
      expect(_eval('sort(l)', {'l': original}), [1, 2, 3]);
      expect(original, [3, 1, 2]);
    });

    test('reverse, first e last', () {
      expect(_eval('reverse([1, 2, 3])'), [3, 2, 1]);
      expect(_eval('first([1, 2])'), 1);
      expect(_eval('last([1, 2])'), 2);
      expect(_eval('first([])'), isNull);
      expect(_eval('last(null)'), isNull);
      expect(_eval('reverse(null)'), <Object?>[]);
    });

    test('take e skip', () {
      expect(_eval('take([1, 2, 3], 2)'), [1, 2]);
      expect(_eval('take([1, 2], 5)'), [1, 2]);
      expect(_eval('take([1, 2], -1)'), <Object?>[]);
      expect(_eval('skip([1, 2, 3], 1)'), [2, 3]);
      expect(_eval('skip([1, 2], 5)'), <Object?>[]);
      expect(_eval('skip([1, 2], -3)'), [1, 2]);
      expect(() => _eval('take([1], 1.5)'), _exprError);
    });

    test('range', () {
      expect(_eval('range(3)'), [0, 1, 2]);
      expect(_eval('range(2, 5)'), [2, 3, 4]);
      expect(_eval('range(5, 2)'), <Object?>[]);
      expect(_eval('range(0)'), <Object?>[]);
      expect(_eval('len(range(10000))'), 10000);
    });

    test('range acima do limite é erro', () {
      expect(() => _eval('range(10001)'), _exprError);
      expect(() => _eval('range(0, 1000000)'), _exprError);
      expect(() => _eval('range(-20000, 0)'), _exprError);
    });

    test('keys e values', () {
      expect(_eval('keys({a: 1, b: 2})'), ['a', 'b']);
      expect(_eval('values({a: 1, b: 2})'), [1, 2]);
      expect(_eval('keys(null)'), <Object?>[]);
      expect(() => _eval('keys([1])'), _exprError);
    });
  });

  group('atualização imutável', () {
    test('append', () {
      final original = [1];
      expect(_eval('append(l, 2)', {'l': original}), [1, 2]);
      expect(original, [1]);
      expect(_eval('append(null, 1)'), [1]);
    });

    test('removeAt', () {
      final original = [1, 2, 3];
      expect(_eval('removeAt(l, 1)', {'l': original}), [1, 3]);
      expect(original, [1, 2, 3]);
    });

    test('removeAt fora da faixa devolve a lista igual', () {
      expect(_eval('removeAt([1, 2], 2)'), [1, 2]);
      expect(_eval('removeAt([1, 2], -1)'), [1, 2]);
      expect(_eval('removeAt(null, 0)'), <Object?>[]);
    });

    test('put', () {
      final original = <String, Object?>{'a': 1};
      expect(_eval("put(m, 'b', 2)", {'m': original}), {'a': 1, 'b': 2});
      expect(_eval("put(m, 'a', 9)", {'m': original}), {'a': 9});
      expect(original, {'a': 1});
      expect(_eval("put(null, 'a', 1)"), {'a': 1});
    });

    test('merge', () {
      final original = <String, Object?>{'a': 1, 'b': 1};
      expect(_eval('merge(m, {b: 2, c: 3})', {'m': original}), {
        'a': 1,
        'b': 2,
        'c': 3,
      });
      expect(original, {'a': 1, 'b': 1});
      expect(_eval('merge(null, {a: 1})'), {'a': 1});
      expect(() => _eval('merge([], {})'), _exprError);
    });
  });
}
