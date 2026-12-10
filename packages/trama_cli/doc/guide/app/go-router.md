<!-- Generated from https://trama.arvidev.com/docs/app/go-router/; edit the site. -->

# Navigation with go_router

A trama screen in go_router is a `TramaPage` in a `GoRoute`. The pushes of the screens work with no setup; a navigator of your own sends them through the router.

Screens go in the folder of the screens; app code goes in `lib/` of the app (`app/lib/` with good practices).

```bash
flutter pub add go_router
```

## Routes

The same screens and `buildTrama()` of [Navigation with Navigator](https://trama.arvidev.com/docs/app/navigator/):

`main.dart`:

```dart
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'trama_setup.dart';

final router = GoRouter(
  routes: [
    GoRoute(path: '/', builder: (context, state) => const HomePage()),
    // One route per screen.
    GoRoute(
      path: '/foo',
      builder: (context, state) =>
          const Scaffold(body: SafeArea(child: TramaPage('foo/home'))),
    ),
    // One route for every screen: /s/foo/details?fooId=42
    GoRoute(
      path: '/s/:namespace/:name',
      builder: (context, state) => Scaffold(
        body: SafeArea(
          child: TramaPage(
            '${state.pathParameters['namespace']}/${state.pathParameters['name']}',
            params: switch (state.extra) {
              final Map<String, Object?> params => params,
              _ => state.uri.queryParameters,
            },
          ),
        ),
      ),
    ),
  ],
);

void main() {
  runApp(
    TramaScope(
      trama: buildTrama(),
      child: MaterialApp.router(routerConfig: router),
    ),
  );
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FilledButton(
            onPressed: () => context.push('/foo'),
            child: const Text('Open foo'),
          ),
          TextButton(
            onPressed: () => context.push('/s/foo/details?fooId=7'),
            child: const Text('Open foo 7'),
          ),
        ],
      ),
    ),
  );
}
```

- `/foo` is one route per screen.
- `/s/:namespace/:name` opens any screen by its id, with the parameters in `extra` or in the query: `/s/foo/details?fooId=7` .
- `Do.push` of a screen pushes a `TramaPage` on the `Navigator` , in the `pageRoute` of `buildTrama()` ; `Do.pushNamed` opens the `pages` . Both work here with no more code.

## The pushes of the screens through the router

So that redirects, guards and observers of go_router see what the screens open, give trama a `TramaNavigator`:

`go_router_navigator.dart`:

```dart
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';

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
    RouteTarget(:final name, :final arguments) => GoRouter.of(
      this.context,
    ).push<Object?>(name, extra: arguments),
    // Do.push(FooDetailsScreen(), params: ...), through /s/:namespace/:name
    ScreenTarget(:final id, :final params) => GoRouter.of(
      this.context,
    ).push<Object?>('/s/${id.value}', extra: params),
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
  registry: ...,
  remote: const AssetSource('assets/trama'),
  navigator: GoRouterNavigator.new,
)
```

- `Do.pushNamed('/profile')` becomes `push('/profile')` of go_router: `/profile` must be a `GoRoute` .
- `Do.push(FooDetailsScreen())` becomes `push('/s/foo/details')` , through the route for every screen.
- `present` opens dialogs and sheets: a navigator that does not pass it on breaks every dialog of the screens.
- `navigators: {'foo': ...}` gives a navigator to the screens of one namespace; `TramaScreen(navigator: ...)` , to one screen.

## Next

[Dialogs and sheets](https://trama.arvidev.com/docs/app/dialogs/)

Source: https://trama.arvidev.com/docs/app/go-router/
