# The DSL in detail

## Screen, params, env

```dart
// screens/lib/order.dart
import 'package:trama/widgets.dart';

final class OrderScreen extends Screen {
  OrderScreen() : super('shop/order');

  late final orderId = param<String>('orderId'); // required: not nullable
  late final tab = param<int?>('tab'); // optional
  late final loading = state('loading', false);

  @override
  List<ParamRef<Object?>> get params => [orderId, tab];

  @override
  Action get onInit => Do.set(loading, const .literal(true));

  @override
  Map<String, Action> get on => {
    'refresh': Do.set(loading, const .literal(true)),
  };

  @override
  Widget build() => Column(
    children: [
      Text('Order $orderId, tab ${tab.orElse(const .literal(0))}'),
      Text('Hello, ${env['user']['name']}'),
    ],
  );
}
```

- `params` are read-only; copy one into a state in `onInit` to change it.
  Every param the screen reads must be listed in `params` (the DSL fails
  otherwise).
- `env` is read-only data of the app (user, locale, flags).
- `onInit` runs after the first frame; `on: {'name': action}` runs when
  the app calls `controller.dispatch('name', data)` (the data is `event`).
- `state('password', '', sensitive: true)` keeps the value out of logs.
- Handles are `late final` fields: created once per instance, in any
  order, so one may read another. No field may be named `id`, `on` or
  `shared`: they are getters of `Screen`.

## The options of a screen

Every option is a getter of `Screen` with no value by default; override
only what the screen needs.

| Getter | What it is |
|---|---|
| `params` | `List<ParamRef<Object?>>`: what whoever opens the screen passes |
| `extraState` | `List<StateRef<Object?>>`: states to include even if no node reads them |
| `shared` | `List<StateRef<Object?>>`: states shared with other screens of the page (see `trama-hybrid`) |
| `onInit` | `Action`: runs when the screen starts |
| `on` | `Map<String, Action>`: `dispose` and the events the app dispatches |
| `canPop` | `Value<bool>`: whether the user may leave (back button) |
| `onPopRequest` | `Action`: runs when the user tries to leave and `canPop` is false; the screen closes only if it ends with `Do.returns(const .literal(true))` |
| `build()` | `Widget`: the root widget, built on every generation |

```dart
// screens/lib/note.dart
import 'package:trama/widgets.dart';

final class NoteScreen extends Screen {
  NoteScreen() : super('shop/note');

  late final note = state('note', '');

  @override
  Value<bool> get canPop => note.isEmpty;

  @override
  Action get onPopRequest => Do.set(
    note,
    const .literal(''),
  ).then(Do.returns(const .literal(true)));

  @override
  Widget build() => TextField(bind: note);
}
```

## Expressions

| Dart | On the device |
|---|---|
| `count + const .literal(1)`, `price * qty`, `a < b` | arithmetic, comparison |
| `a.eq(b)`, `a.neq(b)`, `a.isNull`, `a.isNotNull` | `==`, `!=`, `== null`, `!= null` |
| `a.and(b)`, `a.or(b)`, `a.not()` | `&&`, `\|\|`, `!` |
| `a.orElse(b)` | `a ?? b` |
| `when(c, a, b)` | `c ? a : b` (`a` and `b` are `Value`s) |
| `.literal(x)` | a constant where a `Value<T>` is expected |
| `'Total: $total'` | interpolation |
| `order['items'].at(const .literal(0))['name']`, `order.field<String>('name')` | paths (`null` safe) |
| `text.trim()`, `text.isEmpty`, `text.length`, `text.contains(const .literal('@'))` | text functions |
| `list.where((x) => ...)`, `list.any(...)`, `list.append(x)`, `list.removeAt(i)` | list functions |
| `value.cast<String?>()` | the same expression with another Dart type |
| `expr.asText` | an expression as the whole text of a text prop |

Collections are replaced, never mutated: `Do.set(items, items.append(x))`,
with `x` a `Value` (`.literal({'id': 'n1', 'done': false})`). A value read
from a map is `Object?`: give it a type with `.cast<T>()` or
`field<T>('key')`.

## Showing and repeating

```dart
// screens/lib/tasks.dart
import 'package:trama/widgets.dart';

final class TasksScreen extends Screen {
  TasksScreen() : super('shop/tasks');

  late final tasks = state<List<Map<String, Object?>>>('tasks', [
    {'id': 't1', 'title': 'Write the screen', 'done': false},
  ]);

  @override
  Widget build() => Column(
    children: [
      Visibility(
        visible: tasks.isNotEmpty,
        replacement: const Text('Nothing to do'),
        child: Text('${tasks.length} tasks'),
      ),
      ForEach(
        tasks,
        (task) => CheckboxListTile(
          bind: task.field<bool>('done'),
          title: Text('${task['title']}'),
        ),
        key: (task) => task['id'],
      ),
    ],
  );
}
```

