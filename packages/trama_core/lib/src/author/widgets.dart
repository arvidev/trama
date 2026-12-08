part of 'author.dart';

/// Becomes the `id` of the node: `Text('x', key: Key('title'))` →
/// `"id": "title"`.
///
/// An id keeps the state of a component (focus, scroll, animation) across
/// rebuilds, names the node in errors and lets tests and the app find it.
/// Ids must be unique in the document and not start with `@` (reserved for
/// the ids the reader derives). Inside a `ForEach`, use its `key:` instead.
final class Key {
  /// Creates the key with [value].
  const Key(this.value);

  /// The id of the node.
  final String value;
}

/// A piece of a screen written with the DSL; generates one or more nodes.
///
/// Do not extend it directly: extend [StatelessWidget] to compose other
/// widgets, or [TramaWidget] for a component with a contract.
abstract class Widget {
  /// Base constructor; [key] becomes the `id` of the node.
  const Widget({this.key});

  /// The `id` of the generated node.
  final Key? key;
}

/// Exists only so that `build(BuildContext context)` reads as in Flutter.
/// It carries nothing: there is no theme, media query or inherited widget
/// at generation time; what depends on the device is an expression over
/// `env`.
final class BuildContext {
  const BuildContext._();
}

/// A widget made of other widgets, as in Flutter.
///
/// Its [build] runs while the screen is generated, not on the device, so
/// it is how a design system or a screen package reuses pieces:
///
/// ```dart
/// final class PriceRow extends StatelessWidget {
///   const PriceRow({super.key, required this.label, required this.value});
///
///   final String label;
///   final Object value;
///
///   @override
///   Widget build(BuildContext context) => Row(
///     mainAxisAlignment: .spaceBetween,
///     children: [Text(label), Text(value)],
///   );
/// }
/// ```
///
/// A [key] given to it goes to the single node it generates.
abstract class StatelessWidget extends Widget {
  /// Base constructor.
  const StatelessWidget({super.key});

  /// The widgets this one stands for.
  Widget build(BuildContext context);
}

/// The widget of a builder of Flutter, such as the `errorBuilder` of an
/// `Image` or the `builder` of a `LayoutBuilder`: a template that sees the
/// parameters of the builder as local variables.
///
/// The builder runs once at generation with an expression for each name in
/// [names], the names the component declares (`ComponentSpec.locals`); on
/// the device each local holds what Flutter passed to the builder.
/// `NodeWriter.template` writes one for a builder of Flutter.
///
/// A [BuilderChild] inside it stands for the `child` the builder got.
final class BuilderTemplate extends Widget {
  /// A template with the locals [names], built by [builder].
  const BuilderTemplate(this.names, this.builder);

  /// The names of the locals, in the order [builder] receives them.
  final List<String> names;

  /// Builds the widget from an expression for each local.
  final Widget Function(List<Expr<Object?>> locals) builder;
}

/// A prop that Flutter takes as a function that answers at once (the
/// `selectableDayPredicate` of a `CalendarDatePicker`), written as an
/// expression over the locals [names]: the generated DSL classes take the
/// function of Flutter and build one, and the device evaluates the
/// expression with the parameters of each call.
///
/// ```dart
/// CalendarDatePicker(
///   firstDate: '2026-01-01',
///   lastDate: '2026-12-31',
///   selectableDayPredicate: (day) => day.neq(const .literal('2026-12-25')),
/// )
/// ```
///
/// writes `"selectableDayPredicate": {"$": "day != '2026-12-25'"}`.
final class ExprTemplate {
  /// An expression over the locals [names], built by [builder].
  const ExprTemplate(this.names, this.builder);

  /// The names of the locals, in the order [builder] receives them.
  final List<String> names;

  /// Builds the value (usually an expression) from an expression for each
  /// local.
  final Object? Function(List<Expr<Object?>> locals) builder;
}

/// The `child` a builder of Flutter got, inside a [BuilderTemplate]:
/// `{"type": "builderChild"}`. In the `loadingBuilder` of an `Image`, it is
/// the image itself.
///
/// ```dart
/// Image.network(url, loadingBuilder: (context, child, progress) => Visibility(
///   visible: progress.isNull,
///   child: child,
///   replacement: const CircularProgressIndicator(),
/// ))
/// ```
final class BuilderChild extends TramaWidget {
  /// The child of the builder.
  const BuilderChild({super.key});

