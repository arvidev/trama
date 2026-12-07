---
title: 4. Um formulário
description: Um formulário com validadores no dispositivo e erros que voltam do servidor.
---

# 4. Um formulário

**Objetivo:** uma tela para criar uma tarefa. O dispositivo confere o
título antes de enviar; o servidor ainda pode recusá-lo, e a mensagem
dele aparece embaixo do campo.

## A tela {#the-screen}

Crie `screens/lib/screens/new_task.dart`:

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

- **`Form(key: form)`** nomeia o formulário, como um
  `GlobalKey<FormState>` faz no Flutter.
  `Do.method(form, 'validate', const {}, valid)` chama
  `FormState.validate` e põe a resposta em `valid`.
- **`validator`** é uma função sobre o valor, escrita como expressão:
  devolve o texto do erro ou `null`. Um helper Dart (`checkTitle`) deixa
  as regras legíveis; ele roda ao gerar e escreve uma expressão.
- **`bind: title`** escreve no estado o que o usuário digita.
- **`forceErrorText`** mostra o erro que o servidor deu para o campo. O
  `onChanged` o limpa assim que o usuário volta a digitar.
- **`Do.post`** envia `{"title": ...}`. Num 422 o servidor responde
  `{"errors": {"title": "..."}}`, que o `onError` copia para
  `serverErrors`; qualquer outra falha vira uma mensagem da tela.
- **`Do.pop(created.body)`** fecha a tela com a tarefa nova. O passo que
  a abriu a recebe ([passo 6](./navigation.md)).
- **`save` é uma `NamedAction`**, então um teste pode rodá-la sem o
  widget `Form` ([passo 7](./dev-and-tests.md)).

## Abra a partir da tela inicial {#open-it-from-the-home}

Em `screens/lib/screens/home.dart`, importe a tela e adicione um botão no
fim da `Column`:

```dart
import 'new_task.dart' as new_task;

FilledButton(
  key: const Key('new'),
  onPressed: Do.push(new_task.screen),
  child: const Text('New task'),
),
```

O `Do.push` recebe o próprio `Screen`, então a exportação confere os
params dele. O app a mostra com o `pageRoute` do `buildTrama()`: um
`Scaffold` com botão de voltar.

## O que você vê {#what-you-see}

Toque em **New task** e depois em **Save** com o campo vazio: *Enter a
title* aparece embaixo dele, e nenhuma requisição sai do app. Digite
`Task 1` e salve: depois da latência, *You already have a task with this
title* aparece embaixo do campo; vem do servidor. Digite outro título e
salve: a tela fecha.

## Vá além {#go-further}

- Validadores, `FormField` e os métodos de um formulário: [Formulários e listas](../guides/forms-and-lists.md#forms-and-validators).
- Campos com dados pessoais: [Escrevendo telas](../guides/dsl.md#state) (`sensitive: true`).
