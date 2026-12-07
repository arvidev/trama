import '../expr/ast.dart';
import 'document.dart';

/// A step of an action list, decoded from one object of a `do` list.
///
/// `set`, `if`, `run`, `return` and `emit` are the control flow grammar of
/// the protocol, run by the SDK itself; a step with `target` is a
/// [MethodStep] on a node; any other `do` is a [CallStep] to an action
/// registered by the app (including the SDK effects: `fetch` and the
/// navigation actions).
///
/// Every step accepts the common keys `as` (only `run` and registered
/// actions), `onError` and `finally`:
///
/// ```json
/// {"do": "app.pay", "amount": {"$": "total"}, "as": "receipt",
///  "onError": [{"do": "set", "path": "failure", "value": {"$": "error.message"}}],
///  "finally": [{"do": "set", "path": "paying", "value": false}]}
/// ```
///
/// A step that fails without `onError` reports a `TramaError` of kind
/// `action` and ends the sequence; with `onError` the sequence goes on with
/// `as` set to `null`. A failure inside a `run` or an `if` that no inner
/// step handles is a failure of that `run` or `if`: its `onError` runs with
/// the `error` of the inner step, and the calling sequence goes on.
sealed class ActionStep {
  /// Base constructor for the subtypes.
  const ActionStep({
    required this.location,
    this.resultName,
    this.onError,
    this.finallySteps,
    this.ignoredKeys = const [],
  });

  /// The JSON path of the step, such as `root.on.tap[0]`.
  final String location;

  /// The `as` name: holds the result of the step for the next steps of the
  /// same list. `null` after a handled failure.
  final String? resultName;

  /// `onError`: runs when the step fails, with
  /// `error = {type, message, data}` in scope; for `run` and `if`, also
  /// when a step inside fails without its own `onError`. Not run when the
  /// sequence is cancelled.
  final List<ActionStep>? onError;

  /// `finally`: always runs after the step, on success, failure (after
  /// `onError`) or cancellation. It sees neither `as` nor `error`; a
  /// failure inside it is reported and does not change the outcome of the
  /// step (a `return` of the step still returns).
  final List<ActionStep>? finallySteps;

  /// Reserved keys (`$...`) the reader does not know and ignored.
  final List<String> ignoredKeys;

  /// The value of `do`, such as `set` or `app.toast`.
  String get name;

  /// Visits this step and all the nested ones (`then`, `else`, `onError`,
  /// `finally`).
  void visit(void Function(ActionStep step) visitor) {
    visitor(this);
    if (this case IfStep(:final then, :final otherwise)) {
      for (final step in [...then, ...otherwise]) {
        step.visit(visitor);
      }
    }
    for (final step in [...?onError, ...?finallySteps]) {
      step.visit(visitor);
    }
  }

  /// Visits the expressions of this step, without the nested steps.
  void visitExpressions(void Function(TramaExpr expr) visitor) {
    switch (this) {
      case SetStep(:final path, :final value):
        visitor(path);
        value.visitExpressions(visitor);
      case IfStep(:final condition):
        visitor(condition);
      case RunStep(:final args):
        args?.visitExpressions(visitor);
      case ReturnStep(:final value):
        value?.visitExpressions(visitor);
      case EmitStep(:final event, :final data):
        event.visitExpressions(visitor);
        data?.visitExpressions(visitor);
      case CallStep(:final args) || MethodStep(:final args):
        for (final value in args.values) {
          value.visitExpressions(visitor);
        }
    }
  }
}

/// `{"do": "set", "path": ..., "value": ...}`: writes the state.
///
/// ```json
/// {"do": "set", "path": "cart.items[0].qty", "value": {"$": "qty + 1"}}
/// ```
///
/// The write goes through the `StateMiddleware`s and is visible to the next
/// step right away. `env` and `params` are read-only.
final class SetStep extends ActionStep {
  /// Creates a `set` step.
  const SetStep({
    required super.location,
    required this.path,
    required this.value,
    super.onError,
    super.finallySteps,
    super.ignoredKeys,
  });

  /// The state path to write, as an expression (`count`, `items[i].done`,
  /// or the alias of a `for` item).
  final TramaExpr path;

  /// The value to write.
  final TramaValue value;

  @override
  String get name => 'set';
}

/// `{"do": "if", "when": ..., "then": [...], "else": [...]}`: branches on a
/// condition. `when` is an expression string, `{"$": ...}`, `true` or
/// `false`.
///
/// ```json
/// {"do": "if", "when": "count > 0", "then": [...], "else": [...]}
/// ```
final class IfStep extends ActionStep {
  /// Creates an `if` step.
  const IfStep({
    required super.location,
    required this.condition,
    this.then = const [],
    this.otherwise = const [],
    super.onError,
    super.finallySteps,
    super.ignoredKeys,
  });

