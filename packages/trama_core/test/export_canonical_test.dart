import 'dart:convert';

import 'package:test/test.dart';
import 'package:trama_core/export.dart';

void main() {
  test('sorts keys recursively and indents with 2 spaces', () {
    final text = canonicalJson({
      'b': 1,
      'a': {
        'z': [
          {'y': true, 'x': null},
        ],
        'm': 'text',
      },
    });
    expect(
      text,
      '{\n'
      '  "a": {\n'
      '    "m": "text",\n'
      '    "z": [\n'
      '      {\n'
      '        "x": null,\n'
      '        "y": true\n'
      '      }\n'
      '    ]\n'
      '  },\n'
      '  "b": 1\n'
      '}\n',
    );
  });

  test('ends with a line break', () {
    expect(canonicalJson(1), '1\n');
    expect(canonicalJson(<String, Object?>{}), '{}\n');
    expect(canonicalJson(<Object?>[]), '[]\n');
  });

  test('orders by UTF-16 code unit', () {
    final text = canonicalJson({'b': 1, 'B': 2, 'á': 3, 'a': 4, '_': 5});
    expect((jsonDecode(text) as Map<String, Object?>).keys, [
      'B',
      '_',
      'a',
      'b',
      'á',
    ]);
  });

  test('insertion order does not change the output', () {
    final a = canonicalJson({
      'x': 1,
      'y': 2,
      'z': {'b': 1, 'a': 2},
    });
    final b = canonicalJson({
      'z': {'a': 2, 'b': 1},
      'y': 2,
      'x': 1,
    });
    expect(a, b);
  });

  test('numbers like jsonEncode', () {
    expect(
      canonicalJson([1, 1.5, -0.25, 1e3]),
      '[\n  1,\n  1.5,\n  -0.25,\n  1000.0\n]\n',
    );
  });

  test('rejects NaN and infinity with the path', () {
    expect(
      () => canonicalJson({
        'a': [1, double.nan],
      }),
      throwsA(isA<ArgumentError>().having((e) => e.name, 'name', r'$.a[1]')),
    );
    expect(() => canonicalJson(double.infinity), throwsArgumentError);
    expect(() => canonicalJson(double.negativeInfinity), throwsArgumentError);
  });

  test('rejects non-string keys and values outside JSON', () {
    expect(() => canonicalJson({1: 'a'}), throwsArgumentError);
    expect(() => canonicalJson({'a': DateTime(2020)}), throwsArgumentError);
  });

  test('escapes text like jsonEncode and preserves UTF-8', () {
    expect(canonicalJson('Olá "mundo"\n'), '"Olá \\"mundo\\"\\n"\n');
  });
}
