import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:trama_core/renderer.dart';
import 'package:trama_core/widgets.dart' as dsl;

import 'component.dart';
import 'style.dart';

/// The Flutter half of a component written as a class: it builds the
/// widget of one node, already decoded into its [TramaWidget] `N`.
///
/// ```dart
/// final class BadgeBuilder extends TramaBuilder<shop.Badge> {
///   const BadgeBuilder();
///
///   @override
///   Widget build(BuildContext context, shop.Badge node, TramaBuildScope s) =>
///       GestureDetector(
///         onTap: s.handler(node.onTap),
///         child: Chip(label: Text(s.text(node.label) ?? '')),
///       );
/// }
///
/// registry.node(shop.Badge.fromJson, const BadgeBuilder());
/// ```
///
/// Every value goes through the scope [s]: `s.text(node.label)` (a text)
/// and `s.watch(node.count)` (a `Value<T>`) evaluate the prop and make it
/// a dependency of the node, which rebuilds when, and only when, something
/// it read changes. Configuration props are plain fields, read as they
/// are (`node.maxLines`).
/// The builder runs inside the `build` of the node, so it must be fast and
/// free of side effects; when it throws, only this node shows the error
/// placeholder.
abstract class TramaBuilder<N extends TramaWidget> {
  /// Base constructor.
  const TramaBuilder();

  /// The widget of [node].
  Widget build(BuildContext context, N node, TramaBuildScope s);
}

/// A component written as a class, ready to register: its `fromJson`
/// ([decode]) and its [builder], class to class.
///
/// ```dart
/// const shopComponents = <TramaComponent>[
///   TramaComponent(shop.Badge.fromJson, BadgeBuilder()),
///   TramaComponent(shop.PriceTag.fromJson, PriceTagBuilder()),
/// ];
///
/// registry.nodes(shopComponents);
/// ```
final class TramaComponent<N extends TramaWidget> {
  /// Pairs [decode] with [builder].
  const TramaComponent(this.decode, this.builder);

  /// The `fromJson` of the component: decodes its nodes and is the source
  /// of its contract ([specOf]).
  final NodeDecoder<N> decode;

  /// Builds the widget of each node.
  final TramaBuilder<N> builder;

  /// The contract derived from [decode].
  ComponentSpec get spec => specOf(decode);

  /// The registration this component stands for: [spec] and a builder
  /// that decodes the node (once per node of the document) and calls
  /// [builder].
  ComponentDefinition<ComponentBuilder> get _definition {
    final spec = this.spec;
    _decoders[spec] = decode;
    return ComponentDefinition(spec, (c) {
      final node = _decoded(decode, hostOf(c).node);
      return builder.build(c.context, node, TramaBuildScope._node(c));
    });
  }
}

final _decoders = Expando<NodeDecoder>('decoder');
final _decodedNodes = Expando<TramaWidget>('decoded');

N _decoded<N extends TramaWidget>(NodeDecoder<N> decode, TramaNode node) {
  final cached = _decodedNodes[node];
  if (cached is N) return cached;
  final decoded = decodeNode(decode, node);
  _decodedNodes[node] = decoded;
  return decoded;
}

/// Registration of the components written as classes in [TramaWidgets].
extension TramaComponents on TramaRegistry<ComponentBuilder> {
  /// Registers the component read by [decode] (its `fromJson`) with its
  /// [builder]. With [override], replaces an earlier registration of the
  /// same component (once per name), as a design system that draws a
  /// basic component its own way does:
  ///
  /// ```dart
  /// registry.node(t.FilledButton.fromJson, const BrandButtonBuilder(),
  ///     override: true);
  /// ```
  void node<N extends TramaWidget>(
    NodeDecoder<N> decode,
    TramaBuilder<N> builder, {
    bool override = false,
  }) => component(
    TramaComponent(decode, builder)._definition,
    override: override,
  );

  /// Registers every component of [components].
  void nodes(List<TramaComponent> components, {bool override = false}) {
    for (final entry in components) {
      component(entry._definition, override: override);
    }
  }
}

