import 'dart:async';

import '../../domain/protocol/document.dart';
import '../../domain/values.dart';
import '../eval/scope.dart';
import '../ports/navigator.dart';
import 'action_ports.dart';
import 'cancel.dart';

export '../ports/navigator.dart' show ActionContext;
export 'action_ports.dart';
export 'cancel.dart';

/// An event a screen emitted with `emit`, delivered to the app through
/// `TramaSession.onEvent` (in Flutter, `TramaFlutter.onEvent`).
///
/// ```dart
/// TramaSession(
///   document: document,
///   onEvent: (event) {
///     if (event.name == 'paid') analytics.log('paid', event.data);
///   },
/// );
/// ```
class TramaEvent {
  /// An event named [name] carrying [data].
  const TramaEvent(this.name, this.data);

  /// The event name, as written in `emit`.
  final String name;

  /// The payload of the event, already evaluated.
  final Object? data;
}

/// Reads and writes on the state of the screen that fired the action,
/// handed to a handler as `ActionCall.state`.
///
/// ```dart
/// final class AddToCartHandler extends TramaActionHandler<AddToCart> {
///   const AddToCartHandler();
///
///   @override
///   Object? handle(AddToCart action, ActionCall call) {
///     final count = call.state.read('cart.count') as int? ?? 0;
///     call.state.write('cart.count', count + 1);
///     return null;
///   }
/// }
/// ```
abstract interface class StateAccess {
  /// Access with no state: reads give `null`, writes throw [StateError].
  static const StateAccess none = _NoState();

  /// Reads a path of the state, of `env` or of `params`, such as `items[0].name`.
  Object? read(String path);

  /// Writes a path of the state; `env` and `params` are read-only.
  void write(String path, Object? value);
}

/// The feeds of the screen that fired an action: what `loadMore` and
/// `refresh` reach through [ActionCall.state] when the state is the one of
/// a session.
abstract interface class FeedAccess {
  /// Loads the next page of [feed]; completes when it comes or fails.
  Future<void> loadMore(String feed, ActionContext context);

  /// Loads [feed] again from the first page; completes when it comes or
  /// fails.
  Future<void> refresh(String feed, ActionContext context);
}

class _NoState implements StateAccess {
  const _NoState();

  @override
  Object? read(String path) => null;

  @override
  void write(String path, Object? value) =>
      throw StateError('the action has no state to write to');
}

/// A call to a registered action: name, evaluated arguments, state and the
/// context of whoever fired it. It is what an [ActionHandler] receives.
///
/// - [args] holds the arguments already evaluated (expressions resolved);
///   [string], [number] and [flag] read them with the protocol rules.
/// - [state] reads and writes the state of the screen.
/// - [context] carries the renderer (in Flutter, the `BuildContext` and the
///   navigator).
/// - [ports] reaches the named services and the navigation pipeline.
/// - [cancelled] and [isCancelled] tell when the sequence was cancelled
///   (`dispose`, `restart`, timeout); the result is then discarded, so a
///   long handler may stop early.
///
/// ```dart
/// final class UploadHandler extends TramaActionHandler<Upload> {
///   const UploadHandler(this.uploader);
///
///   final Uploader uploader;
///
///   @override
///   Future<Object?> handle(Upload action, ActionCall call) async {
///     final task = uploader.start(action.path.value!);
///     call.cancelled.then((_) => task.stop()).ignore();
///     final url = await task.done;
///     call.state.write('uploaded', true);
///     return {'url': url};
///   }
/// }
/// ```
class ActionCall {
  /// A call to [name] with [args]; [token] is the cancellation of the
  /// sequence that made the call.
  ActionCall({
    required this.name,
    this.args = const {},
    this.state = StateAccess.none,
    this.context = ActionContext.none,
    this.ports = ActionPorts.none,
    CancelToken? token,
  }) : _token = token ?? CancelToken();

  /// The registered name of the action, such as `app.toast`.
  final String name;

  /// The arguments, already evaluated.
  final Map<String, Object?> args;

  /// The state of the screen that fired the action.
  final StateAccess state;

  /// What the renderer offers besides the state, such as the navigator.
  final ActionContext context;

  /// The named services and the navigation of the app.
  final ActionPorts ports;
  final CancelToken _token;

  /// Completes when the sequence that called the action is cancelled
  /// (`dispose` of the screen, `restart` of the event or timeout). The result
  /// is then discarded.
  Future<void> get cancelled => _token.cancelled;

  /// Whether the sequence that called the action was cancelled.
  bool get isCancelled => _token.isCancelled;

  /// The cancellation as a signal to hand on, as `fetch` does in
  /// `TramaRequest.cancellation`.
  CancelSignal get cancellation => _token;

  /// The argument [key], or `null`.
  Object? operator [](String key) => args[key];

  /// The argument [key] of type `PropType.node` (the `child` of
  /// `showDialog`): the node and the scope of the caller, or `null` when
  /// absent.
  NodeArgument? node(String key) => switch (args[key]) {
    final NodeArgument node => node,
    _ => null,
  };

  /// The argument [key] with locals (`ActionSpec.locals`) as a function
  /// that evaluates its expression with the given locals, or `null` when
  /// absent.
  ///
  /// ```dart
  /// final selectable = call.expression('selectableDayPredicate');
  /// showDatePicker(
  ///   selectableDayPredicate: selectable == null
  ///       ? null
  ///       : (day) => tramaTruthy(selectable({'day': isoDate(day)})),
  ///   ...
  /// );
  /// ```
  Object? Function(Map<String, Object?> locals)? expression(String key) =>
      switch (args[key]) {
        final LocalsArgument argument => argument.evaluate,
        _ => null,
      };

  /// The argument [key] as text, or `null` when absent.
  String? string(String key) {
    final value = args[key];
    return value == null ? null : tramaString(value);
  }

  /// The argument [key] when it is a number, otherwise `null`.
  num? number(String key) {
    final value = args[key];
    return value is num ? value : null;
  }

  /// The argument [key] by the truthiness rules of expressions.
  bool flag(String key) => tramaTruthy(args[key]);
}

/// The implementation of a registered action. What it returns is
/// normalized to JSON and goes to `as`: JSON types pass, an enum becomes
/// its `name`, a `DateTime` an ISO-8601 text, an object with `toJson()`
/// its result, and maps and lists are normalized recursively. Any other
/// value fails the step with `error.type` `action`. Throw an
/// `ActionException` to hand a typed error to `onError`.
typedef ActionHandler = FutureOr<Object?> Function(ActionCall call);

/// The value an action receives for an argument of type `PropType.node`
/// (the `child` of `showDialog`): the parsed [node], not evaluated, and the
/// [scope] of the step that called the action, so the node shown reads the
/// same locals (`item` of a `for`, `event`) and the state of the screen.
final class NodeArgument {
  /// Wraps [node] with the [scope] of the caller.
  const NodeArgument(this.node, this.scope);

  /// The node to show.
  final TramaNode node;

  /// The locals of the step that called the action.
  final Scope scope;

  @override
  String toString() => 'NodeArgument(${node.location})';
}

/// The value an action receives for an argument with locals
/// (`ActionSpec.locals`): its expression, not evaluated, with the scope of
/// the step that called the action. Read it with [ActionCall.expression].
final class LocalsArgument {
  /// Wraps [evaluate], which evaluates the expression with the locals it
  /// gets on top of the scope of the caller.
  const LocalsArgument(this.evaluate);

  /// Evaluates the expression with [locals] (by the names of
  /// `ActionSpec.locals`).
  final Object? Function(Map<String, Object?> locals) evaluate;

  @override
  String toString() => 'LocalsArgument';
}
