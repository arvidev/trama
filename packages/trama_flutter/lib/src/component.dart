import 'dart:async';

import 'package:flutter/widgets.dart';

import 'package:trama_core/renderer.dart';

import 'feed.dart';

/// Builds the Flutter widget of one component node.
///
/// The builder is the Flutter half of a component; the other half is its
/// `ComponentSpec` (the contract: props, events, slots, children, `bind`),
/// shared with the screen packages. Pair them in a `ComponentDefinition`
/// and register it in [TramaWidgets]:
///
/// ```dart
/// const badge = ComponentSpec(
///   'acme.badge',
///   props: {'label': Prop(PropType.string, required: true)},
///   events: {'tap'},
/// );
///
/// Widget buildBadge(TramaContext c) => GestureDetector(
///   onTap: c.handler('tap'),
///   child: Text(c.string('label') ?? ''),
/// );
///
/// final registry = TramaWidgets()
///   ..use(coreWidgets)
///   ..component(const ComponentDefinition(badge, buildBadge));
/// ```
///
/// The builder runs inside the `build` of the node, so it must be fast and
/// free of side effects. Everything it reads through [TramaContext] becomes
/// a dependency: the node rebuilds when, and only when, one of them
/// changes. When it throws, the error is reported (kind `build`) and only
/// this node shows the error placeholder.
typedef ComponentBuilder = Widget Function(TramaContext c);

/// The registry of a Flutter app: what its trama screens may use.
///
/// It is a `TramaRegistry` whose component builders are
/// [ComponentBuilder]s. Fill it once at startup, then call `freeze()` and
/// hand the snapshot to `TramaFlutter`:
///
/// ```dart
/// final registry = (TramaWidgets()
///       ..use(materialComponents)
///       ..component(const ComponentDefinition(badge, buildBadge))
///       ..action(const ActionDefinition(showToast, toast))
///       ..function(const FunctionDefinition(money, formatMoney))
///       ..service(const ServiceSpec('shop.api'), ShopHttpService(client))
///       ..serviceMiddleware(AuthHeader(tokens), service: 'shop.api')
///       ..actionMiddleware(ActionAnalytics(analytics))
///       ..stateMiddleware(PersistedState(storage, keys: ['draft']))
///       ..observer(LoggingObserver(print)))
///     .freeze();
/// ```
///
/// - `use(module)` applies a `TramaModule`, a plain
///   `void Function(TramaWidgets)` that a design system publishes;
///   `coreWidgets` and `materialComponents` are modules.
/// - `component`, `action`, `function` and `service` pair a contract with
///   its implementation. Names of the app carry a namespace (`acme.badge`);
///   names without a dot belong to trama. Registering a name twice throws,
///   unless with `override: true` (once per name).
/// - `actionMiddleware`, `stateMiddleware`, `documentMiddleware`,
///   `sourceMiddleware`, `serviceMiddleware`, `navigationMiddleware`,
///   `observer`, `validator`, `sessionHook` and `codec` plug into each step
///   of loading and running a screen.
/// - `freeze()` returns the immutable `RegistrySnapshot` with its catalog,
///   capabilities and pipelines built once.
typedef TramaWidgets = TramaRegistry<ComponentBuilder>;

/// What a [TramaContext] needs from the node that created it. The view
/// implements it.
abstract interface class NodeHost {
  /// The session of the screen.
  TramaSession get session;

  /// The node being built.
  TramaNode get node;

  /// The scope of the node (locals of `for` and templates).
  Scope get scope;

  /// Expands [nodes] (templates, `for`, `if`) in [scope].
  List<NodeInstance> expand(
    Iterable<TramaNode> nodes,
    Scope scope,
    Tracker tracker,
  );

  /// The widget of an expanded node.
  Widget widgetFor(NodeInstance instance);

  /// Runs [handler] with `event = payload`, in [scope] (the scope of the
  /// node when `null`).
  Future<void> fire(
    EventHandler handler,
    Object? payload,
    BuildContext context, {
    Scope? scope,
  });

  /// Runs [handler] with `event = payload` and completes with the value of
  /// its `return`.
  Future<Object?> fireReturning(
    EventHandler handler,
    Object? payload,
    BuildContext context, {
    Scope? scope,
  });

  /// The icons of the registered icon sets, by name.
  Map<String, Object> get icons;

  /// A widget that shows [nodes] in [scope], tracking what they read on
  /// its own; for the templates of builders, built later by Flutter.
  Widget templateFor(List<TramaNode> nodes, Scope scope);

  /// Makes [methods] callable by steps with `"target": <id of the node>`
  /// while the node is on screen.
  void expose(Map<String, NodeMethod> methods);

