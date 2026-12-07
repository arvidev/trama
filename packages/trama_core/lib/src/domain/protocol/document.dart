import '../contract/specs.dart';
import '../expr/ast.dart';
import 'action_step.dart';
import 'document_codec.dart';
import 'event_handler.dart';
import 'feed.dart';
import 'protocol.dart';

/// A compiled prop or argument value: a constant, an expression or a
/// collection with expressions inside.
///
/// [DocumentCodec.value] builds it: `{"$": "..."}` at any depth becomes a
/// [TramaExprValue]; lists and maps that hold one become [TramaListValue]
/// and [TramaMapValue]; everything else stays a [TramaConstant]. A renderer
/// gets the current value with `TramaSession.resolve`.
///
/// ```dart
/// final value = DocumentCodec.value({'total': {r'$': 'price * qty'}}, 'p');
/// value is TramaMapValue; // true
/// ```
sealed class TramaValue {
  /// Base constructor for the subtypes.
  const TramaValue();

  /// Visits every expression inside this value.
  void visitExpressions(void Function(TramaExpr expr) visitor) {
    switch (this) {
      case TramaConstant():
        break;
      case TramaExprValue(:final expr):
        visitor(expr);
      case TramaListValue(:final items):
        for (final item in items) {
          item.visitExpressions(visitor);
        }
      case TramaMapValue(:final entries):
        for (final entry in entries.values) {
          entry.visitExpressions(visitor);
        }
    }
  }
}

/// A JSON value without expressions. A plain string is always a constant,
/// even with `${...}` in it: interpolation only happens inside an
/// expression, as `{"$": "'Hello, ${name}'"}`.
final class TramaConstant extends TramaValue {
  /// Wraps [value].
  const TramaConstant(this.value);

  /// The JSON value.
  final Object? value;
}

/// An expression: `{"$": "count + 1"}` or `{"$": "'${count} items'"}`
/// (a string literal with interpolation inside the expression).
final class TramaExprValue extends TramaValue {
  /// Wraps [expr].
  const TramaExprValue(this.expr);

  /// The compiled expression.
  final TramaExpr expr;
}

/// A list with at least one expression inside, evaluated item by item.
final class TramaListValue extends TramaValue {
  /// Wraps [items].
  const TramaListValue(this.items);

  /// The items.
  final List<TramaValue> items;
}

/// A map with at least one expression inside, evaluated entry by entry.
final class TramaMapValue extends TramaValue {
  /// Wraps [entries].
  const TramaMapValue(this.entries);

  /// The entries.
  final Map<String, TramaValue> entries;
}

/// The `for` of a node: repeats it for each item of [each].
///
/// ```json
/// {"type": "text", "for": {"each": "items", "as": "item", "index": "i",
///  "key": "item.id"}, "text": {"$": "item.name"}}
/// ```
///
/// The short form `"for": "items"` uses the names `item` and `index`. The
/// item is a writable alias of `items[i]`, so `bind` and `set` on it write
/// the list. [key] keeps the identity of the items across rebuilds; a
/// repeated key is reported and falls back to the index.
class TramaFor {
  /// Creates a repetition.
  const TramaFor({
    required this.each,
    required this.item,
    required this.index,
    this.key,
  });

  /// The list to repeat over.
  final TramaExpr each;

  /// The local name of the current item (`as`, `item` by default).
  final String item;

  /// The local name of the current index (`index` by default).
  final String index;

  /// The identity of each item, to keep state across rebuilds.
  final TramaExpr? key;
}

/// A compiled node of the screen tree.
///
/// ```json
/// {"type": "filledButton", "id": "save", "if": "dirty", "enabled": {"$": "!saving"},
///  "on": {"pressed": [{"do": "run", "name": "save"}]},
///  "children": [{"type": "text", "data": "Save"}]}
/// ```
///
/// The reserved keys are `type`, `variant`, `use`, `with`, `id`, `if`,
/// `for`, `bind`, `on`, `children`, `slots` and `fallback`; every other key
/// is a prop.
/// Keys starting with `$` are reserved for future versions and ignored
/// ([ignoredKeys]).
class TramaNode {
  /// Creates a node.
  const TramaNode({
    required this.id,
    required this.location,
    this.type,
    this.variant,
    this.template,
    this.withArgs = const {},
    this.condition,
    this.repeat,
    this.bind,
    this.on = const {},
    this.children = const [],
    this.slots = const {},
    this.listSlots = const {},
    this.fallback,
    this.props = const {},
    this.ignoredKeys = const [],
  });

