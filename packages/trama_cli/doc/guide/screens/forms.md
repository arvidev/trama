<!-- Generated from https://trama.arvidev.com/docs/screens/forms/; edit the site. -->

# Forms and validation

Inputs bound to the state, validators written as expressions and a form that checks them all before going on.

The files of this section go in the folder of the screens: `lib/screens/` (quick) or `screens/lib/` (good practices).

`foo_form_screen.dart`:

```dart
import 'package:trama/widgets.dart';

const fooForm = Key('fooForm');

final class FooFormScreen extends Screen {
  FooFormScreen() : super('foo/form');

  late final email = state('email', '');
  late final accepted = state('accepted', false);
  late final size = state<String?>('size', null);
  late final sent = state('sent', false);
  late final valid = local<bool?>('valid');

  @override
  Widget build() => Form(
    key: fooForm,
    child: Column(
      children: [
        TextFormField(
          key: const Key('email'),
          bind: email,
          decoration: const InputDecoration(labelText: 'E-mail'),
          validator: (value) => when(
            value.cast<String?>().trim().isEmpty,
            const .literal('Enter the e-mail'),
            const .literal(null),
          ),
        ),
        CheckboxListTile(
          bind: accepted,
          title: const Text('I accept the terms'),
        ),
        DropdownButton(
          bind: size,
          hint: const Text('Size'),
          items: const [
            DropdownMenuItem(value: .literal('S'), child: Text('Small')),
            DropdownMenuItem(value: .literal('L'), child: Text('Large')),
          ],
        ),
        FilledButton(
          key: const Key('send'),
          onPressed: Do.method(fooForm, 'validate', const {}, valid).then(
            Do.when(valid, then: sent.set(const .literal(true))),
          ),
          child: const Text('Send'),
        ),
        Visibility(visible: sent, child: const Text('Sent')),
      ],
    ),
  );
}
```

Generated JSON: `foo/form`:

```json
{
  "sdui": 1,
  "id": "foo/form",
  "state": {
    "email": "",
    "accepted": false,
    "size": null,
    "sent": false
  },
  "root": {
    "type": "form",
    "id": "fooForm",
    "children": [
      {
        "type": "column",
        "children": [
          {
            "type": "textFormField",
            "id": "email",
            "bind": "email",
            "decoration": {
              "labelText": "E-mail"
            },
            "validator": {
              "$": "isEmpty(trim(value)) ? 'Enter the e-mail' : null"
            }
          },
          {
            "type": "checkboxListTile",
            "bind": "accepted",
            "slots": {
              "title": {
                "type": "text",
                "data": "I accept the terms"
              }
            }
          },
          {
            "type": "dropdownButton",
            "bind": "size",
            "slots": {
              "hint": {
                "type": "text",
                "data": "Size"
              },
              "items": [
                {
                  "type": "dropdownMenuItem",
                  "value": "S",
                  "children": [
                    {
                      "type": "text",
                      "data": "Small"
                    }
                  ]
                },
                {
                  "type": "dropdownMenuItem",
                  "value": "L",
                  "children": [
                    {
                      "type": "text",
                      "data": "Large"
                    }
                  ]
                }
              ]
            }
          },
          {
            "type": "filledButton",
            "id": "send",
            "on": {
              "pressed": [
                {
                  "do": "validate",
                  "target": "fooForm",
                  "as": "valid"
                },
                {
                  "do": "if",
                  "when": "valid",
                  "then": [
                    {
                      "do": "set",
                      "path": "sent",
                      "value": true
                    }
                  ]
                }
              ]
            },
            "children": [
              {
                "type": "text",
                "data": "Send"
              }
            ]
          },
          {
            "type": "text",
            "if": "sent",
            "data": "Sent"
          }
        ]
      }
    ]
  }
}
```

## Inputs

`TextField`, `TextFormField`, `CheckboxListTile`, `DropdownButton`, `Switch`, `Slider` and the other inputs take `bind:`, the state they read and write. There is no controller and no `onChanged` to write.

## Validators

- `validator:` receives the value and returns an expression: the error text, or `null` when the value is valid.
- `Form(key: fooForm, ...)` groups the fields. `Do.method(fooForm, 'validate', const {}, valid)` runs every validator, shows the errors and puts `true` or `false` in `valid` .
- `local` declares a value that lives only during the sequence of one action, such as `valid` .

Sending the values to a server is a service of the app: see section 4.

## The same rules on the backend

[`trama export --form-schemas`](https://trama.arvidev.com/tools/cli/export/) writes, for each form, a JSON Schema of its fields and the rules of their validators, so a backend checks the payload with the same rules:

```bash
dart run trama_cli:trama export --out assets/trama --form-schemas build/forms
```

`build/forms/foo/form/fooForm.schema.json`:

```json
{
  "$schema": "https://json-schema.org/draft/2020-12/schema",
  "title": "Form \"fooForm\" of foo/form",
  "description": "The values of the fields of the form \"fooForm\" of the screen foo/form, by the state path each field binds. x-trama-rules lists the rules of the validators; those with \"translated\": false read other state or functions JSON Schema cannot express, and the backend checks them itself.",
  "type": "object",
  "properties": {
    "email": {
      "type": "string",
      "pattern": "\\S",
      "x-trama-field": {
        "type": "textFormField",
        "id": "email",
        "location": "root.children[0].children[0]"
      },
      "x-trama-validator": "isEmpty(trim(value)) ? 'Enter the e-mail' : null",
      "x-trama-rules": [
        {
          "message": "Enter the e-mail",
          "invalidWhen": "isEmpty(trim(value))",
          "translated": true
        }
      ]
    }
  },
  "required": [
    "email"
  ],
  "x-trama-screen": "foo/form",
  "x-trama-form": "fooForm",
  "x-trama-location": "root"
}
```

## Next

[Reusable and deferred parts](https://trama.arvidev.com/docs/screens/parts/)

Source: https://trama.arvidev.com/docs/screens/forms/