  /// The context the actions fired from [context] run with.
  ActionContext actionContext(BuildContext context);

  /// The `feedPlaceholder` of the registry, or `null`.
  Object? get feedPlaceholder;

  /// The object kept under [key] while the node is on screen, created by
  /// [create] on first use and passed to [dispose] when the node leaves.
  T keep<T extends Object>(
    Object key,
    T Function() create,
    void Function(T value)? dispose,
  );
}

/// The local the template of a builder holds its `child` under; not a
/// valid identifier, so expressions never read it.
const builderChildLocal = '@builderChild';

/// The template of a builder of Flutter: a slot (or the children) of a
/// node that sees the parameters of the builder as locals.
///
/// [TramaContext.template] gives it during the build; call [build] later,
/// inside the builder Flutter calls (an `errorBuilder`, a `LayoutBuilder`):
///
/// ```dart
/// Widget buildImage(TramaContext c) {
///   final error = c.template('error');
///   return Image.network(
///     c.string('src') ?? '',
///     errorBuilder: error == null
///         ? null
///         : (context, e, stack) => error.build({'error': '$e'}),
///   );
/// }
/// ```
final class TramaTemplate {
  TramaTemplate._(this._host, this._nodes, this._scope);

  final NodeHost _host;
  final List<TramaNode> _nodes;
  final Scope _scope;

  /// The widget of the template with [locals] (by the names the spec
  /// declares in `locals`) and the [child] a `builderChild` node shows.
  /// The nodes read the state and rebuild on their own.
  Widget build([Map<String, Object?> locals = const {}, Widget? child]) =>
      _host.templateFor(
        _nodes,
        _scope.child({...locals, builderChildLocal: ?child}),
      );
}

/// The children of a node, each widget built only when asked for.
///
/// `templates`, `for` and `if` are already expanded, so [length] is the
/// number of widgets to show. Use it for lazy lists: only the items the
/// list builds are created, and each one is a separate node that rebuilds
/// on its own.
///
/// ```dart
/// Widget buildList(TramaContext c) {
///   final items = c.lazyChildren;
///   return ListView.builder(
///     itemCount: items.length,
///     itemBuilder: (context, index) => items[index],
///   );
/// }
/// ```
///
/// Each child widget has a `ValueKey<String>` with [keyAt]: the item key of
/// a `for` (prefixed by the node id) or the id of the node. Give a lazy
/// list [indexOf] as its `findChildIndexCallback` (or the
/// `findItemIndexCallback` of `ListView.separated`), so an item that moves
/// keeps its state (focus, text, scroll) when items are added or removed
/// above it.
final class TramaChildren {
  TramaChildren._(
    this._host,
    this._entries, {
    _Tail? tail,
    void Function(int index)? onBuild,
    int? items,
    void Function()? onEnd,
  }) : _tail = tail,
       _onBuild = onBuild,
       _items = items,
       _onEnd = onEnd;

  final NodeHost _host;
  final List<NodeInstance> _entries;
  final _Tail? _tail;
  final void Function(int index)? _onBuild;
  final int? _items;
  final void Function()? _onEnd;
  Map<String, int>? _indexes;

  /// How many children there are.
  int get length => _entries.length + (_tail == null ? 0 : 1);

  /// How many of the children, from the first, are children of the node.
  /// With a feed, the ones after them are what the feed shows by status
  /// (the slots `loading`, `error`, `empty`, `end`, `loadingMore` and
  /// `moreError`, or the placeholder of the registry): a scrollable of
  /// slivers puts those in a sliver of its own.
  int get itemCount => _items ?? length;

  /// Builds the child at [index].
  Widget operator [](int index) {
    _onBuild?.call(index);
    return widgetAt(index);
  }

  /// Builds the child at [index] without the check of [operator []] for
  /// the end of the list: for a scrollable that builds every child at
  /// once, as the slivers of a `CustomScrollView`, which calls [reachEnd]
  /// itself when the end of its scroll comes near.
  Widget widgetAt(int index) {
    if (index < _entries.length) return _host.widgetFor(_entries[index]);
    return _tail!.widget();
  }

  /// Fires what building one of the last children fires: the event
  /// `endReached` and, with a feed, the next page. Each call fires once;
  /// nothing happens while the feed shows no items (`loading`, `error`,
  /// `empty`).
  void reachEnd() => _onEnd?.call();

  /// Builds every child.
  List<Widget> toList() => [for (var i = 0; i < length; i++) this[i]];

  /// The key of the child at [index], the `ValueKey` of its widget.
  String keyAt(int index) =>
      index < _entries.length ? _entries[index].key : _tail!.key;

