# Form fields

| DSL | Binds | Notes |
|---|---|---|
| `TextFormField(bind:, validator:)` | text | `maxLength`, `keyboardType`, `obscureText`, `decoration` as Flutter |
| `DropdownButtonFormField(bind:, items: [...])` | any value | items are `DropdownMenuItem(value:, child:)` |
| `DropdownMenuFormField(bind:, dropdownMenuEntries: [...])` | any value | |
| `InputDatePickerFormField(bind:, firstDate:, lastDate:)` | ISO 8601 date text | |
| `FormField(bind:, validator:, child:)` | any value | wraps any widget |

```dart
// screens/lib/screens/preferences.dart
import 'package:trama/widgets.dart';

const preferences = Key('preferences');
final size = state<String?>('size', null);
final terms = state('terms', false);
final saved = state('saved', false);

Action save() {
  final ok = local<bool?>('ok');
  return Do.method(preferences, 'validate', const {}, ok)
      .then(Do.set(saved, ok));
}

final screen = Screen(
  id: 'shop/preferences',
  build: () => Form(
    key: preferences,
    autovalidateMode: AutovalidateMode.onUserInteraction,
    child: Column(
      children: [
        DropdownButtonFormField(
          bind: size,
          validator: (value) => when(value.eq(null), 'Choose a size', null),
          items: const [
            DropdownMenuItem(value: 'S', child: Text('Small')),
            DropdownMenuItem(value: 'L', child: Text('Large')),
          ],
        ),
        FormField(
          bind: terms,
          validator: (value) => when(value.eq(true), null, 'Accept the terms'),
          builder: (field) => CheckboxListTile(
            bind: terms,
            isError: field['hasError'],
            title: const Text('I accept the terms'),
            subtitle: Visibility(
              visible: field['hasError'],
              child: Text('${field['errorText']}'),
            ),
          ),
        ),
        FilledButton(onPressed: save(), child: const Text('Save')),
      ],
    ),
  ),
);
```

- A child of `FormField` bound to the same path changes the value of the
  field.
- `reset` brings back the value each field had when it appeared.
- A field under `Visibility` (an `if`) only validates while shown.
