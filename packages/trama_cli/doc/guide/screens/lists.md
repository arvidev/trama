<!-- Generated from https://trama.arvidev.com/docs/screens/lists/; edit the site. -->

# Lists

Two kinds of list: one that is already in the state, and one loaded page by page from a service of the app.

The files of this section go in the folder of the screens: `lib/screens/` (quick) or `screens/lib/` (good practices).

## A list in the state: ForEach

`foo_list_screen.dart`:

```dart
import 'package:trama/widgets.dart';

final class FooListScreen extends Screen {
  FooListScreen() : super('foo/list');

  late final items = state<List<Map<String, Object?>>>('items', [
    {'id': 1, 'title': 'First', 'done': false},
    {'id': 2, 'title': 'Second', 'done': true},
  ]);

  @override
  Widget build() => Column(
    children: [
      Text('${items.length} items'),
      Expanded(
        child: ListView(
          children: [
            ForEach(
              items,
              (item) => CheckboxListTile(
                bind: item.field<bool>('done'),
                title: Text('${item['title']}'),
              ),
              key: (item) => item['id'],
            ),
          ],
        ),
      ),
      FilledButton(
        key: const Key('add'),
        onPressed: items.set(
          items.append(
            .literal({
              'id': items.length + const .literal(1),
              'title': 'New',
              'done': false,
            }),
          ),
        ),
        child: const Text('Add'),
      ),
    ],
  );
}
```

Generated JSON: `foo/list`:

```json
{
  "sdui": 1,
  "id": "foo/list",
  "state": {
    "items": [
      {
        "id": 1,
        "title": "First",
        "done": false
      },
      {
        "id": 2,
        "title": "Second",
        "done": true
      }
    ]
  },
  "root": {
    "type": "column",
    "children": [
      {
        "type": "text",
        "data": {
          "$": "'${len(items)} items'"
        }
      },
      {
        "type": "expanded",
        "children": [
          {
            "type": "listView",
            "children": [
              {
                "type": "checkboxListTile",
                "for": {
                  "each": "items",
                  "as": "_1",
                  "index": "_2",
                  "key": "_1.id"
                },
                "bind": "_1.done",
                "slots": {
                  "title": {
                    "type": "text",
                    "data": {
                      "$": "'${_1.title}'"
                    }
                  }
                }
              }
            ]
          }
        ]
      },
      {
        "type": "filledButton",
        "id": "add",
        "on": {
          "pressed": [
            {
              "do": "set",
              "path": "items",
              "value": {
                "$": "append(items, {id: len(items) + 1, title: 'New', done: false})"
              }
            }
          ]
        },
        "children": [
          {
            "type": "text",
            "data": "Add"
          }
        ]
      }
    ]
  }
}
```

- `ForEach(items, builder, key: ...)` repeats the node of `builder` for each item. `item` is a reference to that item, read with `item['title']` or `item.field<T>('done')` .
- `key` identifies each item, so a change keeps each row with its own state. Use a field that does not change, such as an id.
- `bind: item.field<bool>('done')` writes straight into the item of the list.
- `items.set(items.append(...))` adds an item; `ForEach.indexed` also gives the index.

## A list in pages: feed

A `feed` loads one page at a time from a service of the app and keeps the rest: where to go on from, never asking twice at once, joining the pages, dropping repeated items (by `key`) and knowing the end.

`foo_feed_screen.dart`:

```dart
import 'package:trama/widgets.dart';

/// A service of the app; the app says how to answer it.
const fooApi = ServiceSpec('foo.api');

final class FooFeedScreen extends Screen {
  FooFeedScreen() : super('foo/feed');

  late final foos = feed<Map<String, Object?>>(
    'foos',
    by: .page,
    pageSize: 2,
    key: (foo) => foo['id'],
    load: (page) {
      final r = local<HttpResult>('r');
      return Do.get(
        fooApi,
        '/foos',
        query: {'page': page.page, 'size': page.size},
        into: r,
      ).then(Do.returns(r.body));
    },
  );

  @override
  Widget build() => ListView(
    feed: foos,
    empty: const Center(child: Text('No foos')),
    children: [
      ForEach(
        foos.items,
        (foo) => ListTile(title: Text('${foo['title']}')),
        key: (foo) => foo['id'],
      ),
    ],
  );
}
```

Generated JSON: `foo/feed`:

```json
{
  "sdui": 1,
  "id": "foo/feed",
  "feeds": {
    "foos": {
      "load": "loadFoos",
      "by": "page",
      "pageSize": 2,
      "key": "item.id"
    }
  },
  "actions": {
    "loadFoos": [
      {
        "do": "fetch",
        "service": "foo.api",
        "path": "/foos",
        "query": {
          "page": {
            "$": "page"
          },
          "size": {
            "$": "pageSize"
          }
        },
        "as": "r"
      },
      {
        "do": "return",
        "value": {
          "$": "r.body"
        }
      }
    ]
  },
  "root": {
    "type": "listView",
    "feed": "foos",
    "slots": {
      "empty": {
        "type": "center",
        "children": [
          {
            "type": "text",
            "data": "No foos"
          }
        ]
      }
    },
    "children": [
      {
        "type": "listTile",
        "for": {
          "each": "foos.items",
          "as": "_1",
          "index": "_2",
          "key": "_1.id"
        },
        "slots": {
          "title": {
            "type": "text",
            "data": {
              "$": "'${_1.title}'"
            }
          }
        }
      }
    ]
  }
}
```

- `by:` is the kind of paging of the service: `.page` , `.offset` or `.cursor` . `load` returns the action of **one** page; it gets `page.page` , `page.offset` or `page.cursor` , and `page.size` .
- `load` returns `{'items': [...]}` (or the list); with `.cursor` , `{'items': [...], 'next': cursor}` , and a `null` `next` is the end. With `.page` and `.offset` , a page shorter than `pageSize` is the end.
- `ListView(feed: foos, ...)` asks for the next page when the user reaches the end; `empty:` shows when there is nothing. `foos.refresh()` and `foos.loadMore()` are actions, for a `RefreshIndicator` or a button.

`fooApi` is a service of the app. The screen only names it; the module lists it in its catalog, and the app says how to answer it (section 4):

`foo_module.dart`:

```dart
import 'package:trama/widgets.dart';

import 'foo_feed_screen.dart';
import 'foo_list_screen.dart';

final class FooModule extends TramaModule {
  @override
  String get namespace => 'foo';

  @override
  TramaCatalog get catalog => TramaCatalog(services: const [fooApi]);

  @override
  List<Screen> get screens => [FooListScreen(), FooFeedScreen()];
}
```

## Next

[Forms and validation](https://trama.arvidev.com/docs/screens/forms/)

Source: https://trama.arvidev.com/docs/screens/lists/