/// A node read as data by its parent ([TramaBuildScope.items]): the
/// decoded [node] and the [scope] that reads its values (the item of its
/// `for`).
final class TramaItem<N extends TramaWidget> {
  const TramaItem._(this.node, this.scope, this.key);

  /// The decoded node.
  final N node;

  /// Reads the values of [node] in its own scope, tracked by the parent.
  final TramaBuildScope scope;

  /// The key of the node among its siblings: the item key of a `for` or
  /// the id of the node.
  final String key;
}

/// What a [TramaBuilder] uses to read its node: values, children, slots,
/// events, `bind`, templates and the controllers it keeps.
///
/// Read what you need during `build`, not inside callbacks: each read
/// becomes a dependency of the node, and the node rebuilds only when one
/// of them changes.
final class TramaBuildScope {
  TramaBuildScope._node(TramaContext c)
    : _c = c,
      _host = hostOf(c),
      _scope = hostOf(c).scope,
      _tracker = trackerOf(c),
      _nodeId = hostOf(c).node.id,
      context = c.context;

  TramaBuildScope._item(
    this._host,
    this._scope,
    this._tracker,
    this.context,
    this._nodeId,
  ) : _c = null;

  final TramaContext? _c;
  final NodeHost _host;
  final Scope _scope;
  final Tracker _tracker;
  final String _nodeId;

  /// The Flutter context of the node, for `Theme.of` and the like.
  final BuildContext context;

  /// The id of the node: its `id` in the JSON (the `key` in the DSL) or the
  /// position the SDK gave it.
  String get id => _nodeId;

  TramaContext _own(String what) {
    final c = _c;
    if (c == null) {
      throw StateError('$what is read on the node itself, not on an item');
    }
    return c;
  }

  Object? _json(Object? value) {
    if (value == null) return null;
    final prop = compiledPropOf(value);
    if (prop == null) return literalJsonOf(value);
    return _host.session.resolve(
      prop.value,
      _scope,
      tracker: _tracker,
      nodeId: _nodeId,
    );
  }

  /// The current value of the variable prop [value], converted to the
  /// type its component declares (`string` as text, `integer` as an `int`,
  /// a Dart enum as its value...), or `null` when the node does not set it
  /// or it evaluated to `null` or to another type. An expression is
  /// evaluated against the state, `env`, `params` and the locals, and
  /// becomes a dependency.
  ///
  /// ```dart
  /// Checkbox(value: s.watch(node.value), onChanged: ...)
  /// ```
  ///
  /// Text props are read with [text]; configuration props are plain
  /// fields, read as they are (`maxLines: node.maxLines`).
  T? watch<T extends Object?>(Value<T>? value) => _watch<T>(value);

  T? _watch<T extends Object?>(Value<T>? value) {
    if (value == null) return null;
    final prop = compiledPropOf(value);
    final json = _json(value);
    final result = prop == null ? json : prop.coerce(json);
    if (result is T) return result;
    if (result is num) {
      if (<int>[] is List<T>) return result.round() as T;
      if (<double>[] is List<T>) return result.toDouble() as T;
    }
    return null;
  }

  /// The current text of the text prop [value]: the text itself when it
  /// is a constant, or the evaluated expression (a dependency, as in
  /// [watch]) when the node holds one; `null` when the node does not set
  /// it.
  ///
  /// ```dart
  /// Text(s.text(node.data) ?? '', maxLines: node.maxLines)
  /// ```
  String? text(String? value) {
    if (value == null) return null;
    final prop = compiledPropOf(value);
    if (prop == null) {
      final json = literalJsonOf(value);
      return json is String ? json : null;
    }
    final result = prop.coerce(_json(value));
    return result is String ? result : null;
  }

  /// The current JSON of [value]: a value class of the DSL (`Color`,
  /// `EdgeInsets`, `TextStyle`...) or any other [Value], for the
  /// conversions of [TramaStyle] and `TramaValues`. An expression is
  /// evaluated and becomes a dependency, as in [watch].
  ///
  /// ```dart
  /// padding: TramaStyle.insets(s.raw(node.padding)),
  /// ```
  Object? raw(Value<Object?>? value) => _json(value);

