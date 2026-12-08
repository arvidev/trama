import 'dart:math';

import 'package:test/test.dart';
import 'package:trama_core/renderer.dart';
import 'package:trama/widgets.dart';

import 'fixtures/author/catalog.dart';
import 'fixtures/author/harness.dart';

import 'support/core_functions.dart';
import 'support/inline_screen.dart';

final a = state('a', 1);
final b = state('b', 2);
final c = state('c', 3);
final name = state('name', 'Ana');
final ok = state('ok', true);
final items = state('items', [1, 2, 3]);
final maybe = state<String?>('maybe', null);
final nums = state<List<int>?>('nums', null);

Object? _eval(Expr<Object?> expr, [Map<String, Object?> state = const {}]) {
  final session = TramaSession(
    document: TramaDocument.parse({
      'sdui': 1,
      'state': {
        'a': 1,
        'b': 2,
        'c': 3,
        'name': 'Ana',
        'ok': true,
        'items': [1, 2, 3],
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
    () => name,
    () => lit(random.nextInt(2000) - 1000),
    () => lit((random.nextDouble() - 0.5) * pow(10, random.nextInt(30) - 15)),
    () => lit(random.nextBool()),
    () => lit(null),
    () => lit(
      ["it's", r'C:\dir', r'R$ 5', r'${x}', 'line\nnew', ''][random.nextInt(
        6,
      )],
    ),
    () => items,
    () => env['user'],
  ];
  if (depth == 0) return leaves[random.nextInt(leaves.length)]();
  Expr<Object?> sub() => _random(random, depth - 1);
  Expr<num> number() => sub().cast<num>();
  final shapes = <Expr<Object?> Function()>[
    () => number() + sub().cast(),
    () => number() - number(),
    () => number() * sub().cast(),
    () => number() / number(),
    () => number() % number(),
    () => -number(),
    () => number() < sub().cast(),
    () => number() >= sub().cast(),
    () => sub().eq(sub()),
    () => sub().neq(sub()),
    () => sub().and(sub().cast()),
    () => sub().or(sub().cast()),
    () => sub().not(),
    () => sub().orElse(sub().cast()),
    () => when(sub().cast(), sub(), sub()),
    () => concat(['x', sub().asText, r"'$", sub().asText]),
    () => sub()['field'],
    () => sub().at(const .literal(0)),
    () => sub()['with space'],
    () => sub().at(sub()),
    () => invoke('app.brl', [sub()]),
    () => maxOf(sub().cast(), sub().cast()),
    () => sub().cast<String>().trim(),
    () => sub().cast<List<Object?>>().where((x) => x.eq(sub())),
    () => sub().cast<List<Object?>>().map(
      (x) => .literal([
        x,
        sub(),
        {'k': x},
      ]),
    ),
    () => items.any((x) => items.every((y) => x.cast<num>() < y)),
    () => lit({'a b': sub(), 'c': sub()}),
  ];
  return shapes[random.nextInt(shapes.length)]();
}

void main() {
  group('operators and methods', () {
    final cases = <String, Expr<Object?>>{
      'a == 1': a.eq(const .literal(1)),
      'a != b': a.neq(b),
      'ok && a > 0': ok.and(a > const .literal(0)),
      'ok || false': ok.or(const .literal(false)),
      '!ok': ok.not(),
      "maybe ?? 'x'": maybe.orElse(const .literal('x')),
      'a + 1': a + const .literal(1),
      'a - b': a - b,
      'a * 2': a * const .literal(2),
      'a / 2': a / const .literal(2),
      'a % 2': a % const .literal(2),
      '-a': -a,
      'a < b': a < b,
      'a <= b': a <= b,
      'a > b': a > b,
      'a >= b': a >= b,
      "name + '!'": name + const .literal('!'),
      'len(name)': name.length,
      'isEmpty(name)': name.isEmpty,
      'isNotEmpty(maybe)': maybe.isNotEmpty,
      'trim(name)': name.trim(),
      'upper(name)': name.toUpperCase(),
      'lower(name)': name.toLowerCase(),
      "contains(name, 'n')": name.contains(const .literal('n')),
      'len(items)': items.length,
      'isEmpty(nums)': nums.isEmpty,
      'isNotEmpty(items)': items.isNotEmpty,
      'filter(items, _1 => _1 > 1)': items.where((x) => x > const .literal(1)),
      'map(items, _1 => _1 * 2)': items.map((x) => x * const .literal(2)),
      'any(items, _1 => _1 == 2)': items.any((x) => x.eq(const .literal(2))),
      'all(items, _1 => _1 > 0)': items.every((x) => x > const .literal(0)),
      'find(items, _1 => _1 > 1)': items.firstWhere(
        (x) => x > const .literal(1),
      ),
      'append(items, 4)': items.append(const .literal(4)),
      'removeAt(items, 0)': items.removeAt(const .literal(0)),
      "a > 1 ? 'many' : 'one'": when(
        a > const .literal(1),
        const .literal('many'),
        const .literal('one'),
      ),
      r"'${a} of ${b}'": concat([a.asText, ' of ', b.asText]),
      'app.brl(a)': invoke('app.brl', [a]),
      '[1, a]': lit([1, a]),
      "{x: 1, 'y z': a}": lit({'x': 1, 'y z': a}),
      'max(0, a - 1)': maxOf(const .literal(0), a - const .literal(1)),
      'min(a, b)': minOf(a, b),
      'env.user.name': env['user']['name'],
      'items[0]': items.at(const .literal(0)),
      "env['a-b']": env['a-b'],
      'items[a]': items.at(a),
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

  group('precedence', () {
    final cases = <String, Expr<Object?>>{
      '(a + b) * c': (a + b) * c,
      'a + b * c': a + b * c,
      'a - (b - c)': a - (b - c),
      'a - b - c': a - b - c,
      '!(ok && ok)': ok.and(ok).not(),
      '-(a + 1)': -(a + const .literal(1)),
      '(ok ? a : b) + 1': when<num>(ok, a, b) + const .literal(1),
      'ok ? a : ok ? b : c': when(ok, a, when(ok, b, c)),
      '(ok ? a : b) ? 1 : 2': when(
        when(ok, a.cast(), b.cast()),
        const .literal(1),
        const .literal(2),
      ),
      'a ?? b ?? c': a.orElse(b).orElse(c),
      'a ?? (b ?? c)': a.orElse(b.orElse(c)),
      'a == 1 && b == 2 || ok': a
          .eq(const .literal(1))
          .and(b.eq(const .literal(2)))
          .or(ok),
      'a == 1 && (b == 2 || ok)': a
          .eq(const .literal(1))
          .and(b.eq(const .literal(2)).or(ok)),
      '(a + 1).x': (a + const .literal(1))['x'],
      '(-1).x': lit(-1)['x'],
      'a - -1': a - const .literal(-1),
      '--a': -(-a),
      'a < b == ok': (a < b).eq(ok),
      'filter(items, _1 => _1 > a + 1)': items.where(
        (x) => x > a + const .literal(1),
      ),
    };
    cases.forEach((expected, expr) {
      test(expected, () => expect(expr.source, expected));
    });

    test('evaluation follows the printed precedence', () {
      expect(_eval((a + b) * c), 9);
      expect(_eval(a - (b - c)), 2);
      expect(_eval(a - b - c), -4);
      expect(_eval(-(a + const .literal(1))), -2);
      expect(_eval(when<num>(ok, a, b) + const .literal(1)), 2);
    });
  });

  group('literals', () {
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
      test('number $value', () {
        final expr = lit(value);
        expect(expr.source, expected);
        expect(_eval(expr), value == -0.0 ? 0 : value);
      });
    });

    test('NaN and infinity are errors', () {
      expect(() => lit(double.nan).source, _authorError('NaN'));
      expect(() => lit(double.infinity).source, _authorError('infinity'));
      expect(
        () => a.cast<num>() + const .literal(double.negativeInfinity),
        _authorError('infinity'),
      );
    });

    final texts = [
      "it's",
      r'C:\dir\new',
      r'R$ 5',
      r'${value}',
      r'R$ ${value}',
      'two\nlines\twith tab',
      '"quotes"',
      '',
    ];
    for (final text in texts) {
      test('text ${text.replaceAll('\n', r'\n')}', () {
        final expr = lit(text);
        expect(_eval(expr), text);
        expect(raw<String>(expr.source).source, expr.source);
      });
    }

    test('escapes quotes, backslash and dollar sign', () {
      expect(lit(r"it's \ $").source, r"'it\'s \\ \$'");
    });
  });

  test('round trip: print, parse and reprint give the same text', () {
    final random = Random(20261118);
    for (var i = 0; i < 600; i++) {
      final expr = _random(random, 1 + random.nextInt(4));
      final printed = expr.source;
      expect(() => TramaExpr.parse(printed), returnsNormally, reason: printed);
      expect(raw<Object?>(printed).source, printed, reason: printed);
    }
  });

  group('guards', () {
    test('== throws a StateError asking for .eq()', () {
      // This test checks that "==" throws, so it uses it on purpose.
      // ignore: trama_lint/avoid_expr_equality
      expect(() => a == b, throwsA(isA<StateError>()));
      expect(
        // ignore: trama_lint/avoid_expr_equality
        () => name == 'Ana',
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('.eq()'),
          ),
        ),
      );
    });

    test('hashCode is by identity', () {
      expect(a.hashCode, identityHashCode(a));
      expect(
        (a + const .literal(1)).hashCode == (a + const .literal(1)).hashCode,
        isFalse,
      );
    });

    test('toString returns a marker, not the text', () {
      expect(a.toString(), isNot(contains('a')));
      expect(a.toString(), a.toString());
    });

    test('native interpolation becomes an interpolation expression', () {
      expect(lit('Hello, $name!').source, r"'Hello, ${name}!'");
      expect(concat(['Hello, $name', '!']).source, r"'Hello, ${name}!'");
      expect(
        when(
          a.eq(const .literal(1)),
          const .literal('1 click'),
          .literal('$a clicks'),
        ).source,
        r"a == 1 ? '1 click' : '${a} clicks'",
      );
    });

    test('interpolation in Text evaluates right in a real TramaSession', () {
      final counter = state('counter', 2);
      final screen = InlineScreen(
        id: 'test/interpolation',
        build: () => Column(
          children: [
            Text('Hello, $name!', key: const Key('hello')),
            Text(
              'Value: ${brl(counter.cast<num>() * const .literal(1.5))}',
              key: const Key('value'),
            ),
          ],
        ),
      );
      final json = screen.toJson();
      final root = json['root']! as Map<String, Object?>;
      final children = root['children']! as List<Object?>;
      expect((children[0]! as Map)['data'], {r'$': r"'Hello, ${name}!'"});
      expect((children[1]! as Map)['data'], {
        r'$': r"'Value: ${app.brl(counter * 1.5)}'",
      });
      final harness = Harness(json);
      expect(harness.validate(), isEmpty);
      expect(harness.text('hello'), 'Hello, Ana!');
      expect(harness.text('value'), r'Value: R$ 3,00');
    });

    test('a marker where an expression is not accepted is an error', () {
      Map<String, Object?> generate(Widget widget) =>
          InlineScreen(id: 'test/marker', build: () => widget).toJson();
      expect(() => generate(Text('x', key: Key('$name'))), _authorError('Key'));
      expect(
        () => generate(FilledButton(onPressed: Emit('ev$name'), child: null)),
        _authorError('Emit event name'),
      );
      expect(() => state('s$name', 1), _authorError('state name'));
      expect(
        () => NamedAction('x$a', build: (_) => Do.nothing),
        _authorError('action name'),
      );
      expect(
        () => InlineScreen(id: 'a/$name', build: () => const Text('x')),
        _authorError('screen id'),
      );
      expect(() => a.field<int>('$b').source, _authorError('field'));
      expect(() => lit({'$a': 1}).source, _authorError('map key'));
    });

    test('raw goes through the real grammar', () {
      expect(raw<num>('a +  b').source, 'a + b');
      expect(
        raw<Object?>('map(items, x => x * 2)').source,
        'map(items, _1 => _1 * 2)',
      );
      expect(() => raw<Object?>('a +'), _authorError('raw'));
      expect(() => raw<Object?>('_1.id').source, _authorError('symbolic'));
    });

    test('state with null needs an explicit type', () {
      expect(() => state('failure', null), _authorError('state<String?>'));
      expect(state<String?>('failure', null).initial, isNull);
      expect(() => state('env', 1), _authorError('invalid'));
      expect(() => state('_x', 1), _authorError('invalid'));
    });

    test('extensions work for nullable types', () {
      expect(maybe.isEmpty.source, 'isEmpty(maybe)');
      expect(maybe.trim().source, 'trim(maybe)');
      expect(nums.length.source, 'len(nums)');
      expect(
        nums.where((x) => x > const .literal(1)).source,
        'filter(nums, _1 => _1 > 1)',
      );
    });
  });
}
