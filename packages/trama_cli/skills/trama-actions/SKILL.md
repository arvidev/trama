---
name: trama-actions
description: Write what a trama screen does on events, with Do.* actions - setting state, calling HTTP services by ServiceSpec, handling errors with onError, navigating with Do.push and Do.pop, dialogs, named actions and app actions. Use when wiring onPressed, onInit, onChanged or requests in a trama screen.
---

# Actions and services

Every event of the DSL (`onPressed`, `onTap`, `onChanged`,
`Screen(onInit:)`) takes one `Action`, built with `Do.*` and chained like
code. It becomes JSON steps the app runs.

```dart
// screens/lib/screens/products.dart
import 'package:shop_contracts/contracts.dart';
import 'package:trama/widgets.dart';

final products = state<List<Object?>>('products', []);
final loading = state('loading', false);
final failure = state<String?>('failure', null);

/// Written once in the document; onInit and the button run it by name.
final load = NamedAction<void>(
  'load',
  build: (_) {
    final response = local<HttpResult>('response');
    return Do.set(loading, true)
        .then(Do.get(shopApi, '/products', into: response))
        .onError(
          (e) => Do.set(failure, when(e.isHttp, 'HTTP ${e.status}', e.message)),
        )
        .whenComplete(Do.set(loading, false))
        .then(Do.when(response.ok, then: Do.set(products, response.body)));
  },
);

final screen = Screen(
  id: 'shop/products',
  onInit: Do.run(load),
  build: () => Column(
    children: [
      Visibility(visible: failure.neq(null), child: Text('$failure')),
      FilledButton(onPressed: Do.run(load), child: const Text('Reload')),
    ],
  ),
);
```

## Rules

1. `a.then(b)` runs in order; `onError`, `whenComplete` and `into` apply
   to the last step written before them (to the whole group on
   `Do.all([...])`).
2. A request names a `ServiceSpec` of the contracts and a path relative to
   it (`'/orders/$id'`); never a host or a token: the app adds them.
3. Every request has an `onError`. After a handled failure the sequence
   goes on with the `into:` local set to `null`: guard reads with
   `Do.when(response.ok, ...)`.
4. A local (`local<T>('name')`) lives only in the chain that fills it.
5. Search fields debounce: `onChanged: Do.run(search).debounce(const
   Duration(milliseconds: 300), policy: .restart)`.
6. Navigation targets are trama screens (`Do.push(other.screen,
   params: {...})`) or app routes (`Do.pushNamed('/profile')`); the value
   of `Do.pop(value)` comes back in `into:`.
7. `Do.emit('name', data)` tells the app something happened; an action
   of the app (`Do.call(spec, args)`) asks it to do something.
8. A chain used in more than one place is a `NamedAction` run with
   `Do.run`; repeating it is the warning `repeated-subtree`.

## References

- `references/actions.md`: every `Do`, chaining, errors, policies, named
  actions, events.
- `references/services.md`: HTTP with `Do.get`/`post`/`put`/`patch`/
  `delete`, results, errors, the service in the app.
- `references/navigation.md`: push and pop with results, routes of the
  app, dialogs, snack bars and pickers.
