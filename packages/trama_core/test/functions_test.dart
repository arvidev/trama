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
  test('all the functions in the design are registered', () {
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

  group('text', () {
    test('str', () {
      expect(_eval('str(1)'), '1');
      expect(_eval('str(1.0)'), '1');
      expect(_eval('str(1.25)'), '1.25');
      expect(_eval('str(null)'), '');
      expect(_eval('str(true)'), 'true');
    });

    test('upper, lower and trim', () {
      expect(_eval("upper('ação')"), 'AÇÃO');
      expect(_eval("lower('ABC')"), 'abc');
      expect(_eval("trim('  x  ')"), 'x');
      expect(_eval('upper(null)'), '');
    });

    test('contains in text, list and map', () {
      expect(_eval("contains('banana', 'nan')"), true);
      expect(_eval("contains('banana', 'x')"), false);
      expect(_eval('contains([1, [2]], [2])'), true);
      expect(_eval('contains([1, 2], 3)'), false);
      expect(_eval("contains({a: 1}, 'a')"), true);
      expect(_eval("contains({a: 1}, 'b')"), false);
      expect(_eval("contains(null, 'a')"), false);
      expect(() => _eval('contains(1, 1)'), _exprError);
    });

    test('startsWith and endsWith', () {
      expect(_eval("startsWith('trama', 'tr')"), true);
      expect(_eval("startsWith('trama', 'am')"), false);
      expect(_eval("endsWith('trama', 'ma')"), true);
      expect(_eval("endsWith('trama', 'tr')"), false);
    });

    test('replace swaps every occurrence', () {
      expect(_eval("replace('a-b-c', '-', '+')"), 'a+b+c');
    });

    test('split and join', () {
      expect(_eval("split('a,b,c', ',')"), ['a', 'b', 'c']);
      expect(_eval("join(['a', 'b'], '-')"), 'a-b');
      expect(_eval('join([1, 2.0, null])'), '12');
      expect(_eval("join(null, ',')"), '');
      expect(() => _eval("join('ab', ',')"), _exprError);
    });
  });

  group('number', () {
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

    test('floor, ceil and abs', () {
      expect(_eval('floor(1.7)'), 1);
      expect(_eval('floor(-1.2)'), -2);
      expect(_eval('ceil(1.2)'), 2);
      expect(_eval('abs(-3)'), 3);
      expect(_eval('abs(-1.5)'), 1.5);
      expect(() => _eval('abs(null)'), _exprError);
    });

    test('min and max with arguments or a list', () {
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

  group('collection', () {
    const people = <String, Object?>{
      'people': [
        {'name': 'Bea', 'age': 30},
        {'name': 'Ann', 'age': 20},
        {'name': 'Cal', 'age': 25},
      ],
    };

    test('len, isEmpty and isNotEmpty', () {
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

    test('map with item and index', () {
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
      expect(_eval('find(people, p => p.age < 25).name', people), 'Ann');
      expect(_eval('find(people, p => p.age > 99)', people), isNull);
      expect(_eval('find(null, p => true)'), isNull);
    });

    test('any and all', () {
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
      expect(_eval('sum(people, p => p.age)', people), 75);
      expect(_eval('sum([1, null, 2])'), 3);
      expect(_eval('sum(null)'), 0);
      expect(_eval('sum([])'), 0);
      expect(() => _eval("sum(['a'])"), _exprError);
    });

    test('sort without a key', () {
      expect(_eval('sort([3, 1, 2])'), [1, 2, 3]);
      expect(_eval("sort(['b', 'a'])"), ['a', 'b']);
      expect(_eval('sort([2, null, 1])'), [1, 2, null]);
      expect(_eval('sort(null)'), <Object?>[]);
      expect(() => _eval("sort([1, 'a'])"), _exprError);
    });

    test('sort with a key', () {
      expect(_eval('map(sort(people, p => p.age), p => p.name)', people), [
        'Ann',
        'Cal',
        'Bea',
      ]);
      expect(_eval('map(sort(people, p => p.name), p => p.age)', people), [
        20,
        30,
        25,
      ]);
    });

    test('sort does not change the original list', () {
      final original = [3, 1, 2];
      expect(_eval('sort(l)', {'l': original}), [1, 2, 3]);
      expect(original, [3, 1, 2]);
    });

    test('reverse, first and last', () {
      expect(_eval('reverse([1, 2, 3])'), [3, 2, 1]);
      expect(_eval('first([1, 2])'), 1);
      expect(_eval('last([1, 2])'), 2);
      expect(_eval('first([])'), isNull);
      expect(_eval('last(null)'), isNull);
      expect(_eval('reverse(null)'), <Object?>[]);
    });

    test('take and skip', () {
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

    test('range above the limit is an error', () {
      expect(() => _eval('range(10001)'), _exprError);
      expect(() => _eval('range(0, 1000000)'), _exprError);
      expect(() => _eval('range(-20000, 0)'), _exprError);
    });

    test('keys and values', () {
      expect(_eval('keys({a: 1, b: 2})'), ['a', 'b']);
      expect(_eval('values({a: 1, b: 2})'), [1, 2]);
      expect(_eval('keys(null)'), <Object?>[]);
      expect(() => _eval('keys([1])'), _exprError);
    });
  });

  group('immutable update', () {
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

    test('removeAt out of range returns the same list', () {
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
