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
// screens/lib/signup.dart
import 'package:shop_contracts/contracts.dart';
import 'package:trama/widgets.dart';

const signup = Key('signup');

final class SignupScreen extends Screen {
  SignupScreen() : super('shop/signup');

  late final email = state('email', '');
  late final password = state('password', '', sensitive: true);
  late final serverErrors = state<Map<String, Object?>>('serverErrors', {});

  @override
  Widget build() => Form(
    key: signup,
    child: Column(
      children: [
        TextFormField(
          bind: email,
          decoration: const InputDecoration(labelText: 'E-mail'),
          forceErrorText: serverErrors['email'].asText,
          validator: (value) => when(
            value.cast<String?>().trim().isEmpty,
            const .literal('Enter the e-mail'),
            when(
              value.cast<String?>().contains(const .literal('@')),
              const .literal(null),
              const .literal('Invalid e-mail'),
            ),
          ),
        ),
        TextFormField(
          bind: password,
          obscureText: const .literal(true),
          decoration: const InputDecoration(labelText: 'Password'),
          validator: (value) => when(
            value.cast<String?>().length < const .literal(8),
            const .literal('At least 8 characters'),
            const .literal(null),
          ),
        ),
        FilledButton(onPressed: _submit(), child: const Text('Create account')),
      ],
    ),
  );

  Action _submit() {
    final ok = local<bool?>('ok');
    return Do.set(serverErrors, const .literal(<String, Object?>{}))
        .then(Do.method(signup, 'validate', const {}, ok))
        .then(
          Do.when(
            ok,
            then: Do.post(
              shopApi,
              '/users',
              body: .literal({'email': email, 'password': password}),
            ).onError(
              (e) => Do.when(
                e.isHttp.and(e.status.eq(const .literal(422))),
                then: Do.set(serverErrors, e.body['errors'].cast()),
                orElse: Do.set(serverErrors, .literal({'email': e.message})),
              ),
            ),
          ),
        );
  }
}
```

## Rules

1. Give the `Form` a `Key`: `Do.method(key, 'validate', const {}, ok)`
   validates every field and puts the answer in `ok`. `save`, `reset` and
   `clearError` are its other methods.
2. Validators read `value` and may read other state (a confirmation
   field compares with the password). Keep them pure expressions that
   return a `Value`: `when(c, const .literal('Error'), const
   .literal(null))`. Constants are `.literal(x)`, `value.isNull` tests
   for no value.
3. Send what the fields bind, keyed by the state path
   (`body: .literal({'email': email})`), so the backend can check the
   same payload with the schema of the form.
4. Errors of the server reach a field through `forceErrorText`, a text:
   `serverError.asText`.
5. `autovalidateMode: .onUserInteraction` validates while typing; by
   default fields validate on `validate`.
6. Any widget becomes a form field inside `FormField(bind:, validator:,
   builder: (field) => ...)`, where `field` has `value`, `errorText` and
   `hasError`.
7. Personal data: `state(..., sensitive: true)`.

## References

- `references/fields.md`: the fields, dropdowns, checkboxes with
  `FormField`, dates.
- `references/form-schemas.md`: the JSON Schema per form for the backend
  (`trama export --form-schemas`), and which validators translate.