  /// The index of the child whose widget has [key], or `null` when no
  /// child has it.
  ///
  /// ```dart
  /// ListView.builder(
  ///   itemCount: items.length,
  ///   itemBuilder: (context, index) => items[index],
  ///   findChildIndexCallback: items.indexOf,
  /// )
  /// ```
  int? indexOf(Key key) {
    if (key is! ValueKey<String>) return null;
    final indexes = _indexes ??= {
      for (var i = 0; i < length; i++) keyAt(i): i,
    };
    return indexes[key.value];
  }
}

/// A child that is no node of the document: the placeholder of a feed.
final class _Tail {
  _Tail(this.key, this.build);

  final String key;
  final WidgetBuilder build;

  Widget widget() => KeyedSubtree(
    key: ValueKey<String>(key),
    child: Builder(builder: build),
  );
}

/// The list size `endReached` last fired for, kept while the node is on
/// screen.
final class _EndReached {
  int? count;
}

/// The two-way link between an input component and a state path.
///
/// A node writes `"bind": "form.name"` (in the DSL,
/// `TextField(bind: name)`); its builder reads [value] to show and calls
/// [set] on every change. The write goes through the state middlewares and
/// every node that reads the path rebuilds. [set] returns the value the
/// path holds afterwards: when a middleware normalizes the input (a mask)
/// or vetoes it, it differs from what was given, and the component must
/// show it, since the node may not rebuild (the state did not change).
/// Only components whose spec declares `bind` (its type) receive one,
/// through [TramaContext.binding]:
///
/// ```dart
/// Widget buildToggle(TramaContext c) {
///   final binding = c.binding;
///   return Switch(
///     value: tramaTruthy(binding?.value ?? c.value('value')),
///     onChanged: (on) => binding?.set(on),
///   );
/// }
/// ```
class TramaBinding {
  /// A binding with the current [value] and the [set] callback.
  const TramaBinding(this.value, this.set);

  /// The current value of the bound path.
  final Object? value;

  /// Writes a new value to the bound path and returns the value stored
  /// there afterwards (after the state middlewares; the previous value
  /// when the write failed or was vetoed).
  final Object? Function(Object? value) set;
}

/// Everything a [ComponentBuilder] receives to build one node.
///
/// It gives the evaluated props ([value], [string], [number], [integer],
/// [flag], [list], [map], [has]), the children ([children], [child],
/// [lazyChildren]), the named slots ([slot]), the events ([handler],
/// [handlerWith], [dispatch], [hasHandler]) and the two-way [binding].
///
/// ```dart
/// const productCard = ComponentSpec(
///   'shop.card',
///   props: {
///     'title': Prop(PropType.string, required: true),
///     'price': Prop(PropType.number),
///     'highlight': Prop(PropType.boolean),
///   },
///   events: {'tap', 'favorite'},
///   slots: {'leading'},
///   children: ChildPolicy.many,
/// );
///
/// Widget buildProductCard(TramaContext c) => Card(
///   color: c.flag('highlight') == true ? Colors.amber.shade50 : null,
///   child: Column(children: [
///     ListTile(
///       leading: c.slot('leading'),
///       title: Text(c.string('title') ?? ''),
///       subtitle: Text('${c.number('price') ?? 0}'),
///       onTap: c.handler('tap'),
///       trailing: IconButton(
///         icon: const Icon(Icons.favorite_border),
///         onPressed: c.hasHandler('favorite')
///             ? () => c.dispatch('favorite', {'title': c.string('title')})
///             : null,
///       ),
///     ),
///     ...c.children,
///   ]),
/// );
/// ```
///
/// Read what you need during `build`, not inside callbacks: each read
/// becomes a dependency of the node, and the node rebuilds only when one of
/// them changes. In debug, reading a prop, event, slot or `bind` that the
/// spec does not declare throws an `AssertionError`, so a contract and its
/// builder cannot drift apart.
final class TramaContext {
  TramaContext._(this._host, this.context, this._tracker, this._spec);

  final NodeHost _host;
  bool _closed = false;

  /// The Flutter context of the node, for `Theme.of`, `MediaQuery.of` and
  /// the like.
  final BuildContext context;
  final Tracker _tracker;
  final ComponentSpec _spec;
  TramaChildren? _children;

  bool _open(String what) {
    if (_closed) {
      throw ContractViolation(
        'the component "${_spec.name}" read $what after its build ended '
        '(inside a callback or a LayoutBuilder); read it in the builder '
        'itself, or the node will not rebuild when it changes',
      );
    }
    return true;
  }

  bool _declared(String what, bool Function(ComponentSpec spec) has) {
    if (!has(_spec)) {
      throw ContractViolation(
        'the component "${_spec.name}" reads $what, which the spec does not '
        'declare',
      );
    }
    return true;
  }

