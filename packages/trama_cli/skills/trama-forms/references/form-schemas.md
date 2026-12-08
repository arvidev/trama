# The JSON Schema of a form, for the backend

`trama export --form-schemas <dir>` writes, for each `Form` of each
screen, a JSON Schema (Draft 2020-12) of the values of its fields, so the
backend checks the payload with the same rules as the app:

```sh
cd screens
dart run trama_cli:trama export --out ../app/assets/trama --form-schemas build/forms
# build/forms/shop/signup/signup.schema.json
```

With `trama mcp`: `trama_export` with `"formSchemas": "build/forms"`.

For the form of `SKILL.md` it writes (shortened):

```json
{
  "$schema": "https://json-schema.org/draft/2020-12/schema",
  "title": "Form \"signup\" of shop/signup",
  "type": "object",
  "properties": {
    "email": {
      "type": "string",
      "pattern": "\\S",
      "allOf": [{"pattern": "@"}],
      "x-trama-rules": [
        {"message": "Enter the e-mail", "invalidWhen": "isEmpty(trim(value))", "translated": true},
        {"message": "Invalid e-mail", "invalidWhen": "!(contains(value, '@'))", "translated": true}
      ]
    },
    "password": {"type": "string", "minLength": 8}
  },
  "required": ["email", "password"],
  "x-trama-screen": "shop/signup",
  "x-trama-form": "signup"
}
```

## How it is built

- One property per state path a field binds (`address.city` nests).
  Fields inside a `ForEach` or under another `Form` are left out.
- `type` comes from the field (`textFormField` is a string) or from the
  initial value of the state; a `null` initial value allows `null`.
- `enum` lists the constant values of dropdown items; `maxLength` comes
  from the prop.
- Each rule of a validator (`test ? 'message' : ...`) becomes keywords
  when the test reads only `value`: emptiness (`isEmpty`, `trim(...)`,
  `== ''`), `value.isNull`, lengths (`.length < const .literal(8)`),
  numbers on a number field, equality (`value.eq(const
  .literal(true))`), `contains`, `startsWith`, `endsWith` with a
  constant text, combined with `.not()`, `.and()`, `.or()`.
- A rule that reads other state (a password confirmation) or another
  function stays in `x-trama-rules` with `"translated": false`; the
  backend checks it itself. `x-trama-validator` has the whole expression.
- A field whose rules reject an empty or `null` value is `required`,
  unless it is under an `if`.

To get the most out of it, write validators over `value` with the
functions above, and send the fields keyed by the path they bind.