  @override
  String get type => 'builderChild';

  @override
  void encode(NodeWriter w) {}
}

/// A component that some apps may not have yet, and what those apps show
/// in its place.
///
/// Generates the node of [child] with `"fallback"`: an app that knows the
/// component shows [child]; an app released before it shows [fallback]
/// instead. The component of [child] does not enter the `requires` of the
/// screen, so the same candidate keeps opening in the older apps.
///
/// ```dart
/// Fallback(
///   child: RatingBar(value: product['rating']),
///   fallback: Text('${product['rating']} / 5'),
/// )
/// ```
///
/// [child] and [fallback] must each generate a single node; a `ForEach`
/// goes around the `Fallback`, not inside it.
final class Fallback extends Widget {
  /// Shows [child], or [fallback] in an app that does not know the
  /// component of [child].
  const Fallback({super.key, required this.child, required this.fallback});

  /// The component the screen wants to show.
  final Widget child;

  /// What an app without the component of [child] shows.
  final Widget fallback;
}

/// The `if` of a node. With [replacement], it generates a pair of nodes
/// (`if` and its negation).
///
/// It replaces the Dart `if` of a Flutter `build`, which would be decided
/// once at generation. The condition is evaluated on the device and the
/// node appears or disappears as the state changes.
///
/// ```dart
/// Visibility(
///   visible: loading,
///   child: const CircularProgressIndicator(),
///   replacement: Text('${items.length} items'),
/// )
/// ```
///
/// `.literal(true)` or `.literal(false)` keeps or drops the child at
/// generation. With a
/// replacement it generates two nodes, so it cannot be the only child of a
/// component that takes one child or be the root: wrap it in a `Column`.
final class Visibility extends Widget {
  /// Shows [child] when [visible] is true, else [replacement].
  const Visibility({
    super.key,
    required this.visible,
    required this.child,
    this.replacement,
  });

  /// An `Expr<bool>`, or `.literal(true)` / `.literal(false)` to keep or
  /// drop the child at generation.
  final Value<bool> visible;

  /// The widget shown when [visible] is true.
  final Widget child;

  /// The widget shown when [visible] is false.
  final Widget? replacement;
}

/// The `for` of a node: repeats the widget of the builder for each item.
///
/// It replaces `...list.map((e) => W(e))`: the builder runs once at
/// generation with a symbolic item (a `Ref`), and the device repeats the
/// node for each item of [items]. Give a `key:` so items keep their state
/// when the list changes.
///
/// ```dart
/// ForEach(
///   tasks,
///   (task) => Checkbox(bind: task.field<bool?>('done')),
///   key: (task) => task['id'],
/// )
/// ```
///
/// The item is writable (it is an alias of the list item), so `bind` and
/// `set` on it change the list. It cannot be the root nor the only child of
/// a one-child component; nest it in a `Column`, `Row` or `ListView`. To use
/// the item inside a [NamedAction] or [DocFunction], pass it as an
/// argument.
final class ForEach<E extends Object?> extends Widget {
  /// Repeats [builder] for each item of [items]; [key] gives each item a
  /// stable key.
  ForEach(
    this.items,
    Widget Function(Ref<E> item) builder, {
    Value<Object?> Function(Ref<E> item)? key,
  }) : _builder = ((item, _) => builder(item)),
       _key = key;

  /// Like [ForEach.new], with the index of the item (from 0) as a second
  /// argument: `ForEach.indexed(rows, (row, i) => Text('${i + 1}. $row'))`.
  ForEach.indexed(
    this.items,
    Widget Function(Ref<E> item, Expr<int> index) builder, {
    Value<Object?> Function(Ref<E> item)? key,
  }) : _builder = builder,
       _key = key;

  /// The list to repeat over.
  final Expr<List<E>?> items;
  final Widget Function(Ref<E> item, Expr<int> index) _builder;
  final Value<Object?> Function(Ref<E> item)? _key;

  Widget _build(_N item, _N index) =>
      _builder(Ref<E>._(item), Expr<int>._(index));

