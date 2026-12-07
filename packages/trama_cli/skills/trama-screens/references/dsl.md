# The DSL in detail

## Screen, params, env

```dart
// screens/lib/screens/order.dart
import 'package:trama/widgets.dart';

final orderId = param<String>('orderId'); // required: String is not nullable
final tab = param<int?>('tab'); // optional
final loading = state('loading', false);

final screen = Screen(
  id: 'shop/order',
  params: [orderId, tab],
  onInit: Do.set(loading, true),
  on: {'refresh': Do.set(loading, true)},
  build: () => Column(
    children: [
      Text('Order $orderId, tab ${tab.orElse(0)}'),
      Text('Hello, ${env['user']['name']}'),
    ],
  ),
);
```

- `params` are read-only; copy one into a state in `onInit` to change it.
- `env` is read-only data of the app (user, locale, flags).
- `onInit` runs after the first frame; `on: {'name': action}` runs when
  the app calls `controller.dispatch('name', data)` (the data is `event`).
- `state('password', '', sensitive: true)` keeps the value out of logs.

## Expressions

| Dart | On the device |
|---|---|
| `count + 1`, `price * qty`, `a < b` | arithmetic, comparison |
| `a.eq(b)`, `a.neq(b)` | `==`, `!=` |
| `a.and(b)`, `a.or(b)`, `a.not()` | `&&`, `\|\|`, `!` |
| `a.orElse(b)` | `a ?? b` |
| `when(c, a, b)` | `c ? a : b` |
| `'Total: $total'` | interpolation |
| `order['items'][0]['name']`, `order.field<String>('name')` | paths (`null` safe) |
| `text.trim()`, `text.isEmpty`, `text.length`, `text.contains('@')` | text functions |
| `list.where((x) => ...)`, `list.any(...)`, `list.append(x)`, `list.removeAt(i)` | list functions |
| `value.cast<String?>()` | the same expression with another Dart type |

Collections are replaced, never mutated: `Do.set(items, items.append(x))`.

## Showing and repeating

```dart
// screens/lib/screens/tasks.dart
import 'package:trama/widgets.dart';

final tasks = state<List<Map<String, Object?>>>('tasks', [
  {'id': 't1', 'title': 'Write the screen', 'done': false},
]);

final screen = Screen(
  id: 'shop/tasks',
  build: () => Column(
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
  ),
);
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
- Theme tokens: `Color.token('primary')`,
  `TextStyle.token('titleMedium')`.

## Reuse and functions

```dart
// screens/lib/screens/_parts.dart
import 'package:trama/widgets.dart';

/// Inlined where it is used, as a Flutter StatelessWidget.
final class PriceTag extends StatelessWidget {
  const PriceTag(this.price, {super.key});

  final Object price;

  @override
  Widget build(BuildContext context) =>
      Text('\$$price', style: const TextStyle.token('titleMedium'));
}

/// A Dart helper that returns an expression: inlined too.
Expr<bool> isLate(Ref<Object?> order) => order['eta'].cast<num>() < 0;

/// Written once in the document and called by name.
final lineTotal = DocFunction<num>(
  'lineTotal',
  (Expr<num> price, Expr<num> quantity) => price * quantity,
);
```

```dart
// screens/lib/screens/cart_line.dart
import 'package:trama/widgets.dart';

import '_parts.dart';

final line = state<Map<String, Object?>>('line', {
  'price': 12,
  'quantity': 2,
  'eta': 3,
});

final screen = Screen(
  id: 'shop/cart_line',
  build: () => Row(
    children: [
      PriceTag(lineTotal(line['price'], line['quantity'])),
      Visibility(visible: isLate(line), child: const Text('Late')),
    ],
  ),
);
```

Functions the expression language lacks (money, dates) are functions of
the app: a `FunctionSpec` in the contracts (see `contracts.md`).

## Parts of other teams and of the page

```dart
// screens/lib/screens/home_promo.dart
import 'package:trama/widgets.dart';

final screen = Screen(
  id: 'shop/home_promo',
  build: () => Column(
    children: [
      Defer(
        source: 'shop/counter',
        placeholder: const SizedBox(height: 120),
        error: const SizedBox.shrink(),
      ),
      HostSlot(name: 'promo', child: const Text('No offers today')),
    ],
  ),
);
```

`Defer` loads another screen into the hole after this one opens;
`HostSlot` is filled by the Flutter page (see `trama-hybrid`).

## What fails while generating

The DSL throws (`trama check` shows code `dsl`) for `==` on an
expression, props or events that do not match the spec, a `push` whose
params do not match the target, a local read outside the steps that fill
it, an invalid screen id.
