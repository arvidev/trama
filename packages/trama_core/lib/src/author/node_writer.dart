part of 'author.dart';

/// The contract a [TramaWidget] carries by itself, for the checks of the
/// generation (`parent`, `ancestor`, `childTypes`, `sensitive`): the
/// props are checked at export, against the spec derived from `fromJson`.
ComponentSpec _shapeOf(TramaWidget widget) => ComponentSpec(
  widget.type,
  answers: widget.answers,
  childTypes: widget.childTypes,
  parent: widget.parent,
  ancestor: widget.ancestor,
  sensitive: widget.sensitive,
  methods: widget.methods,
  version: widget.version,
);

_JNode _typedNodeJson(TramaWidget widget) {
  final gen = _gen!;
  final type = widget.type;
  final spec = _shapeOf(widget);
  final json = _JNode(type, spec);
  final depth = gen.where.length;
  final key = widget.key;
  gen.where.add(key == null ? type : '$type#${key.value}');
  try {
    if (key != null) {
      json.id = _keyId(key);
      json.idKey = key;
    }
    final writer = _NodeJsonWriter(widget, json);
    widget.encode(writer);
    final children = json.children;
    if (writer.single) {
      if (children.any((c) => c.repeat != null)) {
        _fail(
          '"$type" accepts a single child, without "for": a ForEach '
          'generates one node per item; wrap it in a Column, Row or ListView',
        );
      }
      if (children.length > 1) {
        _fail(
          '"$type" accepts a single child and got ${children.length} nodes '
          '(a Visibility with replacement generates two); wrap them in a '
          'Column, Row or ListView',
        );
      }
    }
    final childTypes = widget.childTypes;
    if (childTypes != null) {
      for (final child in children) {
        if (!childTypes.contains(child.type)) {
          _fail(
            'a child of "$type" must be ${childTypes.map((t) => '"$t"').join(' or ')}, '
            'not "${child.type}"',
          );
        }
      }
    }
    for (final child in [
      ...children,
      ...json.slots.values,
      for (final list in json.listSlots.values) ...list,
    ]) {
      for (final node in [child, ?child.fallback]) {
        final childSpec = node.spec;
        if (childSpec != null) {
          _contract(ContractChecker.parentOf(childSpec, type, node.type));
        }
      }
    }
    return json;
  } finally {
    gen.where.length = depth;
  }
}

final class _NodeJsonWriter implements NodeWriter {
  _NodeJsonWriter(this.widget, this.json);

  final TramaWidget widget;
  final _JNode json;
  bool single = false;

  String get _type => widget.type;

  @override
  void variant(String? name) => json.variant = name;

  @override
  void value(String name, Value<Object?>? value) => _write(name, value);

  @override
  void text(String name, String? value) => _write(name, value);

  @override
  void config<T extends Object>(String name, T? value) {
    if (value == null) return;
    _plain(name, 'prop name');
    json.props[name] = _configJson(value, 'the prop "$name" of "$_type"');
  }

  void _write(String name, Object? value) {
    if (value == null) return;
    _plain(name, 'prop name');
    json.props[name] = _json(value);
  }

  @override
  void child(Widget? child) {
    single = true;
    if (child == null) return;
    json.children.addAll(_emit(child));
  }

  @override
  void children(List<Widget> children) {
    for (final child in children) {
      json.children.addAll(_emit(child));
    }
  }

  @override
  void slot(String name, Widget? child) {
    if (child == null) return;
    json.slots[name] = _single(child, 'the slot "$name" of "$_type"');
  }

  _JNode _single(Widget child, String what) {
    final nodes = _emit(child);
    if (nodes.length != 1 || nodes.single.repeat != null) {
      _fail(
        '$what takes a single node, without ForEach or Visibility with '
        'replacement',
      );
    }
    return nodes.single;
  }

  @override
  void listSlot(String name, List<Widget>? children) {
    if (children == null) return;
    json.listSlots[name] = [for (final item in children) ..._emit(item)];
  }

  @override
  void event(String name, Action? action) {
    if (action == null) return;
    _plain(name, 'event name');
    final handler = _gen!.allowingReturn(
      widget.answers.contains(name),
      () => _handlerJson(action, [_eventKey]),
    );
    if (handler != null) json.on[name] = handler;
  }

  @override
  void bind(Ref<Object?>? ref) {
    if (ref == null) return;
    json.bind = _path(ref, 'bind of "$_type"');
  }

  @override
  void template(
    String slot,
    Function? builder,
    List<String> locals, {
    bool context = true,
    bool child = false,
  }) {
    if (builder == null) return;
    final template = BuilderTemplate(
      locals,
      (values) => _call(builder, [
        if (context) _context,
        if (child) const BuilderChild(),
        ...values,
      ], slot) as Widget,
    );
    if (slot == 'children') {
      json.children.addAll(_emit(template));
    } else {
      json.slots[slot] = _single(template, 'the slot "$slot" of "$_type"');
    }
  }

  @override
  void lambda(String name, Function? function, List<String> locals) {
    if (function == null) return;
    json.props[name] = _json(
      ExprTemplate(locals, (values) => _call(function, values, name)),
    );
  }
}

/// The JSON of the configuration value [value] of [what]: a constant, or a
/// value class of the DSL (which binds to the state with `.of`).
Object? _configJson(Object value, String what) {
  final json = _json(value);
  if (value is! _Wire && _hasExpression(json)) {
    _fail(
      '$what is configuration and takes a constant, not an expression; '
      'a value that changes with the state goes in a Value prop',
    );
  }
  return json;
}

Object? _call(Function function, List<Object?> args, String what) {
  try {
    return Function.apply(function, args);
  } on NoSuchMethodError {
    _fail(
      'the function given for "$what" must take ${args.length} parameters',
    );
  }
}

final class _ArgsJsonWriter implements ArgsWriter {
  _ArgsJsonWriter(this.action, this.json);

  final TramaAction action;
  final Map<String, Object?> json;

  void _name(String name) {
    _plain(name, 'action argument');
    if (const {'do', 'as', 'onError', 'finally'}.contains(name)) {
      _fail(
        '"$name" is reserved and cannot be an argument of "${action.name}"',
      );
    }
  }

  @override
  void value(String name, Value<Object?>? value) => _write(name, value);

  @override
  void text(String name, String? value) => _write(name, value);

  @override
  void config<T extends Object>(String name, T? value) {
    if (value == null) return;
    _name(name);
    json[name] = _configJson(
      value,
      'the argument "$name" of "${action.name}"',
    );
  }

  void _write(String name, Object? value) {
    if (value == null) return;
    _name(name);
    json[name] = _json(value);
  }

  @override
  void node(String name, Widget? node) {
    if (node == null) return;
    _name(name);
    final nodes = _emit(node);
    if (nodes.length != 1 || nodes.single.repeat != null) {
      _fail(
        'the argument "$name" of "${action.name}" takes a single node, '
        'without ForEach or Visibility with replacement',
      );
    }
    json[name] = nodes.single.toJson();
  }

  @override
  void lambda(String name, Function? function, List<String> locals) {
    if (function == null) return;
    _name(name);
    json[name] = _json(
      ExprTemplate(locals, (values) => _call(function, values, name)),
    );
  }
}

Map<String, Object?> _typedActionJson(TramaAction action) {
  final json = <String, Object?>{'do': action.name};
  action.encode(_ArgsJsonWriter(action, json));
  return json;
}
