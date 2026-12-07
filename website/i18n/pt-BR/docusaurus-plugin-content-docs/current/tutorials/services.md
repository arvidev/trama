---
title: 3. Serviços e requisições
description: Dê um serviço às telas, carregue dados com uma requisição e mostre o carregamento e os erros.
---

# 3. Serviços e requisições

**Objetivo:** a tela inicial carrega um resumo do servidor, mostra uma
barra de progresso enquanto espera e um erro com um botão de tentar de
novo quando a requisição falha.

## O serviço {#the-service}

As telas nunca veem um host nem um token. Elas citam um serviço dos
contratos e um caminho relativo. O `trama create` já declarou um em
`contracts/lib/contracts.dart`:

```dart
const tasksApi = ServiceSpec('tasks.api');
```

O app decide o que responde. Enquanto você não tem um servidor, responda
em memória. Crie `app/lib/backend.dart`:

```dart title="app/lib/backend.dart"
import 'package:trama_flutter/trama_flutter.dart';

/// `tasks.api` in memory, with a latency, until the app has a real server.
///
/// - `GET /summary`: `{"open": n, "done": n}`.
/// - `GET /tasks?cursor=&limit=`: `{"data": [...], "next": cursor}`, with
///   `next` `null` on the last page.
/// - `POST /tasks` with `{"title": ...}`: 201 with the task, or 422 with
///   `{"errors": {"title": ...}}`.
/// - `DELETE /tasks/<id>`: 204.
///
/// While [down] is true, every request answers 503.
final class FakeBackend implements TramaService {
  /// The backend, answering after [latency].
  FakeBackend({this.latency = const Duration(milliseconds: 600)});

  /// How long every answer takes.
  final Duration latency;

  /// When true, every request answers 503.
  bool down = false;

  /// The tasks, newest first.
  final List<Map<String, Object?>> tasks = [
    for (var i = 45; i >= 1; i--)
      {'id': 't$i', 'title': 'Task $i', 'done': i % 3 == 0},
  ];

  var _next = 46;

  @override
  Future<TramaResponse> send(TramaRequest request) async {
    await Future<void>.delayed(latency);
    if (down) {
      return const TramaResponse(503, body: {'message': 'Try again soon'});
    }
    return switch ((request.method, request.path)) {
      ('GET', '/summary') => _summary(),
      ('GET', '/tasks') => _page(request.query),
      ('POST', '/tasks') => _create(request.body),
      ('DELETE', final path) when path.startsWith('/tasks/') => _delete(
        path.substring('/tasks/'.length),
      ),
      _ => TramaResponse(404, body: {'message': 'No route ${request.path}'}),
    };
  }

  TramaResponse _summary() {
    final done = tasks.where((task) => task['done'] == true).length;
    return TramaResponse(
      200,
      body: {'open': tasks.length - done, 'done': done},
    );
  }

  TramaResponse _page(Map<String, String> query) {
    final start = int.tryParse(query['cursor'] ?? '') ?? 0;
    final limit = int.tryParse(query['limit'] ?? '') ?? 20;
    final end = start + limit < tasks.length ? start + limit : tasks.length;
    return TramaResponse(
      200,
      body: {
        'data': start < tasks.length ? tasks.sublist(start, end) : const [],
        'next': end < tasks.length ? '$end' : null,
      },
    );
  }

  TramaResponse _create(Object? body) {
    final title = switch (body) {
      {'title': final String title} => title.trim(),
      _ => '',
    };
    final taken = tasks.any(
      (task) => '${task['title']}'.toLowerCase() == title.toLowerCase(),
    );
    if (title.isEmpty || taken) {
      return TramaResponse(
        422,
        body: {
          'errors': {
            'title': title.isEmpty
                ? 'Enter a title'
                : 'You already have a task with this title',
          },
        },
      );
    }
    final task = {'id': 't${_next++}', 'title': title, 'done': false};
    tasks.insert(0, task);
    return TramaResponse(201, body: task);
  }

  TramaResponse _delete(String id) {
    tasks.removeWhere((task) => task['id'] == id);
    return const TramaResponse(204);
  }
}
```

