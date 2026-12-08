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
  if (functions) 'functions': {'double': '(x) => x * 2'},
  if (templates)
    'templates': {
      'row': {'type': 'text', 'text': 'x'},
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
  group('minimum versions', () {
    test('the real lists are empty while only version 1 exists', () {
      expect(grammarFeatures, isEmpty);
      final document = _doc(canPop: true, functions: true, templates: true);
      expect(minimumGrammarVersion(document), firstGrammarVersion);
    });

    test('a screen with no new feature stays on the first version', () {
      expect(minimumGrammarVersion(_doc(), _grammar), 1);
    });

    test('the version is that of the newest feature the screen uses', () {
      expect(minimumGrammarVersion(_doc(functions: true), _grammar), 2);
      expect(minimumGrammarVersion(_doc(canPop: true), _grammar), 1);
    });

    test(
      'requirementsOf records the minimum expr, not the newest one read',
      () {
        final requires = requirementsOf(
          _doc(canPop: true, functions: true, templates: true),
          basicCatalog,
        );
        expect(requires.sdui, Protocol.maxVersion);
        expect(requires.expr, firstGrammarVersion);
      },
    );
  });
}
