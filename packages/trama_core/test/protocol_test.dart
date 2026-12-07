import 'package:test/test.dart';
import 'package:trama_core/trama.dart';

void main() {
  test('Protocol', () {
    expect(Protocol.minVersion, 1);
    expect(Protocol.maxVersion, 1);
    expect(Protocol.grammarVersion, 1);
    expect(Protocol.stateRoot, 'state');
    expect(Protocol.envRoot, 'env');
    expect(Protocol.controlActions, {'set', 'if', 'run', 'return', 'emit'});
  });

  group('ScreenId', () {
    test('namespace e caminho', () {
      final id = ScreenId.parse('exemplo/cartoes/fatura');
      expect(id.value, 'exemplo/cartoes/fatura');
      expect(id.namespace, 'exemplo');
      expect(id.path, 'cartoes/fatura');
    });

    test('isValid', () {
      for (final valid in ['a/b', 'exemplo/home', 'x_1/a-b/c_2']) {
        expect(ScreenId.isValid(valid), isTrue, reason: valid);
      }
      for (final invalid in ['home', 'Exemplo/home', '1a/b', 'a/', 'a/B', '']) {
        expect(ScreenId.isValid(invalid), isFalse, reason: invalid);
      }
    });

    test('parse rejeita id sem namespace', () {
      expect(() => ScreenId.parse('home'), throwsArgumentError);
      expect(() => Manifest.namespaceOf('home'), throwsArgumentError);
    });
  });
}
