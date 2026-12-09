---
title: Forms and lists
description: Forms with validators, fields bound to the state, lists with keys and lists loaded page by page with feeds.
---

# Forms and lists

Inputs write the state by themselves, a `Form` validates them together,
and a list draws one node per item, loaded at once or page by page. This
page goes from a single input to a list that loads as the user scrolls.

## Inputs bound to the state {#inputs-bound-to-the-state}

Inputs take `bind:`, a state path they read and write. In the samples of
this page, the `late final` lines are fields of the screen class and the
widgets go in its `build()`:

```dart
late final email = state('email', '');
late final accepted = state('accepted', false);
late final size = state<String?>('size', null);

Column(children: [
  TextField(bind: email, decoration: const InputDecoration(labelText: 'E-mail')),
  CheckboxListTile(bind: accepted, title: const Text('I accept the terms')),
  DropdownButton(
    bind: size,
    items: const [
      DropdownMenuItem(value: .literal('S'), child: Text('Small')),
      DropdownMenuItem(value: .literal('L'), child: Text('Large')),
    ],
  ),
])
```

Typing writes the state, and a write in the state shows in the input in
the next frame. A `StateMiddleware` of the app may normalize (a mask) or
veto the write; the input shows what the state holds afterwards.
`TextField`, `Checkbox`, `Switch`, `Slider`, `Radio` (inside a
`RadioGroup`), the chips, `DropdownButton`, `DropdownMenu`,
`SegmentedButton`, `NavigationBar`, `TabBar` and others take `bind`; the
[components reference](./components.md#the-catalog) says what each one
binds.

## Forms and validators {#forms-and-validators}

`Form`, `FormField`, `TextFormField`, `DropdownButtonFormField`,
`DropdownMenuFormField` and `InputDatePickerFormField` take the parameters
of Flutter. `validator` is a function over the value, written as an
expression: it returns the error text, or `null` when the value is valid.
It may read the state, so one field can check another. The key of the
`Form` names it for its methods, as a `GlobalKey<FormState>` does in
Flutter:

```dart
const auth = ServiceSpec('auth');
late final email = state('email', '');
late final serverError = state<String?>('serverError', null);
late final ok = local<bool?>('ok');
const signup = Key('signup');

Form(
  key: signup,
  child: Column(children: [
    TextFormField(
      bind: email,
      decoration: const InputDecoration(labelText: 'E-mail'),
      validator: (value) => when(
        value.cast<String?>().trim().isEmpty,
        const .literal('Enter the e-mail'),
        const .literal(null),
      ),
    ),
    FilledButton(
      onPressed: Do.method(signup, 'validate', const {}, ok).then(
        Do.when(
          ok,
          then: Do.post(auth, '/users', body: .literal({'email': email}))
              .onError((e) => serverError.set(e.message)),
        ),
      ),
      child: const Text('Create account'),
    ),
  ]),
)
```

```json
{"type": "form", "id": "signup", "children": [{"type": "column", "children": [
  {"type": "textFormField", "bind": "email",
   "decoration": {"labelText": "E-mail"},
   "validator": {"$": "trim(value) == '' ? 'Enter the e-mail' : null"}},
  {"type": "filledButton", "on": {"pressed": [
    {"do": "validate", "target": "signup", "as": "ok"},
    {"do": "if", "when": "ok", "then": [
      {"do": "fetch", "service": "auth", "method": "POST", "path": "/users",
       "body": {"email": {"$": "email"}},
       "onError": [{"do": "set", "path": "serverError", "value": {"$": "error.message"}}]}]}]},
   "children": [{"type": "text", "data": "Create account"}]}]}]}
```

- The methods of `FormState` (`validate`, `save`, `reset`, `clearError`)
  are methods of the `form` node, and those of `FormFieldState` methods of
  each field, called with `Do.method(key, name, args, into)`. `validate`
  gives whether every value is valid.
- `autovalidateMode` takes the values of Flutter (`disabled`, `always`,
  `onUserInteraction`, `onUserInteractionIfError`, `onUnfocus`), on the
  form or on a field.
- Errors of the server reach a field through `forceErrorText`
  (`forceErrorText: serverErrors['email'].asText`). A submit that clears
  them and validates in one sequence (`serverErrors.set(const .literal({}))` then
  `Do.method(form, 'validate', ...)`) works: `validate` sees the writes of
  the earlier steps, as every step does.
- `reset` brings back the value the field had when it appeared.
- `FormField` wraps any component: its child is a template with the local
  `field` (`value`, `errorText`, `hasError`, `isValid`), and a child bound
  to the same path changes the value of the field.

```json
{"type": "formField", "bind": "terms",
 "validator": {"$": "value == true ? null : 'Accept the terms'"},
 "children": [{"type": "checkboxListTile", "bind": "terms",
   "isError": {"$": "field.hasError"},
   "slots": {"subtitle": {"type": "text", "if": "field.hasError",
     "data": {"$": "field.errorText"}}}}]}
```

`Form` and `FormField` come with `widgetComponents` too, so the fields of a
design system take part in a form by being wrapped in a `FormField`.

## The rules of a form for the backend {#the-rules-of-a-form-for-the-backend}

`trama export --form-schemas <dir>` writes, for each `Form` of each
screen, a JSON Schema (Draft 2020-12) of the values of its fields, so the
backend checks the payload with the rules of the app:
`<dir>/<screen id>/<form id>.schema.json` (`form1`, `form2`... for a form
without a `Key`).

```bash
trama export --out build/trama --form-schemas build/forms
```

For the form `signup` above it writes (shortened):

```json
{
  "$schema": "https://json-schema.org/draft/2020-12/schema",
  "title": "Form \"signup\" of shop/signup",
  "type": "object",
  "properties": {
    "email": {
      "type": "string",
      "pattern": "\\S",
      "x-trama-rules": [
        {"message": "Enter the e-mail", "invalidWhen": "trim(value) == ''", "translated": true}
      ]
    }
  },
  "required": ["email"],
  "x-trama-screen": "shop/signup",
  "x-trama-form": "signup"
}
```

- One property per state path a field binds (`address.city` becomes
  nested objects). Fields inside a `ForEach` or under another `Form` are
  not part of the form.
- `type` comes from the field (`textFormField` is a string) or from the
  initial value of the state; a `null` initial value allows `null`.
  `enum` lists the constant values of the items of a dropdown;
  `maxLength` comes from the prop.
- Each rule of a `validator` (`test ? 'message' : ...`) becomes JSON
  Schema keywords when the test reads only `value`: emptiness
  (`isEmpty`, `trim`, `== ''`), `== null`, lengths, comparisons of a
  number field, equality, `contains`, `startsWith` and `endsWith` with a
  constant text, combined with `!`, `&&` and `||`.
- A field whose rules reject an empty or `null` value is `required`,
  unless it is under an `if` (`x-trama-if` has the condition).
- `x-trama-rules` lists every rule with its message, the test that makes
  it fail and `translated`. A rule that reads other state (a password
  confirmation) or another function is `"translated": false`: the backend
  implements it. `x-trama-validator` keeps the whole expression.

To get the most from it, write validators over `value` with the
functions above and send the values keyed by the paths the fields bind
(`body: .literal({'email': email})`).

## Lists with keys {#lists-with-keys}

```dart
ListView(children: [
  ForEach(
    tasks,
    (task) => CheckboxListTile(bind: task.field<bool>('done'), title: Text('${task['title']}')),
    key: (task) => task['id'],
  ),
])
```

- `ListView`, `GridView`, `PageView`, `SliverList` and `SliverGrid` are
  lazy: items are built on demand.
- `key:` keeps each item's state (text, focus, scroll) when items are
  added, removed or moved. A key that reads neither the item nor the index
  is the warning `duplicate-item-key` of the export.
- A write to a field of an item rebuilds only that item, but the node that
  owns the `ForEach` expands the whole list again: linear in the number of
  items (about 1 ms more per keystroke for 5,000 items in a debug build).
  Page very long collections.

## Lists in pages {#lists-in-pages}

A list that comes from a service page by page is a `feed`. Its `load`
writes the action of **one** page; the session keeps the rest: where to
go on from, never asking twice at once, late answers, repeated items, the
end.

```dart
const shop = ServiceSpec('shop.api');

late final orders = feed<Map<String, Object?>>(
  'orders',
  by: .cursor,
  key: (order) => order['id'],
  load: (page) {
    final r = local<HttpResult>('r');
    return Do.get(shop, '/orders',
            query: {'cursor': page.cursor, 'limit': page.size}, into: r)
        .then(Do.returns(.literal({'items': r.body['data'], 'next': r.body['next']})));
  },
);

RefreshIndicator(
  onRefresh: orders.refresh(),
  child: ListView(
    feed: orders,
    empty: const Center(child: Text('No orders')),
    children: [
      ForEach(orders.items, (order) => ListTile(title: Text('${order['number']}')),
          key: (order) => order['id']),
    ],
  ),
)
```

| `feed(...)` parameter | What it is |
|---|---|
| `by` | `.cursor` (the page gets `page.cursor`, the `next` of the previous page; a `null` `next` is the end), `.page` (`page.page`, from `firstPage`) or `.offset` (`page.offset`, how many items came) |
| `load` | the action of one page, ending with `Do.returns`: `{'items': [...], 'next': cursor}` with `.cursor`; `{'items': [...]}` or the list with `.page` and `.offset`, optionally with `total` or `hasMore` (a page shorter than `pageSize` is the end) |
| `pageSize` | how many items a page asks for (`page.size`), 20 by default |
| `key` | the identity of an item, to drop repeated ones |
| `args` | more arguments, evaluated each time a page is asked (`page.arg('status')`): two feeds can share a service with different filters. They become parameters of the page action, so a key cannot have the name of a state of the screen (`args: {'filter': category}`, not `{'category': category}`) |
| `firstPage` | the first page number, with `.page` |
| `autoload` | whether the first page loads when a list bound to the feed shows up (`true` by default) |

- `orders.items`, `orders.status` (`idle`, `loading`, `ready`,
  `loadingMore`, `refreshing`, `error`, `moreError`), `orders.end`,
  `orders.error`, `orders.next` and `orders.total` read its state.
- `orders.loadMore()` and `orders.refresh()` are its actions. Call
  `refresh` when a filter changes (with `debounce` on a search field).
- `ListView`, `GridView`, `PageView`, `SliverList` and `SliverGrid` take
  `feed:`: the next page loads near the end of the list, and the slots
  `loading`, `error`, `empty`, `end`, `loadingMore` and `moreError` show
  by status. Without them, `materialComponents` shows a progress indicator
  and a retry button.
- A `RefreshIndicator` whose `onRefresh` is `orders.refresh()` keeps its
  spinner until the new first page comes.
- Requests inside `load` are handled by the feed: a failure of the first
  page becomes the `error` status, of a next page `moreError`, each with a
  retry. A failed `refresh` of a feed that has items keeps them: the
  status goes back to `ready` and `error` holds the failure, so a screen
  can say it with
  `Visibility(visible: orders.error.isNotNull.and(orders.status.eq(const .literal('ready'))), ...)`.
