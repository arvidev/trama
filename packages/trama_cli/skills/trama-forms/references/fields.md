# Form fields

| DSL | Binds | Notes |
|---|---|---|
| `TextFormField(bind:, validator:)` | text | `maxLength`, `keyboardType`, `obscureText`, `decoration` as Flutter |
| `DropdownButtonFormField(bind:, items: [...])` | any value | items are `DropdownMenuItem(value: .literal('S'), child: Text('Small'))` |
| `DropdownMenuFormField(bind:, dropdownMenuEntries: [...])` | any value | |
| `InputDatePickerFormField(bind:, firstDate:, lastDate:)` | ISO 8601 date text | |
| `FormField(bind:, validator:, builder:)` | any value | wraps any widget |

```dart
// screens/lib/preferences.dart
import 'package:trama/widgets.dart';

const preferences = Key('preferences');

final class PreferencesScreen extends Screen {
  PreferencesScreen() : super('shop/preferences');

  late final size = state<String?>('size', null);
  late final terms = state('terms', false);
  late final saved = state('saved', false);

  @override
  Widget build() => Form(
    key: preferences,
    autovalidateMode: AutovalidateMode.onUserInteraction,
    child: Column(
      children: [
        DropdownButtonFormField(
          bind: size,
          validator: (value) => when(
            value.isNull,
            const .literal('Choose a size'),
            const .literal(null),
          ),
          items: const [
            DropdownMenuItem(value: .literal('S'), child: Text('Small')),
            DropdownMenuItem(value: .literal('L'), child: Text('Large')),
          ],
        ),
        FormField(
          bind: terms,
          validator: (value) => when(
            value.eq(const .literal(true)),
            const .literal(null),
            const .literal('Accept the terms'),
          ),
          builder: (field) => CheckboxListTile(
            bind: terms,
            isError: field['hasError'].cast(),
            title: const Text('I accept the terms'),
            subtitle: Visibility(
              visible: field['hasError'].cast(),
              child: Text('${field['errorText']}'),
            ),
          ),
        ),
        FilledButton(onPressed: _save(), child: const Text('Save')),
      ],
    ),
  );

  Action _save() {
    final ok = local<bool?>('ok');
    return Do.method(
      preferences,
      'validate',
      const {},
      ok,
    ).then(Do.set(saved, ok.orElse(const .literal(false))));
  }
}
```

- A child of `FormField` bound to the same path changes the value of the
  field.
- `reset` brings back the value each field had when it appeared.
- A field under `Visibility` (an `if`) only validates while shown.
