---
title: 6. Navigation, dialogs and sheets
description: Results that come back from a screen, a dialog, a bottom sheet with another screen and a trama screen inside a Flutter page.
---

# 6. Navigation, dialogs and sheets

**Goal:** the screens talk to each other. The home hears the task the
form created; a task opens a sheet, the sheet asks in a dialog before
deleting, and the list hears the answer. Then the home becomes one part
of a Flutter page.

## A result that comes back {#a-result-that-comes-back}

The form already closes with `Do.pop(created.body)`. In
`screens/lib/screens/home.dart`, receive it with `into:` and reload the
summary:

```dart
/// What the new task screen popped: the task, or `null`.
final created = local<Map<String, Object?>?>('created');

FilledButton(
  key: const Key('new'),
  onPressed: Do.push(new_task.screen, into: created).then(
    Do.when(
      created.neq(null),
      then: Do.run(load).then(toast('Added ${created['title']}')),
    ),
  ),
  child: const Text('New task'),
),
OutlinedButton(
  key: const Key('all'),
  onPressed: Do.push(list.screen).then(Do.run(load)),
  child: const Text('All tasks'),
),
```

`Do.push` waits for the screen to close. `created` is `null` when the
user just goes back, so the `Do.when` guards it. After the list closes,
the home loads the summary again, since a task may have gone.

## A sheet and a dialog {#a-sheet-and-a-dialog}

The sheet is a trama screen of its own, with params. Create
`screens/lib/screens/task_sheet.dart`:

```dart
import 'package:tasks_contracts/widgets.dart';
import 'package:trama/widgets.dart';

final id = param<String>('id');
final title = param<String>('title');
final failure = state<String?>('failure', null);

final confirmed = local<bool?>('confirmed');
final deleted = local<HttpResult>('deleted');

/// Asks first, then deletes and closes the sheet with `'deleted'`.
final deleteTask =
    Do.showDialog(
      builder: (context) => AlertDialog(
        title: const Text('Delete the task?'),
        content: Text(title),
        actions: [
          TextButton(onPressed: Do.pop(false), child: const Text('Cancel')),
          FilledButton(
            key: const Key('confirm'),
            onPressed: Do.pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
      into: confirmed,
    ).then(
      Do.when(
        confirmed.eq(true),
        then: Do.delete(tasksApi, '/tasks/$id', into: deleted)
            .onError((e) => Do.set(failure, 'Could not delete (${e.type})'))
            .then(Do.when(deleted.ok, then: Do.pop('deleted'))),
      ),
    );

final Screen screen = Screen(
  id: 'tasks/task_sheet',
  params: [id, title],
  build: () => Padding(
    padding: const .all(24),
    child: Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      spacing: 16,
      children: [
        Text(title, style: const TextStyle.token('titleLarge')),
        Visibility(visible: failure.neq(null), child: Text(failure.orElse(''))),
        FilledButton.tonal(
          key: const Key('delete'),
          onPressed: deleteTask,
          child: const Text('Delete'),
        ),
      ],
    ),
  ),
);
```

- **`Do.showDialog(builder: ...)`** shows an `AlertDialog` built from
  nodes of this screen. `Do.pop(true)` inside it closes the dialog, not
  the sheet: a `pop` closes the route of the node that fired it.
- **`Do.delete`** runs only when `confirmed` is `true`; the last
  `Do.pop('deleted')` closes the sheet with that value.

In `screens/lib/screens/list.dart`, open the sheet from each row and
refresh the feed when the task is gone:

```dart
import 'task_sheet.dart' as task_sheet;

/// What the sheet of a task closed with.
final picked = local<String?>('picked');

ListTile(
  title: Text('${task['title']}'),
  subtitle: Text(when(task['done'], 'Done', 'Open')),
  onTap:
      Do.showModalBottomSheet(
        screen: task_sheet.screen,
        params: {'id': task['id'], 'title': task['title']},
        showDragHandle: true,
        into: picked,
      ).then(
        Do.when(
          picked.eq('deleted'),
          then: tasks.refresh().then(
            Do.showSnackBar(
              const SnackBar(content: Text('Task deleted')),
            ),
          ),
        ),
      ),
),
```

`Do.showModalBottomSheet` takes a `child` of this screen, a `screen`
with `params`, or a `routeName` of the app. A `screen` has its own state
and checks its params on export.

## A trama screen inside a Flutter page {#a-trama-screen-inside-a-flutter-page}

A `TramaScreen` is a widget. Put the home inside a Flutter page, under a
native tile, and refresh it from the app bar. The screen already handles
the event: add `on:` to its `Screen` in `home.dart`:

```dart
on: {'refresh': Do.run(load).policy(.restart)},
```

`.restart` cancels a load still running when a new refresh comes. Then
replace `app/lib/main.dart`:

```dart
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'trama/host.dart';

void main() => runApp(App(trama: buildTrama()));

/// The app of tasks.
class App extends StatelessWidget {
  /// The app over [trama], the composition root of `lib/trama/host.dart`.
  const App({super.key, required this.trama});

  /// What the screens use and where they come from.
  final TramaFlutter trama;

  @override
  Widget build(BuildContext context) => TramaScope(
    trama: trama,
    child: const MaterialApp(title: 'tasks', home: HomePage()),
  );
}

/// A Flutter page with the trama screen `tasks/home` as one of its parts.
class HomePage extends StatefulWidget {
  /// Creates the page.
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  /// The running `tasks/home`, once it is shown.
  TramaController? _home;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('tasks'),
      actions: [
        IconButton(
          tooltip: 'Refresh',
          icon: const Icon(Icons.refresh),
          onPressed: _home == null
              ? null
              : () => unawaited(_home!.dispatch('refresh')),
        ),
      ],
    ),
    body: SafeArea(
      child: Column(
        children: [
          const ListTile(
            leading: Icon(Icons.wb_sunny_outlined),
            title: Text('Good morning'),
            subtitle: Text('This tile is Flutter; the part below is trama'),
          ),
          Expanded(
            child: TramaScreen(
              'tasks/home',
              onController: (controller) =>
                  setState(() => _home = controller),
            ),
          ),
        ],
      ),
    ),
  );
}
```

- **`onController`** hands over the `TramaController` of the running
  screen, after the frame and only while the screen is on the page, so
  `setState` is safe. `null` arrives when the screen opens again (a new
  id or params); when the page goes away, nothing arrives.
- **`dispatch('refresh')`** runs `on: {'refresh': ...}` of the screen.
  The controller also reads and writes the state, runs named actions and
  hears `Do.emit`.

## What you see {#what-you-see}

The home now sits under a *Good morning* tile, with a refresh button in
the app bar. Create a task: back on the home, the summary counts it and a
snack bar says *Added* with its title. Open **All tasks** and tap a task:
a sheet with its title and **Delete**. Tap it: the dialog *Delete the
task?* opens over the sheet. **Cancel** closes only the dialog; **Delete**
closes both, the list loads again without the task and a snack bar says
*Task deleted*. Go back: the summary counts one task less.

## Go further {#go-further}

- Every navigation action and the exit guard: [Navigation and dialogs](../guides/navigation.md).
- Dialogs with a `child`, a `screen` or a `route`: [Navigation and dialogs](../guides/navigation.md#dialogs-child-screen-or-route).
- Fragments, host slots and shared state: [Integrate into an existing app](../integrate.md#11-trama-fragments-inside-flutter-pages).
