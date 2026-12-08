# Components and app actions as classes

This is the contract for writing a component (or an app action) of trama.
It is the only way: there is no generated code, no hand-written
`ComponentSpec` for apps, no `Node(spec, ...)` in the DSL and no builder
function. Read it whole before touching a component.

## The model in one page

A component is a pair of hand-written classes, plus one registration line.

1. **The node, pure Dart** (`package:trama`, or the contracts package of an
   app). It extends `TramaWidget`. It is the DSL class screens write
   (`Text('Total $count')`), the contract (props, events, slots, variants,
   version) and the decoder the app uses. It has typed fields, a `const`
   constructor that reads as Flutter's, `encode` (what the screen writes
   into the node) and a `fromJson` factory (how the node is read back).
2. **The builder, Flutter** (`trama_components`, or the app). It extends
   `TramaBuilder<N>` and builds the widget of a node already decoded into
   `N`, reading every value through the build scope `s`.
3. **The registration**, class to class:
   `TramaComponent(Text.fromJson, TextBuilder(tokens))`, or
   `registry.node(Text.fromJson, const TextBuilder())`.

```dart
// contracts (pure Dart)
final class CounterLabel extends TramaWidget {
  const CounterLabel(
    this.text, {
    super.key,
    this.count,
    this.maxLines,
    this.color,
    this.onTap,
  });

  factory CounterLabel.fromJson(NodeReader r) => CounterLabel(
    r.requireText('text'),
    count: r.integer('count'),
    maxLines: r.config.integer('maxLines'),
    color: r.color('color'),
    onTap: r.event('tap'),
  );

  final String text; // a text: constant, interpolated or `name.asText`
  final Value<int>? count; // variable: a state, `.literal(3)`, `.when(...)`
  final int? maxLines; // configuration: a constant, no expression
  final Color? color; // a value class of the DSL: `.token('primary')` works
  final Action? onTap;

  @override
  String get type => 'counter.label';

  @override
  void encode(NodeWriter w) => w
    ..text('text', text)
    ..value('count', count)
    ..config('maxLines', maxLines)
    ..value('color', color)
    ..event('tap', onTap);
}

// app (Flutter)
final class CounterLabelBuilder extends TramaBuilder<c.CounterLabel> {
  const CounterLabelBuilder();

  @override
  Widget build(BuildContext context, c.CounterLabel node, TramaBuildScope s) =>
      GestureDetector(
        onTap: s.handler(node.onTap),
        child: DsLabel(
          s.text(node.text) ?? '',
          count: s.watch(node.count),
          maxLines: node.maxLines,
          color: TramaValues(context).color(s.raw(node.color)),
        ),
      );
}

registry.node(c.CounterLabel.fromJson, const CounterLabelBuilder());
```

Builder files import the DSL with a prefix (`import 'package:trama/widgets.dart'
as t;`), since the node classes have the names of Flutter.

### Why the base is `TramaWidget` and not `TramaNode`

`TramaNode` is the compiled node of a document in `trama_core` (the protocol
model the session, the expander, validation and DevTools walk). Renaming it
would break the CLI templates and skills that use it. `TramaWidget` reads
well next to `StatelessWidget` (composition) and `TramaBuilder` (Flutter).

## The API

### The three kinds of props

Every prop is of one of three kinds. The kind decides the field, the
constructor parameter, the read, the write and how the builder reads it.
No parameter is ever `Object` or `Object?`, and no constructor casts: the
compiler rejects a wrong value.

- **Variable** (content and state: the `value` of a `Checkbox`, the
  `index` of an `IndexedStack`, the `opacity` of an `Opacity`): a
  `Value<T>`. It takes a state or any `Expr<T>` as it is
  (`Checkbox(value: accepted)`), `.literal(x)`, `.when(condition, then:
  a, orElse: b)` and `.match(key, {k1: a, k2: b}, orElse: c)`.