  bool _prop(String name) => _declared(
    'the prop "$name"',
    (spec) =>
        spec.props.containsKey(name) ||
        spec.variants.values.any((props) => props.containsKey(name)),
  );

  bool _event(String name) =>
      _declared('the event "$name"', (spec) => spec.events.contains(name));

  /// The id of the node: its `id` in the JSON (the `key` in the DSL) or the
  /// position the SDK gave it. Useful for keys and semantics labels.
  String get id => _host.node.id;

  /// The `variant` of the node: the named constructor of Flutter it stands
  /// for (`tonal` for `FilledButton.tonal`), or `null` for the unnamed one.
  String? get variant => _host.node.variant;

  /// Whether the node sets the prop [name], even to `null`. Use it to tell
  /// "absent" from a value that evaluated to `null`.
  bool has(String name) {
    assert(_prop(name));
    return _host.node.props.containsKey(name);
  }

  /// The evaluated value of the prop [name], or `null` when absent.
  ///
  /// Constants come as they are in the JSON; expressions
  /// (`{"$": "count + 1"}`) are evaluated against the state, `env`, `params`
  /// and the locals of `for`. An expression that fails gives `null` and
  /// reports an error of kind `expression`. The typed readers below build
  /// on this one.
  Object? value(String name) {
    assert(_prop(name));
    assert(_open('the prop "$name"'));
    final node = _host.node;
    final prop = node.props[name];
    if (prop == null) return null;
    return _host.session.resolve(
      prop,
      _host.scope,
      tracker: _tracker,
      nodeId: node.id,
    );
  }

  /// The prop [name] as a function of the locals the spec declares for it
  /// in `locals`, or `null` when the node does not set it: for a parameter
  /// of Flutter that is a function answering at once, such as the
  /// `selectableDayPredicate` of a `CalendarDatePicker`
  /// (`{"$": "day != '2026-12-25'"}`). Each call evaluates the prop with
  /// the given locals; an expression that fails gives `null` and reports
  /// an error of kind `expression`.
  ///
  /// ```dart
  /// final selectable = c.expression('selectableDayPredicate');
  /// CalendarDatePicker(
  ///   selectableDayPredicate: selectable == null
  ///       ? null
  ///       : (day) => tramaTruthy(selectable({'day': isoDate(day)})),
  ///   ...
  /// )
  /// ```
  Object? Function(Map<String, Object?> locals)? expression(String name) {
    assert(_prop(name));
    assert(
      _declared(
        'the locals of the prop "$name"',
        (spec) => spec.locals.containsKey(name),
      ),
    );
    assert(_open('the prop "$name"'));
    final node = _host.node;
    final prop = node.props[name];
    if (prop == null) return null;
    final session = _host.session;
    final scope = _host.scope;
    return (locals) =>
        session.resolve(prop, scope.child(locals), nodeId: node.id);
  }

  /// The prop [name] as text, converted as interpolation does (`1` →
  /// `"1"`, `true` → `"true"`), or `null` when absent.
  String? string(String name) {
    final result = value(name);
    return result == null ? null : tramaString(result);
  }

  /// The prop [name] as a number, or `null` when it is not one.
  double? number(String name) {
    final result = value(name);
    return result is num ? result.toDouble() : null;
  }

  /// The prop [name] rounded to an integer, or `null` when not a number.
  int? integer(String name) {
    final result = value(name);
    return result is num && result.isFinite ? result.round() : null;
  }

  /// The prop [name] by the truthiness rules of expressions (`null`,
  /// `false`, `0` and `""` are false), or `null` when absent. Compare with
  /// `== true` or use `?? default`.
  bool? flag(String name) {
    final result = value(name);
    return result == null ? null : tramaTruthy(result);
  }

  /// The prop [name] as a list, or `null` when it is not one.
  List<Object?>? list(String name) {
    final result = value(name);
    return result is List ? result : null;
  }

  /// The prop [name] as a map with text keys, or `null` when not a map.
  Map<String, Object?>? map(String name) {
    final result = value(name);
    if (result is! Map) return null;
    return {for (final entry in result.entries) '${entry.key}': entry.value};
  }