- `Visibility` without `replacement` removes the node while the
  condition is false.
- The item of `ForEach` is an alias of its path: `bind:` on it writes the
  right item. `ForEach.indexed(list, (item, i) => ...)` gives the index.

## Widgets

- The class name in lower camel case is the component (`FilledButton` is
  `filledButton`); a named constructor is a variant
  (`FilledButton.tonal`).
- A `Widget` parameter is a slot (`leading`, `title`), a `List<Widget>` a
  list slot (`actions`).
- Enums and values use Flutter names with dot shorthands:
  `mainAxisAlignment: .center`, `padding: const .all(16)`.
- Props are of three kinds: a variable prop is a `Value<T>` (a state as
  it is, `.literal(x)`, `.when(...)`, `.match(...)`), a text prop is a
  `String` (`'Total $count'`, `name.asText`) and a configuration prop is
  the plain Dart type (`maxLines: 1`, `softWrap: false`).
- Theme tokens: `Color.token('primary')`,
  `TextStyle.token('titleMedium')`.

## Reuse and functions

Helpers live in any file of `lib/`; only classes that extend `Screen` are
screens.

```dart
// screens/lib/parts.dart
import 'package:trama/widgets.dart';

/// Inlined where it is used, as a Flutter StatelessWidget.
final class PriceTag extends StatelessWidget {
  const PriceTag(this.price, {super.key});

  final String price; // a text: 'Free' or '\$$total'

  @override
  Widget build(BuildContext context) =>
      Text(price, style: const TextStyle.token('titleMedium'));
}

/// A Dart helper that returns an expression: inlined too.
Expr<bool> isLate(Ref<Object?> order) =>
    order['eta'].cast<num>() < const .literal(0);

/// Written once in the document and called by name.
final lineTotal = DocFunction<num>(
  'lineTotal',
  (Expr<num> price, Expr<num> quantity) => price * quantity,
);
```

```dart
// screens/lib/cart_line.dart
import 'package:trama/widgets.dart';

import 'parts.dart';

final class CartLineScreen extends Screen {
  CartLineScreen() : super('shop/cart_line');

  late final line = state<Map<String, Object?>>('line', {
    'price': 12,
    'quantity': 2,
    'eta': 3,
  });

  @override
  Widget build() => Row(
    children: [
      PriceTag(
        '\$${lineTotal(line['price'].cast(), line['quantity'].cast())}',
      ),
      Visibility(visible: isLate(line), child: const Text('Late')),
    ],
  );
}
```

What several screens share (state, a loading action, `onInit`) can live
in an `abstract` base class; abstract classes are neither exported nor
listed in a module:

```dart
// screens/lib/account/account_screen.dart
import 'package:trama/widgets.dart';

abstract class AccountScreen extends Screen {
  AccountScreen(super.id);

  late final busy = state('busy', false);

  @override
  Action get onInit => Do.set(busy, const .literal(false));
}
```

Functions the expression language lacks (money, dates) are functions of
the app: a `FunctionSpec` in the contracts (see `contracts.md`).

## Parts of other teams and of the page

```dart
// screens/lib/home_promo.dart
import 'package:trama/widgets.dart';

final class HomePromoScreen extends Screen {
  HomePromoScreen() : super('shop/home_promo');

  @override
  Widget build() => Column(
    children: [
      Defer(
        source: 'shop/counter',
        placeholder: const SizedBox(height: 120),
        error: const SizedBox.shrink(),
      ),
      const HostSlot(name: 'promo', child: Text('No offers today')),
    ],
  );
}
```

`Defer` loads another screen into the hole after this one opens;
`HostSlot` is filled by the Flutter page (see `trama-hybrid`).

## What fails

The constructor throws `AuthorException` for an invalid screen id. While
generating, the DSL throws (`trama check` shows code `dsl`) for `==` on an
expression, props or events that do not match the spec, a `push` whose
params do not match the target, a local read outside the steps that fill
it, a repeated param or shared state, `popRequest` in `on` (use
`onPopRequest`), an expression in a configuration prop, or `init` in
both `on` and `onInit`.

The module is checked by the export too: an id outside its `namespace`
(`namespace`), two screens with the same id (`duplicate-id`), a module
without screens (`no-screens`), two modules with the same namespace
(`duplicate-namespace`) and a screen class that no module lists
(`unlisted-screen`).
