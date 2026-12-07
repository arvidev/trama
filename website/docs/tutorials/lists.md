---
title: 5. A list in pages
description: A list loaded page by page with a feed, the next page near the end and pull to refresh.
---

# 5. A list in pages

**Goal:** a screen with every task, loaded 15 at a time while the user
scrolls, and pull to refresh.

## The screen {#the-screen}

The server pages with a cursor: `GET /tasks?cursor=&limit=` answers
`{"data": [...], "next": cursor}`, with `next` `null` on the last page.
Create `screens/lib/screens/list.dart`:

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

- **`feed(...)`** is a list that comes page by page. Its `load` writes
  the action of **one** page and ends with
  `Do.returns({'items': ..., 'next': ...})`. The session keeps the
  rest: the cursor of the next page, one request at a time, repeated
  items (by `key`), the end.
- **`by: .cursor`** passes the `next` of the previous page in
  `page.cursor`; `.page` and `.offset` exist for other servers.
- **`ListView(feed: tasks)`** is lazy and asks for the next page near its
  end. `empty` shows when the first page has no item; `loading`, `error`,
  `end`, `loadingMore` and `moreError` are slots too.
- **`ForEach(tasks.items, ..., key: ...)`** builds a row per task; the
  key keeps each row when the list changes.
- **`RefreshIndicator(onRefresh: tasks.refresh())`** loads the first page
  again and keeps its spinner until it comes.
- A failure inside `load` needs no `onError`: the feed turns it into its
  `error` status, with a retry button.

## Open it from the home {#open-it-from-the-home}

In `screens/lib/screens/home.dart`:

```dart
import 'list.dart' as list;

OutlinedButton(
  key: const Key('all'),
  onPressed: Do.push(list.screen),
  child: const Text('All tasks'),
),
```

## What you see {#what-you-see}

Tap **All tasks**: a progress indicator, then *Task 45* down to
*Task 31*, each with *Open* or *Done*. Scroll down: near the end a
progress indicator shows and the next 15 come. After *Task 1* nothing
more is asked. Pull the list down: the spinner stays until the first page
comes again. With the backend down, the list shows
*service "tasks.api" answered 503 to GET /tasks* and a **Try again**
button.

## Go further {#go-further}

- Every parameter and status of a feed: [Forms and lists](../guides/forms-and-lists.md#lists-in-pages).
- Lists with keys and the cost of long lists: [Forms and lists](../guides/forms-and-lists.md#lists-with-keys).
