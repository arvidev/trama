---
name: trama-forms
description: Build forms in trama screens - Form with a Key, TextFormField and other form fields bound to state, validators written as expressions, validate before sending, server errors on fields, and the JSON Schema per form that trama export writes for the backend. Use when a trama screen collects input.
---

# Forms

`Form`, `TextFormField`, `DropdownButtonFormField`, `FormField` and the
other form fields take the parameters of Flutter. Each field binds a state
path; `validator` is a function of the value written as an expression,
returning the error text or `null`.

```dart
// screens/lib/screens/signup.dart
import 'package:shop_contracts/contracts.dart';
import 'package:trama/widgets.dart';

const signup = Key('signup');
final email = state('email', '');
final password = state('password', '', sensitive: true);
final serverErrors = state<Map<String, Object?>>('serverErrors', {});

Action submit() {
  final ok = local<bool?>('ok');
  return Do.set(serverErrors, const <String, Object?>{})
      .then(Do.method(signup, 'validate', const {}, ok))
      .then(
        Do.when(
          ok,
          then: Do.post(
            shopApi,
            '/users',
            body: {'email': email, 'password': password},
          ).onError(
            (e) => Do.when(
              e.isHttp.and(e.status.eq(422)),
              then: Do.set(serverErrors, e.body['errors']),
              orElse: Do.set(serverErrors, {'email': e.message}),
            ),
          ),
        ),
      );
}

final screen = Screen(
  id: 'shop/signup',
  build: () => Form(
    key: signup,
    child: Column(
      children: [
        TextFormField(
          bind: email,
          decoration: const InputDecoration(labelText: 'E-mail'),
          forceErrorText: serverErrors['email'],
          validator: (value) => when(
            value.cast<String?>().trim().isEmpty,
            'Enter the e-mail',
            when(value.cast<String?>().contains('@'), null, 'Invalid e-mail'),
          ),
        ),
        TextFormField(
          bind: password,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Password'),
          validator: (value) => when(
            value.cast<String?>().length < 8,
            'At least 8 characters',
            null,
          ),
        ),
        FilledButton(onPressed: submit(), child: const Text('Create account')),
      ],
    ),
  ),
);
```

## Rules

1. Give the `Form` a `Key`: `Do.method(key, 'validate', const {}, ok)`
   validates every field and puts the answer in `ok`. `save`, `reset` and
   `clearError` are its other methods.
2. Validators read `value` and may read other state (a confirmation
   field compares with the password). Keep them pure expressions.
3. Send what the fields bind, keyed by the state path
   (`{'email': email}`), so the backend can check the same payload with
   the schema of the form.
4. Errors of the server reach a field through `forceErrorText`.
5. `autovalidateMode: AutovalidateMode.onUserInteraction` validates while
   typing; by default fields validate on `validate`.
6. Any widget becomes a form field inside `FormField(bind:, validator:,
   builder: (field) => ...)`, where `field` has `value`, `errorText` and
   `hasError`.
7. Personal data: `state(..., sensitive: true)`.

## References

- `references/fields.md`: the fields, dropdowns, checkboxes with
  `FormField`, dates.
- `references/form-schemas.md`: the JSON Schema per form for the backend
  (`trama export --form-schemas`), and which validators translate.