  /// `when`: the condition.
  final TramaExpr condition;

  /// The steps run when [condition] is true.
  final List<ActionStep> then;

  /// `else`: the steps run otherwise.
  final List<ActionStep> otherwise;

  @override
  String get name => 'if';
}

/// `{"do": "run", "name": ..., "args": {...}, "as": ...}`: runs a named
/// action of the document (`actions.<name>`); `as` receives the value of
/// its `return`.
///
/// The named action does not see the variables of its caller: only `args`
/// (as locals), the state, `env`, `params` and functions.
///
/// ```json
/// {"do": "run", "name": "load", "args": {"id": {"$": "params.id"}}, "as": "data"}
/// ```
final class RunStep extends ActionStep {
  /// Creates a `run` step.
  const RunStep({
    required super.location,
    required this.action,
    this.args,
    super.resultName,
    super.onError,
    super.finallySteps,
    super.ignoredKeys,
  });

  /// The name of the document action.
  final String action;

  /// The arguments, visible to the action as locals.
  final TramaValue? args;

  @override
  String get name => 'run';
}

/// `{"do": "return", "value": ...}`: ends the named action and hands the
/// value to the `as` of the `run` that called it. In `on.popRequest`,
/// `return true` lets the screen close; in other events it only stops the
/// list (and validation reports `return-outside-action`).
final class ReturnStep extends ActionStep {
  /// Creates a `return` step.
  const ReturnStep({
    required super.location,
    this.value,
    super.onError,
    super.finallySteps,
    super.ignoredKeys,
  });

  /// The returned value; `null` when absent.
  final TramaValue? value;

  @override
  String get name => 'return';
}

/// `{"do": "emit", "name": ..., "data": ...}`: an event for the host app,
/// delivered to `TramaSession.onEvent` as a `TramaEvent` and to the
/// observers as `EventEmitted`.
///
/// ```json
/// {"do": "emit", "name": "order_viewed", "data": {"id": {"$": "params.id"}}}
/// ```
///
/// With `"sensitive": true`, observers get `[REDACTED]` as the data; the
/// app (`onEvent`) still gets it.
final class EmitStep extends ActionStep {
  /// Creates an `emit` step.
  const EmitStep({
    required super.location,
    required this.event,
    this.data,
    this.sensitive = false,
    super.onError,
    super.finallySteps,
    super.ignoredKeys,
  });

  /// The event name.
  final TramaValue event;

  /// The event data.
  final TramaValue? data;

  /// `"sensitive"`: whether [data] is personal data or a secret, hidden
  /// from observers.
  final bool sensitive;

  @override
  String get name => 'emit';
}

/// An action registered by the app, such as
/// `{"do": "app.toast", "message": ...}`, or one of the SDK effects:
/// `fetch` and the navigation actions. Every key besides `do`, `as`,
/// `onError` and `finally` is an argument; the handler receives them
/// evaluated in `ActionCall.args`.
final class CallStep extends ActionStep {
  /// Creates a call step.
  const CallStep({
    required super.location,
    required this.name,
    this.args = const {},
    this.rawArgs = const {},
    super.resultName,
    super.onError,
    super.finallySteps,
    super.ignoredKeys,
  });

  @override
  final String name;

  /// The arguments by name.
  final Map<String, TramaValue> args;

  /// The arguments as written in the JSON. An argument of type
  /// `PropType.node` is read from here as a node (`DocumentCodec.node`),
  /// not evaluated as a value.
  final Map<String, Object?> rawArgs;
}

/// A call to a method of a node on screen: a step with `target`, the `id`
/// of the node, as `{"do": "animateTo", "target": "orderList", "offset":
/// 0}`.
///
/// The component of the node declares its methods (`ComponentSpec.methods`)
/// and its builder runs them; validation checks that [target] names a
/// node of the document (`target-unknown`) whose component has the method
/// (`method-unknown`), and the arguments as those of an action. At run
/// time, a node that is not on screen fails the step with `error.type`
/// `target-unknown`.
final class MethodStep extends ActionStep {
  /// Creates a method step.
  const MethodStep({
    required super.location,
    required this.name,
    required this.target,
    this.args = const {},
    super.resultName,
    super.onError,
    super.finallySteps,
    super.ignoredKeys,
  });

  /// The method, such as `animateTo` or `requestFocus`.
  @override
  final String name;

  /// The `id` of the node.
  final String target;

  /// The arguments by name.
  final Map<String, TramaValue> args;
}
