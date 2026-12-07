---
title: 4. A form
description: A form with validators on the device and errors that come back from the server.
---

# 4. A form

**Goal:** a screen to create a task. The device checks the title before
sending it; the server can still refuse it, and its message shows under
the field.

## The screen {#the-screen}

Create `screens/lib/screens/new_task.dart`:

```dart
import 'package:tasks_contracts/widgets.dart';
import 'package:trama/widgets.dart';

final title = state('title', '');
final saving = state('saving', false);

/// The errors the server gave, by field: `{"title": "..."}`.
final serverErrors = state<Map<String, Object?>>('serverErrors', {});

final valid = local<bool?>('valid');
final created = local<HttpResult>('created');

/// Names the form for `Do.method`, as a `GlobalKey<FormState>` would.
const form = Key('form');

/// The rules checked on the device, before any request.
Object? checkTitle(Expr<Object?> value) {
  final text = value.cast<String?>().trim();
  return when(
    text.isEmpty,
    'Enter a title',
    when(text.length > 60, 'Use 60 characters or less', null),
  );
}

/// Sends the task; the server may still refuse the title (422).
final save = NamedAction<Object?>(
  'save',
  build: (_) => Do.set(saving, true)
      .then(
        Do.post(
          tasksApi,
          '/tasks',
          body: {'title': title.trim()},
          into: created,
        ),
      )
      .onError(
        (e) => Do.set(
          serverErrors,
          when(e.status.eq(422), e.body['errors'], {
            'title': 'Could not save (${e.type})',
          }),
        ),
      )
      .whenComplete(Do.set(saving, false))
      .then(Do.when(created.ok, then: Do.pop(created.body))),
);

final Screen screen = Screen(
  id: 'tasks/new_task',
  build: () => Padding(
    padding: const .all(24),
    child: Form(
      key: form,
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 16,
        children: [
          const Text('New task', style: TextStyle.token('headlineSmall')),
          TextFormField(
            key: const Key('title'),
            bind: title,
            decoration: const InputDecoration(labelText: 'Title'),
            validator: checkTitle,
            forceErrorText: serverErrors['title'],
            onChanged: Do.set(serverErrors, const <String, Object?>{}),
          ),
          FilledButton(
            key: const Key('save'),
            enabled: saving.not(),
            onPressed: Do.method(
              form,
              'validate',
              const {},
              valid,
            ).then(Do.when(valid, then: Do.run(save))),
            child: const Text('Save'),
          ),
        ],
      ),
    ),
  ),
);
```

- **`Form(key: form)`** names the form, as a `GlobalKey<FormState>` does
  in Flutter. `Do.method(form, 'validate', const {}, valid)` calls
  `FormState.validate` and puts the answer in `valid`.
- **`validator`** is a function over the value, written as an expression:
  it returns the error text or `null`. A Dart helper (`checkTitle`) keeps
  the rules readable; it runs while generating and writes one expression.
- **`bind: title`** writes what the user types into the state.
- **`forceErrorText`** shows the error the server gave for the field.
  `onChanged` clears it as soon as the user types again.
- **`Do.post`** sends `{"title": ...}`. On a 422 the server answers
  `{"errors": {"title": "..."}}`, which `onError` copies into
  `serverErrors`; any other failure becomes a message of the screen.
- **`Do.pop(created.body)`** closes the screen with the new task. The
  step that opened it receives it ([step 6](./navigation.md)).
- **`save` is a `NamedAction`**, so a test can run it without a `Form`
  widget ([step 7](./dev-and-tests.md)).

## Open it from the home {#open-it-from-the-home}

In `screens/lib/screens/home.dart`, import the screen and add a button at
the end of the `Column`:

```dart
import 'new_task.dart' as new_task;

FilledButton(
  key: const Key('new'),
  onPressed: Do.push(new_task.screen),
  child: const Text('New task'),
),
```

`Do.push` takes the `Screen` itself, so the export checks its params.
The app shows it with the `pageRoute` of `buildTrama()`: a `Scaffold`
with a back button.

## What you see {#what-you-see}

Tap **New task**, then **Save** with the field empty: *Enter a title*
shows under it, and no request leaves the app. Type `Task 1` and save:
after the latency, *You already have a task with this title* shows
under the field; it comes from the server. Type another title and save:
the screen closes.

## Go further {#go-further}

- Validators, `FormField` and the methods of a form: [Forms and lists](../guides/forms-and-lists.md#forms-and-validators).
- Fields that hold personal data: [Writing screens](../guides/dsl.md#state) (`sensitive: true`).
