import '../../domain/protocol/path.dart';
import '../../domain/protocol/protocol.dart';
import '../../domain/values.dart';

bool _sameSegment(Object a, Object b) =>
    a == b || (a.runtimeType != b.runtimeType && '$a' == '$b');

bool _samePath(TramaPath a, TramaPath b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (!_sameSegment(a[i], b[i])) return false;
  }
  return true;
}

bool _overlaps(TramaPath a, TramaPath b) {
  final n = a.length < b.length ? a.length : b.length;
  for (var i = 0; i < n; i++) {
    if (!_sameSegment(a[i], b[i])) return false;
  }
  return true;
}

/// Collects the paths read during an evaluation, so the caller can
/// subscribe to exactly what a node shows.
///
/// ```dart
/// final tracker = Tracker();
/// session.resolve(value, scope, tracker: tracker);
/// session.subscribe(tracker.deps, rebuild);
/// ```
class Tracker {
  /// The paths read so far, without repetition.
  final List<TramaPath> deps = [];
  bool _closed = false;

  /// Records [path], unless already recorded or [close]d.
  void add(TramaPath path) {
    if (_closed) return;
    for (final dep in deps) {
      if (_samePath(dep, path)) return;
    }
    deps.add(path);
  }

  /// Stops recording.
  void close() => _closed = true;
}

/// A listener of [TramaStore] paths, returned by [TramaStore.subscribe],
/// [TramaStore.watch] and the `listen` of a session or of a
/// `TramaSharedState`.
class Subscription {
  Subscription._(this._store, this._deps, this._listener, [this._onCancel]);

  final TramaStore? _store;
  final List<TramaPath> _deps;
  final void Function() _listener;
  final void Function()? _onCancel;
  bool _active = true;

  /// Stops the notifications; later calls do nothing.
  void cancel() {
    if (!_active) return;
    _active = false;
    _store?._remove(this);
    _onCancel?.call();
  }
}

/// In-memory state with copy-on-write along the path and subscription by
/// path.
///
/// It holds the three roots of the protocol: `state` (writable), `env`
/// and `params` (read-only for documents). A write copies the maps and
/// lists along its path, so values handed out earlier never change, and
/// notifies only the subscriptions whose paths overlap it. Apps use it
/// through `TramaSession`; renderers and tests may use it directly.
///
/// A state key may live in another store ([link]): reads, writes and
/// subscriptions of `state.<key>` go there, so several stores (the
/// fragments of one page) share it.
class TramaStore {
  /// A store with the roots `state`, `env` and `params`.
  TramaStore({
    Map<String, Object?> state = const {},
    Map<String, Object?> env = const {},
    Map<String, Object?> params = const {},
  }) : _root = {
         Protocol.stateRoot: state,
         Protocol.envRoot: env,
         Protocol.paramsRoot: params,
       };

  Map<String, Object?> _root;
  final Map<String, TramaStore> _links = {};
  final Set<Subscription> _linked = {};

  /// Receives what a listener throws. Every listener of a write runs even
  /// when one of them throws; without this callback, the first error is
  /// rethrown after all of them ran, and the write itself stays done.
  void Function(Object error, StackTrace stackTrace)? onListenerError;
  final Map<String, Set<Subscription>> _buckets = {};
  final Set<Subscription> _pending = {};
  int _batchDepth = 0;

  Map<String, Object?> get _localState =>
      _root[Protocol.stateRoot]! as Map<String, Object?>;

  /// The `state` root, the linked keys included.
  Map<String, Object?> get state {
    final local = _localState;
    if (_links.isEmpty) return local;
    return {
      ...local,
      for (final MapEntry(:key, value: other) in _links.entries)
        if (other._localState.containsKey(key)) key: other._localState[key],
    };
  }

  /// The value of the state key [key], from the store it is linked to, if
  /// any.
  Object? stateValue(String key) {
    final other = _links[key];
    return other == null ? _localState[key] : other._localState[key];
  }

