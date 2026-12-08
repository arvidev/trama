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
  Future<List<int>?> read(String key) async => throw StateError('slow disk');

  @override
  Future<void> write(String key, List<int> value) async =>
      throw StateError('disk full');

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

Map<String, Object?> _cart = {
  'id': 'ns/shop',
  'state': {'cart': <Object?>[], 'search': '', 'seen': false},
  'on': {
    'init': {
      'do': 'set',
      'path': 'seen',
      'value': {r'$': 'len(cart) > 0'},
    },
  },
  'actions': {
    'add': {
      'do': 'set',
      'path': 'cart',
      'value': {r'$': 'cart + [event]'},
    },
  },
};

TestScreen _open(TramaStorage storage, {PersistedState? persisted}) =>
    TestScreen(
      _cart,
      setup: (r) => r.stateMiddleware(
        persisted ?? PersistedState(storage, keys: ['cart']),
      ),
    );

void main() {
  test('restores on open and init already sees the value', () async {
    final storage = MemoryStorage({
      'trama.state/cart': _json(['a']),
      'trama.state/search': _json('not persisted'),
    });
    final screen = _open(storage);
    expect(screen.read('cart'), isEmpty);
    await screen.session.start();
    expect(screen.read('cart'), ['a']);
    expect(screen.read('seen'), true);
    expect(screen.read('search'), '');
  });

  test('writes only the persisted keys on each write', () async {
    final storage = MemoryStorage();
    final persisted = PersistedState(storage, keys: ['cart']);
    final screen = _open(storage, persisted: persisted);
    await screen.session.start();
    await screen.run('add', {'event': 'x'});
    await screen.run('add', {'event': 'y'});
    screen.session.write('search', 'nothing');
    await persisted.flush();
    await Future<void>.delayed(Duration.zero);
    await persisted.flush();
    expect(_decode(storage.entries['trama.state/cart']), ['x', 'y']);
    expect(storage.entries.keys, ['trama.state/cart']);
  });

  test('a nested write stores the whole value of the key', () async {
    final storage = MemoryStorage();
    final persisted = PersistedState(storage, keys: ['cart']);
    final screen = _open(storage, persisted: persisted);
    screen.session.write('cart', ['a', 'b']);
    screen.session.write('cart[1]', 'B');
    await Future<void>.delayed(Duration.zero);
    await persisted.flush();
    expect(_decode(storage.entries['trama.state/cart']), ['a', 'B']);
  });

  test('another session opens with what the first one wrote', () async {
    final storage = MemoryStorage();
    final persisted = PersistedState(storage, keys: ['cart']);
    final first = _open(storage, persisted: persisted);
    await first.run('add', {'event': 1});
    first.session.dispose();
    await Future<void>.delayed(Duration.zero);
    await persisted.flush();
    final second = _open(storage, persisted: persisted);
    await second.session.ready;
    expect(second.read('cart'), [1]);
  });

  test(
    'a user write before the read arrives wins over the restore',
    () async {
      final storage = _SlowStorage(
        MemoryStorage({
          'trama.state/cart': _json(['old']),
        }),
      );
      final screen = _open(storage);
      screen.session.write('cart', ['new']);
      storage.release.complete();
      await screen.session.ready;
      expect(screen.read('cart'), ['new']);
    },
  );

  test('the screen is notified when the restored value arrives', () async {
    final storage = _SlowStorage(
      MemoryStorage({
        'trama.state/cart': _json(['a']),
      }),
    );
    final screen = _open(storage);
    var notified = 0;
    screen.session.subscribe(const [
      ['state', 'cart'],
    ], () => notified++);
    final started = screen.session.start();
    await Future<void>.delayed(Duration.zero);
    expect(screen.read('seen'), false);
    storage.release.complete();
    await started;
    expect(notified, 1);
    expect(screen.read('seen'), true);
  });

  test(
    'null deletes the key; a whole-state write stores the persisted keys',
    () async {
      final storage = MemoryStorage({
        'trama.state/cart': _json(['a']),
      });
      final persisted = PersistedState(storage, keys: ['cart']);
      final screen = _open(storage, persisted: persisted);
      await screen.session.ready;
      screen.session.write('cart', null);
      await Future<void>.delayed(Duration.zero);
      await persisted.flush();
      expect(storage.entries, isEmpty);
      screen.session.write('state', {
        'cart': ['z'],
        'search': '',
        'seen': false,
      });
      await Future<void>.delayed(Duration.zero);
      await persisted.flush();
      expect(_decode(storage.entries['trama.state/cart']), ['z']);
    },
  );

  test('a key the document does not declare is not restored', () async {
    final storage = MemoryStorage({'trama.state/other': _json(1)});
    final screen = TestScreen(
      _cart,
      setup: (r) => r.stateMiddleware(
        PersistedState(storage, keys: ['cart', 'other']),
      ),
    );
    await screen.session.ready;
    expect(screen.read('other'), isNull);
  });

  test('a veto from another middleware is not written', () async {
    final storage = MemoryStorage();
    final persisted = PersistedState(storage, keys: ['cart']);
    final screen = TestScreen(
      _cart,
      setup: (r) => r
        ..stateMiddleware(persisted)
        ..stateMiddleware(StateMiddleware.of((w, next) => StateWrite.veto)),
    );
    screen.session.write('cart', ['x']);
    await Future<void>.delayed(Duration.zero);
    await persisted.flush();
    expect(storage.entries, isEmpty);
  });

  test('a read failure is reported and does not block start', () async {
    final screen = _open(_FailingStorage());
    await screen.session.start();
    expect(screen.read('seen'), false);
    expect(screen.errors.single.kind, ErrorKind.extension);
    expect(screen.errors.single.message, contains('slow disk'));
  });

  test('a write failure goes to the onError of PersistedState', () async {
    final failures = <Object>[];
    final persisted = PersistedState(
      _FailingStorage(),
      keys: ['cart'],
      onError: (error, _) => failures.add(error),
    );
    final screen = TestScreen(
      _cart,
      setup: (r) => r.stateMiddleware(persisted),
    );
    await screen.session.ready;
    screen.session.write('cart', ['x']);
    await Future<void>.delayed(Duration.zero);
    await persisted.flush();
    expect(failures.single, isA<StateError>());
  });

  test('own codec and prefix', () async {
    final storage = MemoryStorage();
    final persisted = PersistedState(
      storage,
      keys: ['cart'],
      prefix: 'user1/',
    );
    final screen = _open(storage, persisted: persisted);
    screen.session.write('cart', [1]);
    await Future<void>.delayed(Duration.zero);
    await persisted.flush();
    expect(storage.entries.keys, ['user1/cart']);
  });

  group('SessionHook', () {
    test(
      'without a hook, ready completes at once and start runs init',
      () async {
        final screen = TestScreen(_cart);
        await screen.session.ready;
        await screen.session.start();
        expect(screen.read('seen'), false);
      },
    );

    test('the hook sees the screen, declarations, reads and writes', () async {
      final seen = <Object?>[];
      final screen = TestScreen(
        _cart,
        setup: (r) => r.sessionHook(
          _Hook((session) async {
            seen
              ..add(session.screen)
              ..add(session.declares('cart'))
              ..add(session.declares('nothing'))
              ..add(session.read('search'));
            await Future<void>.delayed(Duration.zero);
            seen
              ..add(session.written('search'))
              ..add(session.restore('search', 'restored'))
              ..add(session.restore('cart', ['r']));
          }),
        ),
      );
      screen.session.write('search', 'typed');
      await screen.session.start();
      expect(seen, ['ns/shop', true, false, '', true, false, true]);
      expect(screen.read('search'), 'typed');
      expect(screen.read('cart'), ['r']);
      expect(screen.read('seen'), true);
    });

    test('a restore after dispose is ignored', () async {
      final gate = Completer<void>();
      bool? restored;
      final screen = TestScreen(
        _cart,
        setup: (r) => r.sessionHook(
          _Hook((session) async {
            await gate.future;
            restored = session.restore('search', 'x');
          }),
        ),
      );
      screen.session.dispose();
      gate.complete();
      await screen.session.ready;
      expect(restored, isFalse);
    });

    test('the restore does not go through the state middlewares', () async {
      final writes = <String>[];
      final screen = TestScreen(
        _cart,
        setup: (r) => r
          ..sessionHook(_Hook((session) => session.restore('search', 'r')))
          ..stateMiddleware(
            StateMiddleware.of((write, next) {
              writes.add(write.path);
              return next(write);
            }),
          ),
      );
      await screen.session.ready;
      expect(screen.read('search'), 'r');
      expect(writes, isEmpty);
    });
  });
}
