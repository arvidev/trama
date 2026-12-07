---
title: 6. Navegação, diálogos e sheets
description: Resultados que voltam de uma tela, um diálogo, uma bottom sheet com outra tela e uma tela trama dentro de uma página Flutter.
---

# 6. Navegação, diálogos e sheets

**Objetivo:** as telas conversam entre si. A tela inicial recebe a tarefa
que o formulário criou; uma tarefa abre uma sheet, a sheet pergunta num
diálogo antes de apagar e a lista recebe a resposta. Depois a tela
inicial vira uma parte de uma página Flutter.

## Um resultado que volta {#a-result-that-comes-back}

O formulário já fecha com `Do.pop(created.body)`. Em
`screens/lib/screens/home.dart`, receba o valor com `into:` e carregue o
resumo de novo:

```dart
/// What the new task screen popped: the task, or `null`.
final created = local<Map<String, Object?>?>('created');

FilledButton(
  key: const Key('new'),
  onPressed: Do.push(new_task.screen, into: created).then(
    Do.when(
      created.neq(null),
      then: Do.run(load).then(toast('Added ${created['title']}')),
    ),
  ),
  child: const Text('New task'),
),
OutlinedButton(
  key: const Key('all'),
  onPressed: Do.push(list.screen).then(Do.run(load)),
  child: const Text('All tasks'),
),
```

O `Do.push` espera a tela fechar. `created` é `null` quando o usuário só
volta, então o `Do.when` protege a leitura. Depois que a lista fecha, a
tela inicial carrega o resumo de novo, já que uma tarefa pode ter sumido.

## Uma sheet e um diálogo {#a-sheet-and-a-dialog}

A sheet é uma tela trama própria, com params. Crie
`screens/lib/screens/task_sheet.dart`:

```dart
import 'package:tasks_contracts/widgets.dart';
import 'package:trama/widgets.dart';

final id = param<String>('id');
final title = param<String>('title');
final failure = state<String?>('failure', null);

final confirmed = local<bool?>('confirmed');
final deleted = local<HttpResult>('deleted');

/// Asks first, then deletes and closes the sheet with `'deleted'`.
final deleteTask =
    Do.showDialog(
      builder: (context) => AlertDialog(
        title: const Text('Delete the task?'),
        content: Text(title),
        actions: [
          TextButton(onPressed: Do.pop(false), child: const Text('Cancel')),
          FilledButton(
            key: const Key('confirm'),
            onPressed: Do.pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
      into: confirmed,
    ).then(
      Do.when(
        confirmed.eq(true),
        then: Do.delete(tasksApi, '/tasks/$id', into: deleted)
            .onError((e) => Do.set(failure, 'Could not delete (${e.type})'))
            .then(Do.when(deleted.ok, then: Do.pop('deleted'))),
      ),
    );

final Screen screen = Screen(
  id: 'tasks/task_sheet',
  params: [id, title],
  build: () => Padding(
    padding: const .all(24),
    child: Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      spacing: 16,
      children: [
        Text(title, style: const TextStyle.token('titleLarge')),
        Visibility(visible: failure.neq(null), child: Text(failure.orElse(''))),
        FilledButton.tonal(
          key: const Key('delete'),
          onPressed: deleteTask,
          child: const Text('Delete'),
        ),
      ],
    ),
  ),
);
```

- **`Do.showDialog(builder: ...)`** mostra um `AlertDialog` montado com
  nós desta tela. `Do.pop(true)` dentro dele fecha o diálogo, não a
  sheet: um `pop` fecha a rota do nó que o disparou.
- **`Do.delete`** só roda quando `confirmed` é `true`; o último
  `Do.pop('deleted')` fecha a sheet com esse valor.

Em `screens/lib/screens/list.dart`, abra a sheet a partir de cada linha e
atualize o feed quando a tarefa sumir:

