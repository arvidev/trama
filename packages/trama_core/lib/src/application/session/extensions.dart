import '../actions/action_invocation.dart';
import '../actions/action_ports.dart';
import '../eval/evaluator.dart';
import '../ports/middleware.dart';
import '../ports/debugger.dart';
import '../ports/middlewares.dart';
import '../ports/observer.dart';
import '../ports/session_hook.dart';
import '../ports/state_middleware.dart';
import '../redaction/redactor.dart';

/// What the app plugs into every session: the action and state pipelines,
/// the observers and the [redactor] that hides personal data from them,
/// the session hooks, the [ports] (services and navigation) the actions
/// reach, the [limits] of the expressions and the [debugger] of tools.
///
/// `TramaRegistry.freeze` builds it once (`RegistrySnapshot.extensions`);
/// sessions and their `defer` children share it. Build one by hand only in
/// tests of a single middleware:
///
/// ```dart
/// final session = TramaSession(
///   document: document,
///   extensions: TramaExtensions(observers: [RecordingObserver()]),
/// );
/// ```
final class TramaExtensions {
  /// Composes the pipelines once. An empty list leaves that point on the
  /// direct path, without allocations per call.
  factory TramaExtensions({
    List<ActionMiddleware> actions = const [],
    List<StateMiddleware> state = const [],
    List<TramaObserver> observers = const [],
    TramaRedactor? redactor,
    List<SessionHook> hooks = const [],
    ActionPorts ports = ActionPorts.none,
    EvaluationLimits limits = EvaluationLimits.standard,
    TramaDebugger? debugger,
  }) => TramaExtensions._(
    actions: actions.isEmpty ? null : Pipeline(actions, invokeActionHandler),
    state: state.isEmpty ? null : StatePipeline(state),
    observers: List.unmodifiable(observers),
    redactor: redactor,
    hooks: List.unmodifiable(hooks),
    ports: ports,
    limits: limits,
    debugger: debugger,
  );

  const TramaExtensions._({
    this.actions,
    this.state,
    this.observers = const [],
    TramaRedactor? redactor,
    this.hooks = const [],
    this.ports = ActionPorts.none,
    this.limits = EvaluationLimits.standard,
    this.debugger,
  }) : _redactor = redactor;

  /// No middleware, observer or hook.
  static const none = TramaExtensions._();

  /// The action pipeline, or `null` when no `ActionMiddleware` was given.
  final Pipeline<ActionInvocation, Object?>? actions;

  /// The state pipeline, or `null` when no [StateMiddleware] was given.
  final StatePipeline? state;

  /// The observers, in registration order.
  final List<TramaObserver> observers;

  /// What hides personal data and secrets from the [observers] and from
  /// `onError`; [TramaRedactor.standard] unless another was given.
  TramaRedactor get redactor => _redactor ?? TramaRedactor.standard;
  final TramaRedactor? _redactor;

  /// The session hooks, in registration order.
  final List<SessionHook> hooks;

  /// The services and the navigation pipeline the actions reach.
  final ActionPorts ports;

  /// The budget of each evaluation of an expression.
  final EvaluationLimits limits;

  /// What the interpreter calls around every step, or `null` (the
  /// default): breakpoints and step lists of tools such as DevTools.
  final TramaDebugger? debugger;

  /// These extensions with [debugger] in place of the current one; the
  /// pipelines are shared, not composed again.
  ///
  /// ```dart
  /// final session = TramaSession(
  ///   document: document,
  ///   extensions: snapshot.extensions.withDebugger(stepLog),
  /// );
  /// ```
  TramaExtensions withDebugger(TramaDebugger? debugger) => TramaExtensions._(
    actions: actions,
    state: state,
    observers: observers,
    redactor: _redactor,
    hooks: hooks,
    ports: ports,
    limits: limits,
    debugger: debugger,
  );
}