- **Text** (what a person reads: `data`, `label`, `tooltip`,
  `semanticsLabel`): a plain `String`. A constant (`'Save'`), an
  interpolation (`'Total $count'`), or an expression as the whole text
  (`name.asText`).
- **Configuration** (everything else: `maxLines`, `softWrap`,
  `clipBehavior`, durations, enums): the plain type of Flutter (`int?`,
  `double?`, `bool?`, `String?`, `Duration?`, an enum of the DSL), with no
  expression. `w.config` rejects an expression at generation, and
  validation reports one in a document written by hand (`prop-type`,
  `arg-type` for an action): the contract derived from `fromJson` marks
  every prop read with `r.config` (`Prop.config`).

The value classes of the DSL (`Color`, `EdgeInsets`, `TextStyle`,
`Alignment`, `BorderRadius`, `MainAxisAlignment`...) are configuration
typed with their class, so the dot shorthands of Flutter work
(`padding: .all(8)`). Each one is also the `Value` of itself: a variable
prop typed `Value<Color>` takes `Color(0xFF2E7D32)` as it is. To bind one
to the state, `X.of(expr)` (`TextStyle.of(env['titleStyle'].cast())`),
typed by the class. There is no untyped constructor: the readers of
`fromJson` build a decoded value with `X.of` too.

The approved kind of every prop of `package:trama` is in the list of the
typed props refactor, one table per group.

### `Value<T>`

`Value<T>` is a sealed class: its members are `Expr<T>` (and so `Ref`,
`StateRef` and the parameters), the value classes of the DSL and the
literals of `Value.literal`. All of them live in `trama_core`, which is why
the family can be sealed: the screen generation and the build scope know
how to write and read each one, and nothing else can pretend to be a value.

| Written as | JSON |
|---|---|
| `count` (an `Expr<int>`) | `{"$": "count"}` |
| `.literal(3)` | `3` |
| `.when(count > 3, then: .literal('many'), orElse: .literal('few'))` | `{"$": "count > 3 ? 'many' : 'few'"}` |
| `.match(status, {'idle': .literal(0)}, orElse: .literal(1))` | `{"$": "status == 'idle' ? 0 : 1"}` |
| `Color(0xFF2E7D32)` | `"#2E7D32"` |
| `Color.of(env['brand'].cast())` | `{"$": "env.brand"}` |

`.when` and `.match` compile to the conditional of the expression
language: there is no new wire format.

`value.value` gives the value itself when it is known without evaluating
anything: in an action handler (arguments are evaluated before the handler)
and for decoded constants and literals. It throws `StateError` for an
expression, so a builder never reads a stale value by mistake: builders use
`s.watch`.

### Values by widget state: `ByState`

Flutter takes some props as a `WidgetStateProperty`: one value, or a value
for each state of the widget. The DSL has one type for them, `ByState<T>`,
keyed by the `WidgetState` enum (`hovered`, `focused`, `pressed`,
`selected`, `disabled`, `error`, the states the builders resolve), with
`orElse` for the others. It writes the map by state of the protocol, and
`ByState.all(x)` writes the value itself.

`ByState<T>` is a member of `Value<T>`, so a variable prop takes it with
no extra API, and a configuration prop by state is typed `ByState<T>?`:

```dart
Checkbox(
  value: accepted,
  fillColor: .byState({.selected: Color(0xFF2E7D32)}, orElse: Color(0xFF9E9E9E)),
)
Switch(value: on, trackOutlineWidth: const .all(2))
```

| Written as | JSON |
|---|---|
| `.byState({.selected: Color(0xFF00FF00)}, orElse: Color(0xFF0000FF))` | `{"default": "#0000FF", "selected": "#00FF00"}` |
| `ByState.all(2)` | `2` |

