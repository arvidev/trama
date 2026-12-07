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

/// A registered action: the contract and the handler together.
///
/// The handler runs for each `{"do": "<name>", ...}` step. What it returns
/// is normalized to JSON and goes to the `as` of the step; an
/// `ActionException` it throws reaches the `onError` of the step as
/// `error = {type, message, data}`.
///
/// ```dart
/// const paySpec = ActionSpec(
///   'shop.pay',
///   args: {'amount': Prop(PropType.number, required: true)},
///   sensitive: true,
///   timeout: Duration(seconds: 30),
/// );
///
/// final pay = ActionDefinition(paySpec, (call) async {
///   final receipt = await payments.charge(call.number('amount')!);
///   if (receipt == null) {
///     throw ActionException('declined', type: 'payment');
///   }
///   return {'receipt': receipt.id};
/// });
/// ```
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

/// A component: the contract and the renderer builder together. The core
/// does not know the builder type; in Flutter it is a `ComponentBuilder`.
///
/// Outside a renderer (servers, tools, tests) register the specs with a
/// `null` builder on a `TramaRegistry<void>`, so the capabilities and the
/// validation know the component:
///
/// ```dart
/// registry.component(const ComponentDefinition(orderLine, null));
/// ```
final class ComponentDefinition<B> {
  /// Pairs [spec] with [build].
  const ComponentDefinition(this.spec, this.build);

  /// The contract: name, props, events and slots.
  final ComponentSpec spec;

  /// The builder of the renderer.
  final B build;
}

/// A set of icons by name, registered with `TramaRegistry.icons`: the names
/// the `icon` props of the screens may use, each with the icon of the
/// renderer (an `IconData` in Flutter).
///
/// ```dart
/// const brandIcons = IconSet({'logo': BrandIcons.logo}, prefix: 'brand');
/// brandIcons.named; // {brand.logo: ...}
/// ```
final class IconSet {
  /// The [icons] by name, under [prefix] when given.
  const IconSet(this.icons, {this.prefix});

  /// The icons by their name in the set, such as `logo`.
  final Map<String, Object> icons;

  /// Goes before each name with a dot (`brand` makes `brand.logo`); the
  /// icon sets of the app take one, as host components take a namespace.
  final String? prefix;

  /// The icons by full name, the one the screens write.
  Map<String, Object> get named {
    final prefix = this.prefix;
    if (prefix == null) return icons;
    return {
      for (final MapEntry(:key, :value) in icons.entries) '$prefix.$key': value,
    };
  }
}