  Object? _keyOf(_N item) => _key?.call(Ref<E>._(item));
}

/// The screen a navigation opens ([Do.push], [Do.pushReplacement],
/// [Do.pushAndRemoveUntil], [Do.popAndPush], [Do.showGeneralDialog]): an
/// instance of a [Screen] class of the same package (its `params` are
/// checked at generation), or [ScreenTarget.id].
///
/// ```dart
/// Do.push(ProductScreen(), params: {'id': item['id']})
/// Do.push(.id('shop/picker'))
/// Do.push(.id(entry['screen'].cast<String>().asText))
/// ```
sealed class ScreenTarget {
  const ScreenTarget._();

  /// The screen of the id [id] (`namespace/name`): a screen of another
  /// package, or one chosen at run time. [id] is a text: a constant (checked
  /// at generation), an interpolation (`'shop/${kind}'`) or an expression
  /// as the whole text (`next.asText`).
  const factory ScreenTarget.id(String id) = _ScreenId;
}

final class _ScreenId extends ScreenTarget {
  const _ScreenId(this.id) : super._();

  final String id;
}

/// A complete screen: a class that extends [Screen], with its id, its
/// handles (state, parameters, actions) as fields and its root in [build].
/// The state it uses is collected while generating; [extraState] only
/// forces the inclusion of states that no node reads.
///
/// A [TramaModule] lists the screens of its namespace in
/// [TramaModule.screens], which is how `trama export` finds and exports
/// them; the file the class lives in does not matter:
///
/// ```dart
/// final class SearchScreen extends Screen {
///   SearchScreen() : super('shop/search');
///
///   late final category = param<String?>('category');
///   late final query = state('query', '');
///   late final results = state<List<Object?>>('results', []);
///
///   late final search = NamedAction<void>('search', build: (_) {
///     final response = local<HttpResult>('response');
///     return Do.get(api, '/search', query: {'q': query, 'c': category},
///             into: response)
///         .then(Do.set(results, response.body));
///   });
///
///   @override
///   List<ParamRef<Object?>> get params => [category];
///
///   @override
///   Action get onInit => Do.run(search);
///
///   @override
///   Map<String, Action> get on => {
///     'refresh': Do.run(search).policy(.restart),
///   };
///
///   @override
///   Widget build() => Column(children: [
///     TextField(
///       bind: query,
///       onChanged: Do.run(search)
///           .debounce(const Duration(milliseconds: 300), policy: .restart),
///     ),
///     ForEach(results, (item) => Text('${item['name']}')),
///   ]);
/// }
/// ```
///
/// The handles are `late final` fields: each one is created once, the
/// first time it is read, so they may refer to each other in any order.
/// A field may not be called `id` (the id of the screen); a parameter
/// named `id` gets another field name, as
/// `late final productId = param<String>('id')`.
///
/// Lifecycle on the device: the session opens with the `params` and the
/// initial state, the root renders, `on.init` ([onInit]) runs, every write
/// rebuilds what reads it, node events and [on] handlers run actions, and
/// when the screen goes away the running sequences are cancelled and
/// `on.dispose` runs.
abstract class Screen extends ScreenTarget {
  /// Declares the screen [id] (`namespace/name`, as `shop/home`; the name
  /// may have `/`, as `shop/cart/summary`).
  ///
  /// Throws [AuthorException] for an invalid id. The other options are
  /// checked by [toJson]: a repeated parameter or shared state,
  /// `popRequest` in [on] (use [onPopRequest]) or `init` in both [on] and
  /// [onInit].
  Screen(this.id) : super._() {
    _wrote(this);
    _plain(id, 'screen id');
    if (!ScreenId.isValid(id)) {
      _fail(
        'invalid screen id "$id": use "namespace/name", as "shop/home" '
        '(lowercase letters, digits, "_" and "-")',
      );
    }
  }

  /// The id of the screen, `namespace/name`, such as `shop/product` or
  /// `shop/cart/summary`. The namespace is the folder of the export and of
  /// the manifest: the [TramaModule.namespace] of the module that lists
  /// the screen.
  final String id;

  /// What whoever opens the screen passes, read as `params.<name>`; created
  /// with [param]. None by default.
  List<ParamRef<Object?>> get params => const [];

