---
title: State and expressions
description: State, params, env and locals; expressions written in Dart and evaluated on the device; Visibility, ForEach and functions.
---

# State and expressions

A screen has four sources of data. Reading any of them in Dart gives an
**expression** (`Expr<T>`): a typed value that the export writes as text
(`count + 1`) and the device evaluates.

| Source | Declared with | Who writes it | Read in JSON as |
|---|---|---|---|
| state | `state('count', 0)` | the screen (actions, inputs) and the app | `count` |
| params | `param<String>('id')` | whoever opens the screen | `params.id` |
| env | nothing | the app | `env.user` |
| locals | `local<T>('r')` | one sequence of steps | `r` |

## State {#state}

```dart
late final count = state('count', 0);
late final form = state('form', {'name': '', 'email': ''});
late final items = state<List<Map<String, Object?>>>('items', []);
```

`state(name, initial)` declares a key of the screen state and returns a
`StateRef<T>`. Only the state can change while the screen is open. Three
things write it:

- **an action**: `count.set(count + const .literal(1))`, or a path inside
  it: `Do.set(form['name'], const .literal(''))`;
- **an input** with `bind:`: `TextField(bind: form.field<String>('name'))`.
  Typing writes the state; a write shows in the input;
- **the app**: `controller.write('count', 3)`.

A write rebuilds only the nodes that read an overlapping path.
Collections are replaced, never changed in place:
`items.set(items.append(.literal({'id': 'n1', 'done': false})))`.

`ref['key']` reads a path as `Ref<Object?>`. `ref.field<T>('key')` reads
it with a type, for an input that binds it.

A state that holds personal data or a secret takes `sensitive: true`.
Observers, logs and DevTools then see `[REDACTED]`:

```dart
late final password = state('password', '', sensitive: true);
```

## Params {#params}

```dart
late final orderId = param<String>('orderId'); // required
late final tab = param<int?>('tab'); // optional
late final accent = param<String?>('accent', type: PropType.color);

@override
List<ParamRef<Object?>> get params => [orderId, tab, accent];
```

The type comes from `T`; a non-nullable `T` is required. Whoever opens
the screen passes them: `Do.push(OrderScreen(), params: {'orderId': id})`
or `TramaScreen('shop/order', params: {...})`. The export checks every
`Do.push` of the package against the params of its target. Params are
read-only: copy one into the state in `onInit` if the screen must change
it. `sensitive: true` works as for a state.

## env {#env}

`env` is read-only data of the app that every screen can read: the user,
the locale, feature flags.

```dart
Text('Hello, ${env['user']['name']}')
```

The app sets it in `TramaFlutter(env: {...})` and can change it while
the app runs (`envListenable`). A node that reads `env` rebuilds when it
changes. See [Data of the app: `env`](../app/flutter-and-trama.md#env).

## Locals {#locals}

`local<T>('name')` is a value that lives only inside the sequence of
steps that fills it, such as the answer of a request:

```dart
final r = local<HttpResult>('r');

Do.get(shopApi, '/cart', into: r).then(items.set(r.body.cast()))
```

Reading a local outside its sequence fails at export.

## Expressions in Dart {#expressions-in-dart}

| Dart | Expression |
|---|---|
| `count + const .literal(1)`, `price * quantity` | arithmetic |
| `count > const .literal(3)` | comparison |
| `a.eq(b)`, `a.neq(b)`, `a.isNull`, `a.isNotNull` | equality |
| `a.and(b)`, `a.or(b)`, `a.not()` | logic |
| `note.orElse(const .literal('No note'))` | `note ?? 'No note'` |
| `when(cond, a, b)` | `cond ? a : b` |
| `'Total: $total'` | interpolation |
| `order['items']`, `items.at(const .literal(0))` | member and index; reading through `null` gives `null` |
| `text.length`, `text.isEmpty`, `text.trim()`, `text.toUpperCase()`, `text.contains(x)` | text functions |
| `list.length`, `list.where(f)`, `list.map(f)`, `list.any(f)`, `list.firstWhere(f)`, `list.append(x)`, `list.removeAt(i)` | list functions, with Dart lambdas |
| `maxOf(a, b)`, `minOf(a, b)` | `max`, `min` |
| `invoke('sort', [list])` | any function by name |
| `value.cast<String?>()` | the same expression with another Dart type |

Rules:

- A constant where an expression is expected is `.literal(x)`. Inside a
  `const` context, `const .literal(1)`.
- `==` on an expression throws at export: it would compare Dart objects.
  Use `.eq()`.
- Only `null` and `false` are false. `0`, `''` and `[]` are true, so
  write `items.isNotEmpty` or `count > const .literal(0)`.
- An expression read from a map has the type `Object?`. Give it a type
  with `.cast<T>()` or `field<T>('key')` where a typed value is
  expected.

The language itself, its built-in functions and its limits are in
[Expression language](./expressions.md).

## Showing and repeating {#showing-and-repeating}

```dart
Visibility(
  visible: items.isNotEmpty,
  replacement: const Text('The cart is empty'),
  child: const Text('Your cart'),
)

ForEach(
  items,
  (item) => CheckboxListTile(
    bind: item.field<bool>('done'),
    title: Text('${item['title']}'),
  ),
  key: (item) => item['id'],
)
```

- `Visibility` without `replacement` writes an `if` on the child: the
  node exists only while the condition is true.
- `ForEach` repeats a node for each item. `key:` keeps each row's text,
  focus and scroll when the list changes; the lint warns without it.
  The item is an alias of its path, so `bind: item.field<bool>('done')`
  writes the right item of the state.
- `ForEach.indexed(items, (item, i) => ...)` also gives the index.
- Long lists go in a lazy `ListView` and load page by page with a
  [feed](./forms-and-lists.md#lists-in-pages).

## Functions {#functions}

Three ways, from the simplest:

1. **A Dart helper.** It runs at export and inlines the expression where
   it is used.

   ```dart
   Expr<bool> isLate(Ref<Object?> order) =>
       order['eta'].cast<num>() < const .literal(0);
   ```

2. **A `DocFunction`.** It is written once in the document and called by
   name, so a big expression used in many nodes is stored once.

   ```dart
   late final lineTotal = DocFunction<num>(
     'lineTotal',
     (Expr<num> price, Expr<num> quantity) => price * quantity,
   );

   Text('${lineTotal(price, quantity)}')
   ```

3. **A function of the app**, for what expressions cannot do: format
   money or dates, translate. It is a contract: a `FunctionSpec` in the
   contracts, a helper for the screens and an implementation in the app.

   ```dart
   // contracts
   const formatMoney = FunctionSpec('shop.money', minArgs: 1, maxArgs: 1);

   Expr<String> money(Value<num?> amount) =>
       invoke(formatMoney.name, [amount]);

   // screen
   Text('Total: ${money(price * quantity)}')

   // app, in buildTrama()
   ..function(FunctionDefinition(formatMoney, (args) {
     final amount = args.first;
     return amount is num ? '\$${amount.toStringAsFixed(2)}' : '';
   }))
   ```

   Functions of the app must be pure and fast: they run on every rebuild
   of the nodes that use them. List the spec in `functions:` of the
   `TramaCatalog`.