  /// The node id: the JSON `id` (unique in the document, not starting with
  /// `@`), or one derived from the position, such as `@root/2/0`. Renderers
  /// use it as the key of the component and errors cite it.
  final String id;

  /// The JSON path of the node, such as `root.children[2]`.
  final String location;

  /// The component type, such as `text` or `shop.card`; `null` when the
  /// node uses a [template] (`"use"`).
  final String? type;

  /// `variant`: the named constructor of the component, such as `tonal`
  /// for `FilledButton.tonal`; `null` for the unnamed one.
  final String? variant;

  /// `use`: the name of the document template this node instantiates.
  final String? template;

  /// `with`: the arguments of the [template], visible to it as locals.
  final Map<String, TramaValue> withArgs;

  /// `if`: the node shows only while this is true (re-evaluated when the
  /// state it reads changes).
  final TramaExpr? condition;

  /// `for`: repeats the node for each item.
  final TramaFor? repeat;

  /// `bind`: the state path the component reads and writes, as an
  /// `input` bound to `query`. Only components whose spec has a `bind`
  /// type accept it.
  final TramaExpr? bind;

  /// The event handlers by event name, such as `tap`; the handlers see the
  /// event data as `event`.
  final Map<String, EventHandler> on;

  /// The child nodes.
  final List<TramaNode> children;

  /// The named child slots, such as `leading`; each holds one node.
  final Map<String, TramaNode> slots;

  /// The slots that hold a list of nodes, such as the `actions` of an
  /// `appBar`; each item may have `for` and `if`.
  final Map<String, List<TramaNode>> listSlots;

  /// Shown instead when the app does not know [type]. With a fallback, an
  /// unknown component is only a warning and the requirements do not list
  /// it.
  final TramaNode? fallback;

  /// The props by name.
  final Map<String, TramaValue> props;

  /// Reserved keys (`$...`) the reader does not know and ignored.
  final List<String> ignoredKeys;

  /// Visits this node, its children, slots (list slots included) and
  /// fallback.
  void visit(void Function(TramaNode node) visitor) {
    visitor(this);
    for (final child in children) {
      child.visit(visitor);
    }
    for (final slot in slots.values) {
      slot.visit(visitor);
    }
    for (final list in listSlots.values) {
      for (final item in list) {
        item.visit(visitor);
      }
    }
    fallback?.visit(visitor);
  }
}

/// A whole screen, immutable, with every expression already compiled.
///
/// Decode it with [TramaDocument.parse] (or let `TramaRepository` load it)
/// and run it with a `TramaSession`; [visitNodes], [visitActions] and
/// [visitExpressions] walk it for tools such as validators.
///
/// ```dart
/// final document = TramaDocument.parse({
///   'sdui': 1,
///   'id': 'shop/counter',
///   'state': {'count': 0},
///   'actions': {
///     'add': [{'do': 'set', 'path': 'count', 'value': {r'$': 'count + 1'}}],
///   },
///   'root': {'type': 'text', 'text': {r'$': r"'${count} taps'"}},
/// });
/// document.initialState; // {count: 0}
/// document.actions.keys; // (add)
/// ```
class TramaDocument {
  /// Creates a document; most code uses [TramaDocument.parse].
  const TramaDocument({
    required this.version,
    required this.id,
    required this.initialState,
    required this.functions,
    required this.actions,
    required this.templates,
    required this.on,
    required this.root,
    required this.ignoredKeys,
    this.params = const {},
    this.canPop,
    this.shared = const [],
    this.feeds = const {},
    this.sensitive = const [],
  });

  /// Accepts the JSON as text or already decoded. A shortcut for
  /// [DocumentCodec.decode]; an invalid shape throws a
  /// `TramaFormatException` with the JSON path.
  factory TramaDocument.parse(Object source) => DocumentCodec.decode(source);

  /// The protocol version, `"sdui"` (between `Protocol.minVersion` and
  /// `Protocol.maxVersion`).
  final int version;

