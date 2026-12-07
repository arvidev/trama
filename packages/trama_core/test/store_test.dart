import 'package:test/test.dart';
import 'package:trama_core/renderer.dart';

TramaStore _store() => TramaStore(
  state: {
    'a': {'x': 1, 'y': 2},
    'b': {
      'z': [1, 2],
    },
    'lista': [
      {'n': 1},
      {'n': 2},
    ],
    'm': {'1': 'um'},
    'contador': 0,
  },
  env: {'locale': 'pt'},
);

int Function() _listen(TramaStore store, List<TramaPath> deps) {
  var calls = 0;
  store.subscribe(deps, () => calls++);
  return () => calls;
}

void main() {
  group('leitura', () {
    test('peek e read', () {
      final store = _store();
      expect(store.peek(['state', 'a', 'x']), 1);
      expect(store.peek(['state', 'lista', 1, 'n']), 2);
      expect(store.peek(['state', 'lista', 5]), isNull);
      expect(store.peek(['state', 'nada', 'x']), isNull);
      expect(store.peek(['env', 'locale']), 'pt');
    });

    test('read registra o caminho no tracker', () {
      final store = _store();
      final tracker = Tracker();
      store.read(['state', 'a', 'x'], tracker);
      store.read(['state', 'a', 'x'], tracker);
      expect(tracker.deps, [
        ['state', 'a', 'x'],
      ]);
    });
  });

  group('escrita com cópia no caminho', () {
    test('o que não está no caminho mantém identidade', () {
      final store = _store();
      final state = store.state;
      final a = state['a'];
      final b = state['b'];
      final lista = state['lista'];
      store.write(['state', 'a', 'x'], 10);
      expect(store.peek(['state', 'a', 'x']), 10);
      expect(identical(store.state['b'], b), true);
      expect(identical(store.state['lista'], lista), true);
      expect(identical(store.state['a'], a), false);
      expect(identical(store.state, state), false);
    });

    test('o valor antigo não é alterado', () {
      final store = _store();
      final a = store.state['a']! as Map<String, Object?>;
      store.write(['state', 'a', 'x'], 10);
      expect(a['x'], 1);
    });

    test('irmão dentro de lista mantém identidade', () {
      final store = _store();
      final lista = store.state['lista']! as List<Object?>;
      final primeiro = lista[0];
      store.write(['state', 'lista', 1, 'n'], 20);
      final nova = store.state['lista']! as List<Object?>;
      expect(identical(nova[0], primeiro), true);
      expect(identical(nova, lista), false);
      expect((lista[1]! as Map<String, Object?>)['n'], 2);
    });

    test('cria mapas intermediários', () {
      final store = _store();
      store.write(['state', 'novo', 'x', 'y'], 1);
      expect(store.state['novo'], {
        'x': {'y': 1},
      });
    });

    test('índice igual ao tamanho acrescenta', () {
      final store = _store();
      store.write(['state', 'b', 'z', 2], 3);
      expect(store.peek(['state', 'b', 'z']), [1, 2, 3]);
    });

    test('índice inteiro em valor ausente cria lista', () {
      final store = _store();
      store.write(['state', 'nova', 0], 'a');
      expect(store.state['nova'], ['a']);
    });

    test('índice além do tamanho é erro', () {
      final store = _store();
      expect(() => store.write(['state', 'b', 'z', 3], 3), throwsStateError);
      expect(() => store.write(['state', 'b', 'z', -1], 3), throwsStateError);
      expect(store.peek(['state', 'b', 'z']), [1, 2]);
    });

    test('chave de texto em lista é erro', () {
      final store = _store();
      expect(() => store.write(['state', 'b', 'z', 'x'], 1), throwsStateError);
    });

    test('escrever dentro de primitivo é erro', () {
      final store = _store();
      expect(
        () => store.write(['state', 'contador', 'x'], 1),
        throwsStateError,
      );
    });

    test('raiz precisa ser mapa', () {
      final store = _store();
      expect(() => store.write(['state'], 1), throwsStateError);
      expect(() => store.write([], 1), throwsStateError);
    });
  });

  group('notificação', () {
    test('quem lê o caminho escrito é notificado', () {
      final store = _store();
      final calls = _listen(store, [
        ['state', 'a', 'x'],
      ]);
      store.write(['state', 'a', 'x'], 5);
      expect(calls(), 1);
    });

    test('quem lê um prefixo do caminho escrito é notificado', () {
      final store = _store();
      final calls = _listen(store, [
        ['state', 'a'],
      ]);
      final raiz = _listen(store, [
        ['state'],
      ]);
      store.write(['state', 'a', 'x'], 5);
      expect(calls(), 1);
      expect(raiz(), 1);
    });

    test('quem lê abaixo do caminho escrito é notificado', () {
      final store = _store();
      final calls = _listen(store, [
        ['state', 'a', 'x'],
      ]);
      final fundo = _listen(store, [
        ['state', 'lista', 0, 'n'],
      ]);
      store.write(['state', 'a'], {'x': 9});
      store.write(['state', 'lista'], <Object?>[]);
      expect(calls(), 1);
      expect(fundo(), 1);
    });

    test('escrita na raiz notifica todos daquela raiz', () {
      final store = _store();
      final calls = _listen(store, [
        ['state', 'a', 'x'],
      ]);
      final env = _listen(store, [
        ['env', 'locale'],
      ]);
      store.write(['state'], {'a': 1});
      expect(calls(), 1);
      expect(env(), 0);
    });

    test('caminho irmão não é notificado', () {
      final store = _store();
      final y = _listen(store, [
        ['state', 'a', 'y'],
      ]);
      final b = _listen(store, [
        ['state', 'b'],
      ]);
      final outro = _listen(store, [
        ['state', 'lista', 1],
      ]);
      final env = _listen(store, [
        ['env'],
      ]);
      store.write(['state', 'a', 'x'], 5);
      store.write(['state', 'lista', 0, 'n'], 5);
      expect(y(), 0);
      expect(b(), 0);
      expect(outro(), 0);
      expect(env(), 0);
    });

    test('um assinante com vários caminhos é notificado uma vez', () {
      final store = _store();
      final calls = _listen(store, [
        ['state', 'a'],
        ['state', 'a', 'x'],
        ['state'],
      ]);
      store.write(['state', 'a', 'x'], 5);
      expect(calls(), 1);
    });

    test('sem notificação quando o valor primitivo não muda', () {
      final store = _store();
      final calls = _listen(store, [
        ['state', 'a', 'x'],
      ]);
      store.write(['state', 'a', 'x'], 1);
      store.write(['state', 'ausente'], null);
      expect(calls(), 0);
    });

    test('sem notificação quando o mesmo objeto é escrito', () {
      final store = _store();
      final calls = _listen(store, [
        ['state', 'a'],
      ]);
      store.write(['state', 'a'], store.state['a']);
      expect(calls(), 0);
    });

    test('chave inteira em mapa notifica quem lê a mesma chave como texto', () {
      final store = _store();
      final calls = _listen(store, [
        ['state', 'm', '1'],
      ]);
      store.write(['state', 'm', 1], 'one');
      expect(store.peek(['state', 'm', '1']), 'one');
      expect(calls(), 1);
    });

    test('env notifica só quem lê env', () {
      final store = _store();
      final env = _listen(store, [
        ['env', 'locale'],
      ]);
      final state = _listen(store, [
        ['state'],
      ]);
      store.write(['env', 'locale'], 'en');
      expect(env(), 1);
      expect(state(), 0);
    });
  });

  group('batch', () {
    test('agrupa várias escritas em uma notificação', () {
      final store = _store();
      final calls = _listen(store, [
        ['state', 'a'],
        ['state', 'b'],
      ]);
      store.batch(() {
        store.write(['state', 'a', 'x'], 5);
        store.write(['state', 'a', 'y'], 6);
        store.write(['state', 'b', 'z'], <Object?>[]);
        expect(calls(), 0);
      });
      expect(calls(), 1);
    });

    test('batch aninhado notifica só no fim do mais externo', () {
      final store = _store();
      final calls = _listen(store, [
        ['state', 'a'],
      ]);
      store.batch(() {
        store.batch(() => store.write(['state', 'a', 'x'], 5));
        expect(calls(), 0);
        store.write(['state', 'a', 'x'], 6);
      });
      expect(calls(), 1);
    });

    test('batch notifica mesmo se o corpo lançar', () {
      final store = _store();
      final calls = _listen(store, [
        ['state', 'a'],
      ]);
      expect(
        () => store.batch(() {
          store.write(['state', 'a', 'x'], 5);
          throw StateError('falha');
        }),
        throwsStateError,
      );
      expect(calls(), 1);
    });

    test('quem cancela dentro do batch não é notificado', () {
      final store = _store();
      var calls = 0;
      final subscription = store.subscribe([
        ['state', 'a'],
      ], () => calls++);
      store.batch(() {
        store.write(['state', 'a', 'x'], 5);
        subscription.cancel();
      });
      expect(calls, 0);
    });
  });

  group('cancel', () {
    test('depois de cancelar não há notificação', () {
      final store = _store();
      var calls = 0;
      final subscription = store.subscribe([
        ['state', 'a'],
        ['state', 'b'],
      ], () => calls++);
      expect(store.subscriptionCount, 1);
      subscription.cancel();
      subscription.cancel();
      expect(store.subscriptionCount, 0);
      store.write(['state', 'a', 'x'], 5);
      store.write(['state', 'b', 'z'], <Object?>[]);
      expect(calls, 0);
    });

    test('cancelar um não afeta os outros', () {
      final store = _store();
      final s1 = store.subscribe([
        ['state', 'a'],
      ], () {});
      final calls = _listen(store, [
        ['state', 'a'],
      ]);
      s1.cancel();
      store.write(['state', 'a', 'x'], 5);
      expect(calls(), 1);
      expect(store.subscriptionCount, 1);
    });

    test('cancelar durante a notificação impede chamada pendente', () {
      final store = _store();
      late Subscription segundo;
      var chamadasSegundo = 0;
      store.subscribe([
        ['state', 'a'],
      ], () => segundo.cancel());
      segundo = store.subscribe([
        ['state', 'a'],
      ], () => chamadasSegundo++);
      store.subscribe([
        ['state', 'a'],
      ], () => segundo.cancel());
      store.write(['state', 'a', 'x'], 5);
      expect(chamadasSegundo, 0);
      store.write(['state', 'a', 'x'], 6);
      expect(chamadasSegundo, 0);
    });
  });

  group('reset', () {
    test('troca estado e env e notifica uma vez', () {
      final store = _store();
      final calls = _listen(store, [
        ['state', 'a'],
        ['env', 'locale'],
      ]);
      store.reset(state: {'novo': 1}, env: {'locale': 'en'});
      expect(store.state, {'novo': 1});
      expect(store.env, {'locale': 'en'});
      expect(calls(), 1);
    });

    test('reset só do estado mantém env', () {
      final store = _store();
      store.reset(state: {'x': 1});
      expect(store.env, {'locale': 'pt'});
      expect(store.state, {'x': 1});
    });
  });

  test('formatPath', () {
    expect(formatPath(['state', 'a', 0, 'b']), 'state.a[0].b');
    expect(formatPath(['x']), 'x');
  });
}