  /// The state keys that live in another store ([link]).
  Iterable<String> get linkedKeys => _links.keys;

  /// Makes the state key [key] live in [other]: from now on reads, writes
  /// and subscriptions of `state.<key>` go to the `state.<key>` of
  /// [other], and the value this store had for it is dropped. When
  /// [other] has no value for [key] yet, it gets the one of this store.
  ///
  /// Link before anything subscribes to [key]: subscriptions made earlier
  /// stay on this store.
  void link(String key, TramaStore other) {
    if (identical(other, this)) {
      throw ArgumentError.value(other, 'other', 'a store cannot link itself');
    }
    if (other._links.isNotEmpty) {
      throw ArgumentError.value(
        other,
        'other',
        'the target of a link cannot have links of its own',
      );
    }
    final local = _localState;
    if (!other._localState.containsKey(key) && local.containsKey(key)) {
      other.write([Protocol.stateRoot, key], local[key]);
    }
    if (local.containsKey(key)) {
      _root = {
        ..._root,
        Protocol.stateRoot: {...local}..remove(key),
      };
    }
    _links[key] = other;
  }

  TramaStore? _linkOf(TramaPath path) {
    if (_links.isEmpty || path.length < 2) return null;
    if (path[0] != Protocol.stateRoot) return null;
    return _links['${path[1]}'];
  }

  /// The `env` root.
  Map<String, Object?> get env =>
      _root[Protocol.envRoot]! as Map<String, Object?>;

  /// The `params` root.
  Map<String, Object?> get params =>
      _root[Protocol.paramsRoot]! as Map<String, Object?>;

  /// The number of active subscriptions, those that reach linked keys
  /// included.
  int get subscriptionCount {
    final all = <Subscription>{..._linked};
    for (final bucket in _buckets.values) {
      all.addAll(bucket);
    }
    return all.length;
  }

  /// The child [segment] of [node], a map key or a list index, or `null`.
  static Object? child(Object? node, Object segment) {
    if (node is Map) return node[segment is String ? segment : '$segment'];
    if (node is List) {
      if (segment is int && segment >= 0 && segment < node.length) {
        return node[segment];
      }
    }
    return null;
  }

  /// The value at [path], without tracking.
  Object? peek(TramaPath path) {
    if (_links.isNotEmpty) {
      final other = _linkOf(path);
      if (other != null) return other.peek(path);
      if (path.isEmpty) return {..._root, Protocol.stateRoot: state};
      if (path.length == 1 && path[0] == Protocol.stateRoot) return state;
    }
    return _peekLocal(path);
  }

  Object? _peekLocal(TramaPath path) {
    Object? node = _root;
    for (final segment in path) {
      node = child(node, segment);
      if (node == null) return null;
    }
    return node;
  }

  /// The value at [path], recorded in [tracker].
  Object? read(TramaPath path, [Tracker? tracker]) {
    tracker?.add(path);
    return peek(path);
  }

  /// Writes [value] at [path], creating maps and lists on the way, and
  /// notifies the subscriptions that overlap it. Throws [StateError] on an
  /// invalid path.
  ///
  /// A write to a linked key goes to the store it is linked to. A write of
  /// the whole `state` root keeps the linked keys it does not mention and
  /// sends the ones it mentions to their stores.
  void write(TramaPath path, Object? value) {
    if (path.isEmpty) {
      throw StateError('empty path');
    }
    if (path.length == 1 && value is! Map<String, Object?>) {
      throw StateError('the root "${path[0]}" must be a map');
    }
    final other = _linkOf(path);
    if (other != null) {
      other.write(path, value);
      return;
    }
    if (_links.isNotEmpty &&
        path.length == 1 &&
        path[0] == Protocol.stateRoot) {
      final all = value! as Map<String, Object?>;
      batch(() {
        for (final key in _links.keys) {
          if (all.containsKey(key)) {
            _links[key]!.write([Protocol.stateRoot, key], all[key]);
          }
        }
        _writeLocal(
          path,
          {...all}..removeWhere((k, _) => _links.containsKey(k)),
        );
      });
      return;
    }
    _writeLocal(path, value);
  }