Declare the prop with its `PropType.states(...)` (`r.value<Color>(name,
const PropType.states(PropType.color))`, or `r.byState<double>(...)` for
configuration) and read it in the builder with `s.raw` and the
`_statesOf` helper of the group, which builds the `WidgetStateProperty`.

### Style classes

The styles and configuration objects of Flutter are value classes of the
DSL with the names and constructors of Flutter: `RoundedRectangleBorder`
and the other `ShapeBorder`s, `BoxConstraints`, `IconThemeData`,
`AnimationStyle` (`AnimationStyle.noAnimation`), `ChipAnimationStyle`,
`StrutStyle`, `TextHeightBehavior`, `ButtonStyle`, `MenuStyle`,
`InputDecorationTheme`, the grid delegates, `ScrollCacheExtent`,
`SystemUiOverlayStyle` and the text input formatters. Each one writes the
JSON `TramaStyle` and `TramaValues` read, and is a configuration prop typed
with its class. A new one lives in `trama_core` (`styles.dart`), since
`Value` is sealed: it extends `_Wire`, has an `.of` constructor that binds
it and that the readers take, and gets an encode test against the JSON the
builder reads. Never type a prop `Map<String, Object?>` for an object of
Flutter.

### Texts and `asText`

A text prop is a `String`, so it is checked by the compiler and stays
`const`. `Expr.toString()` is a marker, so a Dart interpolation becomes an
interpolation of the document: `Text('Total $count')` writes
`{"$": "'Total ${count}'"}`. `count.asText` is the expression itself as the
whole text: `Text(count.asText)` writes `{"$": "count"}`. Both show the
same text; use `asText` where the screen passed an expression before, so
the export keeps its hash.

On the device, `r.text` gives the constant as it is, or a marker of the
decoded expression that `s.text(node.label)` evaluates and tracks.

### The table

