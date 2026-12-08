import '../errors.dart';
import 'prop_type.dart';

/// The declaration of a prop, argument or screen parameter: its type,
/// whether it is required and, for a screen parameter, whether it is
/// personal data.
///
/// ```dart
/// const title = Prop(PropType.string, required: true);
/// title.toJson(); // {required: true, type: string}
/// Prop.fromJson({'type': 'integer'}, 'params.page').type; // PropType.integer
/// ```
///
/// In a document, `params` declarations use the same JSON:
/// `"params": {"id": {"type": "string", "required": true}}`, and
/// `"sensitive": true` hides the value of the parameter from observers.
final class Prop {
  /// Declares a value of [type], optional unless [required].
  const Prop(
    this.type, {
    this.required = false,
    this.sensitive = false,
    this.config = false,
  });

  /// The accepted type.
  final PropType type;

  /// Whether the value must be present.
  final bool required;

  /// Whether the value is personal data or a secret: observers and the
  /// inspector see `[REDACTED]` instead of it. Used by the `params` of a
  /// screen (`param<String>('pin', sensitive: true)` in the DSL).
  final bool sensitive;

  /// Whether the prop is configuration: a constant, never an expression
  /// (`maxLines`, `clipBehavior`, a duration). The component reads it with
  /// `r.config` in its `fromJson`, and on the device an expression in it
  /// reads as `null`, so validation reports one as `prop-type` (`arg-type`
  /// for an action). Derived from `fromJson`; not part of the JSON form.
  final bool config;

  /// Reads `{"type": ..., "required": true}`; an invalid shape is a
  /// [TramaFormatException] at [path].
  factory Prop.fromJson(Object? json, String path) {
    if (json is! Map) {
      throw TramaFormatException('expected an object', path: path);
    }
    for (final key in json.keys) {
      if (key != 'type' && key != 'required' && key != 'sensitive') {
        throw TramaFormatException(
          '"$key" is not allowed here',
          path: '$path.$key',
        );
      }
    }
    final type = PropType.fromJson(json['type']);
    if (type == null) {
      throw TramaFormatException(
        'unknown type; use ${PropType.named.keys.join(', ')}, '
        '{"oneOf": [...]} or {"states": <type>}',
        path: '$path.type',
      );
    }
    final required = json['required'] ?? false;
    if (required is! bool) {
      throw TramaFormatException(
        '"required" must be true or false',
        path: '$path.required',
      );
    }
    final sensitive = json['sensitive'] ?? false;
    if (sensitive is! bool) {
      throw TramaFormatException(
        '"sensitive" must be true or false',
        path: '$path.sensitive',
      );
    }
    return Prop(type, required: required, sensitive: sensitive);
  }

  /// The JSON form read by [Prop.fromJson].
  Map<String, Object?> toJson() => {
    if (required) 'required': true,
    if (sensitive) 'sensitive': true,
    'type': type.toJson(),
  };
}

/// How many children a component accepts. Children always go in the
/// `children` list of the node; the policy only limits how many.
enum ChildPolicy {
  /// No children.
  none,

  /// At most one child in `children`, and without `for` (only the first
  /// item would show).
  one,

  /// Any number of children in `children`, `for` included.
  many,
}

/// The contract of a component: props, variants, events, slots, children,
/// methods, the type of its `bind` and where it may appear.
///
/// It is derived from the class of the component, never written by an
/// app: `specOf(ProductCard.fromJson)` runs the `fromJson` of the
/// `TramaWidget` against a recording reader and turns its reads into this
/// model. Validation, `trama export --schema/--describe`, the capabilities
/// and `trama mcp` read it; the core declares its own components (`defer`,
/// `builderChild`, `hostSlot`) with it.
///
/// ```dart
/// final spec = specOf(ProductCard.fromJson);
/// spec.props['title']!.required; // true
/// ```
///
/// Host names carry a namespace (`shop.productCard`); names without a dot
/// belong to the basic catalog. Raise [version] when new documents depend
/// on a change (a new prop or event): manifests then require that version
/// and older apps fall back to older candidates.
///
/// The rules of the catalog follow the constructors of Flutter: a named
/// constructor is a [variants] entry (`FilledButton.tonal` is
/// `"variant": "tonal"`), a `List<Widget>` parameter is one of
/// [listSlots], a builder is a slot (or the children) that sees the
/// [locals] named after its parameters, and the methods of a controller
/// are [methods] called with `{"do": <method>, "target": <id>}`.
final class ComponentSpec {
  /// Declares the component [name].
  const ComponentSpec(
    this.name, {
    this.props = const {},
    this.variants = const {},
    this.events = const {},
    this.answers = const {},
    this.slots = const {},
    this.listSlots = const {},
    this.locals = const {},
    this.children = ChildPolicy.none,
    this.childTypes,
    this.parent,
    this.ancestor,
    this.methods = const {},
    this.bind,
    this.sensitive = false,
    this.version = 1,
  });

