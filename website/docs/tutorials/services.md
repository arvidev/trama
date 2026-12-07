---
title: 3. Services and requests
description: Give the screens a service, load data with a request and show the loading and the errors.
---

# 3. Services and requests

**Goal:** the home loads a summary from the server, shows a progress bar
while it waits and an error with a retry button when the request fails.

## The service {#the-service}

The screens never see a host or a token. They name a service of the
contracts and a relative path. `trama create` already declared one in
`contracts/lib/contracts.dart`:

```dart
const tasksApi = ServiceSpec('tasks.api');
```

The app decides what answers it. Until you have a server, answer it in
memory. Create `app/lib/backend.dart`:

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

Register it in `app/lib/trama/host.dart`, in place of the `_NoBackend`
that `trama create` wrote (delete that class):

```dart
import '../backend.dart';

// inside buildTrama()
..service(tasksApi, api ?? FakeBackend())
```

`FakeBackend` is a plain `TramaService`. A real one is
`HttpTramaService` of `package:trama_core/io.dart`, or your own over
`package:http`, with the token added by a `ServiceMiddleware`.

## The screen {#the-screen}

Replace `screens/lib/screens/home.dart`:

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

- **`NamedAction`** writes the steps once in the document and runs them by
  name: `onInit` and the retry button both call `Do.run(load)`.
- **`Do.get(tasksApi, '/summary', into: response)`** sends the request.
  `response` is a `local<HttpResult>`: it lives only inside this
  sequence, with `status`, `body`, `headers` and `ok`.
- **`onError`** catches the failure of the step before it. `e.isHttp`
  tells an answer of the server (`e.status`) from a network failure.
  After `onError` the sequence goes on, with `response` set to `null`,
  so the last step checks `response.ok`.
- **`whenComplete`** is `finally`: the progress bar goes away whatever
  happened.
- **`Visibility`** without `replacement` shows its child only while the
  condition is true. `failure.orElse('')` is `failure ?? ''`.

## What you see {#what-you-see}

A thin progress bar under **Today** for a moment, then
*30 open, 15 done*. To see the error, start the app with a backend that is
down: in `app/lib/main.dart`, import `backend.dart` and build the app
with

```dart
buildTrama(api: FakeBackend()..down = true)
```

The progress bar goes away and *The server answered 503* shows with a
**Try again** button, which runs the same request again.

## Go further {#go-further}

- Errors, results, policies and `debounce`: [Actions](../guides/actions.md#errors-onerror-and-actionerror).
- A service over HTTP, with middlewares: [Create a service](../by-hand/service.md).