```dart
import 'task_sheet.dart' as task_sheet;

/// What the sheet of a task closed with.
final picked = local<String?>('picked');

ListTile(
  title: Text('${task['title']}'),
  subtitle: Text(when(task['done'], 'Done', 'Open')),
  onTap:
      Do.showModalBottomSheet(
        screen: task_sheet.screen,
        params: {'id': task['id'], 'title': task['title']},
        showDragHandle: true,
        into: picked,
      ).then(
        Do.when(
          picked.eq('deleted'),
          then: tasks.refresh().then(
            Do.showSnackBar(
              const SnackBar(content: Text('Task deleted')),
            ),
          ),
        ),
      ),
),
```

O `Do.showModalBottomSheet` recebe um `child` desta tela, uma `screen`
com `params` ou um `routeName` do app. Uma `screen` tem o próprio estado
e confere os params na exportação.

## Uma tela trama dentro de uma página Flutter {#a-trama-screen-inside-a-flutter-page}

Uma `TramaScreen` é um widget. Ponha a tela inicial dentro de uma página
Flutter, embaixo de um tile nativo, e atualize-a pela app bar. A tela
precisa tratar o evento: adicione `on:` ao `Screen` dela em `home.dart`:

```dart
on: {'refresh': Do.run(load).policy(.restart)},
```

O `.restart` cancela um carregamento ainda em andamento quando chega um
novo refresh. Depois substitua `app/lib/main.dart`:

```dart
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'trama/host.dart';

void main() => runApp(App(trama: buildTrama()));

/// The app of tasks.
class App extends StatelessWidget {
  /// The app over [trama], the composition root of `lib/trama/host.dart`.
  const App({super.key, required this.trama});

  /// What the screens use and where they come from.
  final TramaFlutter trama;

  @override
  Widget build(BuildContext context) => TramaScope(
    trama: trama,
    child: const MaterialApp(title: 'tasks', home: HomePage()),
  );
}

/// A Flutter page with the trama screen `tasks/home` as one of its parts.
class HomePage extends StatefulWidget {
  /// Creates the page.
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  /// The running `tasks/home`, once it is shown.
  TramaController? _home;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('tasks'),
      actions: [
        IconButton(
          tooltip: 'Refresh',
          icon: const Icon(Icons.refresh),
          onPressed: _home == null
              ? null
              : () => unawaited(_home!.dispatch('refresh')),
        ),
      ],
    ),
    body: SafeArea(
      child: Column(
        children: [
          const ListTile(
            leading: Icon(Icons.wb_sunny_outlined),
            title: Text('Good morning'),
            subtitle: Text('This tile is Flutter; the part below is trama'),
          ),
          Expanded(
            child: TramaScreen(
              'tasks/home',
              onController: (controller) =>
                  setState(() => _home = controller),
            ),
          ),
        ],
      ),
    ),
  );
}
```

- **`onController`** entrega o `TramaController` da tela em execução,
  depois do frame e só enquanto a tela está na página, então o `setState`
  é seguro. `null` chega quando a tela abre de novo (outro id ou outros
  params); quando a página sai, nada chega.
- **`dispatch('refresh')`** roda o `on: {'refresh': ...}` da tela. O
  controller também lê e escreve o estado, roda named actions e ouve o
  `Do.emit`.

## O que você vê {#what-you-see}

A tela inicial agora fica embaixo de um tile *Good morning*, com um botão
de atualizar na app bar. Crie uma tarefa: de volta à tela inicial, o
resumo a conta e uma snack bar diz *Added* com o título. Abra **All
tasks** e toque numa tarefa: uma sheet com o título e **Delete**. Toque
nele: o diálogo *Delete the task?* abre por cima da sheet. **Cancel**
fecha só o diálogo; **Delete** fecha os dois, a lista carrega de novo sem
a tarefa e uma snack bar diz *Task deleted*. Volte: o resumo conta uma
tarefa a menos.

## Vá além {#go-further}

- Todas as ações de navegação e o guard de saída: [Navegação e diálogos](../guides/navigation.md).
- Diálogos com `child`, `screen` ou `route`: [Navegação e diálogos](../guides/navigation.md#dialogs-child-screen-or-route).
- Fragmentos, host slots e estado compartilhado: [Integrar a um app existente](../integrate.md#11-trama-fragments-inside-flutter-pages).
