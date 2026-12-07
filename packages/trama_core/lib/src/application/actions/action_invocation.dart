import 'dart:async';

import '../../domain/contract/specs.dart';
import '../../domain/errors.dart';
import '../registry/definitions.dart';
import 'action_call.dart';

/// A call of a registered action on its way through the
/// `ActionMiddleware`s: name, arguments, spec, state, context and
/// cancellation.
///
/// The spec `timeout` applies inside the pipeline, around the handler only:
/// a middleware that asks for confirmation is not cut by it, and a retry
/// middleware sees the `timeout` failure and may call `next` again, each
/// attempt with a fresh deadline.
///
/// ```dart
/// registry.actionMiddleware(ActionMiddleware.of((invocation, next) async {
///   if (invocation.name == 'shop.pay' && !await confirmDialog()) {
///     throw ActionException('cancelled by the user', type: 'cancelled');
///   }
///   return next(invocation);
/// }));
/// ```
final class ActionInvocation {
  /// Creates the invocation of [definition] with [args].
  ActionInvocation({
    required this.definition,
    this.args = const {},
    this.state = StateAccess.none,
    this.context = ActionContext.none,
    this.screen,
    this.ports = ActionPorts.none,
    CancelToken? token,
  }) : _token = token ?? CancelToken();

  /// The registered action: spec and handler.
  final ActionDefinition definition;

  /// The evaluated arguments.
  final Map<String, Object?> args;

  /// Read and write access to the state of the screen that fired the action.
  final StateAccess state;

  /// The renderer context of whoever fired the action.
  final ActionContext context;

  /// The id of the screen that fired the action, when known.
  final String? screen;

  /// The named services and the navigation of the app.
  final ActionPorts ports;

  final CancelToken _token;

  /// The action name.
  String get name => definition.spec.name;

  /// The action contract.
  ActionSpec get spec => definition.spec;

  /// Completes when the sequence that fired the action is cancelled.
  Future<void> get cancelled => _token.cancelled;

  /// Whether the sequence that fired the action was cancelled.
  bool get isCancelled => _token.isCancelled;

  /// The same invocation with other [args] or another [context].
  ActionInvocation copyWith({
    Map<String, Object?>? args,
    ActionContext? context,
  }) => ActionInvocation(
    definition: definition,
    args: args ?? this.args,
    state: state,
    context: context ?? this.context,
    screen: screen,
    ports: ports,
    token: _token,
  );
}

/// The terminal of the action pipeline: runs the handler of [invocation]
/// under the spec `timeout`.
Future<Object?> invokeActionHandler(ActionInvocation invocation) async =>
    runActionHandler(
      invocation.definition,
      invocation.args,
      invocation.state,
      invocation.context,
      invocation._token,
      invocation.ports,
    );

/// Runs the handler of [definition]; with a spec `timeout`, a late handler
/// is cancelled and fails with `type: timeout`. A synchronous handler
/// returns its value directly.
FutureOr<Object?> runActionHandler(
  ActionDefinition definition,
  Map<String, Object?> args,
  StateAccess state,
  ActionContext context,
  CancelToken token, [
  ActionPorts ports = ActionPorts.none,
]) {
  final spec = definition.spec;
  final timeout = spec.timeout;
  final signal = timeout == null ? token : CancelToken.child(token);
  final outcome = definition.handler(
    ActionCall(
      name: spec.name,
      args: args,
      state: state,
      context: context,
      ports: ports,
      token: signal,
    ),
  );
  if (outcome is! Future<Object?> || timeout == null) return outcome;
  return outcome.timeout(
    timeout,
    onTimeout: () {
      signal.cancel();
      throw ActionException(
        'action "${spec.name}" timed out after ${timeout.inMilliseconds} ms',
        type: 'timeout',
      );
    },
  );
}
