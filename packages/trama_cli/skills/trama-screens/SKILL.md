---
name: trama-screens
description: Write or change a trama server-driven UI screen with the Dart DSL (package:trama/widgets.dart). Use when creating a Screen class and listing it in a TramaModule, adding widgets, state, params or expressions, or using a component of the contracts.
---

# Writing a trama screen

A trama screen is a class that extends `Screen`, in any file of `lib/` of
the screens package, and a module (a class that extends `TramaModule`)
lists it. Running it draws nothing: `trama export` finds the modules
anywhere in `lib/` and turns their screens into JSON that the app renders
with its own widgets. The DSL has the names and parameters of Flutter
widgets.

```dart
// screens/lib/counter.dart
import 'package:trama/widgets.dart';

final class CounterScreen extends Screen {
  CounterScreen() : super('shop/counter');

  late final count = state('count', 0);

  @override
  Widget build() => Column(
    children: [
      Text('$count taps'),
      FilledButton(
        key: const Key('add'),
        onPressed: Do.set(count, count + const .literal(1)),
        child: const Text('+1'),
      ),
    ],
  );
}
```

```dart
// screens/lib/shop_module.dart
import 'package:shop_contracts/contracts.dart';
import 'package:trama/widgets.dart';

import 'counter.dart';
import 'home.dart';

final class ShopModule extends TramaModule {
  @override
  String get namespace => 'shop';

  @override
  TramaCatalog get catalog => shopCatalog;

  @override
  List<Screen> get screens => [HomeScreen(), CounterScreen()];
}
```

## Rules

1. One class per screen (`final class CounterScreen extends Screen`) with
   a constructor without arguments that passes the id:
   `super('shop/counter')`. The id is `<namespace>/<name>` (the name may
   have `/`, as `shop/cart/summary`) and the namespace is the one of the
   module. Files and folders are free: group screens by feature
   (`lib/cart/cart_screen.dart`).
2. Add every new screen to the `screens` of its module
   (`CounterScreen()`). A screen class that no module lists fails
   `trama export` and `trama check` (`unlisted-screen`); a base class
   shared by screens is `abstract` and is not listed. A new module goes
   into the `modules` of the `TramaScreens` of the package
   (`final class ShopScreens extends TramaScreens`), which the export
   starts from; a micro_sdui is spread there (`...WalletScreens().modules`).
   The app never imports a screens package: it opens screens by id.
3. State, params, named actions and feeds are `late final` fields of the
   class (`late final count = state('count', 0)`); they may read each
   other. No field may be named `id`, `on` or `shared` (getters of
   `Screen`).
4. The options are getters with no value by default; override only what
   the screen needs: `params`, `extraState`, `shared`, `onInit`, `on`,
   `canPop`, `onPopRequest`. `build()` returns the root widget.
5. Everything that changes lives in `state(name, initial)`. Actions write
   it (`Do.set`); inputs write it with `bind:`.
6. Values read from state, params, `env` or locals are expressions
   (`Expr<T>`), evaluated on the device. Never use `==`, `if` or `?:` on
   them: use `.eq()`, `.neq()`, `.isNull`, `.isNotNull`, `.and()`,
   `.or()`, `.not()`, `when(c, a, b)` and `Visibility`. Only `null` and
   `false` are false: write `items.isNotEmpty`, not `items`.
7. Where the DSL takes a `Value<T>`, a constant is `.literal(x)`:
   `count + const .literal(1)`, `Do.set(loading, const .literal(true))`,
   `when(c, const .literal('a'), const .literal('b'))`. A text prop is a
   `String` (`'Total $count'`, or `expr.asText` for an expression as the
   whole text); configuration props take plain Dart values.
8. A callback (`onPressed`, `onTap`, `onChanged`) takes an `Action`
   (`Do.*`), never a Dart closure.
9. `key: const Key('x')` gives the node the id `x`, used by tests and by
   `Do.method`.
10. Only components, actions, functions and services of the catalog
    exist. Look them up before using one (`trama_catalog` of `trama mcp`,
    or `references/contracts.md`); a component of the app needs a
    contract.
11. Lists repeat with `ForEach(list, builder, key: ...)`, always with a key.
12. After a change, run `trama check` (or `trama_check`) and fix every
    error before finishing.

## References

- `references/dsl.md`: the options of a screen, params, env, locals,
  expressions, showing and repeating, reuse, functions, theme tokens.
- `references/contracts.md`: components, actions and services of the app,
  and the module that gives the catalog to the screens.

Related skills: `trama-actions` (events, HTTP, navigation), `trama-forms`,
`trama-lists`, `trama-testing`, `trama-mcp`.