  void _writeLocal(TramaPath path, Object? value) {
    final old = _peekLocal(path);
    if (identical(old, value) || (tramaIsPrimitive(value) && old == value)) {
      return;
    }
    _root = _assign(_root, path, 0, value)! as Map<String, Object?>;
    _notify(path);
  }

  /// Replaces the [state] and [env] roots in one batch.
  void reset({Map<String, Object?>? state, Map<String, Object?>? env}) {
    batch(() {
      if (state != null) write(const [Protocol.stateRoot], state);
      if (env != null) write(const [Protocol.envRoot], env);
    });
  }

  /// Runs [body] and notifies each affected subscription once at the end
  /// (once per store, when [body] also writes linked keys).
  void batch(void Function() body) {
    if (_links.isNotEmpty) {
      final others = {..._links.values}.toList();
      void nest(int index) {
        if (index == others.length) return _batch(body);
        others[index].batch(() => nest(index + 1));
      }

      nest(0);
      return;
    }
    _batch(body);
  }

  void _batch(void Function() body) {
    _batchDepth++;
    try {
      body();
    } finally {
      _batchDepth--;
      if (_batchDepth == 0 && _pending.isNotEmpty) {
        final pending = _pending.toList();
        _pending.clear();
        _call(pending);
      }
    }
  }

  /// Calls [listener] whenever a write overlaps one of [deps].
  Subscription subscribe(List<TramaPath> deps, void Function() listener) {
    if (_links.isEmpty) return _subscribeLocal(deps, listener);
    final local = <TramaPath>[];
    final remote = <TramaStore, List<TramaPath>>{};
    for (final dep in deps) {
      final other = _linkOf(dep);
      if (other != null) {
        (remote[other] ??= []).add(dep);
        continue;
      }
      local.add(dep);
      if (dep.length == 1 && dep[0] == Protocol.stateRoot) {
        _links.forEach((key, other) {
          (remote[other] ??= []).add([Protocol.stateRoot, key]);
        });
      }
    }
    if (remote.isEmpty) return _subscribeLocal(deps, listener);
    final parts = [
      for (final MapEntry(key: other, value: paths) in remote.entries)
        other.subscribe(paths, listener),
    ];
    late final Subscription subscription;
    subscription = Subscription._(this, local, listener, () {
      for (final part in parts) {
        part.cancel();
      }
      _linked.remove(subscription);
    });
    for (final dep in local) {
      (_buckets[_bucket(dep)] ??= {}).add(subscription);
    }
    _linked.add(subscription);
    return subscription;
  }

  Subscription _subscribeLocal(
    List<TramaPath> deps,
    void Function() listener,
  ) {
    final subscription = Subscription._(this, deps, listener);
    for (final dep in deps) {
      (_buckets[_bucket(dep)] ??= {}).add(subscription);
    }
    return subscription;
  }

  /// Calls [onChange] with the new value of [evaluate] whenever the paths
  /// it read change and the value it gives is another one (`==` for
  /// texts, numbers, booleans and `null`; the same instance for lists and
  /// maps, which a write always replaces).
  ///
  /// [evaluate] records the paths it reads in the [Tracker] it gets, as
  /// `TramaSession.evaluate` does; it runs once now and again after each
  /// overlapping write, following the paths it reads each time. When it
  /// throws, the value is `null`.
  ///
  /// ```dart
  /// final subscription = store.watch(
  ///   (tracker) => store.read(['state', 'cart', 'total'], tracker),
  ///   (total) => print('total: $total'),
  /// );
  /// ```
  Subscription watch(
    Object? Function(Tracker tracker) evaluate,
    void Function(Object? value) onChange,
  ) {
    final watch = _Watch(this, evaluate, onChange);
    return Subscription._(null, const [], () {}, watch.cancel);
  }