  /// The children, each widget built only when read; for lazy lists and
  /// pagers.
  ///
  /// When the spec declares the event `endReached` and the node handles
  /// it, building one of the last `endReachedThreshold` children (3 by
  /// default) fires it, once per number of children. When the spec
  /// declares the prop `feed` and the node is bound to a feed, the
  /// children follow its status: the slot `loading` (or the
  /// [FeedPlaceholder] of the registry) while the first page loads, `error`
  /// when it failed, `empty` when the feed ended without items, and the
  /// items followed by `loadingMore`, `moreError` or, at the end, `end`.
  /// Near the end the next page loads by itself, and the first page loads
  /// when the node first shows up. A builder of a design system that uses
  /// [lazyChildren] gets all of it without code of its own.
  TramaChildren get lazyChildren {
    final children = _children;
    if (children != null) return children;
    assert(_open('the children'));
    final items = _host.expand(_host.node.children, _host.scope, _tracker);
    final feed = _spec.props.containsKey('feed') ? string('feed') : null;
    final reached =
        _spec.events.contains('endReached') && hasHandler('endReached');
    if (feed == null && !reached) {
      return _children = TramaChildren._(_host, items);
    }
    return _children = _feedChildren(items, feed, reached);
  }

  TramaChildren _feedChildren(
    List<NodeInstance> items,
    String? feed,
    bool reached,
  ) {
    final host = _host;
    final session = host.session;
    final actions = host.actionContext(context);
    final threshold = _spec.props.containsKey('endReachedThreshold')
        ? integer('endReachedThreshold') ?? 3
        : 3;
    final watch = host.keep(_EndReached, _EndReached.new, null);
    void fire() => scheduleMicrotask(() {
      if (reached) unawaited(dispatch('endReached'));
      if (feed != null) {
        unawaited(session.loadMore(feed, context: actions, automatic: true));
      }
    });
    void endReached(int count) {
      if (watch.count == count) return;
      watch.count = count;
      fire();
    }

    void Function(int index) near(int count) => (index) {
      if (index < count && index >= count - threshold) endReached(count);
    };
    if (feed == null) {
      return TramaChildren._(
        host,
        items,
        onBuild: near(items.length),
        onEnd: fire,
      );
    }
    final state = session.feedState(feed, tracker: _tracker);
    if (state == null) return TramaChildren._(host, items);
    final status = FeedStatus.values
        .where((status) => status.name == state['status'])
        .firstOrNull;
    if (status != FeedStatus.ready) watch.count = null;
    if (status == FeedStatus.idle) {
      scheduleMicrotask(() => session.showFeed(feed, context: actions));
    }
    NodeInstance? slot(String name) {
      final node = host.node.slots[name];
      if (node == null) return null;
      return host.expand([node], host.scope, _tracker).firstOrNull;
    }

    final error = switch (state['error']) {
      final Map<Object?, Object?> error => {
        for (final MapEntry(:key, :value) in error.entries) '$key': value,
      },
      _ => null,
    };
    _Tail? placeholder(String name, NodeInstance? own) {
      if (own != null) return null;
      final builder = host.feedPlaceholder;
      final data = FeedPlaceholder(
        slot: name,
        feed: feed,
        error: error,
        retry: () => unawaited(session.loadMore(feed, context: actions)),
      );
      return _Tail(
        '${host.node.id}@$name',
        (context) => builder is FeedPlaceholderBuilder
            ? builder(context, data)
            : const SizedBox.shrink(),
      );
    }

    TramaChildren only(String name) {
      final own = slot(name);
      return TramaChildren._(
        host,
        [?own],
        tail: placeholder(name, own),
        items: 0,
      );
    }

    TramaChildren after(String name) {
      final own = slot(name);
      return TramaChildren._(
        host,
        [...items, ?own],
        tail: placeholder(name, own),
        onBuild: near(items.length),
        items: items.length,
        onEnd: fire,
      );
    }

    switch (status) {
      case null || FeedStatus.idle || FeedStatus.loading:
        return only('loading');
      case FeedStatus.error:
        return only('error');
      case FeedStatus.loadingMore:
        return after('loadingMore');
      case FeedStatus.moreError:
        return after('moreError');
      case FeedStatus.ready || FeedStatus.refreshing:
        final end = state['end'] == true;
        if (items.isEmpty) {
          if (!end && status == FeedStatus.ready) endReached(0);
          return TramaChildren._(host, [?slot('empty')], items: 0);
        }
        return TramaChildren._(
          host,
          [...items, if (end) ?slot('end')],
          onBuild: near(items.length),
          items: items.length,
          onEnd: fire,
        );
    }
  }

  /// Every child widget, for `Column`, `Row`, `Stack` and the like. The
  /// components of a spec with `ChildPolicy.many` use it.
  List<Widget> get children => lazyChildren.toList();

  /// The first child widget, or `null` without children; for specs with
  /// `ChildPolicy.one`.
  Widget? get child {
    final all = lazyChildren;
    return all.length == 0 ? null : all[0];
  }

