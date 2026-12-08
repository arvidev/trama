import 'package:test/test.dart';
import 'package:trama_core/renderer.dart';

void main() {
  const root = Scope.root();

  group('lookup', () {
    test('searches from the innermost to the outermost', () {
      final scope = root.child({'a': 1}).child({'b': 2}).child({'c': 3});
      expect(scope.lookup('a'), 1);
      expect(scope.lookup('b'), 2);
      expect(scope.lookup('c'), 3);
      expect(scope.has('a'), true);
    });

    test('missing name', () {
      final scope = root.child({'a': 1});
      expect(scope.lookup('x'), isNull);
      expect(scope.has('x'), false);
      expect(root.has('a'), false);
    });

    test('a null value counts as defined', () {
      final scope = root.child({'a': null});
      expect(scope.has('a'), true);
      expect(scope.lookup('a'), isNull);
    });
  });

  group('shadowing', () {
    test('the innermost wins', () {
      final outer = root.child({'a': 1, 'b': 'outer'});
      final inner = outer.child({'a': 2});
      expect(inner.lookup('a'), 2);
      expect(inner.lookup('b'), 'outer');
      expect(outer.lookup('a'), 1);
    });

    test('null shadows an outer value', () {
      final scope = root.child({'a': 1}).child({'a': null});
      expect(scope.lookup('a'), isNull);
    });
  });

  group('alias', () {
    test('returns the source path', () {
      final scope = root.child(
        {'product': 'x'},
        aliases: {
          'product': ['state', 'items', 0],
        },
      );
      expect(scope.alias('product'), ['state', 'items', 0]);
      expect(scope.child({'other': 1}).alias('product'), ['state', 'items', 0]);
    });

    test('a variable without an alias has no path', () {
      final scope = root.child({'a': 1});
      expect(scope.alias('a'), isNull);
      expect(scope.alias('absent'), isNull);
    });

    test('shadowing without an alias hides the outer alias', () {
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

    test('a path with an alias is resolved by the session', () {
      final session = TramaSession(
        document: TramaDocument.parse(<String, Object?>{
          'sdui': 1,
          'state': <String, Object?>{
            'items': [
              {'name': 'a'},
            ],
          },
          'root': <String, Object?>{'type': 'box'},
        }),
      );
      final scope = root.child(
        {'product': session.read('items[0]')},
        aliases: {
          'product': ['state', 'items', 0],
        },
      );
      expect(session.path(TramaExpr.parse('product.name'), scope), [
        'state',
        'items',
        0,
        'name',
      ]);
      expect(
        () => session.path(TramaExpr.parse('x'), root.child({'x': 1})),
        throwsA(isA<ExpressionException>()),
      );
    });
  });

  group('equality', () {
    test('the same primitive values are equal', () {
      final a = root.child({'n': 1, 's': 'x', 'b': true, 'z': null});
      final b = root.child({'n': 1, 's': 'x', 'b': true, 'z': null});
      expect(a == b, true);
      expect(a.hashCode, b.hashCode);
    });

    test('the same list or map instance is equal', () {
      final list = [1, 2];
      final map = {'a': 1};
      expect(
        root.child({'l': list, 'm': map}) == root.child({'l': list, 'm': map}),
        true,
      );
    });

    test('equal lists and maps in different instances are not equal', () {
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

    test('different values or names are not equal', () {
      expect(root.child({'a': 1}) == root.child({'a': 2}), false);
      expect(root.child({'a': 1}) == root.child({'b': 1}), false);
      expect(root.child({'a': 1}) == root.child({'a': 1, 'b': 2}), false);
    });

    test('different parents are not equal', () {
      final p1 = root.child({
        'x': [1],
      });
      final p2 = root.child({
        'x': [1],
      });
      expect(p1.child({'a': 1}) == p2.child({'a': 1}), false);
      expect(p1.child({'a': 1}) == p1.child({'a': 1}), true);
    });

    test('aliases are part of equality', () {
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

    test('roots are equal', () {
      expect(const Scope.root() == root, true);
    });
  });
}
