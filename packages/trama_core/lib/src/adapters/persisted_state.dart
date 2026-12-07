import 'dart:async';

import '../application/actions/action_call.dart';
import '../application/ports/codec.dart';
import '../application/ports/session_hook.dart';
import '../application/ports/state_middleware.dart';
import '../application/ports/storage.dart';

/// Keeps the top-level state [keys] in a [TramaStorage] across sessions.
///
/// It is a [StateMiddleware] plus a [SessionHook]: register it once with
/// `registry.stateMiddleware(PersistedState(...))`.
///
/// - **Restore.** When a session opens, every key the document declares in
///   its `state` is read from the storage. `start` waits for it before
///   `on.init`; the screen first renders the initial value and rebuilds
///   when the stored one arrives. A key written by the user meanwhile is
///   not overwritten. A stored value of another kind than the initial one
///   (a text where the screen starts with a map) is not restored, and the
///   session reports it as an `extension` error.
/// - **Save.** After a write to a key, the final top-level value is saved
///   in a microtask, so several writes in a row are saved once. A write of
///   the whole state saves only the persisted keys it had before or has
///   after, so a screen that does not know a key never erases it. Saves of
///   the same key run in order; `null` deletes the key. Register it first
///   if other state middlewares change values, so it sees what they
///   settled on.
///
/// Keys are shared by every screen of the app; use [prefix] to separate
/// apps or users.
///
/// ```dart
/// final registry = TramaRegistry<void>()
///   ..stateMiddleware(
///     PersistedState(storage, keys: ['cart', 'draft'], prefix: 'user42/'),
///   );
/// ```
///
/// Any screen that declares `cart` in its `state` gets the stored value on
/// open, and every write to `cart` is saved. Use [flush] in tests to wait
/// for the saves. Keys are read literally, so any text works as a key
/// (`user-prefs`, `null`).
final class PersistedState implements StateMiddleware, SessionHook {
  /// Persists [keys] in [storage], encoded with [codec], under
  /// `<prefix><key>`. Failures to save go to [onError]; without it, to the
  /// current zone.
  PersistedState(
    this.storage, {
    required Iterable<String> keys,
    this.codec = const JsonTramaCodec(),
    this.prefix = 'trama.state/',
    this.onError,
  }) : keys = Set.unmodifiable(keys);

  /// Where the values go.
  final TramaStorage storage;

  /// The persisted top-level state keys.
  final Set<String> keys;

  /// How values become bytes.
  final TramaCodec codec;

  /// The start of every storage key.
  final String prefix;

  /// Called when saving fails.
  final void Function(Object error, StackTrace stackTrace)? onError;

  final Map<String, Future<void>> _saving = {};
  final Set<(StateAccess, String)> _scheduled = {};

  /// Completes when every write so far is saved: the saves already
  /// scheduled for the end of the microtask and those in progress.
  Future<void> flush() async {
    while (_scheduled.isNotEmpty || _saving.isNotEmpty) {
      if (_scheduled.isNotEmpty) await Future<void>.microtask(() {});
      await Future.wait(_saving.values.toList());
    }
  }

  @override
  Object? handle(StateWrite write, StateNext next) {
    final value = next(write);
    if (identical(value, StateWrite.veto)) return value;
    final key = write.key;
    if (key == null) {
      final old = write.old;
      for (final persisted in keys) {
        if ((old is Map && old.containsKey(persisted)) ||
            (value is Map && value.containsKey(persisted))) {
          _schedule(write.state, persisted);
        }
      }
    } else if (keys.contains(key)) {
      _schedule(write.state, key);
    }
    return value;
  }

  @override
  Future<void> onSessionOpen(SessionOpening session) async {
    await Future.wait([
      for (final key in keys)
        if (session.declares(key)) _restore(session, key),
    ]);
  }

  Future<void> _restore(SessionOpening session, String key) async {
    final bytes = await storage.read('$prefix$key');
    if (bytes == null) return;
    final value = codec.decode(bytes);
    final initial = session.read(key);
    if (!_sameKind(initial, value)) {
      throw FormatException(
        'the stored "$key" is ${_kind(value)} and the screen starts it as '
        '${_kind(initial)}; it was not restored',
      );
    }
    session.restore(key, value);
  }

  static bool _sameKind(Object? initial, Object? stored) => switch (initial) {
    null => true,
    num() => stored is num,
    String() => stored is String,
    bool() => stored is bool,
    List() => stored is List,
    Map() => stored is Map,
    _ => true,
  };

  static String _kind(Object? value) => switch (value) {
    null => 'null',
    num() => 'a number',
    String() => 'a text',
    bool() => 'a boolean',
    List() => 'a list',
    Map() => 'a map',
    _ => 'a ${value.runtimeType}',
  };

  void _schedule(StateAccess state, String key) {
    if (!_scheduled.add((state, key))) return;
    scheduleMicrotask(() {
      _scheduled.remove((state, key));
      final root = state.read('state');
      _save(key, root is Map ? root[key] : null);
    });
  }

  void _save(String key, Object? value) {
    final previous = _saving[key] ?? Future<void>.value();
    late final Future<void> current;
    current = previous
        .then((_) => _store(key, value))
        .catchError(_fail)
        .whenComplete(() {
          if (identical(_saving[key], current)) _saving.remove(key);
        });
    _saving[key] = current;
  }

  Future<void> _store(String key, Object? value) => value == null
      ? storage.delete('$prefix$key')
      : storage.write('$prefix$key', codec.encode(value));

  void _fail(Object error, StackTrace stackTrace) {
    final sink = onError;
    if (sink == null) {
      Zone.current.handleUncaughtError(error, stackTrace);
    } else {
      sink(error, stackTrace);
    }
  }
}