  /// States to include even if no node reads them. None by default: the
  /// states the screen uses are collected while generating.
  List<StateRef<Object?>> get extraState => const [];

  /// States the page that shows the screen may share with other screens
  /// (a `TramaSharedState` in Flutter), written as `"shared"`. They are
  /// declared with [state] as usual, with their initial value, which they
  /// keep when nothing is shared, so the screen works alone and in tests.
  /// None by default.
  ///
  /// ```dart
  /// late final cart = state<Map<String, Object?>>(
  ///   'cart',
  ///   {'items': [], 'total': 0},
  /// );
  ///
  /// @override
  /// List<StateRef<Object?>> get shared => [cart];
  /// ```
  List<StateRef<Object?>> get shared => const [];

  /// The action of `on.init`, run when the screen starts, after the
  /// persisted state is restored: load data, emit analytics. None by
  /// default.
  Action? get onInit => null;

  /// Handlers of the document: `init`, `dispose` and the events the app
  /// sends with `controller.dispatch(name, data)`, which read `event`.
  /// None by default.
  Map<String, Action> get on => const {};

  /// Whether the user may leave the screen (back button): an `Expr<bool>`
  /// over the state or `.literal(false)`. With only [onPopRequest], it is
  /// `false`. `null` (the default) leaves it out.
  Value<bool>? get canPop => null;

  /// Runs when the user tries to leave and [canPop] is false; the screen
  /// closes only if it ends with `Do.returns(const .literal(true))`. None by
  /// default.
  Action? get onPopRequest => null;

  /// Builds the root widget; runs on every generation.
  Widget build();

  void _check(
    List<ParamRef<Object?>> params,
    List<StateRef<Object?>> shared,
    Map<String, Action> on,
    Action? onInit,
  ) {
    final names = <String>{};
    for (final param in params) {
      if (!names.add(param.name)) {
        _fail('the screen "$id" declares the parameter "${param.name}" twice');
      }
    }
    final sharedNames = <String>{};
    for (final ref in shared) {
      if (!sharedNames.add(ref.name)) {
        _fail('the screen "$id" shares the state "${ref.name}" twice');
      }
    }
    for (final name in on.keys) {
      _plain(name, 'event name of Screen.on');
      if (name == Protocol.popRequestEvent) {
        _fail(
          'Screen.on: {"${Protocol.popRequestEvent}": ...}: use '
          'Screen.onPopRequest',
        );
      }
      if (name == 'init' && onInit != null) {
        _fail('Screen.on: {"init": ...} and Screen.onInit; use only one');
      }
    }
  }