  /// Flutter's `IconData` of [icon] (an icon of the DSL, written by its
  /// code point), or `null` when the node does not set it.
  ///
  /// ```dart
  /// Icon(s.icon(node.icon), size: s.watch(node.size))
  /// ```
  IconData? icon(dsl.IconData? icon) => TramaStyle.icon(_json(icon));

  /// The value of the Flutter enum [values] with the name of the Dart enum
  /// of the DSL [value] (a configuration prop, as `clipBehavior`), or
  /// `null`.
  ///
  /// ```dart
  /// clipBehavior: s.enumOf(node.clipBehavior, Clip.values) ?? Clip.none,
  /// ```
  E? enumOf<E extends Enum>(Enum? value, List<E> values) =>
      _enumNamed(value?.name, values);

  /// The value of the Flutter enum [values] named by the current value of
  /// [value]: a value class of the DSL with the names of a Flutter enum
  /// (`MainAxisAlignment`, `TextAlign`, `BoxFit`...) or a variable prop of
  /// a Dart enum of the DSL (`Value<E>`); `null` when absent or unknown. An
  /// expression is evaluated and becomes a dependency, as in [watch].
  ///
  /// ```dart
  /// mainAxisAlignment: s.enumOfValue(node.mainAxisAlignment,
  ///     MainAxisAlignment.values) ?? MainAxisAlignment.start,
  /// ```
  E? enumOfValue<E extends Enum>(Value<Object?>? value, List<E> values) {
    final json = _json(value);
    return _enumNamed(json is Enum ? json.name : json, values);
  }

  E? _enumNamed<E extends Enum>(Object? name, List<E> values) {
    if (name == null) return null;
    for (final value in values) {
      if (value.name == name) return value;
    }
    return null;
  }

  List<NodeInstance> _expand(List<TramaNode> nodes) =>
      _host.expand(nodes, _scope, _tracker);

  /// The widget of a child or slot of the node, or `null`.
  Widget? child(dsl.Widget? child) => switch (child) {
    null => null,
    NodeRef(:final node) => switch (_expand([node])) {
      [final first, ...] => _host.widgetFor(first),
      [] => null,
    },
    _ => null,
  };

  /// The widgets of the children or of a list slot of the node, with
  /// `for`, `if` and templates expanded.
  List<Widget> children(List<dsl.Widget> children) => lazyChildren(
    children,
  ).toList();

  /// The children or a list slot of the node, each widget built only when
  /// asked for, for lazy lists. The children of the node itself follow its
  /// `feed` and fire `endReached`.
  TramaChildren lazyChildren(List<dsl.Widget> children) {
    if (children is NodeRefList) {
      final c = _c;
      if (children.slot == null &&
          c != null &&
          identical(children.nodes, _host.node.children)) {
        return c.lazyChildren;
      }
      return newTramaChildren(_host, _expand(children.nodes));
    }
    return newTramaChildren(
      _host,
      _expand([
        for (final child in children)
          if (child is NodeRef) child.node,
      ]),
    );
  }

  /// The template of a builder of Flutter the node fills (the function a
  /// `r.template` gave), or `null`. Call [TramaTemplate.build] inside the
  /// builder Flutter calls, with its parameters as locals.
  TramaTemplate? template(Function? builder) {
    final template = templateOf(builder);
    if (template == null) return null;
    return newTramaTemplate(_host, template.nodes, _scope);
  }

  /// The prop that Flutter takes as a function (the function a `r.lambda`
  /// gave) as a function of its locals, or `null`. Each call evaluates the
  /// expression with the given locals; a failure gives `null` and reports
  /// an error of kind `expression`.
  Object? Function(Map<String, Object?> locals)? lambda(Function? function) {
    final prop = lambdaPropOf(function);
    if (prop == null) return null;
    final session = _host.session;
    final scope = _scope;
    final nodeId = _nodeId;
    return (locals) => prop.coerce(
      session.resolve(prop.value, scope.child(locals), nodeId: nodeId),
    );
  }

  /// Whether [event] has steps; use it to draw a control disabled when
  /// nothing would happen.
  bool hasHandler(dsl.Action? event) =>
      event is NodeEvent && event.handler.steps.isNotEmpty;