  void _remove(Subscription subscription) {
    for (final dep in subscription._deps) {
      final key = _bucket(dep);
      final bucket = _buckets[key];
      if (bucket == null) continue;
      bucket.remove(subscription);
      if (bucket.isEmpty) _buckets.remove(key);
    }
    _pending.remove(subscription);
  }

  String _bucket(TramaPath path) =>
      path.length >= 2 ? '${path[0]}/${path[1]}' : '${path[0]}/';

  void _notify(TramaPath written) {
    final affected = <Subscription>{};
    if (written.length == 1) {
      final prefix = '${written[0]}/';
      _buckets.forEach((key, bucket) {
        if (key.startsWith(prefix)) affected.addAll(bucket);
      });
    } else {
      final whole = _buckets['${written[0]}/'];
      if (whole != null) affected.addAll(whole);
      final bucket = _buckets[_bucket(written)];
      if (bucket != null) {
        for (final subscription in bucket) {
          for (final dep in subscription._deps) {
            if (_overlaps(dep, written)) {
              affected.add(subscription);
              break;
            }
          }
        }
      }
    }
    if (affected.isEmpty) return;
    if (_batchDepth > 0) {
      _pending.addAll(affected);
      return;
    }
    _call(affected.toList());
  }

  void _call(List<Subscription> subscriptions) {
    Object? first;
    StackTrace? firstStack;
    for (final subscription in subscriptions) {
      if (!subscription._active) continue;
      try {
        subscription._listener();
      } catch (error, stackTrace) {
        final sink = onListenerError;
        if (sink != null) {
          sink(error, stackTrace);
        } else if (first == null) {
          first = error;
          firstStack = stackTrace;
        }
      }
    }
    if (first != null) Error.throwWithStackTrace(first, firstStack!);
  }

  Object? _assign(Object? node, TramaPath path, int index, Object? value) {
    if (index == path.length) return value;
    final segment = path[index];
    final where = formatPath(path.sublist(0, index));
    if (node is List || (node == null && segment is int)) {
      if (segment is! int) {
        throw StateError(
          '"$where" is a list and does not accept the key "$segment"',
        );
      }
      final list = node is List ? List<Object?>.of(node) : <Object?>[];
      if (segment < 0 || segment > list.length) {
        throw StateError('index $segment out of the list "$where"');
      }
      if (segment == list.length) list.add(null);
      list[segment] = _assign(list[segment], path, index + 1, value);
      return list;
    }
    if (node != null && node is! Map) {
      throw StateError('"$where" is neither a map nor a list');
    }
    final map = node is Map
        ? Map<String, Object?>.from(node)
        : <String, Object?>{};
    final key = segment is String ? segment : '$segment';
    map[key] = _assign(map[key], path, index + 1, value);
    return map;
  }
}

final class _Watch {
  _Watch(this._store, this._evaluate, this._onChange) {
    _last = _run();
  }

  final TramaStore _store;
  final Object? Function(Tracker tracker) _evaluate;
  final void Function(Object? value) _onChange;
  Subscription? _inner;
  Object? _last;
  bool _cancelled = false;

  Object? _run() {
    final tracker = Tracker();
    Object? value;
    try {
      value = _evaluate(tracker);
    } on Object {
      value = null;
    }
    tracker.close();
    _inner?.cancel();
    _inner = _store.subscribe(tracker.deps, _changed);
    return value;
  }

  void _changed() {
    if (_cancelled) return;
    final value = _run();
    final last = _last;
    if (identical(value, last) || (tramaIsPrimitive(value) && value == last)) {
      return;
    }
    _last = value;
    _onChange(value);
  }

  void cancel() {
    _cancelled = true;
    _inner?.cancel();
  }
}
