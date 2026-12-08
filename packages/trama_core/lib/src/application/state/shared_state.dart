import '../../domain/expr/ast.dart';
import '../../domain/protocol/protocol.dart';
import '../eval/evaluator.dart';
import 'store.dart';

/// State that several screens open at the same time share: the fragments
/// of one page, or the page and a sheet over it.
///
/// A document lists the state keys it accepts from outside in `shared`
/// (the `shared` getter of a `Screen` in the DSL) and declares them in `state` as
/// usual. A session opened with a shared state reads and writes those keys
/// here, so a write in one fragment rebuilds the nodes that read the same
/// path in every fragment. Without it, the keys are local and start with
/// the value of the document: the fragment works alone and in tests.
///
/// ```dart
/// final checkout = TramaSharedState({
///   'cart': {'items': [], 'total': 0},
/// });
///
/// final summary = TramaSession(document: summaryDocument, shared: checkout);
/// final items = TramaSession(document: itemsDocument, shared: checkout);
///
/// checkout.write('cart.coupon', 'WELCOME');
/// items.read('cart.coupon'); // WELCOME
/// ```
///
/// A key the shared state does not have yet takes the initial value of the
/// first document that opens with it. The app reads and writes it with
/// [read], [write] and [listen] (`watch` in Flutter). The state
/// middlewares and observers of a screen see the writes made by that
/// screen; writes made here go straight to the state.
final class TramaSharedState {
  /// A shared state starting with [initial], a map of state keys.
  TramaSharedState([Map<String, Object?> initial = const {}])
    : _store = TramaStore(state: Map<String, Object?>.of(initial)) {
    _evaluator = Evaluator(store: _store, functions: const {});
  }

  final TramaStore _store;
  late final Evaluator _evaluator;

  /// An unmodifiable snapshot of the shared keys and their values.
  Map<String, Object?> get snapshot => Map.unmodifiable(_store.state);

  /// Whether the key [key] has a value (given here or by a screen).
  bool contains(String key) => _store.state.containsKey(key);

  /// Reads [path], such as `cart.total` or `cart.items[0].name`.
  Object? read(String path) =>
      _evaluator.eval(TramaExpr.parse(path), Evaluator.rootScope);

  /// Writes [value] at [path] (such as `cart.coupon`); the nodes that read
  /// it rebuild, in every screen linked to the key. Throws [ArgumentError]
  /// for a path outside the state.
  void write(String path, Object? value) {
    final target = _evaluator.tryPath(
      TramaExpr.parse(path),
      Evaluator.rootScope,
    );
    if (target == null ||
        target.length < 2 ||
        target[0] != Protocol.stateRoot) {
      throw ArgumentError.value(path, 'path', 'write a key of the state');
    }
    _store.write(target, value);
  }

  /// Calls [onChange] with the new value of [path] whenever it changes;
  /// cancel the returned [Subscription] when you stop listening.
  ///
  /// ```dart
  /// final subscription = checkout.listen('cart.total', (total) {
  ///   badge.value = total;
  /// });
  /// ```
  Subscription listen(String path, void Function(Object? value) onChange) {
    final expr = TramaExpr.parse(path);
    return _store.watch(
      (tracker) => _evaluator.eval(expr, Evaluator.rootScope, tracker),
      onChange,
    );
  }
}

/// The store of [shared], for the sessions that link to it. Not exported.
TramaStore sharedStoreOf(TramaSharedState shared) => shared._store;