  /// The type of the node, such as `text` or `shop.productCard`.
  final String name;

  /// The accepted props by name, those of the unnamed constructor. An
  /// unknown prop is a warning; a missing required one or a constant of
  /// the wrong type is an error.
  final Map<String, Prop> props;

  /// The props of each named constructor, by the name written in
  /// `"variant"`: `{"type": "image", "variant": "network", "src": ...}`.
  /// A node with `variant` is checked against these props instead of
  /// [props]; an unknown variant is an error (`unknown-variant`) and a prop
  /// of another constructor a warning (`variant-prop`).
  final Map<String, Map<String, Prop>> variants;

  /// The events the component fires, such as `tap`; `on` with another
  /// name is an error (`unknown-event`).
  final Set<String> events;

  /// The [events] whose steps answer the widget with `return`, for a
  /// callback of Flutter that waits for a value, such as the
  /// `confirmDismiss` of `dismissible`: `{"do": "return", "value": true}`.
  /// `return` in another event is an error (`return-outside-action`).
  final Set<String> answers;

  /// The named child slots, such as `leading`, each taking one node in
  /// the `slots` of the node.
  final Set<String> slots;

  /// The slots that take a list of nodes, from a `List<Widget>` parameter
  /// such as the `actions` of `AppBar`: `"slots": {"actions": [...]}`. Each
  /// item may have `for` and `if`.
  final Set<String> listSlots;

  /// The local variables a builder of Flutter gives its widget, by the
  /// slot it fills (or `children`, for the single `builder` of a
  /// `LayoutBuilder`): `{"error": {"error", "stackTrace"}}`. The nodes of
  /// that slot read them by name, as a `for` reads `item`, and a
  /// `{"type": "builderChild"}` node shows the `child` the builder got.
  ///
  /// A prop may have locals too: the expression of a prop that Flutter
  /// takes as a function answering at once (`{"selectableDayPredicate":
  /// {"day"}}`) reads the parameters of each call by name.
  final Map<String, Set<String>> locals;

  /// How many children the component accepts.
  final ChildPolicy children;

  /// The types its children may have, as `tab` for `tabBar`; `null`
  /// accepts any. A child of another type is an error (`child-type`).
  final Set<String>? childTypes;

  /// The types its parent node may have, as `row`, `column` and `flex` for
  /// `expanded`; `null` accepts any. Checked when the parent is known (not
  /// at the root of a template nor inside a slot of another document):
  /// `parent` error otherwise.
  final Set<String>? parent;

  /// Types of which one must be an ancestor of the node, at any depth, as
  /// `radioGroup` for `radio`; `null` accepts any. Checked when the whole
  /// tree is known: `ancestor` error otherwise.
  final Set<String>? ancestor;

  /// The methods a step calls on a node of this component by its `id`,
  /// with the names of Flutter: `{"do": "animateTo", "target":
  /// "orderList", "offset": 0}`. The builder exposes them with
  /// `c.expose`.
  final Map<String, MethodSpec> methods;

  /// The type of the state value the component binds to; `null` when it
  /// does not accept `bind`.
  final PropType? bind;

  /// Whether what the user types or picks in the component is personal
  /// data or a secret, as in a password or card number field. The export
  /// then marks as sensitive the state its `bind` writes, the state its
  /// event handlers write from `event`, and the `emit` of those handlers
  /// that sends `event`; observers and the inspector see `[REDACTED]` for
  /// them.
  ///
  /// It comes from the `sensitive` getter of the class:
  ///
  /// ```dart
  /// @override
  /// bool get sensitive => true;
  /// ```
  final bool sensitive;

  /// Goes up when the component changes in a way new documents depend on.
  final int version;
}

/// The contract of a method of a component: its arguments, checked as
/// those of an action.
///
/// ```dart
/// const animateTo = MethodSpec(args: {
///   'offset': Prop(PropType.number, required: true),
///   'duration': Prop(PropType.duration),
///   'curve': Prop(PropType.curve),
/// });
/// ```
final class MethodSpec {
  /// Declares a method with [args].
  const MethodSpec({this.args = const {}});

  /// The accepted arguments by name. Every key of the step besides `do`,
  /// `target`, `as`, `onError` and `finally` is an argument.
  final Map<String, Prop> args;
}

