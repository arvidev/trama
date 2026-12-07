---
title: 5. Uma lista em páginas
description: Uma lista carregada página por página com um feed, a próxima página perto do fim e puxar para atualizar.
---

# 5. Uma lista em páginas

**Objetivo:** uma tela com todas as tarefas, carregadas de 15 em 15
enquanto o usuário rola, e puxar para atualizar.

## A tela {#the-screen}

O servidor pagina com um cursor: `GET /tasks?cursor=&limit=` responde
`{"data": [...], "next": cursor}`, com `next` `null` na última página.
Crie `screens/lib/screens/list.dart`:

```dart
import 'package:tasks_contracts/widgets.dart';
import 'package:trama/widgets.dart';

/// The tasks of the server, a page at a time.
final tasks = feed<Map<String, Object?>>(
  'tasks',
  by: .cursor,
  pageSize: 15,
  key: (task) => task['id'],
  load: (page) {
    final response = local<HttpResult>('response');
    return Do.get(
      tasksApi,
      '/tasks',
      query: {'cursor': page.cursor, 'limit': page.size},
      into: response,
    ).then(
      Do.returns({
        'items': response.body['data'],
        'next': response.body['next'],
      }),
    );
  },
);

final Screen screen = Screen(
  id: 'tasks/list',
  build: () => RefreshIndicator(
    onRefresh: tasks.refresh(),
    child: ListView(
      key: const Key('tasks'),
      feed: tasks,
      empty: const Center(child: Text('No tasks yet')),
      children: [
        ForEach(
          tasks.items,
          (task) => ListTile(
            title: Text('${task['title']}'),
            subtitle: Text(when(task['done'], 'Done', 'Open')),
          ),
          key: (task) => task['id'],
        ),
      ],
    ),
  ),
);
```

- **`feed(...)`** é uma lista que chega página por página. O `load` dele
  escreve a ação de **uma** página e termina com
  `Do.returns({'items': ..., 'next': ...})`. A sessão cuida do resto: o
  cursor da próxima página, uma requisição por vez, itens repetidos (pela
  `key`), o fim.
- **`by: .cursor`** passa o `next` da página anterior em `page.cursor`;
  `.page` e `.offset` existem para outros servidores.
- **`ListView(feed: tasks)`** é preguiçosa e pede a próxima página perto
  do fim. `empty` aparece quando a primeira página não tem item;
  `loading`, `error`, `end`, `loadingMore` e `moreError` também são slots.
- **`ForEach(tasks.items, ..., key: ...)`** monta uma linha por tarefa; a
  key mantém cada linha quando a lista muda.
- **`RefreshIndicator(onRefresh: tasks.refresh())`** carrega a primeira
  página de novo e mantém o spinner até ela chegar.
- Uma falha dentro do `load` não precisa de `onError`: o feed a
  transforma no status `error`, com um botão de tentar de novo.

## Abra a partir da tela inicial {#open-it-from-the-home}

Em `screens/lib/screens/home.dart`:

```dart
import 'list.dart' as list;

OutlinedButton(
  key: const Key('all'),
  onPressed: Do.push(list.screen),
  child: const Text('All tasks'),
),
```

## O que você vê {#what-you-see}

Toque em **All tasks**: um indicador de progresso, depois de *Task 45*
até *Task 31*, cada uma com *Open* ou *Done*. Role para baixo: perto do
fim aparece um indicador de progresso e chegam as próximas 15. Depois de
*Task 1* nada mais é pedido. Puxe a lista para baixo: o spinner fica até
a primeira página chegar de novo. Com o backend fora do ar, a lista
mostra *service "tasks.api" answered 503 to GET /tasks* e um botão
**Try again**.

## Vá além {#go-further}

- Todos os parâmetros e status de um feed: [Formulários e listas](../guides/forms-and-lists.md#lists-in-pages).
- Listas com keys e o custo de listas longas: [Formulários e listas](../guides/forms-and-lists.md#lists-with-keys).
