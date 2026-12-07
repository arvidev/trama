import 'dart:async';
import 'dart:convert';

import 'package:test/test.dart';
import 'package:trama_core/renderer.dart';

import 'support/screen.dart';

final class _SlowStorage implements TramaStorage {
  _SlowStorage(this.inner);

  final TramaStorage inner;
  final Completer<void> release = Completer<void>();

  @override
  Future<List<int>?> read(String key) async {
    await release.future;
    return inner.read(key);
  }

  @override
  Future<void> write(String key, List<int> value) => inner.write(key, value);

  @override
  Future<void> delete(String key) => inner.delete(key);

  @override
  Future<List<String>> keys({String prefix = ''}) => inner.keys(prefix: prefix);
}

final class _FailingStorage implements TramaStorage {
  @override
  Future<List<int>?> read(String key) async => throw StateError('disco lento');

  @override
  Future<void> write(String key, List<int> value) async =>
      throw StateError('disco cheio');

  @override
  Future<void> delete(String key) async {}

  @override
  Future<List<String>> keys({String prefix = ''}) async => const [];
}

final class _Hook implements SessionHook {
  _Hook(this.body);

  final FutureOr<void> Function(SessionOpening session) body;

  @override
  FutureOr<void> onSessionOpen(SessionOpening session) => body(session);
}

List<int> _json(Object? value) => utf8.encode(jsonEncode(value));

Object? _decode(List<int>? bytes) =>
    bytes == null ? null : jsonDecode(utf8.decode(bytes));

Map<String, Object?> _carrinho = {
  'id': 'ns/loja',
  'state': {'carrinho': <Object?>[], 'busca': '', 'visto': false},
  'on': {
    'init': {
      'do': 'set',
      'path': 'visto',
      'value': {r'$': 'len(carrinho) > 0'},
    },
  },
  'actions': {
    'add': {
      'do': 'set',
      'path': 'carrinho',
      'value': {r'$': 'carrinho + [event]'},
    },
  },
};

TestScreen _open(TramaStorage storage, {PersistedState? persisted}) =>
    TestScreen(
      _carrinho,
      setup: (r) => r.stateMiddleware(
        persisted ?? PersistedState(storage, keys: ['carrinho']),
      ),
    );

