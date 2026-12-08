import '../../domain/contract/specs.dart';
import '../actions/action_call.dart';
import '../eval/evaluator.dart';

/// A host or built-in function: the contract and the implementation together.
///
/// The implementation receives the evaluated arguments as a list and must
/// return a JSON-like value, without side effects: expressions are
/// evaluated again on every render.
///
/// ```dart
/// const moneySpec = FunctionSpec('shop.money', minArgs: 1, maxArgs: 2);
///
/// final money = FunctionDefinition(moneySpec, (args) {
///   final amount = args.first;
///   return amount is num ? 'USD ${amount.toStringAsFixed(2)}' : '';
/// });
/// registry.function(money);
/// ```
final class FunctionDefinition {
  /// Pairs [spec] with [impl].
  const FunctionDefinition(this.spec, this.impl);

  /// The contract: name, arity and types.
  final FunctionSpec spec;

  /// The implementation called by expressions, with the arguments already
  /// evaluated.
  final TramaFunction impl;
}

/// A registered action: the contract and a handler function together,
/// what `registry.handler(Y.fromJson, const YHandler())` compiles an app
/// action written as a class to, and how the SDK registers its own effects
/// (`fetch`, the navigation). Internal: renderers and the SDK use it through
/// `package:trama_core/renderer.dart`; apps write a `TramaAction` and a
/// `TramaActionHandler`.
///
/// The handler runs for each `{"do": "<name>", ...}` step. What it returns
/// is normalized to JSON and goes to the `as` of the step; an
/// `ActionException` it throws reaches the `onError` of the step as
/// `error = {type, message, data}`.
final class ActionDefinition {
  /// Pairs [spec] with [handler].
  const ActionDefinition(this.spec, this.handler, {this.sensitiveWhen});

  /// The contract: name, arguments, `sensitive` and `timeout`.
  final ActionSpec spec;

  /// The implementation run by `CallStep`s; it may be synchronous or
  /// return a `Future`.
  final ActionHandler handler;

  /// Marks single calls as sensitive on top of `spec.sensitive`, from the
  /// constant arguments (when the call is described in an error) or the
  /// evaluated ones (when observers are told). `fetch` uses it for the
  /// services registered as `sensitive`.
  final bool Function(Map<String, Object?> args, ActionPorts ports)?
  sensitiveWhen;

  /// Whether a call with [args] is sensitive.
  bool isSensitive(Map<String, Object?> args, ActionPorts ports) =>
      spec.sensitive || (sensitiveWhen?.call(args, ports) ?? false);
}

/// The actions an open screen calls by name (`{"do": "<name>", ...}`):
/// what a frozen registry gives as `snapshot.actions`, for
/// `TramaSession(actions:)`. What each action runs stays inside: an app
/// reads the names and the contracts ([spec]); renderers build one with
/// `tramaActions` of `package:trama_core/renderer.dart`.
///
/// ```dart
/// final snapshot = registry.freeze();
/// final session = TramaSession(
///   document: document,
///   functions: snapshot.functions,
///   actions: snapshot.actions,
/// );
/// snapshot.actions.spec('shop.toast')?.timeout;
/// ```
final class TramaActions {
  const TramaActions._(this._definitions);

  /// No action besides the ones the session always has.
  static const TramaActions none = TramaActions._({});

  final Map<String, ActionDefinition> _definitions;

  /// The names of the actions.
  Iterable<String> get names => _definitions.keys;

  /// Whether the action [name] is here.
  bool contains(String name) => _definitions.containsKey(name);

  /// The contract of the action [name], or `null` when it is not here.
  ActionSpec? spec(String name) => _definitions[name]?.spec;
}

/// The actions of [definitions], for renderers and the SDK.
TramaActions tramaActions(Map<String, ActionDefinition> definitions) =>
    TramaActions._(Map.unmodifiable(definitions));

/// The definitions of [actions], for the interpreter of a session.
Map<String, ActionDefinition> actionDefinitionsOf(TramaActions actions) =>
    actions._definitions;

/// A registered component: the contract and the builder of the renderer
/// together, what `registry.node(X.fromJson, const XBuilder())` compiles a
/// component written as a class to. Internal: renderers use it through
/// `package:trama_core/renderer.dart`; apps write a `TramaWidget` and a
/// builder, or `declare` the component on a registry that does not render.
final class ComponentDefinition<B> {
  /// Pairs [spec] with [build].
  const ComponentDefinition(this.spec, this.build);

  /// The contract: name, props, events and slots.
  final ComponentSpec spec;

  /// The builder of the renderer.
  final B build;
}