  /// The widget of the slot [name], or `null` when the node does not set it.
  ///
  /// Slots are named single children (`"slots": {"leading": {...}}` in the
  /// JSON), such as the `placeholder` and `error` of `image`. The spec must
  /// list the slot in `slots`.
  Widget? slot(String name) {
    assert(_declared('the slot "$name"', (spec) => spec.slots.contains(name)));
    assert(_open('the slot "$name"'));
    final slot = _host.node.slots[name];
    if (slot == null) return null;
    final entries = _host.expand([slot], _host.scope, _tracker);
    return entries.isEmpty ? null : _host.widgetFor(entries.first);
  }

  /// The widgets of the list slot [name] (`"slots": {"actions": [...]}`),
  /// with `for` and `if` already expanded; empty when the node does not
  /// set it. The spec must list the slot in `listSlots`.
  List<Widget> slotList(String name) {
    assert(
      _declared(
        'the list slot "$name"',
        (spec) => spec.listSlots.contains(name),
      ),
    );
    assert(_open('the list slot "$name"'));
    final nodes = _host.node.listSlots[name];
    if (nodes == null) return const [];
    return [
      for (final entry in _host.expand(nodes, _host.scope, _tracker))
        _host.widgetFor(entry),
    ];
  }

  /// The template of the slot [name] filled by a builder of Flutter, or
  /// `null` when the node does not set it; `children` gives the template
  /// of the children (the `builder` of a `LayoutBuilder`). Call
  /// [TramaTemplate.build] inside the builder, with its parameters as
  /// locals. The spec must declare the locals of [name] in `locals`.
  TramaTemplate? template(String name) {
    assert(
      _declared(
        'the template "$name"',
        (spec) => spec.locals.containsKey(name),
      ),
    );
    assert(_open('the template "$name"'));
    final node = _host.node;
    final nodes = name == 'children' ? node.children : [?node.slots[name]];
    if (nodes.isEmpty) return null;
    return TramaTemplate._(_host, nodes, _host.scope);
  }

  /// The `child` of the builder whose template holds this node, for the
  /// `builderChild` component; `null` outside such a template.
  Widget? get builderChild => switch (_host.scope.lookup(builderChildLocal)) {
    final Widget child => child,
    _ => null,
  };

  /// The icon named by the prop [name] (an `IconData` of a registered
  /// `IconSet`), or `null` when the prop is absent or names no registered
  /// icon; builders show a placeholder icon then.
  IconData? icon(String name) {
    final key = string(name);
    if (key == null) return null;
    return switch (_host.icons[key]) {
      final IconData icon => icon,
      _ => null,
    };
  }

  /// The icon of a registered `IconSet` with the name [name] (`refresh`,
  /// `brand.logo`), or `null` when no set has it; for icons named inside a
  /// value, such as the map by state of the `thumbIcon` of a `switch`.
  IconData? iconNamed(String name) => switch (_host.icons[name]) {
    final IconData icon => icon,
    _ => null,
  };

  /// Makes the [methods] of this node callable by steps with `"target":`
  /// its `id`, while it is on screen; call it on every build (the latest
  /// map wins). The spec must declare each one in `methods`.
  ///
  /// ```dart
  /// Widget buildList(TramaContext c) {
  ///   final controller = c.keep('scroll', ScrollController.new,
  ///       dispose: (controller) => controller.dispose());
  ///   c.expose({
  ///     'jumpTo': (args) => controller.jumpTo((args['offset']! as num).toDouble()),
  ///   });
  ///   return ListView(controller: controller, children: c.children);
  /// }
  /// ```
  void expose(Map<String, NodeMethod> methods) {
    assert(
      methods.keys.every(
        (name) => _declared(
          'the method "$name"',
          (spec) => spec.methods.containsKey(name),
        ),
      ),
    );
    assert(_open('the methods'));
    _host.expose(methods);
  }

  /// The object kept under [key] while this node is on screen: created by
  /// [create] on the first build, the same one on the next builds, and
  /// passed to [dispose] when the node leaves. For controllers the
  /// component owns, such as a `ScrollController` or a `FocusNode`.
  T keep<T extends Object>(
    Object key,
    T Function() create, {
    void Function(T value)? dispose,
  }) {
    assert(_open('kept objects'));
    return _host.keep(key, create, dispose);
  }

  /// Whether the node has steps for [event]; use it to show a control as
  /// disabled when nothing would happen.
  bool hasHandler(String event) {
    assert(_event(event));
    return _host.node.on[event]?.steps.isNotEmpty ?? false;
  }