void main() {
  test('restaura ao abrir e o init já vê o valor', () async {
    final storage = MemoryStorage({
      'trama.state/carrinho': _json(['a']),
      'trama.state/busca': _json('não persistida'),
    });
    final tela = _open(storage);
    expect(tela.read('carrinho'), isEmpty);
    await tela.session.start();
    expect(tela.read('carrinho'), ['a']);
    expect(tela.read('visto'), true);
    expect(tela.read('busca'), '');
  });

  test('grava a cada escrita só as chaves persistidas', () async {
    final storage = MemoryStorage();
    final persisted = PersistedState(storage, keys: ['carrinho']);
    final tela = _open(storage, persisted: persisted);
    await tela.session.start();
    await tela.run('add', {'event': 'x'});
    await tela.run('add', {'event': 'y'});
    tela.session.write('busca', 'nada');
    await persisted.flush();
    await Future<void>.delayed(Duration.zero);
    await persisted.flush();
    expect(_decode(storage.entries['trama.state/carrinho']), ['x', 'y']);
    expect(storage.entries.keys, ['trama.state/carrinho']);
  });

  test('escrita aninhada grava o valor inteiro da chave', () async {
    final storage = MemoryStorage();
    final persisted = PersistedState(storage, keys: ['carrinho']);
    final tela = _open(storage, persisted: persisted);
    tela.session.write('carrinho', ['a', 'b']);
    tela.session.write('carrinho[1]', 'B');
    await Future<void>.delayed(Duration.zero);
    await persisted.flush();
    expect(_decode(storage.entries['trama.state/carrinho']), ['a', 'B']);
  });

  test('outra sessão abre com o que a primeira gravou', () async {
    final storage = MemoryStorage();
    final persisted = PersistedState(storage, keys: ['carrinho']);
    final primeira = _open(storage, persisted: persisted);
    await primeira.run('add', {'event': 1});
    primeira.session.dispose();
    await Future<void>.delayed(Duration.zero);
    await persisted.flush();
    final segunda = _open(storage, persisted: persisted);
    await segunda.session.ready;
    expect(segunda.read('carrinho'), [1]);
  });

  test(
    'escrita do usuário antes da leitura chegar vence a restauração',
    () async {
      final storage = _SlowStorage(
        MemoryStorage({
          'trama.state/carrinho': _json(['antigo']),
        }),
      );
      final tela = _open(storage);
      tela.session.write('carrinho', ['novo']);
      storage.release.complete();
      await tela.session.ready;
      expect(tela.read('carrinho'), ['novo']);
    },
  );

  test('a tela é notificada quando o valor restaurado chega', () async {
    final storage = _SlowStorage(
      MemoryStorage({
        'trama.state/carrinho': _json(['a']),
      }),
    );
    final tela = _open(storage);
    var notified = 0;
    tela.session.subscribe(const [
      ['state', 'carrinho'],
    ], () => notified++);
    final started = tela.session.start();
    await Future<void>.delayed(Duration.zero);
    expect(tela.read('visto'), false);
    storage.release.complete();
    await started;
    expect(notified, 1);
    expect(tela.read('visto'), true);
  });

  test(
    'null apaga a chave; estado inteiro grava as chaves persistidas',
    () async {
      final storage = MemoryStorage({
        'trama.state/carrinho': _json(['a']),
      });
      final persisted = PersistedState(storage, keys: ['carrinho']);
      final tela = _open(storage, persisted: persisted);
      await tela.session.ready;
      tela.session.write('carrinho', null);
      await Future<void>.delayed(Duration.zero);
      await persisted.flush();
      expect(storage.entries, isEmpty);
      tela.session.write('state', {
        'carrinho': ['z'],
        'busca': '',
        'visto': false,
      });
      await Future<void>.delayed(Duration.zero);
      await persisted.flush();
      expect(_decode(storage.entries['trama.state/carrinho']), ['z']);
    },
  );

  test('chave que o documento não declara não é restaurada', () async {
    final storage = MemoryStorage({'trama.state/outra': _json(1)});
    final tela = TestScreen(
      _carrinho,
      setup: (r) => r.stateMiddleware(
        PersistedState(storage, keys: ['carrinho', 'outra']),
      ),
    );
    await tela.session.ready;
    expect(tela.read('outra'), isNull);
  });

  test('veto de outro middleware não é gravado', () async {
    final storage = MemoryStorage();
    final persisted = PersistedState(storage, keys: ['carrinho']);
    final tela = TestScreen(
      _carrinho,
      setup: (r) => r
        ..stateMiddleware(persisted)
        ..stateMiddleware(StateMiddleware.of((w, next) => StateWrite.veto)),
    );
    tela.session.write('carrinho', ['x']);
    await Future<void>.delayed(Duration.zero);
    await persisted.flush();
    expect(storage.entries, isEmpty);
  });

  test('falha de leitura é relatada e não bloqueia o start', () async {
    final tela = _open(_FailingStorage());
    await tela.session.start();
    expect(tela.read('visto'), false);
    expect(tela.errors.single.kind, ErrorKind.extension);
    expect(tela.errors.single.message, contains('disco lento'));
  });

  test('falha de gravação vai para onError do PersistedState', () async {
    final failures = <Object>[];
    final persisted = PersistedState(
      _FailingStorage(),
      keys: ['carrinho'],
      onError: (error, _) => failures.add(error),
    );
    final tela = TestScreen(
      _carrinho,
      setup: (r) => r.stateMiddleware(persisted),
    );
    await tela.session.ready;
    tela.session.write('carrinho', ['x']);
    await Future<void>.delayed(Duration.zero);
    await persisted.flush();
    expect(failures.single, isA<StateError>());
  });

  test('codec e prefixo próprios', () async {
    final storage = MemoryStorage();
    final persisted = PersistedState(
      storage,
      keys: ['carrinho'],
      prefix: 'usuario1/',
    );
    final tela = _open(storage, persisted: persisted);
    tela.session.write('carrinho', [1]);
    await Future<void>.delayed(Duration.zero);
    await persisted.flush();
    expect(storage.entries.keys, ['usuario1/carrinho']);
  });

  group('SessionHook', () {
    test('sem gancho, ready completa na hora e start roda o init', () async {
      final tela = TestScreen(_carrinho);
      await tela.session.ready;
      await tela.session.start();
      expect(tela.read('visto'), false);
    });

    test('o gancho vê tela, declarações, leitura e escrita', () async {
      final seen = <Object?>[];
      final tela = TestScreen(
        _carrinho,
        setup: (r) => r.sessionHook(
          _Hook((session) async {
            seen
              ..add(session.screen)
              ..add(session.declares('carrinho'))
              ..add(session.declares('nada'))
              ..add(session.read('busca'));
            await Future<void>.delayed(Duration.zero);
            seen
              ..add(session.written('busca'))
              ..add(session.restore('busca', 'restaurada'))
              ..add(session.restore('carrinho', ['r']));
          }),
        ),
      );
      tela.session.write('busca', 'digitada');
      await tela.session.start();
      expect(seen, ['ns/loja', true, false, '', true, false, true]);
      expect(tela.read('busca'), 'digitada');
      expect(tela.read('carrinho'), ['r']);
      expect(tela.read('visto'), true);
    });

    test('restauração depois do dispose é ignorada', () async {
      final gate = Completer<void>();
      bool? restored;
      final tela = TestScreen(
        _carrinho,
        setup: (r) => r.sessionHook(
          _Hook((session) async {
            await gate.future;
            restored = session.restore('busca', 'x');
          }),
        ),
      );
      tela.session.dispose();
      gate.complete();
      await tela.session.ready;
      expect(restored, isFalse);
    });

    test('a restauração não passa pelos middlewares de estado', () async {
      final writes = <String>[];
      final tela = TestScreen(
        _carrinho,
        setup: (r) => r
          ..sessionHook(_Hook((session) => session.restore('busca', 'r')))
          ..stateMiddleware(
            StateMiddleware.of((write, next) {
              writes.add(write.path);
              return next(write);
            }),
          ),
      );
      await tela.session.ready;
      expect(tela.read('busca'), 'r');
      expect(writes, isEmpty);
    });
  });
}
