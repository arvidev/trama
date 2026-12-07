---
title: 2. A primeira tela
description: Escreva uma tela com layout, texto, estado e uma ação.
---

# 2. A primeira tela

**Objetivo:** trocar a tela inicial gerada por uma sua: um título, um
contador no estado, um botão que o muda e uma ação do app.

## O código {#the-code}

Substitua `screens/lib/screens/home.dart`:

```dart
import 'package:tasks_contracts/widgets.dart';
import 'package:trama/widgets.dart';

/// How many tasks the user finished today.
final done = state('done', 0);

final screen = Screen(
  id: 'tasks/home',
  build: () => Padding(
    padding: const .all(24),
    child: Column(
      crossAxisAlignment: .stretch,
      spacing: 16,
      children: [
        const Text('Today', style: TextStyle.token('headlineMedium')),
        Text(
          when(done.eq(0), 'Nothing done yet', '$done tasks done'),
          key: const Key('count'),
        ),
        FilledButton(
          key: const Key('finish'),
          onPressed: Do.set(done, done + 1).then(toast('Well done!')),
          child: const Text('I finished a task'),
        ),
        TextButton(
          key: const Key('reset'),
          enabled: done > 0,
          onPressed: Do.set(done, 0),
          child: const Text('Start over'),
        ),
      ],
    ),
  ),
);
```

O que cada parte faz:

- **Layout.** `Padding`, `Column`, `spacing` e `crossAxisAlignment` são
  os do Flutter, com os mesmos parâmetros. O arquivo importa a DSL, nunca
  o Flutter: rodá-lo monta um documento, não widgets.
- **Texto.** `TextStyle.token('headlineMedium')` pega o estilo do
  `TextTheme` do app, então a tela segue o tema dele.
- **Estado.** `state('done', 0)` declara uma chave do estado da tela.
  `done` é tipado (`StateRef<int>`): `done + 1`, `done > 0` e
  `'$done tasks done'` são expressões que o app avalia no dispositivo.
- **Uma condição.** `when(c, a, b)` é `c ? a : b`. Use `.eq()` para
  igualdade: `==` numa expressão lança erro ao gerar.
- **Ações.** `onPressed` recebe uma `Action`. `Do.set` escreve no estado,
  `.then` encadeia um segundo passo e `toast(...)` roda o `tasks.toast`, a
  ação que o app declarou nos contratos e faz em
  `app/lib/trama/toast.dart`.
- **`enabled`.** Faz o papel do callback `null` do Flutter: `false`
  desabilita o botão. Aqui ele segue o estado.
- **`key`.** `Key('finish')` vira o id do nó, que os testes usam para
  achá-lo ([passo 7](./dev-and-tests.md)).

Salve o arquivo. Com o `trama dev` rodando, o app mostra a mudança. Sem
ele, exporte as telas para o app e rode de novo:

```bash
cd screens
trama export --out ../app/assets/trama
```

Com um pacote, rode `trama export --out assets/trama` na raiz.

## O que você vê {#what-you-see}

**Today**, depois *Nothing done yet*. Toque em **I finished a task**: o
texto vira *1 tasks done* e uma snack bar diz *Well done!*. **Start over**
fica desabilitado no zero e habilitado depois do primeiro toque; ele volta
o contador para zero. Só os nós que leem `done` são reconstruídos.

## Vá além {#go-further}

- Estado, params, expressões e reuso: [Escrevendo telas](../guides/dsl.md).
- Todos os componentes com suas props: [referência de componentes](../reference/components.md).
- Encadeamento, erros e políticas das ações: [Ações](../guides/actions.md).
