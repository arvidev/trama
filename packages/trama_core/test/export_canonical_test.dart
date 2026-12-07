import 'dart:convert';

import 'package:test/test.dart';
import 'package:trama_core/export.dart';

void main() {
  test('ordena as chaves recursivamente e indenta com 2 espaços', () {
    final text = canonicalJson({
      'b': 1,
      'a': {
        'z': [
          {'y': true, 'x': null},
        ],
        'm': 'texto',
      },
    });
    expect(
      text,
      '{\n'
      '  "a": {\n'
      '    "m": "texto",\n'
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

  test('termina com uma quebra de linha', () {
    expect(canonicalJson(1), '1\n');
    expect(canonicalJson(<String, Object?>{}), '{}\n');
    expect(canonicalJson(<Object?>[]), '[]\n');
  });

  test('ordem por unidade de código UTF-16', () {
    final text = canonicalJson({'b': 1, 'B': 2, 'á': 3, 'a': 4, '_': 5});
    expect((jsonDecode(text) as Map<String, Object?>).keys, [
      'B',
      '_',
      'a',
      'b',
      'á',
    ]);
  });

  test('a ordem de inserção não muda a saída', () {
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

  test('números como o jsonEncode', () {
    expect(
      canonicalJson([1, 1.5, -0.25, 1e3]),
      '[\n  1,\n  1.5,\n  -0.25,\n  1000.0\n]\n',
    );
  });

  test('rejeita NaN e infinito com o caminho', () {
    expect(
      () => canonicalJson({
        'a': [1, double.nan],
      }),
      throwsA(isA<ArgumentError>().having((e) => e.name, 'name', r'$.a[1]')),
    );
    expect(() => canonicalJson(double.infinity), throwsArgumentError);
    expect(() => canonicalJson(double.negativeInfinity), throwsArgumentError);
  });

  test('rejeita chaves que não são texto e valores fora do JSON', () {
    expect(() => canonicalJson({1: 'a'}), throwsArgumentError);
    expect(() => canonicalJson({'a': DateTime(2020)}), throwsArgumentError);
  });

  test('escapa texto como o jsonEncode e preserva UTF-8', () {
    expect(canonicalJson('Olá "mundo"\n'), '"Olá \\"mundo\\"\\n"\n');
  });
}
