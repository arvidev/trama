---
title: Rotas e roteadores
description: Registre telas do trama na navegação que o seu app já tem (Navigator, rotas nomeadas, go_router, flutter_modular ou outro roteador), passe parâmetros, receba resultados e deixe as telas abrirem as páginas do app.
---

# Rotas e roteadores

Em [Adicione o trama a um app existente](../integrate.md) você mostrou
uma tela e abriu ela uma vez com push. Esta página coloca as telas do
trama na navegação que o seu app já tem. **Ao fim** você consegue abrir
qualquer tela pelo seu roteador com parâmetros, receber um valor de volta
e deixar uma tela abrir uma página do seu app.

Tudo aqui precisa do `TramaScope` acima do app
([passo 7](../integrate.md#7-tramascope-above-the-app)). Ele também fica
acima do `MaterialApp.router`.

## Uma tela é um widget {#a-screen-is-a-widget}

Não existe um tipo especial de rota para aprender. Uma tela do trama é um
widget, então qualquer roteador que mostra widgets mostra telas do trama.
Você usa três peças:

| Peça | O que é | Use para |
|---|---|---|
| `TramaPage('shop/home')` | um widget com uma tela inteira | **o que uma rota do seu roteador devolve** |
| `openTramaScreen(context, 'shop/home')` | empilha a tela no `Navigator` na hora e devolve um `Future` com o resultado | um botão que abre uma tela, sem rota para declarar |
| `TramaScreen('shop/home')` | o mesmo widget, feito para ficar dentro de uma página com outros widgets | uma aba, uma seção ([Flutter e trama na mesma página](./flutter-and-trama.md)) |

Escolha o seu roteador:

| O seu app navega com | Vá para |
|---|---|
| `Navigator.push`, `routes:` ou `onGenerateRoute` | [Navigator](#navigator) |
| `go_router` | [go_router](#go-router) |
| `flutter_modular` | [flutter_modular](#flutter-modular) |
| `auto_route`, Beamer, o seu próprio | [Outros roteadores](#other-routers) |

## Parâmetros e resultados {#params-and-results}

As mesmas duas regras valem em qualquer roteador.

**Parâmetros** são um mapa. A tela declara o que aceita, e quem abre
passa os valores:

```dart
// a tela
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
// o app
const TramaPage('shop/product', params: {'id': 7})
```

Os valores são JSON (números, textos, booleanos, listas, mapas) e o trama
os confere contra o que a tela declarou. Um parâmetro de path ou de query
de uma URL é um texto: converta (`int.parse`) quando a tela declarou um
número.

**O resultado** é o que a tela passa para `Do.pop(valor)`. Ele completa
o `Future` de quem abriu a rota, na API do seu roteador, e é `null`
quando o usuário só volta.

## Navigator {#navigator}

### Abrir uma tela com push {#navigator-push}

```dart
final result = await openTramaScreen(
  context,
  'shop/product',
  params: {'id': 7},
);
```

O `openTramaScreen` é um `Navigator.of(context).push` com a rota da tela.
Para fazer o push você mesmo (outro navigator, `pushReplacement`), pegue
a rota:

```dart
Navigator.of(context).pushReplacement(
  TramaPage.route('shop/home', trama: TramaScope.of(context)),
);
```

Os dois montam a rota com o `pageRoute` do `buildTrama()`
([a página em volta de uma tela](#the-page-around-a-screen)).

### Na tabela `routes` {#navigator-routes}

```dart
MaterialApp(
  routes: {
    '/': (context) => const HomePage(),
    '/shop': (context) => const Scaffold(body: TramaPage('shop/home')),
  },
)
```

`Navigator.pushNamed(context, '/shop')` agora abre a tela do trama, e
quem chama não fica sabendo que aquela página não é Flutter.

### Pelo id da tela, com `onGenerateRoute` {#navigator-on-generate-route}

Para abrir **qualquer** tela pelo nome sem declarar uma por uma, entregue
ao trama os nomes de rota que são ids de tela:

```dart
MaterialApp(
  routes: {'/': (context) => const HomePage()},
  onGenerateRoute: trama.onGenerateRoute,
)
```

```dart
final result = await Navigator.pushNamed(
  context,
  'shop/product',        // um id de tela
  arguments: {'id': 7},  // os params dela
);
```

O `trama.onGenerateRoute` responde um nome que é um id de tela
(`<namespace>/<nome>`) e devolve `null` para qualquer outro, então ele
combina com o seu:

```dart
onGenerateRoute: (settings) =>
    trama.onGenerateRoute(settings) ?? myRoutes(settings),
```

## go_router {#go-router}

Coloque o scope acima do `MaterialApp.router` e devolva um `TramaPage` no
builder de uma rota:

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

`context.go('/shop')` e `context.push('/product/7')` funcionam como em
qualquer rota. O resultado da tela volta pelo `push`:

```dart
final result = await context.push<Object?>('/product/7');
// {quantity: 2} depois do Do.pop, null quando o usuário volta
```

### Uma rota para todas as telas {#go-router-one-route}

Quando telas são criadas com frequência, declare uma rota que abre uma
tela pelo id, em vez de uma rota por tela:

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

Uma tela nova publicada amanhã abre em `/s/<id dela>` sem um novo build
do app. Parâmetros que vêm da query string são textos; declare-os como
`param<String>` nas telas que você abre por URL.

## flutter_modular {#flutter-modular}

O child de uma rota devolve um `TramaPage`. Com o flutter_modular 7:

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

Com o flutter_modular 6, o mesmo dentro de um `Module`:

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

Um módulo de feature não precisa de nada do trama para ter uma rota para
uma tela: ele devolve um `TramaPage` com o id, e o `TramaScope` do app
faz o resto.

## Outros roteadores {#other-routers}

A regra é a mesma em qualquer roteador: **a página de uma rota é um
widget, e esse widget é o `TramaPage`**. Um roteador que precisa de uma
classe por página (`auto_route`) ganha uma classe pequena:

```dart
@RoutePage()
class ShopHomePage extends StatelessWidget {
  const ShopHomePage({super.key});

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: TramaPage('shop/home'));
}
```

Um roteador que monta objetos `Page` embrulha como qualquer outro widget:
`MaterialPage(child: Scaffold(body: TramaPage('shop/home')))`.

## Quando uma tela navega {#when-a-screen-navigates}

Até aqui o app abriu telas. Uma tela também navega, com os mesmos nomes
do `Navigator`.

### Para outra tela {#screen-to-screen}

```dart
FilledButton(
  onPressed: Do.push(ProductScreen(), params: {'id': item['id']}),
  child: const Text('Open'),
)
```

Isso funciona em qualquer roteador, sem configurar nada: o trama empilha
um `TramaPage` no `Navigator` da tela que pediu, dentro do `pageRoute` do
`buildTrama()`.

### Para uma página do app {#screen-to-app-page}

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

A página Flutter responde com `Navigator.pop(context, valor)`, e o valor
cai em `saved`. Quem decide o que `'/profile'` abre é o app. O trama
pergunta, nesta ordem:

| Ordem | Onde | Serve para |
|---|---|---|
| 1 | `TramaFlutter(onRoute: (settings) => ...)`: você devolve a `Route` inteira, ou `null` | uma rota com transição ou argumentos próprios |
| 2 | `TramaFlutter(pages: {'/profile': (context, arguments) => const ProfilePage()})` | o mais simples: um nome e um widget. Funciona em qualquer roteador |
| 3 | `Navigator.pushNamed`: o `routes:` e o `onGenerateRoute` do seu `MaterialApp` | um app que já tem rotas nomeadas: nada a adicionar |

O passo 3 só existe em um app que dá rotas nomeadas ao `MaterialApp`. Com
`go_router`, flutter_modular 7 ou qualquer app feito com
`MaterialApp.router`, o `Navigator` não tem rotas nomeadas e o passo
falha com "Navigator.onGenerateRoute was null". Use o `pages:`, ou mande
a navegação pelo seu roteador, como abaixo.

Quando as telas vêm de um servidor que você não controla por inteiro,
diga quais nomes o passo 3 pode abrir:
`allowNamedRoute: const {'/help', '/profile'}.contains`
([Rotas nomeadas](../reference/flutter-app.md#named-routes)).

### Pelo seu roteador {#your-own-navigator}

Para um `Do.pushNamed('/profile')` de uma tela virar
`router.push('/profile')`, de modo que os redirects, guards e observers
do seu roteador enxerguem a navegação, dê ao trama um `TramaNavigator`.
Só `push` e `pop` são obrigatórios; deixe o resto com o
`FlutterNavigator` do trama.

Para o `go_router`:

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
    // Do.push(ProductScreen(), params: ...), pela rota /s/:namespace/:name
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

Tire o caso `ScreenTarget` (mande-o para o `_flutter.push`, junto com o
último caso) quando só as páginas do app devem passar pelo roteador.

Para o flutter_modular 7, a mesma classe com uma linha diferente:

```dart
RouteTarget(:final name, :final arguments) =>
  this.context.pushNamed<Object?>(name, arguments: arguments),
```

(flutter_modular 6: `Modular.to.pushNamed<Object?>(name, arguments: arguments)`.)

`navigators: {'checkout': CheckoutNavigator.new}` dá um navigator só para
as telas de um namespace, e `TramaScreen(navigator: ...)` para uma tela
só.

O `present` é o que abre diálogos e sheets: um navigator que não o
repassa faz todo `Do.showDialog` das telas falhar.

## A página em volta de uma tela {#the-page-around-a-screen}

O `TramaPage` desenha a tela e mais nada: sem `Scaffold`, sem app bar. Há
três lugares para colocá-los. Use um por tela, senão aparecem duas app
bars.

| Onde | Quando |
|---|---|
| Na própria tela: `Scaffold(appBar: AppBar(title: ...), body: ...)` no `build()` dela | o título e as ações da barra devem mudar sem release nas lojas |
| Na sua rota: `Scaffold(body: TramaPage(...))` | rotas que você declara no seu roteador, como nos exemplos acima |
| No `pageRoute` do `buildTrama()` | as rotas que o próprio trama monta: `openTramaScreen`, `trama.onGenerateRoute`, o `Do.push` de uma tela e o `pages:` |

O `pageRoute` também define a transição dessas rotas
(`MaterialPageRoute`, `CupertinoPageRoute`); sem ele, elas aparecem sem
transição.

## Deep links {#deep-links}

Um deep link é um nome de rota que chega de fora. Com a rota
[`/s/:namespace/:name`](#go-router-one-route) do go_router, ou com o
[`trama.onGenerateRoute`](#navigator-on-generate-route) e um link cujo
path é o id da tela, um link abre uma tela sem código por tela.

O link é entrada externa. Os parâmetros dele são conferidos contra o que
a tela declara, e um id de tela que não existe mostra o `errorBuilder` do
app. Se só algumas telas podem ser abertas de fora, confira o id na rota
antes de devolver o `TramaPage`.

## Diálogos e sheets {#dialogs-and-sheets}

O código Flutter abre uma tela do trama em um diálogo ou sheet do mesmo
jeito que uma tela faz, e recebe o mesmo resultado:

```dart
import 'package:trama_components/material.dart';

final confirmed = await showTramaDialog(
  context,
  'orders/confirm_cancel',
  params: {'orderId': order.id},
);
```

`showTramaModalBottomSheet` e `showTramaGeneralDialog` são os outros. Um
`Do.pop(valor)` dentro da tela fecha o diálogo com o valor. A partir de
uma tela: [Diálogos](../reference/navigation.md#dialogs-child-screen-or-route).

## Guards e analytics {#guards-and-analytics}

Toda navegação que uma tela pede passa pelos `NavigationMiddleware`s do
registry antes de chegar ao navigator. Um middleware pode bloquear uma
rota, mandar um usuário deslogado para o login ou registrar cada tela que
abre:

```dart
registry.navigationMiddleware(NavigationMiddleware.of((request, next) {
  if (request case Push(:final target)) analytics.screen(target.name);
  return next(request);
}));
```

Veja [Middlewares e observers](../reference/flutter-app.md#middlewares-and-observers).

## Resumo {#summary}

| Eu quero | Use |
|---|---|
| abrir uma tela por um botão | `openTramaScreen(context, id, params: ...)` |
| uma rota do meu roteador que é uma tela do trama | `TramaPage(id, params: ...)` como a página da rota |
| abrir qualquer tela pelo id | `trama.onGenerateRoute`, ou uma rota `/s/:namespace/:name` |
| o valor que uma tela devolveu | o `Future` do push; a tela chama `Do.pop(valor)` |
| uma tela que abre outra tela | `Do.push(OtherScreen())` |
| uma tela que abre uma página do app | `Do.pushNamed('/nome')` e `pages:` (ou `onRoute`, ou as suas rotas nomeadas) |
| as navegações das telas passando pelo meu roteador | `TramaFlutter(navigator: ...)` |

## Próximo passo {#next}

[Flutter e trama na mesma página](./flutter-and-trama.md): uma parte do
trama dentro de uma página Flutter, um widget Flutter dentro de uma tela,
e estado que os dois lados compartilham.