  /// Generates the document of the screen: `{"sdui": 1, "id", "params",
  /// "state", "functions", "actions", "canPop", "shared", "sensitive", "on",
  /// "root"}`, the keys that are empty left out.
  ///
  /// `sensitive` lists the states declared with `sensitive: true`, the
  /// states bound by a component whose spec is `sensitive` and the states
  /// its event handlers write from `event`; an `emit` of `event` in those
  /// handlers gets `"sensitive": true`.
  ///
  /// `sdui` is the protocol version of this SDK (`Protocol.maxVersion`).
  /// It changes only when the format breaks; new features are declared in
  /// `requires`, so the expression grammar there is the smallest one the
  /// screen needs.
  ///
  /// It runs [build] and every [NamedAction] and [DocFunction] used, and
  /// fails with an [AuthorException] on the first problem. The output is
  /// deterministic: the export calls it twice and compares. Pass it to
  /// `TramaDocument.parse` to run the screen in memory, without exporting.
  ///
  /// [params], [extraState], [shared], [onInit], [on], [canPop] and
  /// [onPopRequest] are read once per generation.
  Map<String, Object?> toJson() => AuthoringContext._run(id, (gen) {
    gen.where.add('screen "$id"');
    final params = this.params;
    final shared = this.shared;
    final on = this.on;
    final onInit = this.onInit;
    final canPop = this.canPop;
    final onPopRequest = this.onPopRequest;
    _check(params, shared, on, onInit);
    for (final param in params) {
      gen.params[param.name] = param;
    }
    for (final ref in [...extraState, ...shared]) {
      gen.addState(ref);
    }
    final nodes = _emit(build());
    if (nodes.length == 1) _checkAncestors(nodes.single, []);
    if (nodes.length != 1) {
      _fail(
        'the root of the screen must generate a single node; it generated '
        '${nodes.length}',
      );
    }
    if (nodes.single.repeat != null) {
      _fail(
        'ForEach cannot be the root of the screen; wrap it in a Column or a '
        'ListView',
      );
    }
    _markSensitive(nodes.single, const {}, gen);
    final root = nodes.single.toJson();
    final handlers = <String, Object?>{};
    final init = onInit;
    if (init != null) {
      final json = _handlerJson(init, const []);
      if (json != null) handlers['init'] = json;
    }
    on.forEach((name, action) {
      final lifecycle = Protocol.lifecycleEvents.contains(name);
      final json = _handlerJson(action, lifecycle ? const [] : [_eventKey]);
      if (json != null) handlers[name] = json;
    });
    final popRequest = onPopRequest;
    if (popRequest != null) {
      final json = gen.allowingReturn(
        true,
        () => _handlerJson(popRequest, const []),
      );
      if (json != null) handlers[Protocol.popRequestEvent] = json;
    }
    final guard = canPop;
    final canPopJson = guard == null ? null : _json(guard);
    gen.checkNames();
    final sensitive = [
      for (final name in gen.stateJson.keys)
        if (gen.sensitiveStates.contains(name)) name,
    ];
    return {
      'sdui': Protocol.maxVersion,
      'id': id,
      if (params.isNotEmpty)
        'params': {for (final param in params) param.name: param.prop.toJson()},
      if (gen.stateJson.isNotEmpty) 'state': gen.stateJson,
      if (gen.feedJson.isNotEmpty) 'feeds': gen.feedJson,
      if (gen.functions.isNotEmpty) 'functions': gen.functions,
      if (gen.actions.isNotEmpty) 'actions': gen.actions,
      if (canPopJson != null) 'canPop': canPopJson,
      if (shared.isNotEmpty) 'shared': [for (final ref in shared) ref.name],
      if (sensitive.isNotEmpty) 'sensitive': sensitive,
      if (handlers.isNotEmpty) 'on': handlers,
      'root': root,
    };
  });
}

/// Marks as sensitive what the nodes of components whose spec is
/// `sensitive` write: the state root of their `bind` (through the `for`
/// aliases around them), the state roots their handlers `set` from
/// `event`, and the `emit` of `event` in those handlers.
void _markSensitive(
  _JNode node,
  Map<String, String?> aliases,
  AuthoringContext gen,
) {
  var scope = aliases;
  final repeat = node.repeat;
  if (repeat != null) {
    final each = repeat['each'];
    final alias = repeat['as'];
    if (each is String && alias is String) {
      scope = {...aliases, alias: _stateRoot(each, aliases)};
    }
  }
  void mark(String? root) {
    if (root != null && gen.states.containsKey(root)) {
      gen.sensitiveStates.add(root);
    }
  }

  if (node.spec?.sensitive ?? false) {
    final bind = node.bind;
    if (bind != null) mark(_stateRoot(bind, scope));
    void walk(Object? json) {
      if (json is List) {
        json.forEach(walk);
        return;
      }
      if (json is! Map<String, Object?>) return;
      switch (json['do']) {
        case 'set' when _readsEvent(json['value']):
          final path = json['path'];
          if (path is String) mark(_stateRoot(path, scope));
        case 'emit' when _readsEvent(json['data']):
          json['sensitive'] = true;
      }
      json.values.toList().forEach(walk);
    }

    node.on.values.forEach(walk);
  }
  for (final child in [
    ...node.children,
    ...node.slots.values,
    for (final list in node.listSlots.values) ...list,
    ?node.fallback,
  ]) {
    _markSensitive(child, scope, gen);
  }
}

/// The state key at the start of the path [text]: its first name, the
/// member after `state.`, or the state of the `for` alias it starts with.
String? _stateRoot(String text, Map<String, String?> aliases) {
  try {
    final expr = TramaExpr.parse(text);
    final root = expr.pathRoot;
    if (root == null) return null;
    if (aliases.containsKey(root)) return aliases[root];
    if (root == Protocol.stateRoot) {
      String? member;
      expr.visitRootMembers((name, key) {
        if (name == Protocol.stateRoot) member ??= key;
      });
      return member;
    }
    return root;
  } on ExpressionException {
    return null;
  }
}