Registre-o em `app/lib/trama/host.dart`, no lugar do `_NoBackend` que o
`trama create` escreveu (apague essa classe):

```dart
import '../backend.dart';

// inside buildTrama()
..service(tasksApi, api ?? FakeBackend())
```

O `FakeBackend` é um `TramaService` simples. Um de verdade é o
`HttpTramaService` de `package:trama_core/io.dart`, ou um seu sobre o
`package:http`, com o token adicionado por um `ServiceMiddleware`.

## A tela {#the-screen}

Substitua `screens/lib/screens/home.dart`:

```dart
import 'package:tasks_contracts/widgets.dart';
import 'package:trama/widgets.dart';

/// What `GET /summary` answered: `{"open": n, "done": n}`.
final summary = state<Map<String, Object?>?>('summary', null);
final loading = state('loading', false);
final failure = state<String?>('failure', null);

/// Asks the server for the summary, showing the progress and the error.
final load = NamedAction<Object?>(
  'load',
  build: (_) {
    final response = local<HttpResult>('response');
    return Do.set(loading, true)
        .then(Do.set(failure, null))
        .then(Do.get(tasksApi, '/summary', into: response))
        .onError(
          (e) => Do.set(
            failure,
            when(e.isHttp, 'The server answered ${e.status}', 'No connection'),
          ),
        )
        .whenComplete(Do.set(loading, false))
        .then(Do.when(response.ok, then: Do.set(summary, response.body)));
  },
);

final screen = Screen(
  id: 'tasks/home',
  onInit: Do.run(load),
  build: () => Padding(
    padding: const .all(24),
    child: Column(
      crossAxisAlignment: .stretch,
      spacing: 16,
      children: [
        const Text('Today', style: TextStyle.token('headlineMedium')),
        Visibility(visible: loading, child: const LinearProgressIndicator()),
        Visibility(
          visible: failure.neq(null),
          child: Column(
            spacing: 8,
            children: [
              Text(failure.orElse(''), key: const Key('failure')),
              OutlinedButton(
                key: const Key('retry'),
                onPressed: Do.run(load),
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
        Visibility(
          visible: summary.neq(null),
          child: Text(
            '${summary['open']} open, ${summary['done']} done',
            key: const Key('summary'),
          ),
        ),
      ],
    ),
  ),
);
```

- **`NamedAction`** escreve os passos uma vez no documento e os roda pelo
  nome: o `onInit` e o botão de tentar de novo chamam `Do.run(load)`.
- **`Do.get(tasksApi, '/summary', into: response)`** envia a requisição.
  `response` é um `local<HttpResult>`: vive só dentro desta sequência,
  com `status`, `body`, `headers` e `ok`.
- **`onError`** pega a falha do passo anterior. `e.isHttp` separa uma
  resposta do servidor (`e.status`) de uma falha de rede. Depois do
  `onError` a sequência continua, com `response` valendo `null`, então o
  último passo confere `response.ok`.
- **`whenComplete`** é o `finally`: a barra de progresso some aconteça o
  que acontecer.
- **`Visibility`** sem `replacement` mostra o filho só enquanto a
  condição é verdadeira. `failure.orElse('')` é `failure ?? ''`.

## O que você vê {#what-you-see}

Uma barra de progresso fina embaixo de **Today** por um instante, depois
*30 open, 15 done*. Para ver o erro, inicie o app com um backend fora do
ar: no `app/lib/main.dart`, importe `backend.dart` e monte o app com

```dart
buildTrama(api: FakeBackend()..down = true)
```

A barra de progresso some e aparece *The server answered 503* com um
botão **Try again**, que roda a mesma requisição de novo.

## Vá além {#go-further}

- Erros, resultados, políticas e `debounce`: [Ações](../guides/actions.md#errors-onerror-and-actionerror).
- Um serviço sobre HTTP, com middlewares: [Criar um serviço](../by-hand/service.md).
