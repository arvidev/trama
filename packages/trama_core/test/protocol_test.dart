import 'package:test/test.dart';
import 'package:trama_core/trama.dart';

void main() {
  test('Protocol', () {
    expect(Protocol.minVersion, 1);
    expect(Protocol.maxVersion, 1);
    expect(Protocol.grammarVersion, 1);
    expect(Protocol.stateRoot, 'state');
    expect(Protocol.envRoot, 'env');
    expect(Protocol.controlActions, {
      'set',
      'if',
      'run',
      'return',
      'emit',
      'parallel',
      'unawaited',
    });
  });

  group('ScreenId', () {
    test('namespace and path', () {
      final id = ScreenId.parse('example/cards/invoice');
      expect(id.value, 'example/cards/invoice');
      expect(id.namespace, 'example');
      expect(id.path, 'cards/invoice');
    });

    test('isValid', () {
      for (final valid in ['a/b', 'example/home', 'x_1/a-b/c_2']) {
        expect(ScreenId.isValid(valid), isTrue, reason: valid);
      }
      for (final invalid in ['home', 'Example/home', '1a/b', 'a/', 'a/B', '']) {
        expect(ScreenId.isValid(invalid), isFalse, reason: invalid);
      }
    });

    test('parse rejects an id without a namespace', () {
      expect(() => ScreenId.parse('home'), throwsArgumentError);
      expect(() => Manifest.namespaceOf('home'), throwsArgumentError);
    });
  });
}