/// Whether the JSON value [json] has an expression that reads `event`; an
/// expression that does not parse counts as one.
bool _readsEvent(Object? json) {
  switch (json) {
    case {r'$': final String text} when json.length == 1:
      try {
        var reads = false;
        TramaExpr.parse(text).visitIdentifiers((name) {
          if (name == 'event') reads = true;
        });
        return reads;
      } on ExpressionException {
        return true;
      }
    case Map<Object?, Object?>():
      return json.values.any(_readsEvent);
    case List<Object?>():
      return json.any(_readsEvent);
    default:
      return false;
  }
}

final class _JNode {
  _JNode(this.type, [this.spec]);

  final String type;
  final ComponentSpec? spec;
  String? variant;
  String? id;
  Key? idKey;
  (String, int)? condition;
  Map<String, Object?>? repeat;
  String? bind;
  final Map<String, Object?> props = {};
  final Map<String, Object?> on = {};
  final Map<String, _JNode> slots = {};
  final Map<String, List<_JNode>> listSlots = {};
  final List<_JNode> children = [];
  _JNode? fallback;

  Map<String, Object?> toJson() => {
    'type': type,
    if (variant != null) 'variant': variant,
    if (id != null) 'id': id,
    if (condition != null) 'if': condition!.$1,
    if (repeat != null) 'for': repeat,
    if (bind != null) 'bind': bind,
    ...props,
    if (on.isNotEmpty) 'on': on,
    if (slots.isNotEmpty || listSlots.isNotEmpty)
      'slots': {
        for (final entry in slots.entries) entry.key: entry.value.toJson(),
        for (final entry in listSlots.entries)
          entry.key: [for (final node in entry.value) node.toJson()],
      },
    if (children.isNotEmpty)
      'children': [for (final child in children) child.toJson()],
    if (fallback != null) 'fallback': fallback!.toJson(),
  };
}

const _context = BuildContext._();

List<_JNode> _emit(Widget widget) {
  final List<_JNode> nodes;
  switch (widget) {
    case TramaWidget():
      nodes = [_typedNodeJson(widget)];
    case NodeRef() || NodeTemplate() || NoWidget():
      _fail(
        'a node read from a document cannot be written into a screen; '
        'decoded nodes only render',
      );
    case Visibility():
      nodes = _visibility(widget);
    case ForEach<Object?>():
      nodes = _forEach(widget);
    case Fallback():
      nodes = [_fallback(widget)];
    case BuilderTemplate():
      nodes = _template(widget);
    case StatelessWidget():
      nodes = _emit(widget.build(_context));
    default:
      _fail(
        '${widget.runtimeType} extends Widget directly; extend StatelessWidget '
        'or TramaWidget',
      );
  }
  final key = widget.key;
  if (key != null) {
    if (nodes.length != 1) {
      _fail(
        'Key("${key.value}") on ${widget.runtimeType}, which generated '
        '${nodes.length} nodes; put the key on a widget that generates a '
        'single one',
      );
    }
    final node = nodes.single;
    if (node.idKey == null) {
      node.id = _keyId(key);
      node.idKey = key;
    } else if (!identical(node.idKey, key)) {
      _fail(
        'Key("${key.value}") on ${widget.runtimeType} and Key("${node.id}") '
        'on the node it generates; use only one',
      );
    }
  }
  return nodes;
}

String _keyId(Key key) {
  final value = _plain(key.value, 'Key');
  if (value.isEmpty || value.startsWith('@')) {
    _fail(
      'invalid Key("$value"): use a non-empty text that does not start '
      'with "@"',
    );
  }
  return value;
}

(String, int) _and((String, int) left, (String, int) right) {
  final l = left.$2 < 3 ? '(${left.$1})' : left.$1;
  final r = right.$2 < 4 ? '(${right.$1})' : right.$1;
  return ('$l && $r', 3);
}