  /// The screen id, such as `shop/home`; `null` in a `defer` child without
  /// one.
  final String? id;

  /// `state`: the initial state of the screen. Only these top-level keys
  /// exist; expressions read them by name (`count`) or as `state.count`.
  final Map<String, Object?> initialState;

  /// `functions`: the document functions by name, each a lambda such as
  /// `"(price, qty) => price * qty"`, called as `subtotal(a, b)`.
  final Map<String, TramaExpr> functions;

  /// `actions`: the named actions run by `{"do": "run", "name": ...}`.
  final Map<String, List<ActionStep>> actions;

  /// `templates`: nodes instantiated by `{"use": name, "with": {...}}`.
  final Map<String, TramaNode> templates;

  /// The document handlers: `init`, `dispose`, `popRequest` and the events
  /// the app sends through `dispatch`.
  final Map<String, EventHandler> on;

  /// The root node; it cannot have `for`.
  final TramaNode root;

  /// `params`: the parameters the screen is opened with, read as
  /// `params.x`, as `{"id": {"type": "string", "required": true}}`. The
  /// session checks them on open.
  final Map<String, Prop> params;

  /// `"canPop"`: whether the user may leave the screen (back button,
  /// `maybePop`), as `true`, `false` or an expression over the state.
  /// `null` when absent: the screen closes freely, unless it has
  /// `on.popRequest`, which makes it `false`.
  final TramaValue? canPop;

  /// `"shared"`: the keys of [initialState] the screen accepts from
  /// outside, as `["cart"]`. Opened with a `TramaSharedState`, the screen
  /// reads and writes them there, together with the other screens that
  /// share it; without one, they are local like any other key.
  final List<String> shared;

  /// `"feeds"`: the lists the screen loads page by page, by name. Each one
  /// has a state of the same name, which only the session writes; the
  /// `loadMore` and `refresh` actions and the `feed` prop of the
  /// scrollables use them.
  final Map<String, TramaFeed> feeds;

  /// `"sensitive"`: the keys of [initialState] (or [feeds]) whose values
  /// are personal data or secrets, as `["password"]`. Observers and the
  /// inspector see `[REDACTED]` for every write under them. The DSL fills
  /// it from `state(..., sensitive: true)` and from the components whose
  /// spec is `sensitive`.
  final List<String> sensitive;

  /// Whether the screen guards its exit, with `canPop` or `on.popRequest`.
  /// Renderers only install a back-button guard when this is true.
  bool get guardsPop =>
      canPop != null || on.containsKey(Protocol.popRequestEvent);

  /// Reserved keys (`$...`) the reader does not know and ignored.
  final List<String> ignoredKeys;

  /// Visits every node of [root] and of the templates, children, slots and
  /// fallbacks included.
  void visitNodes(void Function(TramaNode node) visitor) {
    root.visit(visitor);
    for (final template in templates.values) {
      template.visit(visitor);
    }
  }

  /// Visits every action step of the document, nested ones included.
  void visitActions(void Function(ActionStep step) visitor) {
    void all(Iterable<List<ActionStep>> lists) {
      for (final list in lists) {
        for (final step in list) {
          step.visit(visitor);
        }
      }
    }

    all(actions.values);
    all([for (final handler in on.values) handler.steps]);
    visitNodes(
      (node) => all([for (final handler in node.on.values) handler.steps]),
    );
  }

  /// Visits every expression of the document.
  void visitExpressions(void Function(TramaExpr expr) visitor) {
    functions.values.forEach(visitor);
    visitNodes((node) {
      if (node.condition != null) visitor(node.condition!);
      if (node.bind != null) visitor(node.bind!);
      final repeat = node.repeat;
      if (repeat != null) {
        visitor(repeat.each);
        if (repeat.key != null) visitor(repeat.key!);
      }
      for (final value in [...node.props.values, ...node.withArgs.values]) {
        value.visitExpressions(visitor);
      }
    });
    canPop?.visitExpressions(visitor);
    for (final feed in feeds.values) {
      if (feed.key != null) visitor(feed.key!);
      for (final value in feed.args.values) {
        value.visitExpressions(visitor);
      }
    }
    visitActions((step) => step.visitExpressions(visitor));
  }
}
