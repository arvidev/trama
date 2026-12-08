---
name: trama-actions
description: Write what a trama screen does on events, with Do.* actions - setting state, calling HTTP services by ServiceSpec, handling errors with onError, navigating with Do.push and Do.pop, dialogs, named actions and app actions. Use when wiring onPressed, onInit, onChanged or requests in a trama screen.
---

# Actions and services

Every event of the DSL (`onPressed`, `onTap`, `onChanged`, the `onInit`
getter of a screen) takes one `Action`, built with `Do.*` and chained like
code. It becomes JSON steps the app runs.

```dart
// screens/lib/products.dart
import 'package:shop_contracts/contracts.dart';
import 'package:trama/widgets.dart';

final class ProductsScreen extends Screen {
  ProductsScreen() : super('shop/products');

  late final products = state<List<Object?>>('products', []);
  late final loading = state('loading', false);
  late final failure = state<String?>('failure', null);

  /// Written once in the document; onInit and the button run it by name.
  late final load = NamedAction<void>(
    'load',
    build: (_) {
      final response = local<HttpResult>('response');
      return Do.set(loading, const .literal(true))
          .then(Do.get(shopApi, '/products', into: response))
          .onError(
            (e) => Do.set(
              failure,
              when(e.isHttp, .literal('HTTP ${e.status}'), e.message),
            ),
          )
          .whenComplete(Do.set(loading, const .literal(false)))
          .then(
            Do.when(response.ok, then: Do.set(products, response.body.cast())),
          );
    },
  );

  @override
  Action get onInit => Do.run(load);

  @override
  Widget build() => Column(
    children: [
      Visibility(visible: failure.isNotNull, child: Text('$failure')),
      FilledButton(onPressed: Do.run(load), child: const Text('Reload')),
    ],
  );
}
```

List `ProductsScreen()` in the `screens` of `ShopModule`
(`screens/lib/shop_module.dart`).

## Rules

1. `a.then(b)` runs in order; `onError`, `whenComplete` and `into` apply
   to the last step written before them (to the whole group on
   `Do.all([...])` and `Do.parallel([...])`). Independent requests go in
   `Do.parallel`; work nobody waits for (tracking, a refresh that writes a
   state) goes in `Do.unawaited(...)`.
2. A request names a `ServiceSpec` of the contracts and a path relative to
   it (`'/orders/$id'`); never a host or a token: the app adds them.
3. Every request has an `onError`. After a handled failure the sequence
   goes on with the `into:` local set to `null`: read it only under
   `Do.when(response.ok, then: ...)` (or `Do.when(r.isNotNull, ...)`).
4. A local (`local<T>('name')`) lives only in the chain that fills it.
5. Search fields debounce: `onChanged: Do.run(search).debounce(const
   Duration(milliseconds: 300), policy: .restart)`.
6. Navigation targets are trama screens, an instance of the class
   (`Do.push(ProductScreen(), params: {'id': item['id']})`) or
   `.id('ns/name')`, or app routes (`Do.pushNamed('/profile')`); the value
   of `Do.pop(value)` comes back in `into:`.
7. `Do.emit('name', data)` tells the app something happened; an action
   of the app asks it to do something: write its `TramaAction` class of
   the contracts where an action goes (`onPressed: ShowToast(message:
   'Saved')`); `.into(local)`, `.onError(...)` and `.whenComplete(...)`
   work as on any step.
8. A chain used in more than one place is a `NamedAction` run with
   `Do.run`; repeating it is the warning `repeated-subtree`.
9. Values are `Value<T>`: a constant is `.literal(x)`
   (`Do.set(loading, const .literal(true))`, `Do.pop(const .literal(true))`,
   `e.status.eq(const .literal(409))`). Bodies, `Do.returns`, `Do.emit`
   data and pop results are a `Value<Object?>`: a state as it is, or
   `.literal({'sku': sku, 'qty': 1})` for a map (expressions allowed
   inside). `query:`, `headers:`, `params:` and the args of `Do.run` are
   `Map<String, Value<Object?>>`: `{'id': item['id'], 'page': const
   .literal(1)}`.

## References

- `references/actions.md`: every `Do`, chaining, errors, policies, named
  actions, events.
- `references/services.md`: HTTP with `Do.get`/`post`/`put`/`patch`/
  `delete`, results, errors, the service in the app.
- `references/navigation.md`: push and pop with results, routes of the
  app, dialogs, snack bars and pickers.
