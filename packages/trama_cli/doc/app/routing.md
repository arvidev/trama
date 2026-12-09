---
title: Routes and routers
description: Register trama screens in the navigation your app already has (Navigator, named routes, go_router, flutter_modular or another router), pass parameters, get results back, and let screens open the pages of the app.
---

# Routes and routers

In [Add trama to an existing app](../integrate.md) you showed a screen
and pushed it once. This page puts trama screens in the navigation your
app already has. **At the end** you can open any screen from your router
with parameters, get a value back, and let a screen open a page of your
app.

Everything here needs the `TramaScope` above the app
([step 7](../integrate.md#7-tramascope-above-the-app)). It also goes above
`MaterialApp.router`.

## A screen is a widget {#a-screen-is-a-widget}

There is no special route type to learn. A trama screen is a widget, so
any router that shows widgets shows trama screens. You use three pieces:

| Piece | What it is | Use it for |
|---|---|---|
| `TramaPage('shop/home')` | a widget with one whole screen | **what a route of your router returns** |
| `openTramaScreen(context, 'shop/home')` | pushes the screen on the `Navigator` now and returns a `Future` with its result | a button that opens a screen, with no route to declare |
| `TramaScreen('shop/home')` | the same widget, made to sit inside a page with other widgets | a tab, a section ([Flutter and trama on the same page](./flutter-and-trama.md)) |

Pick your router:

| Your app navigates with | Go to |
|---|---|
| `Navigator.push`, `routes:` or `onGenerateRoute` | [Navigator](#navigator) |
| `go_router` | [go_router](#go-router) |
| `flutter_modular` | [flutter_modular](#flutter-modular) |
| `auto_route`, Beamer, your own | [Other routers](#other-routers) |

## Parameters and results {#params-and-results}

The same two rules hold in every router.

**Parameters** are a map. The screen declares what it accepts, and the
opener passes the values:

```dart
// the screen
final class ProductScreen extends Screen {
  ProductScreen() : super('shop/product');

  late final productId = param<int>('id');

  @override
  List<ParamRef<Object?>> get params => [productId];

  @override
  Widget build() => Column(
    children: [
      Text('Product $productId'),
      FilledButton(
        onPressed: Do.pop(const .literal({'quantity': 2})),
        child: const Text('Buy'),
      ),
    ],
  );
}
```

```dart
// the app
const TramaPage('shop/product', params: {'id': 7})
```

The values are JSON (numbers, texts, booleans, lists, maps) and trama
checks them against what the screen declared. A path or query parameter
of a URL is a text: convert it (`int.parse`) when the screen declared a
number.

**The result** is what the screen passes to `Do.pop(value)`. It completes
the `Future` of whoever opened the route, in the API of your router, and
is `null` when the user just goes back.

## Navigator {#navigator}

### Push a screen {#navigator-push}

```dart
final result = await openTramaScreen(
  context,
  'shop/product',
  params: {'id': 7},
);
```

`openTramaScreen` is `Navigator.of(context).push` with the route of the
screen. To push it yourself (another navigator, `pushReplacement`), take
the route:

```dart
Navigator.of(context).pushReplacement(
  TramaPage.route('shop/home', trama: TramaScope.of(context)),
);
```

Both build the route with the `pageRoute` of `buildTrama()`
([the page around a screen](#the-page-around-a-screen)).

### In the `routes` table {#navigator-routes}

```dart
MaterialApp(
  routes: {
    '/': (context) => const HomePage(),
    '/shop': (context) => const Scaffold(body: TramaPage('shop/home')),
  },
)
```

`Navigator.pushNamed(context, '/shop')` now opens the trama screen, and
nobody who calls it knows that page is not Flutter.

### By screen id, with `onGenerateRoute` {#navigator-on-generate-route}

To open **any** screen by name without declaring each one, hand the route
names that are screen ids to trama:

```dart
MaterialApp(
  routes: {'/': (context) => const HomePage()},
  onGenerateRoute: trama.onGenerateRoute,
)
```

```dart
final result = await Navigator.pushNamed(
  context,
  'shop/product',        // a screen id
  arguments: {'id': 7},  // its params
);
```

`trama.onGenerateRoute` answers a name that is a screen id
(`<namespace>/<name>`) and returns `null` for any other, so it combines
with your own:

```dart
onGenerateRoute: (settings) =>
    trama.onGenerateRoute(settings) ?? myRoutes(settings),
```

## go_router {#go-router}

Put the scope above `MaterialApp.router` and return `TramaPage` from the
builder of a route:

```dart
final router = GoRouter(
  routes: [
    GoRoute(path: '/', builder: (context, state) => const HomePage()),
    GoRoute(
      path: '/shop',
      builder: (context, state) =>
          const Scaffold(body: TramaPage('shop/home')),
    ),
    GoRoute(
      path: '/product/:id',
      builder: (context, state) => Scaffold(
        body: TramaPage(
          'shop/product',
          params: {'id': int.parse(state.pathParameters['id']!)},
        ),
      ),
    ),
  ],
);

runApp(
  TramaScope(
    trama: buildTrama(),
    child: MaterialApp.router(routerConfig: router),
  ),
);
```

`context.go('/shop')` and `context.push('/product/7')` work as for any
route. The result of the screen comes back through `push`:

```dart
final result = await context.push<Object?>('/product/7');
// {quantity: 2} after Do.pop, null when the user goes back
```

### One route for every screen {#go-router-one-route}

When screens are added often, declare one route that opens a screen by
its id instead of one route per screen:

```dart
GoRoute(
  path: '/s/:namespace/:name',
  builder: (context, state) => Scaffold(
    body: TramaPage(
      '${state.pathParameters['namespace']}/${state.pathParameters['name']}',
      params: switch (state.extra) {
        final Map<String, Object?> params => params,
        _ => state.uri.queryParameters,
      },
    ),
  ),
),
```

```dart
context.push('/s/shop/product', extra: {'id': 7});
```

A new screen published tomorrow opens at `/s/<its id>` with no new build
of the app. Parameters that come from the query string are texts; declare
them as `param<String>` in screens you open by URL.

## flutter_modular {#flutter-modular}

The child of a route returns `TramaPage`. With flutter_modular 7:

```dart
final appModule = createModule(register: (c) {
  c
    ..route('/', child: (context, state) => const HomePage())
    ..route(
      '/shop',
      child: (context, state) => const Scaffold(body: TramaPage('shop/home')),
    )
    ..route(
      '/product/:id',
      child: (context, state) => Scaffold(
        body: TramaPage(
          'shop/product',
          params: {'id': int.parse(state.params['id']!)},
        ),
      ),
    );
});

void main() => runApp(
  ModularApp(
    module: appModule,
    child: TramaScope(trama: buildTrama(), child: const AppRoot()),
  ),
);

class AppRoot extends StatelessWidget {
  const AppRoot({super.key});

  @override
  Widget build(BuildContext context) =>
      MaterialApp.router(routerConfig: ModularApp.routerConfigOf(context));
}
```

```dart
final result = await context.pushNamed<Object?>('/product/7');
```

With flutter_modular 6, the same inside a `Module`:

```dart
class AppModule extends Module {
  @override
  void routes(RouteManager r) {
    r.child('/', child: (context) => const HomePage());
    r.child(
      '/shop',
      child: (context) => const Scaffold(body: TramaPage('shop/home')),
    );
    r.child(
      '/product/:id',
      child: (context) => Scaffold(
        body: TramaPage(
          'shop/product',
          params: {'id': int.parse(r.args.params['id'] as String)},
        ),
      ),
    );
  }
}

void main() => runApp(
  ModularApp(
    module: AppModule(),
    child: TramaScope(
      trama: buildTrama(),
      child: MaterialApp.router(routerConfig: Modular.routerConfig),
    ),
  ),
);
```

```dart
final result = await Modular.to.pushNamed<Object?>('/product/7');
```

A feature module needs nothing from trama to own a route to a screen: it
returns `TramaPage` with the id, and the `TramaScope` of the app does the
rest.

## Other routers {#other-routers}

The rule is the same in every router: **the page of a route is a widget,
and that widget is `TramaPage`**. A router that needs a class per page
(`auto_route`) gets a small one:

```dart
@RoutePage()
class ShopHomePage extends StatelessWidget {
  const ShopHomePage({super.key});

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: TramaPage('shop/home'));
}
```

A router that builds `Page` objects wraps it like any other widget:
`MaterialPage(child: Scaffold(body: TramaPage('shop/home')))`.

## When a screen navigates {#when-a-screen-navigates}

So far the app opened screens. A screen also navigates, with the same
names as the `Navigator`.

### To another screen {#screen-to-screen}

```dart
FilledButton(
  onPressed: Do.push(ProductScreen(), params: {'id': item['id']}),
  child: const Text('Open'),
)
```

This works in every router with no setup: trama pushes a `TramaPage` on
the `Navigator` of the screen that asked, inside the `pageRoute` of
`buildTrama()`.

### To a page of the app {#screen-to-app-page}

```dart
final saved = local<String?>('saved');

FilledButton(
  onPressed: Do.pushNamed(
    '/profile',
    arguments: const .literal({'tab': 2}),
    into: saved,
  ),
  child: const Text('Profile'),
)
```

The Flutter page answers with `Navigator.pop(context, value)`, and the
value lands in `saved`. The app decides what `'/profile'` opens. trama
asks, in this order:

| Order | Where | Fits |
|---|---|---|
| 1 | `TramaFlutter(onRoute: (settings) => ...)`: you return the whole `Route`, or `null` | a route with its own transition or arguments |
| 2 | `TramaFlutter(pages: {'/profile': (context, arguments) => const ProfilePage()})` | the simplest: a name and a widget. Works in every router |
| 3 | `Navigator.pushNamed`: the `routes:` and `onGenerateRoute` of your `MaterialApp` | an app that already has named routes: nothing to add |

Step 3 exists only in an app that gives named routes to `MaterialApp`.
With `go_router`, flutter_modular 7 or any app built on
`MaterialApp.router`, the `Navigator` has no named routes and the step
fails with "Navigator.onGenerateRoute was null". Use `pages:`, or send
the navigation through your router, as below.

When screens come from a server you do not fully control, say which
names step 3 may open: `allowNamedRoute: const {'/help', '/profile'}.contains`
([Named routes](../reference/flutter-app.md#named-routes)).

### Through your router {#your-own-navigator}

To make a `Do.pushNamed('/profile')` of a screen become
`router.push('/profile')`, so the redirects, guards and observers of your
router see it, give trama a `TramaNavigator`. Only `push` and `pop` are
required; keep the rest with the `FlutterNavigator` of trama.

For `go_router`:

```dart
/// Sends what the screens push through go_router.
final class GoRouterNavigator extends TramaNavigator {
  GoRouterNavigator(this.context) : _flutter = FlutterNavigator(context);

  final BuildContext context;
  final FlutterNavigator _flutter;

  @override
  Future<Object?> push(
    NavigationTarget target, {
    ActionContext context = ActionContext.none,
  }) => switch (target) {
    // Do.pushNamed('/profile', arguments: ...)
    RouteTarget(:final name, :final arguments) =>
      GoRouter.of(this.context).push<Object?>(name, extra: arguments),
    // Do.push(ProductScreen(), params: ...), through the route /s/:namespace/:name
    ScreenTarget(:final id, :final params) =>
      GoRouter.of(this.context).push<Object?>('/s/${id.value}', extra: params),
    NodeTarget() => _flutter.push(target, context: context),
  };

  @override
  void pop([Object? result, ActionContext context = ActionContext.none]) =>
      _flutter.pop(result, context);

  @override
  Future<Object?> present(
    Presentation presentation, {
    ActionContext context = ActionContext.none,
  }) => _flutter.present(presentation, context: context);
}
```

```dart
TramaFlutter(
  registry: registry,
  navigator: GoRouterNavigator.new,
  // ...
)
```

Leave the `ScreenTarget` case out (send it to `_flutter.push` with the
last case) when only the pages of the app should go through the router.

For flutter_modular 7, the same class with one line changed:

```dart
RouteTarget(:final name, :final arguments) =>
  this.context.pushNamed<Object?>(name, arguments: arguments),
```

(flutter_modular 6: `Modular.to.pushNamed<Object?>(name, arguments: arguments)`.)

`navigators: {'checkout': CheckoutNavigator.new}` gives a navigator to
the screens of one namespace only, and `TramaScreen(navigator: ...)` to
one screen.

`present` is what opens dialogs and sheets: a navigator that does not
pass it on fails every `Do.showDialog` of the screens.

## The page around a screen {#the-page-around-a-screen}

`TramaPage` draws the screen and nothing else: no `Scaffold`, no app bar.
There are three places to put them. Use one per screen, or you get two
app bars.

| Where | When |
|---|---|
| In the screen itself: `Scaffold(appBar: AppBar(title: ...), body: ...)` in its `build()` | the title and the actions of the bar should change without a store release |
| In your route: `Scaffold(body: TramaPage(...))` | routes you declare in your router, as in the examples above |
| In `pageRoute` of `buildTrama()` | the routes trama builds itself: `openTramaScreen`, `trama.onGenerateRoute`, `Do.push` from a screen and the `pages:` |

`pageRoute` also sets the transition of those routes
(`MaterialPageRoute`, `CupertinoPageRoute`); without it they appear with
no transition.

## Deep links {#deep-links}

A deep link is a route name that arrives from outside. With the route
[`/s/:namespace/:name`](#go-router-one-route) of go_router, or
[`trama.onGenerateRoute`](#navigator-on-generate-route) and a link whose
path is the screen id, a link opens a screen with no code per screen.

The link is external input. Its parameters are checked against what the
screen declares, and a screen id that does not exist shows the
`errorBuilder` of the app. If only some screens may be opened from
outside, check the id in the route before you return the `TramaPage`.

## Dialogs and sheets {#dialogs-and-sheets}

Flutter code opens a trama screen in a dialog or a sheet the same way a
screen does it, and gets the same result:

```dart
import 'package:trama_components/material.dart';

final confirmed = await showTramaDialog(
  context,
  'orders/confirm_cancel',
  params: {'orderId': order.id},
);
```

`showTramaModalBottomSheet` and `showTramaGeneralDialog` are the others.
A `Do.pop(value)` inside the screen closes the dialog with the value.
From a screen: [Dialogs](../reference/navigation.md#dialogs-child-screen-or-route).

## Guards and analytics {#guards-and-analytics}

Every navigation a screen asks for goes through the
`NavigationMiddleware`s of the registry before it reaches the navigator.
One middleware can block a route, send a signed-out user to the login or
log every screen that opens:

```dart
registry.navigationMiddleware(NavigationMiddleware.of((request, next) {
  if (request case Push(:final target)) analytics.screen(target.name);
  return next(request);
}));
```

See [Middlewares and observers](../reference/flutter-app.md#middlewares-and-observers).

## Summary {#summary}

| I want to | Use |
|---|---|
| open a screen from a button | `openTramaScreen(context, id, params: ...)` |
| a route of my router that is a trama screen | `TramaPage(id, params: ...)` as the page of the route |
| open any screen by id | `trama.onGenerateRoute`, or one route `/s/:namespace/:name` |
| the value a screen returned | the `Future` of the push; the screen calls `Do.pop(value)` |
| a screen that opens another screen | `Do.push(OtherScreen())` |
| a screen that opens a page of the app | `Do.pushNamed('/name')` and `pages:` (or `onRoute`, or your named routes) |
| the navigations of screens going through my router | `TramaFlutter(navigator: ...)` |

## Next {#next}

[Flutter and trama on the same page](./flutter-and-trama.md): a trama
part inside a Flutter page, a Flutter widget inside a screen, and state
both sides share.