(String, int) _not((String, int) value) =>
    ('!${value.$2 < _unaryLevel ? '(${value.$1})' : value.$1}', _unaryLevel);

List<_JNode> _visibility(Visibility widget) {
  final visible = switch (widget.visible) {
    _Literal(:final literal) => literal,
    final other => other,
  };
  if (visible is bool) {
    if (visible) return _emit(widget.child);
    final replacement = widget.replacement;
    return replacement == null ? [] : _emit(replacement);
  }
  final condition = _condition(visible);
  void guard(List<_JNode> nodes, (String, int) test) {
    for (final node in nodes) {
      final existing = node.condition;
      node.condition = existing == null ? test : _and(test, existing);
    }
  }

  final shown = _emit(widget.child);
  guard(shown, condition);
  final replacement = widget.replacement;
  if (replacement == null) return shown;
  final hidden = _emit(replacement);
  guard(hidden, _not(condition));
  return [...shown, ...hidden];
}

_JNode _fallback(Fallback widget) {
  _JNode single(Widget part, String name) {
    final nodes = _emit(part);
    if (nodes.length != 1 || nodes.single.repeat != null) {
      _fail(
        'the $name of a Fallback must generate a single node, without '
        'ForEach or Visibility with replacement; put the ForEach around the '
        'Fallback',
      );
    }
    return nodes.single;
  }

  final node = single(widget.child, 'child');
  if (node.fallback != null) {
    _fail('Fallback inside the child of another Fallback; use only one');
  }
  node.fallback = single(widget.fallback, 'fallback');
  return node;
}

List<_JNode> _forEach(ForEach<Object?> widget) {
  final gen = _gen!;
  final each = _top(widget.items._node);
  return gen.scoped(
    [_SymbolKey('ForEach item', writable: true), _SymbolKey('ForEach index')],
    (bindings) {
      final item = _Bound(bindings[0].key);
      final index = _Bound(bindings[1].key);
      final nodes = _emit(widget._build(item, index));
      final key = widget._keyOf(item);
      final repeat = <String, Object?>{
        'each': each,
        'as': bindings[0].name,
        'index': bindings[1].name,
        if (key != null) 'key': _top(_toNode(key)),
      };
      for (final node in nodes) {
        if (node.repeat != null) {
          _fail(
            'two ForEach on the same node: the builder of a ForEach returned '
            'another ForEach; wrap the inner one in a Column, Row or ListView',
          );
        }
        node.repeat = repeat;
      }
      return nodes;
    },
  );
}

final class _BuilderKey extends _Key {
  _BuilderKey(this.name);

  final String name;

  @override
  String get description => 'the local "$name" of a builder';

  @override
  String get fixedName => name;
}

Object? _exprTemplate(ExprTemplate value) => _gen!.scoped(
  [for (final name in value.names) _BuilderKey(_plain(name, 'local'))],
  (bindings) => _json(
    value.builder([
      for (final binding in bindings) Expr<Never>._(_Bound(binding.key)),
    ]),
  ),
);

List<_JNode> _template(BuilderTemplate widget) => _gen!.scoped(
  [for (final name in widget.names) _BuilderKey(_plain(name, 'local'))],
  (bindings) => _emit(
    widget.builder([
      for (final binding in bindings) Expr<Never>._(_Bound(binding.key)),
    ]),
  ),
);

void _checkAncestors(_JNode node, List<String> ancestors) {
  final spec = node.spec;
  if (spec != null) {
    _contract(ContractChecker.ancestorOf(spec, ancestors, node.type));
  }
  if (node.fallback case final fallback?) _checkAncestors(fallback, ancestors);
  ancestors.add(node.type);
  for (final child in [
    ...node.children,
    ...node.slots.values,
    for (final list in node.listSlots.values) ...list,
  ]) {
    _checkAncestors(child, ancestors);
  }
  ancestors.removeLast();
}

/// Fails on the first contract problem reported by the [ContractChecker].
void _contract(List<TramaIssue> issues) {
  if (issues.isEmpty) return;
  final issue = issues.first;
  _fail(
    issue.code == 'children'
        ? '${issue.message}; ForEach and Visibility with replacement '
              'generate more than one node: wrap them in a Column, Row or '
              'ListView'
        : issue.message,
  );
}