  /// Fires [event] with `event = payload`, following the `policy` and the
  /// `debounce` of the handler.
  ///
  /// The steps of the handler read [payload] as `event` (`event.id`,
  /// `event.value`). The future completes when the steps end; with the
  /// default policy `drop`, a firing while the previous run is still going
  /// is ignored. The action context carries the `BuildContext` of this
  /// node, so `call.buildContext` points here.
  Future<void> dispatch(String event, [Object? payload]) {
    assert(_event(event));
    final handler = _host.node.on[event];
    if (handler == null || handler.steps.isEmpty) return Future.value();
    return _host.fire(handler, payload, context);
  }

  /// Fires [event] with `event = payload` and completes with the value the
  /// steps give with `return` (`null` without one), for a callback of
  /// Flutter that waits for an answer, such as `confirmDismiss`. The
  /// `policy` and `debounce` of the handler do not apply.
  ///
  /// ```dart
  /// Dismissible(
  ///   key: ValueKey(c.id),
  ///   confirmDismiss: c.hasHandler('confirmDismiss')
  ///       ? (direction) async =>
  ///           await c.dispatchForResult('confirmDismiss', direction.name) ==
  ///           true
  ///       : null,
  ///   child: c.child!,
  /// )
  /// ```
  Future<Object?> dispatchForResult(String event, [Object? payload]) {
    assert(_event(event));
    final handler = _host.node.on[event];
    if (handler == null || handler.steps.isEmpty) return Future.value();
    return _host.fireReturning(handler, payload, context);
  }

  /// The nodes of the slot, list slot or children (`children`) [name] read
  /// as data, for the classes of Flutter that a widget takes but that are
  /// not widgets themselves, such as the `TextSpan` of `Text.rich`. `for`,
  /// `if` and `use` are already expanded; read each one inside this build.
  ///
  /// ```dart
  /// Widget buildRichText(TramaContext c) => Text.rich(
  ///   TextSpan(children: [
  ///     for (final span in c.configs('children'))
  ///       TextSpan(text: span.string('text')),
  ///   ]),
  /// );
  /// ```
  List<TramaConfig> configs(String name) {
    assert(
      _declared(
        'the nodes of "$name"',
        (spec) => name == 'children'
            ? spec.children != ChildPolicy.none
            : spec.slots.contains(name) || spec.listSlots.contains(name),
      ),
    );
    assert(_open('the nodes of "$name"'));
    final node = _host.node;
    final nodes = name == 'children'
        ? node.children
        : node.listSlots[name] ?? [?node.slots[name]];
    return _configs(_host, nodes, _host.scope, _tracker, context);
  }

  /// A callback that fires [event], or `null` without a handler, ready for
  /// `onPressed`, `onTap` and the like (a `null` callback disables most
  /// Flutter controls).
  ///
  /// ```dart
  /// FilledButton(onPressed: c.handler('pressed'), child: c.child)
  /// ```
  VoidCallback? handler(String event) =>
      hasHandler(event) ? () => unawaited(dispatch(event)) : null;

  /// Like [handler], passing the callback argument as `event`; for
  /// `onChanged`, `onSubmitted` and other callbacks with a value.
  ///
  /// ```dart
  /// Slider(value: v, onChanged: c.handlerWith('change'))
  /// ```
  ValueChanged<Object?>? handlerWith(String event) => hasHandler(event)
      ? (payload) => unawaited(dispatch(event, payload))
      : null;

  /// The `bind` of the node, or `null` when it has none.
  ///
  /// The spec must declare `bind` (with the type of the bound value). A
  /// write that fails (a read-only root, a vetoing middleware that throws)
  /// is reported as an `action` error instead of throwing in the widget,
  /// and `set` returns the value the path still holds.
  TramaBinding? get binding {
    assert(_declared('the bind', (spec) => spec.bind != null));
    assert(_open('the bind'));
    final bind = _host.node.bind;
    if (bind == null) return null;
    final session = _host.session;
    final nodeScope = _host.scope;
    final nodeId = _host.node.id;
    return TramaBinding(
      session.evaluateSafe(bind, nodeScope, tracker: _tracker, nodeId: nodeId),
      (value) {
        try {
          return session.assign(bind, nodeScope, value);
        } catch (error, stackTrace) {
          session.report(
            TramaError(
              kind: ErrorKind.action,
              message: 'could not write to "${bind.source}": $error',
              nodeId: nodeId,
              source: bind.source,
              cause: error,
              stackTrace: stackTrace,
            ),
          );
          return session.evaluateSafe(bind, nodeScope, nodeId: nodeId);
        }
      },
    );
  }
}

List<TramaConfig> _configs(
  NodeHost host,
  Iterable<TramaNode> nodes,
  Scope scope,
  Tracker tracker,
  BuildContext context,
) {
  final configs = <TramaConfig>[];
  for (final entry in host.expand(nodes, scope, tracker)) {
    NodeInstance? instance = entry;
    while (instance != null && instance.node.template != null) {
      instance = instantiateTemplate(
        host.session,
        instance.node,
        instance.scope,
        tracker,
      );
    }
    if (instance != null) {
      configs.add(TramaConfig._(host, instance, tracker, context));
    }
  }
  return configs;
}