/// The contract of an action: its arguments and options.
///
/// For an app action it is derived from its class:
/// `actionSpecOf(Pay.fromJson)` turns the reads of the `fromJson` of the
/// `TramaAction` into [args], and its getters into [name], [version],
/// [sensitive] and [timeout]. The screens write the class
/// (`{"do": "shop.pay", ...}`) and validation checks the constant
/// arguments against [args]. The SDK declares its own actions (`fetch`,
/// the navigation) with it.
///
/// ```dart
/// final spec = actionSpecOf(Pay.fromJson);
/// spec.args['amount']!.required; // true
/// ```
final class ActionSpec {
  /// Declares the action [name].
  const ActionSpec(
    this.name, {
    this.args = const {},
    this.version = 1,
    this.sensitive = false,
    this.timeout,
    this.locals = const {},
  });

  /// The name used in `{"do": name}`, such as `shop.pay`. It needs a
  /// namespace; `set`, `if`, `run`, `return` and `emit` are never
  /// accepted.
  final String name;

  /// The accepted arguments by name. Every key of the step besides `do`,
  /// `as`, `onError` and `finally` is an argument.
  final Map<String, Prop> args;

  /// The arguments that are expressions over locals the action gives, by
  /// argument: `{"selectableDayPredicate": {"day"}}` for a predicate that
  /// Flutter calls with each day. The step does not evaluate them; the
  /// handler reads them with `ActionCall.expression` and evaluates them
  /// with the locals of each call, as a prop with locals of a component.
  final Map<String, Set<String>> locals;

  /// Goes up when the action changes in a way new documents depend on.
  final int version;

  /// Arguments and result never show up in error messages, in the reported
  /// `TramaError` or in observations; `onError` still gets `error.type`
  /// (and the message and data of an `ActionException`). Use it for
  /// payments, passwords and personal data.
  final bool sensitive;

  /// Deadline of the action; when it passes, the action fails with
  /// `error.type` `timeout` and the handler sees `call.cancelled`. It runs
  /// inside the action middlewares, so a retry gets a fresh deadline. No
  /// deadline by default.
  final Duration? timeout;
}

/// The contract of an expression function: its name and arity.
///
/// The app registers it with its implementation in a `FunctionDefinition`;
/// expressions call it by name, as `shop.money(total, 'USD')`.
///
/// ```dart
/// const money = FunctionSpec('shop.money', minArgs: 1, maxArgs: 2);
/// money.acceptsArity(3); // false
/// ```
final class FunctionSpec {
  /// Declares the function [name]; a `null` bound is unlimited.
  const FunctionSpec(this.name, {this.minArgs, this.maxArgs, this.version = 1});

  /// The name used in expressions, such as `upper` or `shop.money`. Host
  /// functions need a namespace.
  final String name;

  /// The minimum number of arguments, or `null` for no minimum.
  final int? minArgs;

  /// The maximum number of arguments, or `null` for no maximum.
  final int? maxArgs;

  /// Goes up when the function changes in a way new documents depend on.
  final int version;

  /// Whether a call with [count] arguments is accepted; validation reports
  /// `function-arity` otherwise.
  bool acceptsArity(int count) =>
      (minArgs == null || count >= minArgs!) &&
      (maxArgs == null || count <= maxArgs!);
}

/// A named service the app offers to the screens, such as `shop.orders`.
///
/// Screens only name it in `fetch` and pass a relative path; the app
/// registers a `TramaService` for it and decides host, authentication and
/// retries. The manifest lists the services each screen needs, so an app
/// without it opens an older candidate.
///
/// ```dart
/// const orders = ServiceSpec(
///   'shop.orders',
///   version: 2,
///   timeout: Duration(seconds: 10),
/// );
/// registry.service(orders, OrdersHttpService(client));
/// ```
final class ServiceSpec {
  /// Declares the service [name].
  const ServiceSpec(
    this.name, {
    this.version = 1,
    this.sensitive = false,
    this.timeout,
  });

  /// The name the `fetch` action uses in `service`: lowercase segments
  /// separated by dots, such as `shop.orders`.
  final String name;

  /// Goes up when the service changes in a way new documents depend on.
  final int version;

  /// Observers see only the method, the path and the status of the
  /// requests: no query, headers, body or error. The `fetch` actions on
  /// this service are reported as sensitive actions.
  final bool sensitive;

  /// Deadline of each request, applied around the service itself (inside
  /// the middlewares, so a retry gets a fresh deadline). A late request is
  /// cancelled and fails with `error.type` `timeout`. No deadline by
  /// default.
  final Duration? timeout;
}
