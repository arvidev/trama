part of 'author.dart';

final _componentSpecs = <Function, ComponentSpec>{};
final _actionSpecs = <Function, ActionSpec>{};

/// The contract of the component that [decode] reads, derived from it: the
/// SDK runs [decode] against a recording reader (once, plus once per
/// variant it declares) and turns every read into the props, events,
/// slots, list slots, children, locals and `bind` of a [ComponentSpec];
/// `type`, `version`, `parent`, `ancestor`, `childTypes`, `sensitive`,
/// `answers` and `methods` come from the widget it returns.
///
/// The result is cached by [decode], so the same tear-off always gives the
/// same spec (registries compare reserved specs by identity).
///
/// ```dart
/// final spec = specOf(Text.fromJson);
/// spec.name; // text
/// spec.props['data']!.required; // true
/// ```
ComponentSpec specOf(NodeDecoder<TramaWidget> decode) =>
    _componentSpecs[decode] ??= _deriveComponent(decode);

/// The contract of the app action that [decode] reads, derived from it as
/// [specOf] does for components: the arguments come from the reads, and
/// `name`, `version`, `sensitive` and `timeout` from the action it returns.
ActionSpec actionSpecOf(ActionDecoder<TramaAction> decode) =>
    _actionSpecs[decode] ??= _deriveAction(decode);

ComponentSpec _deriveComponent(NodeDecoder<TramaWidget> decode) {
  final base = _NodeRecorder(null);
  final widget = decode(base);
  final type = widget.type;
  final variants = <String, Map<String, Prop>>{};
  for (final name in base.variants ?? const <String>{}) {
    final recorder = _NodeRecorder(name);
    final other = decode(recorder);
    if (other.type != type) {
      throw StateError(
        'the variant "$name" of "$type" built a "${other.type}"; every '
        'constructor of a component has the same type',
      );
    }
    variants[name] = recorder.props;
    base.merge(recorder);
  }
  return ComponentSpec(
    type,
    props: Map.unmodifiable(base.props),
    variants: Map.unmodifiable(variants),
    events: Set.unmodifiable(base.events),
    answers: widget.answers,
    slots: Set.unmodifiable(base.slots),
    listSlots: Set.unmodifiable(base.listSlots),
    locals: Map.unmodifiable(base.locals),
    children: base.childPolicy,
    childTypes: widget.childTypes,
    parent: widget.parent,
    ancestor: widget.ancestor,
    methods: widget.methods,
    bind: base.bindType,
    sensitive: widget.sensitive,
    version: widget.version,
  );
}

ActionSpec _deriveAction(ActionDecoder<TramaAction> decode) {
  final recorder = _ArgsRecorder();
  final action = decode(recorder);
  return ActionSpec(
    action.name,
    args: Map.unmodifiable(recorder.props),
    locals: Map.unmodifiable(recorder.locals),
    version: action.version,
    sensitive: action.sensitive,
    timeout: action.timeout,
  );
}

Expr<Object?> _placeholder(PropType type) =>
    _compiledExpr(CompiledProp(const TramaConstant(null), type));

/// The reads both recorders share: props and the locals of props.
abstract base class _ValueRecorder implements ValueReader {
  final Map<String, Prop> props = {};
  final Map<String, Set<String>> locals = {};

  void _record(
    String name,
    PropType type, {
    bool required = false,
    bool config = false,
  }) {
    final existing = props[name];
    if (existing != null &&
        jsonEncode(existing.type.toJson()) != jsonEncode(type.toJson())) {
      throw StateError('the prop "$name" is read twice with different types');
    }
    props[name] = Prop(
      type,
      required: required || (existing?.required ?? false),
      config: config && (existing?.config ?? true),
    );
  }

  @override
  Value<T>? value<T extends Object?>(String name, PropType type) {
    _record(name, type);
    return _placeholder(type).cast<T>();
  }

  @override
  Value<T> require<T extends Object?>(String name, PropType type) {
    _record(name, type, required: true);
    return _placeholder(type).cast<T>();
  }

  @override
  String? text(String name, {bool required = false}) {
    _record(name, PropType.string, required: required);
    return null;
  }

  @override
  T? plain<T extends Object>(
    String name,
    PropType type, {
    bool required = false,
    List<Enum>? enumValues,
  }) {
    _record(name, type, required: required, config: true);
    return null;
  }

  @override
  X? wire<X extends Object>(
    String name,
    PropType type,
    X Function(Expr<X> value) of, {
    bool required = false,
  }) {
    _record(name, type, required: required);
    return of(_placeholder(type).cast<X>());
  }

  @override
  Value<E>? enumValue<E extends Enum>(
    String name,
    List<E> values, {
    bool required = false,
  }) {
    final type = PropType.oneOf([for (final value in values) value.name]);
    _record(name, type, required: required);
    return _placeholder(type).cast<E>();
  }

  @override
  F? lambda<F extends Function>(
    String name,
    PropType type,
    List<String> locals,
  ) {
    _record(name, type);
    this.locals[name] = {...locals};
    return null;
  }
}

final class _NodeRecorder extends _ValueRecorder implements NodeReader {
  _NodeRecorder(this.current);

  final String? current;
  Set<String>? variants;
  final Set<String> events = {};
  final Set<String> slots = {};
  final Set<String> listSlots = {};
  ChildPolicy childPolicy = ChildPolicy.none;
  PropType? bindType;

  void merge(_NodeRecorder other) {
    events.addAll(other.events);
    slots.addAll(other.slots);
    listSlots.addAll(other.listSlots);
    other.locals.forEach((name, names) {
      locals[name] = {...?locals[name], ...names};
    });
    if (other.childPolicy.index > childPolicy.index) {
      childPolicy = other.childPolicy;
    }
    bindType ??= other.bindType;
  }

  @override
  String? variant(Set<String> names) {
    variants ??= {...names};
    return current;
  }

  @override
  Widget? child() {
    if (childPolicy == ChildPolicy.none) childPolicy = ChildPolicy.one;
    return null;
  }

  @override
  List<Widget> children() {
    childPolicy = ChildPolicy.many;
    return const [];
  }

  @override
  Widget? slot(String name) {
    slots.add(name);
    return null;
  }

  @override
  List<Widget> listSlot(String name) {
    listSlots.add(name);
    return const [];
  }

  @override
  Action? event(String name) {
    events.add(name);
    return null;
  }

  @override
  Ref<T>? bind<T extends Object?>(PropType type) {
    bindType = type;
    return null;
  }

  @override
  F? template<F extends Function>(
    String slot,
    List<String> locals, {
    bool context = true,
    bool child = false,
    bool single = false,
  }) {
    if (slot == 'children') {
      childPolicy = single && childPolicy != ChildPolicy.many
          ? ChildPolicy.one
          : ChildPolicy.many;
    } else {
      slots.add(slot);
    }
    this.locals[slot] = {...locals};
    return null;
  }
}

final class _ArgsRecorder extends _ValueRecorder implements ArgsReader {
  @override
  Widget? node(String name, {bool required = false}) {
    _record(name, PropType.node, required: required);
    return null;
  }
}
