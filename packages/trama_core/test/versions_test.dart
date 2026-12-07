import 'package:test/test.dart';
import 'package:trama_core/src/domain/protocol/versions.dart';
import 'package:trama/trama.dart';

TramaDocument _doc({
  bool canPop = false,
  bool functions = false,
  bool templates = false,
}) => TramaDocument.parse({
  'sdui': 1,
  'state': {'n': 0},
  if (canPop) 'canPop': false,
  if (functions) 'functions': {'dobro': '(x) => x * 2'},
  if (templates)
    'templates': {
      'linha': {'type': 'text', 'text': 'x'},
    },
  'root': {
    'type': 'text',
    'text': {r'$': 'n + 1'},
  },
});

final _grammar = [
  VersionedFeature('functions', 2, (document) => document.functions.isNotEmpty),
];

void main() {
  group('versões mínimas', () {
    test('as listas reais estão vazias enquanto só existe a versão 1', () {
      expect(grammarFeatures, isEmpty);
      final document = _doc(canPop: true, functions: true, templates: true);
      expect(minimumGrammarVersion(document), firstGrammarVersion);
    });

    test('tela sem recurso novo fica na primeira versão', () {
      expect(minimumGrammarVersion(_doc(), _grammar), 1);
    });

    test('a versão é a do recurso mais novo que a tela usa', () {
      expect(minimumGrammarVersion(_doc(functions: true), _grammar), 2);
      expect(minimumGrammarVersion(_doc(canPop: true), _grammar), 1);
    });

    test('requirementsOf grava o expr mínimo, não o mais novo lido', () {
      final requires = requirementsOf(
        _doc(canPop: true, functions: true, templates: true),
        basicCatalog,
      );
      expect(requires.sdui, Protocol.maxVersion);
      expect(requires.expr, firstGrammarVersion);
    });
  });
}
