import '../../domain/protocol/path.dart';
import '../actions/action_call.dart';

/// A write to the state on its way through the [StateMiddleware]s.
final class StateWrite {
  /// Creates the write of [value] at [segments].
  const StateWrite(
    this.segments, {
    this.old,
    this.value,
    this.screen,
    this.state = StateAccess.none,
  });

  /// Returned by a middleware (or by `next`) to drop the write.
  static const Object veto = _Veto();

  /// The written path inside the state, as `['carrinho', 'itens', 0]`;
  /// empty when the whole state is replaced.
  final TramaPath segments;

  /// The value at the path before the write.
  final Object? old;

  /// The value about to be written.
  final Object? value;

  /// The id of the screen being written, when known.
  final String? screen;

  /// The state of the session being written. During the middleware, reads
  /// see the value before this write; a microtask scheduled here sees the
  /// final one.
  final StateAccess state;

  /// The path as text, as `carrinho.itens[0]`; empty for the whole state.
  String get path => formatPath(segments);

  /// The top-level state key, or `null` when the whole state is replaced.
  String? get key => segments.isEmpty ? null : '${segments.first}';

  /// The same write with another [value].
  StateWrite withValue(Object? value) => StateWrite(
    segments,
    old: old,
    value: value,
    screen: screen,
    state: state,
  );
}

final class _Veto {
  const _Veto();

  @override
  String toString() => 'StateWrite.veto';
}

/// The rest of a [StatePipeline] after the current middleware.
typedef StateNext = Object? Function(StateWrite write);

/// A step around every write to the state: `set`, `bind`, `state.write`
/// of an action and `controller.write`. `setEnv`, `replace` and session
/// hooks restoring values do not go through it, and reads never do.
///
/// Unlike the other middlewares, this one is **synchronous**: a write is
/// visible right after `set` returns, and an asynchronous step would change
/// that. Return the value to store (the one [next] returned, or another),
/// or [StateWrite.veto] to drop the write. Slow work, such as persisting,
/// is started here and not awaited.
///
/// ```dart
/// final digitsOnly = StateMiddleware.of((write, next) {
///   if (write.key == 'phone' && write.value is String) {
///     return next(write.withValue(
///       (write.value! as String).replaceAll(RegExp(r'[^0-9]'), ''),
///     ));
///   }
///   if (write.key == 'locked') return StateWrite.veto;
///   return next(write);
/// });
/// registry.stateMiddleware(digitsOnly);
/// ```
abstract interface class StateMiddleware {
  /// Middleware from a function, for small cases and tests.
  const factory StateMiddleware.of(
    Object? Function(StateWrite write, StateNext next) handle,
  ) = _FunctionStateMiddleware;

  /// Handles [write]; [next] runs the inner middlewares and returns the
  /// value they settled on.
  Object? handle(StateWrite write, StateNext next);
}

final class _FunctionStateMiddleware implements StateMiddleware {
  const _FunctionStateMiddleware(this._handle);

  final Object? Function(StateWrite write, StateNext next) _handle;

  @override
  Object? handle(StateWrite write, StateNext next) => _handle(write, next);
}

/// [StateMiddleware]s composed once. The first one is the outermost; the
/// terminal returns the value of the write it receives. The registry
/// builds it in `freeze`; it is public for tests and custom stores.
final class StatePipeline {
  /// Composes [middlewares]; the list is copied.
  StatePipeline(List<StateMiddleware> middlewares)
    : length = middlewares.length,
      _entry = _compose(List.of(middlewares));

  /// How many middlewares run.
  final int length;

  final StateNext _entry;

  /// Whether no middleware runs.
  bool get isEmpty => length == 0;

  /// The value to store for [write], or [StateWrite.veto].
  Object? call(StateWrite write) => _entry(write);

  static Object? _terminal(StateWrite write) => write.value;

  static StateNext _compose(List<StateMiddleware> middlewares) {
    StateNext next = _terminal;
    for (final middleware in middlewares.reversed) {
      final inner = next;
      next = (write) => middleware.handle(write, inner);
    }
    return next;
  }
}
