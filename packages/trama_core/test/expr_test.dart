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
  group('literals', () {
    test('integers and decimals', () {
      expect(_eval('42'), 42);
      expect(_eval('42'), isA<int>());
      expect(_eval('1.5'), 1.5);
      expect(_eval('1.5'), isA<double>());
    });

    test('text with single and double quotes', () {
      expect(_eval("'hello'"), 'hello');
      expect(_eval('"hello"'), 'hello');
      expect(_eval("''"), '');
    });

    test('true, false e null', () {
      expect(_eval('true'), true);
      expect(_eval('false'), false);
      expect(_eval('null'), isNull);
    });

    test('list and map', () {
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

    test('map and list with expressions inside', () {
      expect(_eval('{total: x + 1, items: [x, x * 2]}', state: {'x': 2}), {
        'total': 3,
        'items': [2, 4],
      });
    });
  });

  group('precedence', () {
    test('multiplication before addition', () {
      expect(_eval('2 + 3 * 4'), 14);
      expect(_eval('(2 + 3) * 4'), 20);
    });

    test('left associativity', () {
      expect(_eval('10 - 2 - 3'), 5);
      expect(_eval('2 * 3 % 4'), 2);
      expect(_eval('16 / 4 / 2'), 2);
    });

    test('unary before binary', () {
      expect(_eval('-2 * 3'), -6);
      expect(_eval('--2'), 2);
      expect(_eval('!false && false'), false);
    });

    test('comparison before equality and equality before logic', () {
      expect(_eval('1 + 2 == 3'), true);
      expect(_eval('1 < 2 == true'), true);
      expect(_eval('1 == 1 && 2 == 3'), false);
    });

    test('&& before ||', () {
      expect(_eval('true || false && false'), true);
      expect(_eval('(true || false) && false'), false);
    });

    test('?? below ||', () {
      expect(_eval('null ?? false || true'), true);
      expect(_eval('null ?? 1 + 1'), 2);
    });

    test('conditional below everything and right-chainable', () {
      expect(_eval('1 > 2 ? 1 : 2 + 3'), 5);
      expect(_eval('false ? 1 : false ? 2 : 3'), 3);
      expect(_eval('true ? false ? 1 : 2 : 3'), 2);
      expect(_eval('null ?? true ? "s" : "n"'), 's');
    });
  });

  group('conditional and nulls', () {
    test('?: chooses by truthiness', () {
      expect(_eval('x ? "yes" : "no"', state: {'x': 0}), 'yes');
      expect(_eval('x ? "yes" : "no"', state: {'x': ''}), 'yes');
      expect(_eval('x ? "yes" : "no"', state: {'x': null}), 'no');
      expect(_eval('x ? "yes" : "no"'), 'no');
    });

    test('?? only replaces null', () {
      expect(_eval('null ?? 1'), 1);
      expect(_eval('false ?? 1'), false);
      expect(_eval('0 ?? 1'), 0);
      expect(_eval("'' ?? 1"), '');
      expect(_eval('a ?? b ?? 3'), 3);
    });

    test('?? does not evaluate the right side when it does not need to', () {
      expect(_eval('1 ?? -"a"'), 1);
    });
  });

  group('logic', () {
    test('only null and false are falsy', () {
      expect(_eval('0 && true'), true);
      expect(_eval("'' && true"), true);
      expect(_eval('[] && true'), true);
      expect(_eval('{} && true'), true);
      expect(_eval('null && true'), false);
      expect(_eval('false || null'), false);
      expect(_eval('null || 0'), true);
    });

    test('negation', () {
      expect(_eval('!null'), true);
      expect(_eval('!0'), false);
      expect(_eval("!''"), false);
      expect(_eval('!false'), true);
    });

    test('short circuit', () {
      expect(_eval('false && -"a"'), false);
      expect(_eval('true || -"a"'), true);
    });
  });

  group('arithmetic', () {
    test('+ adds numbers', () {
      expect(_eval('1 + 2'), 3);
      expect(_eval('1 + 2'), isA<int>());
      expect(_eval('1.5 + 1'), 2.5);
    });

    test('+ concatenates when one side is text', () {
      expect(_eval("'a' + 'b'"), 'ab');
      expect(_eval("1 + '2'"), '12');
      expect(_eval("'n' + 2"), 'n2');
      expect(_eval("'v' + 1.0"), 'v1');
      expect(_eval("'v' + 1.5"), 'v1.5');
      expect(_eval("'x' + null"), 'x');
      expect(_eval("'x' + true"), 'xtrue');
    });

    test('/ is always decimal', () {
      expect(_eval('4 / 2'), 2.0);
      expect(_eval('4 / 2'), isA<double>());
      expect(_eval('7 / 2'), 3.5);
    });

    test('% and the others preserve integers', () {
      expect(_eval('7 % 3'), 1);
      expect(_eval('7 % 3'), isA<int>());
      expect(_eval('3 * 4'), isA<int>());
      expect(_eval('3 - 4'), isA<int>());
      expect(_eval('7.5 % 2'), 1.5);
    });

    test('division by zero is an expression error', () {
      expect(() => _eval('1 / 0'), _exprError);
      expect(() => _eval('1 % 0'), _exprError);
    });
  });

  group('comparison', () {
    test('numbers', () {
      expect(_eval('1 < 2'), true);
      expect(_eval('2 <= 2'), true);
      expect(_eval('3 > 2.5'), true);
      expect(_eval('2 >= 3'), false);
    });

    test('texts in lexicographic order', () {
      expect(_eval("'abc' < 'abd'"), true);
      expect(_eval("'b' > 'a'"), true);
      expect(_eval("'a' <= 'a'"), true);
      expect(_eval("'a' >= 'b'"), false);
    });

    test('different types is an error', () {
      expect(() => _eval("1 < 'a'"), _exprError);
      expect(() => _eval('null < 1'), _exprError);
    });
  });

  group('equality', () {
    test('primitives', () {
      expect(_eval('1 == 1.0'), true);
      expect(_eval("'1' == 1"), false);
      expect(_eval('null == null'), true);
      expect(_eval('null != false'), true);
    });

    test('deep for lists and maps', () {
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

  group('access', () {
    const state = <String, Object?>{
      'user': {
        'name': 'Ana',
        'tags': ['a', 'b'],
      },
      'list': [10, 20, 30],
      'nothing': null,
      'table': {'1': 'one', 'key': 'value'},
    };

    test('member and index', () {
      expect(_eval('user.name', state: state), 'Ana');
      expect(_eval('user.tags[1]', state: state), 'b');
      expect(_eval('list[0]', state: state), 10);
      expect(_eval("table['key']", state: state), 'value');
      expect(_eval('table[1]', state: state), 'one');
      expect(_eval("user['name']", state: state), 'Ana');
    });

    test('access on null returns null', () {
      expect(_eval('nothing.x', state: state), isNull);
      expect(_eval('nothing.x.y', state: state), isNull);
      expect(_eval('nothing[0]', state: state), isNull);
      expect(_eval('missing.a[2].b', state: state), isNull);
      expect(_eval('user.age.value', state: state), isNull);
    });

    test('an index outside the list returns null', () {
      expect(_eval('list[3]', state: state), isNull);
      expect(_eval('list[-1]', state: state), isNull);
      expect(_eval('list[99].x', state: state), isNull);
    });

    test('length of list, map and text', () {
      expect(_eval('list.length', state: state), 3);
      expect(_eval('user.length', state: state), 2);
      expect(_eval('user.name.length', state: state), 3);
      expect(_eval("'abcd'.length"), 4);
      expect(_eval('[].length'), 0);
      expect(_eval('{length: 7}.length'), 7);
    });

    test('state and env roots', () {
      expect(_eval('state.list[1]', state: state), 20);
      expect(_eval('env.locale', env: {'locale': 'en'}), 'en');
      expect(_eval('env.absent', env: {'locale': 'en'}), isNull);
    });

    test('a local variable takes priority over the state', () {
      expect(_eval('list', state: state, locals: {'list': 'local'}), 'local');
      expect(
        _eval(
          'item.name',
          locals: {
            'item': {'name': 'x'},
          },
        ),
        'x',
      );
    });

    test('invalid access is a type error', () {
      expect(() => _eval('n.foo', state: {'n': 5}), _exprError);
      expect(() => _eval('n.length', state: {'n': 5}), _exprError);
      expect(() => _eval("list['a']", state: state), _exprError);
      expect(() => _eval('n[0]', state: {'n': true}), _exprError);
    });
  });

  group('interpolation', () {
    test('simple', () {
      expect(
        _eval(r"'Hello, ${name}!'", state: {'name': 'Ana'}),
        'Hello, Ana!',
      );
      expect(_eval(r'"${1 + 1} items"'), '2 items');
      expect(_eval(r"'${x}'", state: {'x': 2.0}), '2');
      expect(_eval(r"'[${nothing}]'"), '[]');
    });

    test('several parts', () {
      expect(_eval(r"'${a}-${b}'", state: {'a': 1, 'b': 2}), '1-2');
    });

    test('nested', () {
      expect(_eval(r"'a${'b${'c'}d'}e'"), 'abcde');
      expect(
        _eval(r"'${ok ? 'yes ${n}' : 'no'}'", state: {'ok': true, 'n': 3}),
        'yes 3',
      );
    });

    test('with quotes and braces inside', () {
      expect(_eval(r"""'${"it's"}'"""), "it's");
      expect(_eval(r"""'${"}"}'"""), '}');
      expect(_eval(r"'${ {a: 1}.a }'"), '1');
      expect(_eval(r"'${upper('x')}'"), 'X');
    });
  });

  group('escapes', () {
    test('quotes, backslash, newline and tab', () {
      expect(_eval(r"'it\'s'"), "it's");
      expect(_eval(r'"a\"b"'), 'a"b');
      expect(_eval(r"'a\\b'"), r'a\b');
      expect(_eval(r"'a\nb'"), 'a\nb');
      expect(_eval(r"'a\tb'"), 'a\tb');
    });

    test(r'\$ does not interpolate', () {
      expect(_eval(r"'\${x}'", state: {'x': 1}), r'${x}');
    });
  });

  group('lambdas', () {
    test('one parameter without parentheses', () {
      final fn = _eval('x => x * 2');
      expect(fn, isA<TramaCallable>());
      expect((fn! as TramaCallable).call([3]), 6);
    });

    test('several parameters', () {
      final fn = _eval('(a, b) => a + b')! as TramaCallable;
      expect(fn.call([1, 2]), 3);
      expect(fn.call(['a', 'b']), 'ab');
    });

    test('no parameters', () {
      final fn = _eval('() => 42')! as TramaCallable;
      expect(fn.call([]), 42);
    });

    test('a missing argument becomes null', () {
      final fn = _eval('(a, b) => b ?? "none"')! as TramaCallable;
      expect(fn.call([1]), 'none');
    });

    test('a lambda sees variables from outside', () {
      expect(_eval('map([1, 2], x => x + y)', locals: {'y': 10}), [11, 12]);
      expect(_eval('map([1, 2], x => x + y)', state: {'y': 5}), [6, 7]);
    });

    test('a parameter shadows state', () {
      expect(_eval('map([1], x => x)', state: {'x': 99}), [1]);
    });

    test('a lambda kept in a local variable is callable', () {
      final fn = _eval('x => x + 1')! as TramaCallable;
      expect(_eval('f(1)', locals: {'f': fn}), 2);
    });
  });

  group('calls', () {
    test('document function', () {
      expect(_eval('add(2, 3)', functions: {'add': '(a, b) => a + b'}), 5);
    });

    test('a document function sees state and other functions', () {
      expect(
        _eval(
          'total()',
          state: {
            'items': [
              {'price': 2, 'qty': 3},
              {'price': 1, 'qty': 4},
            ],
          },
          functions: {
            'total': '() => sum(map(items, i => row(i)))',
            'row': '(i) => i.price * i.qty',
          },
        ),
        10,
      );
    });

    test('a document function does not see the locals of its caller', () {
      expect(
        _eval('f()', functions: {'f': '() => y'}, locals: {'y': 1}),
        isNull,
      );
    });

    test('order: local, then document, then registry', () {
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

    test('an unknown function is an error', () {
      expect(() => _eval('doesNotExist(1)'), _exprError);
    });

    test('calling a local that is not a function, with no other function, is an error', () {
      expect(() => _eval('f(1)', locals: {'f': 1}), _exprError);
    });

    test(
      'a local that is not a lambda does not hide the document or registry function',
      () {
        expect(_eval("upper('a')", locals: {'upper': 'text'}), 'A');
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

  group('syntax errors', () {
    void invalid(String source) => expect(
      () => TramaExpr.parse(source),
      throwsA(
        isA<ExpressionException>().having((e) => e.source, 'source', source),
      ),
      reason: source,
    );

    test('empty expression', () {
      invalid('');
      invalid('   ');
    });

    test('unexpected token', () {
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

    test('unterminated text', () {
      invalid("'abc");
      invalid('"abc');
      invalid(r"'a\");
      invalid(r"'${a'");
      invalid(r"'${'a}'");
    });

    test('lone =', () {
      invalid('=');
      invalid('a = 1');
    });

    test('empty interpolation', () {
      expect(() => TramaExpr.parse(r"'${}'"), _exprError);
    });
  });

  group('type errors at run time', () {
    test('operators with wrong types', () {
      expect(() => _eval("-'a'"), _exprError);
      expect(() => _eval("'a' * 2"), _exprError);
      expect(() => _eval('true + 1'), _exprError);
      expect(() => _eval('null + 1'), _exprError);
      expect(() => _eval('[1] - [1]'), _exprError);
    });

    test('the exception carries the source of the expression', () {
      expect(
        () => _eval("-'a'"),
        throwsA(
          isA<ExpressionException>().having((e) => e.source, 'source', "-'a'"),
        ),
      );
    });

    test('an error inside a registry function becomes an expression error', () {
      expect(() => _eval("round('x')"), _exprError);
    });
  });

  group('depth limit', () {
    test('endless recursion throws an expression error', () {
      expect(
        () => _eval('f(0)', functions: {'f': '(n) => f(n + 1)'}),
        _exprError,
      );
    });

    test('endless mutual recursion throws an expression error', () {
      expect(
        () => _eval('a()', functions: {'a': '() => b()', 'b': '() => a()'}),
        _exprError,
      );
    });

    test('recursion through a lambda is also limited', () {
      expect(
        () => _eval('f()', functions: {'f': '() => map([1], x => f())'}),
        _exprError,
      );
    });

    test('finite recursion within the limit works', () {
      expect(
        _eval('f(60)', functions: {'f': '(n) => n == 0 ? 0 : 1 + f(n - 1)'}),
        60,
      );
    });

    test('the depth goes back to zero after the error', () {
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

  group('dependencies', () {
    const state = <String, Object?>{
      'user': {'name': 'Ana'},
      'items': [
        {'name': 'a', 'price': 1},
        {'name': 'b', 'price': 2},
      ],
      'i': 1,
    };

    test('records the longest path read', () {
      expect(_deps('user.name', state: state), [
        ['state', 'user', 'name'],
      ]);
      expect(_deps('items[0].name', state: state), [
        ['state', 'items', 0, 'name'],
      ]);
      expect(_deps("user['name']", state: state), [
        ['state', 'user', 'name'],
      ]);
    });

    test('a path on a missing value is also recorded', () {
      expect(_deps('profile.photo.url', state: state), [
        ['state', 'profile', 'photo', 'url'],
      ]);
    });

    test('state and env roots', () {
      expect(_deps('state.user', state: state), [
        ['state', 'user'],
      ]);
      expect(_deps('env.locale'), [
        ['env', 'locale'],
      ]);
    });

    test('an index coming from the state records both paths', () {
      final deps = _deps('items[i].name', state: state);
      expect(deps, contains(equals(['state', 'i'])));
      expect(deps, contains(equals(['state', 'items', 1, 'name'])));
    });

    test('.length records the whole collection', () {
      expect(_deps('items.length', state: state), [
        ['state', 'items'],
      ]);
      expect(_deps('user.length', state: state), [
        ['state', 'user'],
      ]);
      expect(_deps('user.name.length', state: state), [
        ['state', 'user', 'name'],
      ]);
    });

    test('collection functions record the whole collection', () {
      expect(_deps('len(items)', state: state), [
        ['state', 'items'],
      ]);
      expect(_deps('map(items, x => x.name)', state: state), [
        ['state', 'items'],
      ]);
      expect(_deps('sum(items, x => x.price)', state: state), [
        ['state', 'items'],
      ]);
    });

    test('local variables record nothing', () {
      expect(
        _deps(
          'item.name',
          locals: {
            'item': {'name': 'x'},
          },
        ),
        isEmpty,
      );
      expect(_deps('map([1, 2], x => x + 1)'), isEmpty);
    });

    test('does not repeat paths', () {
      expect(_deps('user.name + user.name', state: state), [
        ['state', 'user', 'name'],
      ]);
    });

    test(
      'dependencies read inside a document function reach the caller',
      () {
        final deps = _deps(
          'total()',
          state: {...state, 'factor': 2},
          functions: {
            'total': '() => sum(map(items, i => price(i)))',
            'price': '(i) => i.price * factor',
          },
        );
        expect(deps, contains(equals(['state', 'items'])));
        expect(deps, contains(equals(['state', 'factor'])));
      },
    );

    test('only the evaluated branch of the conditional is recorded', () {
      final deps = _deps('i == 1 ? user.name : items', state: state);
      expect(deps, contains(equals(['state', 'i'])));
      expect(deps, contains(equals(['state', 'user', 'name'])));
      expect(deps, isNot(contains(equals(['state', 'items']))));
    });

    test('a closed tracker records nothing more', () {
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

    test('visitCalls ignores lambda parameters', () {
      final calls = <String>[];
      TramaExpr.parse('(f) => g(f(1), map(l, x => h(x)))')
          .visitCalls(calls.add);
      expect(calls, unorderedEquals(['g', 'map', 'h']));
    });

    test('grammarVersion is 1', () {
      expect(Protocol.grammarVersion, 1);
    });

    test('visitIdentifiers returns the free roots', () {
      final roots = <String>[];
      TramaExpr.parse(
        r"a.b + c[d] + f(e) + app.fmt(g) + len(map(l, h => h.x + i)) + '${n}'",
      ).visitIdentifiers(roots.add);
      expect(roots, unorderedEquals(['a', 'c', 'd', 'e', 'g', 'l', 'i', 'n']));
    });

    test('visitIdentifiers ignores lambda parameters only inside the body', () {
      final roots = <String>[];
      TramaExpr.parse('x + map(l, x => x)').visitIdentifiers(roots.add);
      expect(roots, unorderedEquals(['x', 'l']));
    });

    test('visitCallArities reports the number of arguments', () {
      final calls = <(String, int)>[];
      TramaExpr.parse('f(1, 2) + app.g() + h(x => k(x, 1, 2))')
          .visitCallArities((name, arity) => calls.add((name, arity)));
      expect(
        calls,
        unorderedEquals([('f', 2), ('app.g', 0), ('h', 1), ('k', 3)]),
      );
    });

    test('pathRoot is the root of a path', () {
      expect(TramaExpr.parse('a.b[0].c').pathRoot, 'a');
      expect(TramaExpr.parse('a').pathRoot, 'a');
      expect(TramaExpr.parse('a + b').pathRoot, isNull);
      expect(TramaExpr.parse('f(a)').pathRoot, isNull);
    });
  });

  group('calls with a namespace', () {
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
        'ds.fmt.short': (a) => 'short:${a.length}',
      },
    ).evaluate(TramaExpr.parse(source), const Scope.root().child(locals));

    test('app.brl(x) calls the registered function', () {
      expect(eval('app.brl(x)', state: {'x': 2}), r'R$ 2');
    });

    test('a name with several segments', () {
      expect(eval('ds.fmt.short(1, 2)'), 'short:2');
    });

    test('becomes a CallNode with the full name', () {
      final calls = <String>[];
      TramaExpr.parse('upper(app.brl(1))').visitCalls(calls.add);
      expect(calls, ['upper', 'app.brl']);
    });

    test('member access without a call keeps reading the state', () {
      expect(
        eval(
          'app.brl',
          state: {
            'app': {'brl': 'state'},
          },
        ),
        'state',
      );
    });

    test('a local variable is not consulted for a dotted name', () {
      final local = eval('x => "local"')! as TramaCallable;
      expect(eval('app.brl(1)', locals: {'app': local}), r'R$ 1');
      expect(eval('upper("a")', locals: {'upper': local}), 'local');
    });

    test('an unknown namespaced function is an error', () {
      expect(() => eval('app.nothing(1)'), _exprError);
    });

    test('a call on an index or expression is still an error', () {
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
