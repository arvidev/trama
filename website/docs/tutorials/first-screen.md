---
title: 2. The first screen
description: Write a screen with layout, text, state and an action.
---

# 2. The first screen

**Goal:** replace the generated home with a screen of your own: a title,
a counter in the state, a button that changes it and an action of the
app.

## The code {#the-code}

Replace `screens/lib/screens/home.dart`:

```dart
import 'package:tasks_contracts/widgets.dart';
import 'package:trama/widgets.dart';

/// How many tasks the user finished today.
final done = state('done', 0);

final screen = Screen(
  id: 'tasks/home',
  build: () => Padding(
    padding: const .all(24),
    child: Column(
      crossAxisAlignment: .stretch,
      spacing: 16,
      children: [
        const Text('Today', style: TextStyle.token('headlineMedium')),
        Text(
          when(done.eq(0), 'Nothing done yet', '$done tasks done'),
          key: const Key('count'),
        ),
        FilledButton(
          key: const Key('finish'),
          onPressed: Do.set(done, done + 1).then(toast('Well done!')),
          child: const Text('I finished a task'),
        ),
        TextButton(
          key: const Key('reset'),
          enabled: done > 0,
          onPressed: Do.set(done, 0),
          child: const Text('Start over'),
        ),
      ],
    ),
  ),
);
```

What each part does:

- **Layout.** `Padding`, `Column`, `spacing` and `crossAxisAlignment`
  are the Flutter ones, with the same parameters. The file imports the
  DSL, never Flutter: running it builds a document, not widgets.
- **Text.** `TextStyle.token('headlineMedium')` takes the style from the
  `TextTheme` of the app, so the screen follows its theme.
- **State.** `state('done', 0)` declares a key of the screen state.
  `done` is typed (`StateRef<int>`): `done + 1`, `done > 0` and
  `'$done tasks done'` are expressions the app evaluates on the device.
- **A condition.** `when(c, a, b)` is `c ? a : b`. Use `.eq()` for
  equality: `==` on an expression throws while generating.
- **Actions.** `onPressed` takes an `Action`. `Do.set` writes the state,
  `.then` chains a second step, and `toast(...)` runs `tasks.toast`, the
  action the app declared in the contracts and does in
  `app/lib/trama/toast.dart`.
- **`enabled`.** It stands for the `null` callback of Flutter: `false`
  disables the button. Here it follows the state.
- **`key`.** `Key('finish')` becomes the id of the node, which tests use
  to find it ([step 7](./dev-and-tests.md)).

Save the file. With `trama dev` running, the app shows the change.
Without it, export the screens into the app and run it again:

```bash
cd screens
trama export --out ../app/assets/trama
```

With one package, run `trama export --out assets/trama` at the root.

## What you see {#what-you-see}

**Today**, then *Nothing done yet*. Tap **I finished a task**: the text
becomes *1 tasks done* and a snack bar says *Well done!*. **Start over**
is disabled at zero and enabled after the first tap; it puts the counter
back to zero. Only the nodes that read `done` rebuild.

## Go further {#go-further}

- State, params, expressions and reuse: [Writing screens](../guides/dsl.md).
- Every component with its props: [Components reference](../reference/components.md).
- Chaining, errors and policies of actions: [Actions](../guides/actions.md).
