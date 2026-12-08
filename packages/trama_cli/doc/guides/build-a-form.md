---
title: Build a form
description: A sign-up form with a validator, a submit that validates first, and the error of the server on the field.
---

# Build a form

**Goal:** an e-mail field that must not be empty, a button that validates
and then posts, and the error of the server shown on the field.

```dart
import 'package:shop_contracts/contracts.dart';
import 'package:trama/widgets.dart';

const signup = Key('signup');

final class SignupScreen extends Screen {
  SignupScreen() : super('shop/signup');

  late final email = state('email', '');
  late final serverError = state<String?>('serverError', null);

  @override
  Widget build() => Form(
    key: signup,
    autovalidateMode: .onUserInteraction,
    child: Column(
      children: [
        TextFormField(
          bind: email,
          decoration: const InputDecoration(labelText: 'E-mail'),
          validator: (value) => when(
            value.cast<String?>().trim().isEmpty,
            const .literal('Enter the e-mail'),
            const .literal(null),
          ),
          forceErrorText: serverError.asText,
        ),
        FilledButton(onPressed: _submit(), child: const Text('Create account')),
      ],
    ),
  );

  Action _submit() {
    final ok = local<bool?>('ok');
    return serverError
        .set(const .literal(null))
        .then(Do.method(signup, 'validate', const {}, ok))
        .then(
          Do.when(
            ok,
            then: Do.post(shopApi, '/users', body: .literal({'email': email}))
                .onError((e) => serverError.set(e.message)),
          ),
        );
  }
}
```

| Line | What it does |
|---|---|
| `Form(key: signup)` | names the form, so steps can call its methods |
| `bind: email` | typing writes the state |
| `validator: (value) => ...` | an expression over the value: the error text, or `null` when valid |
| `Do.method(signup, 'validate', ..., ok)` | runs `FormState.validate`; `ok` is whether every field is valid |
| `forceErrorText: serverError.asText` | shows the error of the server on the field |

`trama export --form-schemas build/forms` also writes the rules of this
form as a JSON Schema, so the backend can check the same payload. See
[The rules of a form for the backend](../reference/forms-and-lists.md#the-rules-of-a-form-for-the-backend).
