---
title: Writing screens
description: The Dart DSL of trama, widgets, state, params, env, expressions, lists, reuse and functions.
---

# Writing screens

Screens are written with `package:trama/widgets.dart`, a pure Dart DSL
with the names of Flutter. Running a screen does not draw anything: it
builds a document, which `trama export` writes as JSON and the app renders
with its own widgets.

## The screen {#the-screen}

```dart
import 'package:trama/widgets.dart';

final orderId = param<String>('orderId');
final loading = state('loading', false);

final screen = Screen(
  id: 'shop/order',
  params: [orderId],
  onInit: Do.set(loading, true),
  on: {'refresh': Do.set(loading, true)},
  build: () => Text('Order $orderId'),
);
```

| `Screen` parameter | What it is |
|---|---|
| `id` | `namespace/path`, lowercase letters, digits, `_` and `-` |
| `params` | the parameters the screen takes (`param<T>(...)`) |
| `state` | state keys to keep in the document even if `build` never reads them |
| `shared` | state keys the screen accepts from a `TramaSharedState` (see [shared state](../integrate.md#13-shared-state-between-fragments)) |
| `onInit` | the action that runs right after the first frame |
| `on` | handlers of app events, by name, run by `controller.dispatch(name, data)` |
| `canPop`, `onPopRequest` | the exit guard (see [Navigation](./navigation.md#exit-guard)) |
| `build` | the root widget |

`trama export` reads the top-level `final screen` of each file of
`lib/screens/` (or `lib/trama/screens/`). A state used in `build` is in the
document automatically.

## Widgets {#widgets}

The widget classes follow Flutter:

- the class name in lower camel case is the `type` of the node
  (`FilledButton` is `filledButton`);
- the parameters of the constructor are the props, with the same names and
  values (`mainAxisAlignment: .center`, `padding: const .all(16)`);
- a callback is an event without `on` (`onPressed` is `pressed`), and
  takes an `Action`;
- a named constructor is a `variant` (`FilledButton.tonal(...)` is
  `"variant": "tonal"`);
- a `Widget` parameter is a slot with the same name (`leading`, `title`),
  and a `List<Widget>` a list slot (`actions`);
- `key: const Key('pay')` becomes the node id `"id": "pay"`, used by
  tests and by steps that call a method of the node.

```dart
Scaffold(
  appBar: AppBar(title: const Text('Orders')),
  body: ListView(children: [
    ListTile(
      leading: const Icon(Icons.receipt),
      title: const Text('Order #12'),
      onTap: Do.pushNamed('/orders/12'),
    ),
  ]),
  floatingActionButton: FloatingActionButton(
    onPressed: Do.emit('order.new'),
    child: const Icon(Icons.add),
  ),
)
```

The list of components with their props, events and slots is in the
[components reference](../reference/components.md). Components of your
app are written the same way, with a DSL class from your contracts (see
[Create a component](../by-hand/component.md)).

:::tip Hybrid files
The DSL and Flutter share names (`Text`, `Column`, `Key`). A file of the
app that uses both imports the DSL with a prefix:
`import 'package:trama/widgets.dart' as dsl;`. The lint rule
`dsl_import_needs_prefix` adds it for you.
:::

## State {#state}

```dart
final count = state('count', 0);
final form = state('form', {'name': '', 'email': ''});
final items = state<List<Map<String, Object?>>>('items', []);
```

`state(name, initial)` declares a key of the screen state and returns a
typed reference (`StateRef<T>`). The state is the only part of the
document the screen writes:

- with an action: `Do.set(count, count + 1)`, or a path inside it:
  `Do.set(form['name'], '')`;
- with `bind:` on an input: `TextField(bind: form.field<String>('name'))`,
  `Checkbox(bind: accepted)`; typing writes the state, and a write shows
  in the input (`ref['key']` reads a path as `Ref<Object?>`,
  `ref.field<T>('key')` as a typed `Ref<T>` an input can bind);
- from the app: `controller.write('count', 3)`.

A write notifies only the nodes that read an overlapping path.
Collections are replaced, never mutated: `Do.set(items,
items.append(item))`.

A state that holds personal data or a secret takes `sensitive: true`:

```dart
final password = state('password', '', sensitive: true);
```

The screen reads and writes it as usual. The document lists it in
`"sensitive"`, and observers, logs and the inspector see `[REDACTED]` for
every write under it (see [Keeping personal data out of
observations](./flutter-app.md#redaction)).

`local<T>('name')` is a value that lives only in the sequence of steps
that fills it, such as the result of a request (`into: response`). Reading
it outside that sequence fails while generating.

## Params and env {#params-and-env}

```dart
final orderId = param<String>('orderId');     // required string
final tab = param<int?>('tab');               // optional integer
final accent = param<String?>('accent', type: PropType.color);
```

The type comes from `T` (`String`, `int`, `num`, `bool`, `List`, `Map`,
else `any`), and a non-nullable `T` is required. Whoever opens the screen
passes them (`Do.push(screen, params: {...})`, `TramaScreen(id, params:
...)`); the session checks them when it opens, and the export checks every
`push` of the package. Params are read-only: copy one into the state in
`onInit` when the screen must change it.

`param<String>('pin', sensitive: true)` marks a parameter as personal data
or a secret: its declaration gets `"sensitive": true` and observers see
`[REDACTED]` instead of its value.

`env` is read-only data of the app that every screen reads: the user, the
locale, feature flags.

```dart
Text('Hello, ${env['user']['name']}')
```

The app sets it in `TramaFlutter(env: {...})`, `TramaScreen(env: {...})`
or `controller.setEnv(...)`, and changes it while the app runs with
`TramaFlutter(envListenable: ...)` (the user after a sign-in): reading
`env` in a node rebuilds it when the value changes, as reading a state
does. A screen opened by another screen starts with the `env` of the one
that opened it. See
[`env` that changes](../integrate.md#env-that-changes).

## Expressions {#expressions}

Reading a state, a param, `env` or a local gives an `Expr<T>`: a typed
value that the DSL turns into an expression of the protocol, evaluated on
the device.

| Dart | Expression |
|---|---|
| `count + 1`, `price * qty`, `total / 2` | arithmetic on numbers |
| `count > 3`, `a <= b` | comparisons |
| `a.eq(b)`, `a.neq(b)` | equality (`==` on an `Expr` throws: it would compare Dart objects while generating) |
| `a.and(b)`, `a.or(b)`, `a.not()` | logic |
| `a.orElse(b)` | `a ?? b` |
| `when(cond, a, b)` | `cond ? a : b` |
| `'Total: $total'` | interpolation (`'Total: ${total}'`) |
| `order['items'][0]['name']` | member and index; reading through `null` gives `null` |
| `text.length`, `text.isEmpty`, `text.isNotEmpty`, `text.trim()`, `text.toUpperCase()`, `text.contains(x)` | text functions |
| `list.length`, `list.where(f)`, `list.map(f)`, `list.any(f)`, `list.every(f)`, `list.firstWhere(f)`, `list.append(x)`, `list.removeAt(i)` | list functions, with Dart lambdas |
| `maxOf(a, b)`, `minOf(a, b)` | `max`, `min` |
| `invoke('sort', [list])` | any built-in function or function of the app |
| `value.cast<String?>()` | the same expression, typed as `T` |

Only `null` and `false` are false: `0`, `''` and `[]` are true, so write
`items.isNotEmpty` or `count > 0`. The language, its built-in functions
and its limits are in [Expressions](./expressions.md).

## Showing and repeating {#showing-and-repeating}

```dart
Visibility(
  visible: cart.isNotEmpty,
  child: const Text('Your cart'),
  replacement: const Text('The cart is empty'),
)

ForEach(
  orders,
  (order) => ListTile(title: Text('${order['number']}')),
  key: (order) => order['id'],
)

ForEach.indexed(steps, (step, i) => Text('${i + 1}. ${step['text']}'))
```

- `Visibility` without `replacement` (nor the `maintain` props) writes an
  `if` on the child: the node exists only while the condition is true.
  With a `replacement`, it is the `visibility` component, which shows one
  or the other.
- `ForEach` repeats a node for each item; `key:` gives each item a stable
  identity, so rows keep their text, focus and scroll when the list
  changes. Without it, the lint warns (`missing_foreach_key`). The item is
  an alias of its path: `Checkbox(bind: task.field<bool>('done'))` writes the right
  item of the state.
- Long lists go in a lazy `ListView` (or `GridView`, `SliverList`) and
  page with a [feed](./forms-and-lists.md#lists-in-pages).

## Reusing parts of a screen {#reusing-parts-of-a-screen}

**A `StatelessWidget`** groups widgets, as in Flutter. It is inlined
where it is used:

```dart
final class PriceTag extends StatelessWidget {
  const PriceTag(this.price, {super.key});

  final Object price;

  @override
  Widget build(BuildContext context) =>
      Text('\$$price', style: const TextStyle.token('titleMedium'));
}
```

**A helper function** that returns a widget or an action works the same
way. Shared helpers of several screens go in a file whose name starts
with `_` (`lib/screens/_parts.dart`), which is not a screen.

**Templates.** The protocol has `templates` (a node defined once and
instantiated with `use`/`with`). The DSL does not need them: the export
warns about repeated subtrees of 300 bytes or more
(`repeated-subtree`), and the fix is a `ForEach`, a named action or a
document function.

**Builder slots.** A Flutter builder becomes a template with locals:
`LayoutBuilder(builder: (context, constraints) => ...)` reads
`constraints` on the device.

## Components that an older app may lack {#components-that-an-older-app-may-lack}

```dart
Fallback(
  child: ShopRating(value: 4),
  fallback: const Text('4 / 5'),
)
```

An app that knows `shop.rating` shows it; an app released before it
shows the fallback, and the screen does not require the component. See
[Compatibility](./compatibility.md).

## Parts loaded later and native parts {#parts-loaded-later-and-native-parts}

```dart
Defer(
  source: 'promo/banner',
  params: {'placement': 'home'},
  placeholder: const SizedBox(height: 120),
  error: const SizedBox.shrink(),
)

HostSlot(name: 'promo', child: const Text('No offers today'))
```

- `Defer` fills a hole with another screen (of any namespace) after the
  screen opens: a banner owned by another team, a slow section. The child
  has its own state and params, follows the `env` of the parent and
  navigates with its navigator.
- `HostSlot` is a place the Flutter page that shows the screen fills with
  a widget of its own (`TramaScreen(hostSlots: {...})`), with a child for
  when it gives nothing.

## Functions {#functions}

Three ways, from the simplest:

1. **A Dart helper that returns an expression.** It runs while generating
   and inlines the expression where it is used.

   ```dart
   Expr<bool> isLate(Ref<Object?> order) => order['eta'].cast<num>() < 0;
   ```

2. **A `DocFunction`**, written once in the document and called by name,
   so a big expression repeated in many nodes is stored once. Its body is
   a Dart function of up to six typed parameters; it sees only its
   parameters, the roots and other functions.

   ```dart
   final lineTotal = DocFunction<num>(
     'lineTotal',
     (Expr<num> price, Expr<num> quantity) => price * quantity,
   );

   Text('${lineTotal(item['price'], item['quantity'])}')
   ```

3. **A function of the app**, for what the expression language cannot do:
   formatting money and dates, translations. Three files, as any contract:

   ```dart
   // contracts.dart: the spec, listed in functions: of the TramaCatalog
   const moneySpec = FunctionSpec('shop.money', minArgs: 1, maxArgs: 1);

   // widgets.dart: the DSL helper
   Expr<String> money(Object amount) => invoke(moneySpec.name, [amount]);

   // app/lib/trama/host.dart: the implementation
   ..function(FunctionDefinition(moneySpec, (args) {
     final amount = args.first;
     return amount is num ? '\$${amount.toStringAsFixed(2)}' : '';
   }))
   ```

   Then `Text('Total: ${money(total)}')`. Functions of the app must be pure
   and fast: they run on every rebuild of the nodes that use them.

## Theme tokens {#theme-tokens}

Colors accept `#RRGGBB`, `#AARRGGBB` or a token of the theme; texts accept
a typography role:

```dart
Container(
  padding: const .all(16),
  decoration: const BoxDecoration(
    color: Color.token('surfaceContainer'),
    borderRadius: BorderRadius.circular(12),
  ),
  child: const Text(
    'Spring offer',
    style: TextStyle.token('headlineMedium', color: Color.token('primary')),
  ),
)
```

`trama_components` resolves every Material 3 `ColorScheme` and `TextTheme`
token (in light and dark); `TramaTheme` adds or overrides tokens such as
`brand.accent`. See [Components](./components.md#theme-tokens).

## Events and lifecycle {#events-and-lifecycle}

- `onInit` runs once, right after the first frame in which the screen is
  shown (so it may navigate, emit or use the `BuildContext` in an action
  of the app).
- `on: {'name': action}` handles `controller.dispatch('name', data)` from
  the app; the data is `event` inside the handler.
- `on: {'dispose': action}` runs when the screen goes away.

## What the DSL refuses {#what-the-dsl-refuses}

The DSL checks each screen while generating and throws an
`AuthorException` with a message for, among others: `==` on an
expression; a widget whose props, events or slots do not match its spec;
a `push` whose params do not match the target screen; a local read
outside the sequence that filled it; `into` on a step without a result;
`onError`, `whenComplete` or `into` twice on the same step; `policy` or
`debounce` inside a sequence; an `ActionError` used outside its
`onError`; an invalid screen id; a path of a request that leaves its
service. `trama export` and `trama dev` show it with the file of the
screen.