/// A node its parent reads as data: one item of [TramaContext.configs].
///
/// It stands for a class of Flutter that a widget takes but that is not a
/// widget, such as `TextSpan`: the parent builder reads its props, its
/// events and its own children, and builds the object of Flutter. The
/// values are evaluated in the scope of the node (the item of its `for`)
/// and tracked by the parent, which rebuilds when they change.
final class TramaConfig {
  TramaConfig._(this._host, this._instance, this._tracker, this._context);

  final NodeHost _host;
  final NodeInstance _instance;
  final Tracker _tracker;
  final BuildContext _context;

  /// The `type` of the node, such as `textSpan`.
  String get type => _instance.node.type ?? '';

  /// The key of the node among its siblings: the item key of a `for` or
  /// the id of the node.
  String get key => _instance.key;

  /// Whether the node sets the prop [name], even to `null`.
  bool has(String name) => _instance.node.props.containsKey(name);

  /// The evaluated value of the prop [name], or `null` when absent.
  Object? value(String name) {
    final node = _instance.node;
    final prop = node.props[name];
    if (prop == null) return null;
    return _host.session.resolve(
      prop,
      _instance.scope,
      tracker: _tracker,
      nodeId: node.id,
    );
  }

  /// The prop [name] as text, or `null` when absent.
  String? string(String name) {
    final result = value(name);
    return result == null ? null : tramaString(result);
  }

  /// The prop [name] as a number, or `null` when it is not one.
  double? number(String name) {
    final result = value(name);
    return result is num ? result.toDouble() : null;
  }

  /// The prop [name] rounded to an integer, or `null` when not a number.
  int? integer(String name) {
    final result = value(name);
    return result is num && result.isFinite ? result.round() : null;
  }

  /// The prop [name] by the truthiness rules of expressions, or `null`
  /// when absent.
  bool? flag(String name) {
    final result = value(name);
    return result == null ? null : tramaTruthy(result);
  }

  /// Whether the node has steps for [event].
  bool hasHandler(String event) =>
      _instance.node.on[event]?.steps.isNotEmpty ?? false;

  /// Fires [event] of the node with `event = payload`, in the scope of the
  /// node.
  Future<void> dispatch(String event, [Object? payload]) {
    final handler = _instance.node.on[event];
    if (handler == null || handler.steps.isEmpty) return Future.value();
    return _host.fire(handler, payload, _context, scope: _instance.scope);
  }

  /// A callback that fires [event], or `null` without a handler.
  VoidCallback? handler(String event) =>
      hasHandler(event) ? () => unawaited(dispatch(event)) : null;

  /// Like [handler], passing the callback argument as `event`.
  ValueChanged<Object?>? handlerWith(String event) => hasHandler(event)
      ? (payload) => unawaited(dispatch(event, payload))
      : null;

  /// The widget of the slot [name] of the node, or `null`.
  Widget? slot(String name) {
    final slot = _instance.node.slots[name];
    if (slot == null) return null;
    final entries = _host.expand([slot], _instance.scope, _tracker);
    return entries.isEmpty ? null : _host.widgetFor(entries.first);
  }

  /// The nodes of the slot or list slot [name] of the node, read as data
  /// too; empty when the node does not set it.
  List<TramaConfig> configs(String name) {
    final node = _instance.node;
    return _configs(
      _host,
      node.listSlots[name] ?? [?node.slots[name]],
      _instance.scope,
      _tracker,
      _context,
    );
  }

  /// The children of the node, read as data too.
  List<TramaConfig> get children => _configs(
    _host,
    _instance.node.children,
    _instance.scope,
    _tracker,
    _context,
  );
}

/// The [TramaContext] of the node of [host] built under [context]; the
/// view calls [closeTramaContext] when the build ends. Not exported.
TramaContext openTramaContext(
  NodeHost host,
  BuildContext context,
  Tracker tracker,
  ComponentSpec spec,
) => TramaContext._(host, context, tracker, spec);

/// Marks the end of the build of [c]: in debug, reading a prop, the
/// children, a slot or the `bind` afterwards throws a [ContractViolation].
void closeTramaContext(TramaContext c) => c._closed = true;

/// Thrown in debug when a builder reads a prop, event, slot or `bind` its
/// spec does not declare. It is rethrown, not contained in the node, so the
/// mistake shows up in development and in tests.
class ContractViolation extends AssertionError {
  /// A violation described by [message].
  ContractViolation(String super.message);
}
