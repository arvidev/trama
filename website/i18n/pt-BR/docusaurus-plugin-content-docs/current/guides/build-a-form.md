---
title: Montar um formulário
description: Um formulário de cadastro com validador, um envio que valida antes e o erro do servidor no campo.
---

# Montar um formulário

**Objetivo:** um campo de e-mail que não pode ficar vazio, um botão que
valida e depois envia, e o erro do servidor mostrado no campo.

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

| Linha | O que faz |
|---|---|
| `Form(key: signup)` | dá um nome ao formulário, para os passos chamarem os métodos dele |
| `bind: email` | digitar escreve no estado |
| `validator: (value) => ...` | uma expressão sobre o valor: o texto do erro, ou `null` quando é válido |
| `Do.method(signup, 'validate', ..., ok)` | executa `FormState.validate`; `ok` diz se todos os campos são válidos |
| `forceErrorText: serverError.asText` | mostra no campo o erro do servidor |

O `trama export --form-schemas build/forms` também escreve as regras
deste formulário como um JSON Schema, para o backend conferir o mesmo
payload. Veja
[As regras de um formulário para o backend](../reference/forms-and-lists.md#the-rules-of-a-form-for-the-backend).