| Kind | Field and parameter | `fromJson` | `encode` | Builder |
|---|---|---|---|---|
| variable | `Value<T>` / `Value<T>?`, `this.x` | `r.value<T>(name, type)`, `r.require<T>(name, type)`, `r.string`, `r.integer`, `r.number`, `r.boolean`, `r.list`, `r.map`, `r.any`, `r.duration`, `r.enumValue(name, E.values)` | `w.value` | `s.watch(node.x)` |
| text | `String` / `String?`, `this.x` | `r.requireText(name)`, `r.text(name)` | `w.text` | `s.text(node.x)` |
| configuration | `int?`, `double?`, `bool?`, `String?`, `Duration?`, a DSL enum, `this.x` | `r.config.integer`, `r.config.number`, `r.config.boolean`, `r.config.string`, `r.config.duration`, `r.config.enumValue(name, E.values)`, `r.config.value<T>(name, type)` | `w.config` (generic: `config<T extends Object>(name, T? value)`) | `node.x`; `s.enumOf(node.x, FlutterEnum.values)` for an enum |
| configuration, plain lists and maps (a `rect`, HTTP headers, the `params` of a screen) | `List<double>?`, `Map<String, String>?`, `Map<String, Object?>?` only for data of any shape | `r.config.numbers`, `r.config.texts`, `r.config.map` | `w.config` | `node.x` |
| configuration by widget state (`thumbIcon`, `trackOutlineWidth`) | `ByState<T>?` | `r.byState<T>(name, PropType.states(...))` | `w.value` | `_statesOf(s.raw(node.x), read)` |
| a list of value classes (`inputFormatters`, `shadows`) | `List<X>?` | `r.wires(name, type, X.of)` | `w.config` | `s.raw` of each item |
| a value class of the DSL (`Color?`, `EdgeInsets?`, `TextStyle?`, `Alignment?`, `Curve?`, `ShapeBorder?`, `BoxConstraints?`, `ButtonStyle?`...) | the same type (`this.padding`) | `r.color`, `r.insets`, `r.textStyle`, `r.shape`, `r.constraints`, `r.buttonStyle`... or `r.wire(name, type, X.of)` | `w.value` | `s.raw(node.x)` with `TramaStyle` / `TramaValues`, `s.enumOfValue` for a class with the names of a Flutter enum |
| `InputDecoration?` | the same | `inputDecorationOf(r, 'decoration')` | `w.value('decoration', d)` and one `w.slot` per entry of `d?.slots` | `TramaStyle` |
| `Widget` / `Widget?` (single child) | the same | `r.child() ?? const NoWidget()` for a required one | `w.child` | `s.child` |
| `Widget?` (slot) | the same | `r.slot(name)` | `w.slot(name, x)` | `s.child` |
| `List<Widget>` (children) | the same | `r.children()` | `w.children` | `s.children`, `s.lazyChildren`, `s.items` |
| `List<Widget>?` (list slot) | the same | `r.listSlot(name)` | `w.listSlot(name, x)` | `s.children` |
| `Action?` (event) | the same | `r.event(name)` | `w.event(name, x)` | `s.handler`... |
| `Ref<T>?` (`bind`) | the same | `r.bind<T>(type)` | `w.bind(x)` | `s.binding` |
| a builder of Flutter (`Widget Function(BuildContext, Expr<Object?> index)?`) | the same | `r.template(slot, locals)` (`'children'` for the builder of the children; `child: true` when Flutter passes the child it wraps, as `loadingBuilder`) | `w.template(slot, x, locals)` (with the same `child:`) | `s.template` |
| a function that answers at once (`Value<String?> Function(Expr<Object?> value)?`, `Value<bool?> Function(Expr<String> day)?`: it returns the `Value` of what Flutter's function returns) | the same | `r.lambda(name, type, locals)` | `w.lambda(name, x, locals)` | `s.lambda` |

Keep the `PropType` of each read: the contract derived from `fromJson`, the
schema and the `prop-type` validation stay the same whatever the kind.
A configuration prop holding an expression in a document written by hand
would read as `null` on the device (the default of Flutter), so validation
reports it as a `prop-type` error and the document does not open.

Keep the locals of a template or lambda in a `static const` of the class and
use it in both `fromJson` and `encode`.

Named constructors of Flutter are variants: a public `final String? variant`
field set by each constructor, `w.variant(variant)` in `encode`, and in
`fromJson` `final variant = r.variant(const {'icon', 'tonal'})` to pick the
constructor.

What the reader does not cover is a getter of the node, read once from the
instance: `type`, `version` (raise it when new documents depend on a
change), `parent`, `ancestor`, `childTypes`, `sensitive`, `answers` (events
whose steps `return` a value to the widget) and `methods` (the
`MethodSpec`s of the methods steps call on the node by its key).

### The expressions of the DSL are typed too

The operators and the actions take `Value`s, never `Object`:

| Write | Takes |
|---|---|
| `ref.set(value)`, `Do.set(ref, value)` | a `Value<T>` of the type of the `Ref<T>` (`count.set(count + .literal(1))`; `ref.set` checks it exactly, `Do.set` lets Dart widen `T`) |
| `a.eq(b)`, `a.neq(b)`, `a.isNull`, `a.isNotNull` | a `Value<T?>` of the type of `a` |
| `a + b`, `a < b`... | a `Value<num?>` (`IntExpr`: an `int` keeps `Expr<int>`; `DoubleExpr`: a `double` gives `Expr<double>`) |
| `when(c, a, b)`, `Value.when`, `Do.when`, `If` | a `Value<bool?>` condition and branches of one `Value<R>` |
| `a['key']`, `a.at(i)`, `list.elementAt(i)` | a text key; a `Value` index or computed key |
| `Do.get(api, '/orders/$id')` and the other verbs | a text path; `body:` a `Value<Object?>`, `query:`/`headers:` a `Map<String, Value<Object?>>` |
| `Do.push(screen)` | a `ScreenTarget`: a `Screen` of the package or `.id('shop/picker')` (a text: constant, interpolated or `expr.asText`) |
| `Do.popUntil(until)` and `...AndRemoveUntil` | a `RouteMatch` (`const .first()`, `.named('/home')`) |
| `Do.run(action, args)`, `Do.method(key, m, args)`, `params:`, `Do.pop(result)`, `Do.emit(name, data)`, `Do.returns(value)` | `Value<Object?>` (JSON chosen by the screen): `{'id': item['id'], 'page': .literal(1)}` |

A constant is `.literal(x)` wherever a `Value` is expected (`const
.literal(true)` in a const context); `expr.cast<T>()` retypes an
expression read from a map. The codemod of a stage converts the uses:
the analyzer lists every place. The CLI templates and the fixtures under
`packages/trama_cli/test/fixtures` are not analyzed: search them. Source
maps of the examples (`*.map.json`) move with the source lines: re-export
them (`trama export` in each screens package under `examples/`, with the
`--out` its README gives).

### `fromJson` is the contract

`specOf(Text.fromJson)` runs the decoder against a recording reader (once,
plus once per variant it declares) and turns every read into the
`ComponentSpec` (props with type and `required`, events, slots, list slots,
children, locals, `bind`, variants). That spec is what validation,
`trama export --schema/--form-schemas/--describe/--validate`, the
capabilities, the manifest `requires`, `trama mcp` (`trama_catalog`) and
DevTools see. It is cached by decoder, so the same tear-off always gives the
same spec (reserved names are compared by identity).

So `fromJson` **only reads and builds**: no logic that depends on a value,
no I/O. Every prop is read on every path (read before branching, as `Text`,
`FilledButton` and `AlertDialog` do).

Catalogs take the derived specs: `TramaCatalog(components: [specOf(X.fromJson)],
actions: [actionSpecOf(Y.fromJson)])`. `basicCatalog` adds `basicNodes`.

### The builder and its scope

`TramaBuilder<N>.build(BuildContext context, N node, TramaBuildScope s)`.

| `s.` | For |
|---|---|
| `watch(node.x)` | a variable prop (`Value<T>`), converted to the declared type (`String`, `int`, `double`, `bool`, the enum of the DSL...) and tracked |
| `text(node.x)` | a text prop: the constant, or the evaluated expression, tracked |
| `node.x` | a configuration prop, read as it is |
| `raw(node.x)` | the JSON of a value class of the DSL, for `TramaStyle` and `TramaValues` |
| `enumOf(node.x, FlutterEnum.values)` | a Flutter enum from a configuration enum of the DSL |
| `enumOfValue(node.x, FlutterEnum.values)` | a Flutter enum from a value class with the names of a Flutter enum (`TextAlign`, `BoxFit`...) or a `Value<E>` of a DSL enum, evaluated and tracked |
| `child(node.child)`, `children(node.children)`, `lazyChildren(node.children)` | widgets of children and slots, with `for`, `if`, `use` and `fallback` expanded; `lazyChildren` of the node's own children follows its `feed` and fires `endReached` |
| `items<T>(node.children)` | children read as data (the `TextSpan` of `Text.rich`), each decoded with its own `scope` |
| `config(node.slot)` | a child read as a `TramaConfig`, for a builder that looks into a component of another type (the height a `tabBar` asks for) |
| `template(node.builder)` | the `TramaTemplate` of a builder slot; `build({'index': i})` inside the builder Flutter calls |
| `lambda(node.predicate)` | a function of the locals that evaluates the expression |
| `handler`, `handlerWith`, `hasHandler`, `dispatch`, `dispatchForResult` | events |
| `binding(node.bind)` | the `TramaBinding` of `bind` |
| `expose`, `keep` | methods steps call by the node key; controllers kept while the node is on screen |
| `icon(node.icon)` | Flutter's `IconData` built from the code point of the node |
| `id`, `context`, `builderChild` | the node id; the Flutter context; the `child` a builder template got |

Each read is a dependency of the node: the node rebuilds when, and only
when, something it read changes (the scope reuses the tracker of the
renderer). A node is decoded once per node of the document, whatever the
rebuilds. A builder that throws shows the error placeholder of that node
only.

Token fallbacks: builders without Material take a `TokenFallbacks`
(`tokens.values(context)` is the `TramaValues` with the fallbacks of
`widgetComponents` or `materialComponents`); Material builders use
`materialValuesOf(context)`.

### App actions

The same pattern: a `TramaAction` (pure Dart, the step screens write) and a
`TramaActionHandler<A>` (the app), registered class to class.

```dart
final class ShowToast extends TramaAction {
  ShowToast({required this.message, this.seconds, this.product});

  factory ShowToast.fromJson(ArgsReader r) => ShowToast(
    message: r.requireText('message'),
    seconds: r.config.integer('seconds'),
    product: r.map('product'),
  );

  final String message; // text
  final int? seconds; // configuration
  final Value<Map<String, Object?>>? product; // variable: from the state

  @override
  String get name => 'shop.toast';

  @override
  void encode(ArgsWriter w) => w
    ..text('message', message)
    ..config('seconds', seconds)
    ..value('product', product);
}

final class ShowToastHandler extends TramaActionHandler<ShowToast> {
  const ShowToastHandler();

  @override
  Object? handle(ShowToast action, ActionCall call) {
    toasts.show(action.message, seconds: action.seconds ?? 3);
    return null;
  }
}

FilledButton(onPressed: ShowToast(message: 'Saved $name'), child: ...)
registry.handler(ShowToast.fromJson, const ShowToastHandler());
```

The arguments of a step are evaluated before the handler runs, so a text
argument is the final text, a configuration argument the plain value and
`action.product?.value` the evaluated map. `into:`, `onError` and
`whenComplete` work as on any step. `name`,
`version`, `sensitive` and `timeout` are getters; the arguments come from
`fromJson` (`actionSpecOf`). Node arguments are `r.node(name)` /
`w.node(name, widget)`; `nodeArgumentOf(action.child)` gives the
`NodeArgument` a presenter shows. Function arguments are `r.lambda` /
`w.lambda`, evaluated with `evaluateLocals(action.predicate, {...})`.
Services stay `ServiceSpec('shop.api')`: a name, a version and options, with
no arguments to type.

## How the classes reach the registry

`TramaComponent(decode, builder)` compiles to the internal registration
of the renderer: the spec is `specOf(decode)` and the builder decodes the
node (once per node of the document) and calls the `TramaBuilder`.
Everything downstream (the view, `if`/`for`/`use`, `fallback`, tracking,
DevTools, source maps, presenters) works on that registration.
`registry.handler(decode, handler)` does the same for an app action with
`actionSpecOf(decode)`. Those registrations (`ComponentDefinition`,
`ActionDefinition`, `registry.component`/`action` of the
`RegistryDefinitions` extension) live in
`package:trama_core/renderer.dart`: renderers and the SDK use them (the
core components `defer`, `hostSlot` and `builderChild`, `fetch` and the
navigation); apps never do.

`basicCatalog` is `specOf` of every class of `basicNodes` plus the core
specs (`deferSpec`, `builderChildSpec`, `hostSlotSpec`), the SDK actions
and the Material actions. `ComponentSpec`, `ActionSpec` and `Prop` remain
as that derived model, read by validation, the schema, `--describe`, the
capabilities and `trama mcp`.

## Wire format

A node is `{"type", "variant", "id", "if", "for", "bind", props..., "on",
"slots", "children", "fallback"}`. `encode` writes the props in a fixed
order (the order of the constructor of Flutter), then the events, then the
slots, so every export keeps its hash while the class does not change.
Changing that order changes the hash of every exported screen that uses
the component.

## Icons

No name table in the app. A node writes the icon itself, by the fields of
Flutter's `IconData`:

```json
{"type": "icon", "icon": {"codePoint": 58727, "fontFamily": "MaterialIcons"}}
```

(`fontPackage` and `matchTextDirection` when set.) The DSL `IconData` has
the constructor of Flutter (`IconData(0xe5d5, fontFamily:
'MaterialIcons')`) and `IconData.of(expr)`; `Icons` of the DSL
(`packages/trama/lib/src/icons.dart`) is a hand-written list of the common
Material icons. `test/icons_test.dart` of `trama_components` compares
every constant with Flutter's `Icons` of the same name: add the pair there
when you add a constant. A prop that takes an icon reads `r.icon(name)` (or
`PropType.states(PropType.icon)` for an icon by state) and its builder
calls `s.icon(node.icon)` (`TramaStyle.icon(json)` for a raw value).

The app builds `IconData` from the code point, so it cannot tree shake
the icon fonts: every `flutter build` of an app that uses trama passes
`--no-tree-shake-icons` (the whole MaterialIcons font ships, about
1.6 MB). Without it the Android, iOS and macOS builds stop with "This
application cannot tree shake icons fonts", and the web build trims the
font silently (the icons of the screens show as empty boxes). `flutter
run` and `flutter test` do not tree shake.

## The recipe

For a new component:

1. **Write the node** in the nodes file of its group
   (`packages/trama/lib/src/nodes/<group>.dart`): the constructors of
   Flutter with `this.x` for every field, each prop typed by its kind
   (`Value<T>?`, `String?` or the plain type; value classes, widgets,
   actions, refs and functions keep their types), dartdoc on every public
   member, `fromJson` reading every prop with its type and kind, `encode`
   in the order of Flutter, the getters the contract needs. Add the decoder to the group list (`layoutNodes`,
   `textNodes`...). Dart enums the props need go in
   `packages/trama/lib/src/enums.dart` (hand-written).
2. **Write the builder** in the builders file of the group
   (`packages/trama_components/lib/src/components/<group>.dart`): a
   `TramaBuilder<t.X>` reading through `s`. Add it to `<group>Widgets(tokens)`
   (no Material) or `<group>Material()`.
3. **Tests**: a derived-spec test (`specOf(X.fromJson)` has the props,
   events, slots and variants of Flutter), an encode test (`X(...).toJson()`,
   expressions and variants included) and a widget test of what the builder
   does on its own (templates, lambdas, `items`, methods).
4. **Verify** (the list below) and re-export the assets of `integration/`
   and of the examples when the component appears in them.

Patterns by kind, from the reference components:

| Kind | Reference | What to copy |
|---|---|---|
| leaf with text and configuration, variants, data children | `Text` (+ `TextSpan`) | `String` and plain fields, `r.requireText`, `r.config.*`, `r.variant`, `s.text`, `s.items<t.TextSpan>` with per-item scopes and events |
| variant props, JSON configuration and builders with the child they wrap | `Image` | props read only in the path of their variant, `r.config.numbers`/`texts`, `r.template(..., child: true)` |
| icons | `Icon`, `Switch` (`thumbIcon`) | `r.icon`, `s.icon`, `PropType.states(PropType.icon)` |
| multi-child | `Column` | DSL value classes with dot shorthands, `s.enumOfValue`, `s.children` |
| events + single child + variants + methods | `FilledButton` | `r.child() ?? const NoWidget()`, `methods` getter, `focusNodeOf(s)`, `enabled` |
| several slots + list slot (Material) | `AppBar` | `s.child` per slot, `nonEmpty(s.children(node.actions ?? const []))`, `s.config` for a `PreferredSize` slot |
| sliver + lazy keyed children + builder template + feed | `SliverList` | `s.lazyChildren(node.children)` (keeps `feed`, `endReached` and `indexOf` for keyed items), `r.template`/`s.template` |
| form field (bind, validation, focus, methods, decoration) | `TextFormField` | `r.bind`, `r.lambda` + `s.lambda` (validator), `r.template` + `s.template` (error), `inputDecorationOf`, `formFieldMethods`, `s.keep`, `s.expose` |
| shown through a presenter | `AlertDialog` | nothing special: `Do.showDialog(child: AlertDialog(...))` writes the node and the presenter renders it through the registry |

Slivers: a sliver builder returns a sliver and reads its children with
`s.lazyChildren`; the children of a node with a `feed` prop and an
`endReached` event get the pagination for free (the prop must be named
`feed`, the event `endReached`). Presenters (`dialog`, `modalBottomSheet`,
`snackBar`) render a node like any other.

### Verification

```sh
fvm flutter pub get
fvm dart format --output=none --set-exit-if-changed packages/trama_core packages/trama packages/trama_flutter packages/trama_components packages/trama_cli packages/trama_lint
fvm flutter analyze                     # 0 issues
(cd packages/trama_lint && fvm dart test)   # the rules of trama_lint over every package, on every run
(cd packages/trama && fvm dart test)
(cd packages/trama_core && fvm dart test)
(cd packages/trama_components && fvm flutter test)
(cd packages/trama_flutter && fvm flutter test)
(cd examples/trama_only/screens && fvm dart test)            # and the other screens packages of examples/
(cd examples/counter_four_ways/app && fvm flutter test)
(cd integration && DART="fvm dart" FLUTTER="fvm flutter" ./run.sh export && ./run.sh unit)
git status integration examples   # no document changed (*.map.json follow the source lines)
git ls-files | grep -E '\.g\.dart$'      # nothing
```

### Checklist of a component

- [ ] node in `nodes/<group>.dart`, in the group list, dartdoc on public members
- [ ] constructors of Flutter, `this.x` only: no `Object`/`Object?` parameter, no cast
- [ ] each prop of its kind: `Value<T>` (variable), `String` (text) or the plain type (configuration)
- [ ] `fromJson` reads every prop on every path of its variant, with its type
- [ ] `encode` writes props, events and slots in a fixed order
- [ ] `type`, `version`, `parent`/`ancestor`/`childTypes`, `sensitive`, `answers`, `methods` as needed
- [ ] builder in `components/<group>.dart`, in `<group>Widgets` or `<group>Material`
- [ ] spec, encode and builder tests
- [ ] exported assets re-exported; `flutter analyze` 0 issues; formatted
- [ ] no generated code, no reflection, no em dash

## Decisions

1. **Name of the base class**: `TramaWidget` (the protocol already has
   `TramaNode`).
2. **Icons**: by code point, the app builds `IconData` and ships the whole
   font; apps build with `--no-tree-shake-icons`.
3. **`Icons` in the DSL**: hand-written, the common Material icons; any
   other glyph is `IconData(0xe5d5, fontFamily: 'MaterialIcons')`.
4. **Typed props, checked by the compiler**: every prop is a `Value<T>`, a
   `String` or a plain type, so a wrong value does not compile. The
   constructors stay `const` and keep the dot shorthands of Flutter
   (`padding: .all(8)`, `value: .literal(true)`). The contract
   (`prop-type` at export) still checks what a document written by hand
   holds.
5. **One way to write a component or an app action**: the class pair. The
   definitions they compile to are internal to the renderers
   (`package:trama_core/renderer.dart`).
6. **`Value` is sealed**: its members (`Expr`, the value classes of the
   DSL, `Value.literal`) all live in the author library of `trama_core`,
   so the generation and the build scope handle each one exhaustively. A
   component package adds props, not new kinds of value.
7. **Texts are `String`**: a text interpolates with Dart (`'Total
   $count'`); `asText` writes an expression as the whole text, so screens
   that passed an expression keep their export byte for byte.