  /// Fires [event] with `event = payload`, following the `policy` and the
  /// `debounce` of its handler.
  Future<void> dispatch(dsl.Action? event, [Object? payload]) {
    if (event is! NodeEvent || event.handler.steps.isEmpty) {
      return Future.value();
    }
    return _host.fire(event.handler, payload, context, scope: _scope);
  }

  /// Fires [event] and completes with the value its steps give with
  /// `return`, for a callback of Flutter that waits for an answer.
  Future<Object?> dispatchForResult(dsl.Action? event, [Object? payload]) {
    if (event is! NodeEvent || event.handler.steps.isEmpty) {
      return Future.value();
    }
    return _host.fireReturning(event.handler, payload, context, scope: _scope);
  }

  /// A callback that fires [event], or `null` without steps, ready for
  /// `onPressed` and the like.
  VoidCallback? handler(dsl.Action? event) =>
      hasHandler(event) ? () => unawaited(dispatch(event)) : null;

  /// Like [handler], passing the callback argument as `event`.
  ValueChanged<Object?>? handlerWith(dsl.Action? event) => hasHandler(event)
      ? (payload) => unawaited(dispatch(event, payload))
      : null;

  /// The `bind` of the node, or `null` when it has none; see
  /// [TramaBinding].
  TramaBinding? binding(dsl.Ref<Object?>? bind) {
    if (bind == null) return null;
    return _own('bind').binding;
  }

  /// Makes the [methods] of this node callable by steps with `"target":`
  /// its `id`, while it is on screen; call it on every build.
  void expose(Map<String, NodeMethod> methods) =>
      _own('methods').expose(methods);

  /// The object kept under [key] while this node is on screen, created by
  /// [create] on the first build and passed to [dispose] when it leaves.
  T keep<T extends Object>(
    Object key,
    T Function() create, {
    void Function(T value)? dispose,
  }) => _own('kept objects').keep(key, create, dispose: dispose);

  /// A child or slot of the node read as a [TramaConfig], with no decoding:
  /// for a builder that looks into a child of any component (the height a
  /// `tabBar` asks for in the `bottom` of an `appBar`). Prefer [items] for
  /// children of a known type.
  TramaConfig? config(dsl.Widget? child) => switch (child) {
    NodeRef(:final node) => configsOf(
      _host,
      [node],
      _scope,
      _tracker,
      context,
    ).firstOrNull,
    _ => null,
  };

  /// The `child` of the builder whose template holds this node, for the
  /// `builderChild` component.
  Widget? get builderChild => switch (_scope.lookup(builderChildLocal)) {
    final Widget child => child,
    _ => null,
  };

  /// The children or a list slot of the node read as data, each decoded
  /// into its own [TramaWidget] `N` with a scope of its own: for the
  /// classes of Flutter a widget takes that are not widgets, such as the
  /// `TextSpan` of `Text.rich` or the `ButtonSegment` of a
  /// `SegmentedButton`. Nodes of another type are skipped.
  ///
  /// ```dart
  /// TextSpan(children: [
  ///   for (final span in s.items<t.TextSpan>(node.children))
  ///     TextSpan(text: span.scope.watch(span.node.text)),
  /// ])
  /// ```
  List<TramaItem<N>> items<N extends TramaWidget>(List<dsl.Widget> children) {
    final nodes = children is NodeRefList
        ? children.nodes
        : [
            for (final child in children)
              if (child is NodeRef) child.node,
          ];
    final items = <TramaItem<N>>[];
    for (final entry in _expand(nodes)) {
      NodeInstance? instance = entry;
      while (instance != null && instance.node.template != null) {
        instance = instantiateTemplate(
          _host.session,
          instance.node,
          instance.scope,
          _tracker,
        );
      }
      if (instance == null) continue;
      final type = instance.node.type;
      final spec = type == null ? null : _host.definitionOf(type)?.spec;
      final decode = spec == null ? null : _decoders[spec];
      if (decode == null) continue;
      final node = _decoded(decode, instance.node);
      if (node is! N) continue;
      items.add(
        TramaItem._(
          node,
          TramaBuildScope._item(
            _host,
            instance.scope,
            _tracker,
            context,
            instance.node.id,
          ),
          instance.key,
        ),
      );
    }
    return items;
  }
}
