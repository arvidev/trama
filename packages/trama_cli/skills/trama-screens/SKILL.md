---
name: trama-screens
description: Write or change a trama server-driven UI screen with the Dart DSL (package:trama/widgets.dart). Use when creating a screen in lib/screens/ or lib/trama/screens/, adding widgets, state, params or expressions, or using a component of the contracts.
---

# Writing a trama screen

A trama screen is a Dart file in the screens package
(`screens/lib/screens/` or `lib/trama/screens/`) with a top-level
`final screen = Screen(...)`. Running it draws nothing: `trama export`
turns it into JSON that the app renders with its own widgets. The DSL has
the names and parameters of Flutter widgets.

```dart
// screens/lib/screens/counter.dart
import 'package:trama/widgets.dart';

final count = state('count', 0);

final screen = Screen(
  id: 'shop/counter',
  build: () => Column(
    children: [
      Text('$count taps'),
      FilledButton(
        key: const Key('add'),
        onPressed: Do.set(count, count + 1),
        child: const Text('+1'),
      ),
    ],
  ),
);
```

## Rules

1. One screen per file; the id is `<namespace>/<file path>` (`shop/counter`).
   Helper files start with `_` (`_parts.dart`) and are not screens.
2. Everything that changes lives in `state(name, initial)`. Actions write
   it (`Do.set`); inputs write it with `bind:`.
3. Values read from state, params, `env` or locals are expressions
   (`Expr<T>`), evaluated on the device. Never use `==`, `if` or `?:` on
   them: use `.eq()`, `.neq()`, `.and()`, `.or()`, `.not()`, `when(c, a, b)`
   and `Visibility`. Only `null` and `false` are false: write
   `items.isNotEmpty`, not `items`.
4. A callback (`onPressed`, `onTap`, `onChanged`) takes an `Action`
   (`Do.*`), never a Dart closure.
5. `key: const Key('x')` gives the node the id `x`, used by tests and by
   `Do.method`.
6. Only components, actions, functions and services of the catalog exist.
   Look them up before using one (`trama_catalog` of `trama mcp`, or
   `references/contracts.md`); a component of the app needs a contract.
7. Lists repeat with `ForEach(list, builder, key: ...)`, always with a key.
8. After a change, run `trama check` (or `trama_check`) and fix every
   error before finishing.

## References

- `references/dsl.md`: state, params, env, locals, expressions, showing
  and repeating, reuse, functions, theme tokens.
- `references/contracts.md`: components, actions and services of the app,
  and the catalog of the screens package.

Related skills: `trama-actions` (events, HTTP, navigation), `trama-forms`,
`trama-lists`, `trama-testing`, `trama-mcp`.
