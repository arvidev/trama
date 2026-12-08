---
title: Flutter e trama juntos
description: Abra telas do trama a partir do Flutter e páginas Flutter a partir do trama, coloque uma dentro da outra e compartilhe estado entre elas.
---

# Flutter e trama juntos

Um base_app mistura telas do trama e páginas Flutter livremente. Tudo
nesta página roda dentro do app, sob o `TramaScope` de
[Integrando](../integrate.md#6-tramascope-above-the-app); de onde vêm as
telas é [outro assunto](../delivery/where-screens-come-from.md).

Para ver um app pronto que mistura os dois mundos, olhe
[`examples/counter_four_ways`](https://github.com/arvidev/trama/tree/main/examples/counter_four_ways).

## Abrir o trama a partir do Flutter {#open-trama-from-flutter}

| Você quer | API |
|---|---|
| uma tela dentro de uma página (uma aba, uma seção) | `TramaScreen('shop/home', params: {...})` |
| um documento que você já tem | `TramaScreen.document(doc)` ou `TramaScreen.json(json)` |
| uma tela como rota, aguardando seu `pop` | `await openTramaScreen(context, 'shop/size_picker', params: {...})` |
| uma tela por nome de rota (deep links) | `MaterialApp(onGenerateRoute: trama.onGenerateRoute)` |
| uma tela em um diálogo ou sheet | `showTramaGeneralDialog`, `showTramaDialog`, `showTramaModalBottomSheet` |

```dart
final size = await openTramaScreen(
  context,
  'shop/size_picker',
  params: {'sku': 'p1'},
);
```

Cada uma completa com o valor que a tela passa para `Do.pop(value)`, ou
com `null` quando o usuário volta.

## Abrir o Flutter a partir do trama {#open-flutter-from-trama}

Uma tela abre uma rota do app com `Do.pushNamed('/profile',
arguments: ..., into: result)`. O app monta essa rota com, em ordem:

1. `TramaFlutter(onRoute: (settings) => ...)`: a rota inteira, ou `null`;
2. `TramaFlutter(pages: {'/profile': (context, arguments) => ProfilePage()})`:
   uma página, envolvida pelo `pageRoute`;
3. `Navigator.pushNamed`: as rotas do seu `MaterialApp`, para os nomes
   que `TramaFlutter(allowNamedRoute: ...)` permite (todos, quando ele não
   é passado; veja [Rotas nomeadas](../reference/flutter-app.md#named-routes)).

A página responde com `Navigator.pop(context, value)`; o valor chega no
`into:` da tela.

## trama dentro de uma página Flutter {#trama-inside-flutter}

Uma `TramaScreen` é um widget: coloque-a em qualquer lugar. Para falar
com ela, pegue seu controller com `onController`:

```dart
TramaScreen(
  'shop/catalog',
  onController: (controller) => setState(() => catalog = controller),
)
```

| Da página | Chega na tela como |
|---|---|
| `controller.dispatch('refresh', data)` | a entrada `'refresh'` do seu getter `on`, com `event` = data |
| `controller.setEnv('user', {...})` | os nós que leem `env.user` são reconstruídos |
| `controller.write('filters.q', 'mug')` | os nós que leem `filters.q` são reconstruídos |
| `controller.read('cart.total')`, `controller.watch('cart.total')` | o valor atual, ou um `ValueListenable` |
| `controller.run('reload', args: {...})` | uma ação nomeada; devolve seu valor |
| `controller.events`, `TramaScreen(onEvent:)` | o `Do.emit(...)` da tela |

## Flutter dentro de uma tela do trama {#flutter-inside-trama}

A tela marca um lugar com `HostSlot`, com um filho para quando a página
não der nada:

```dart
const HostSlot(name: 'promo', child: Text('No offers today'))
```

A página o preenche pelo nome:

```dart
TramaScreen('cart/summary', hostSlots: {'promo': const PromoCarousel()})
```

Para um widget que qualquer tela pode usar, escreva um componente com um
[contrato](../reference/contracts.md).

## Estado compartilhado {#shared-state}

As telas listam em `shared` as chaves de estado que aceitam de fora:

```dart
final class CartSummaryScreen extends Screen {
  CartSummaryScreen() : super('cart/summary');

  late final cart = state<Map<String, Object?>>('cart', {
    'items': [],
    'total': 0,
  });

  @override
  List<StateRef<Object?>> get shared => [cart];

  @override
  Widget build() => Text('Total: ${cart['total']}');
}
```

A página coloca um `TramaSharedState` acima delas:

```dart
final checkout = TramaSharedState();

TramaSharedScope(
  state: checkout,
  child: Column(
    children: [
      const TramaScreen('cart/summary'),
      ValueListenableBuilder(
        valueListenable: checkout.watch('cart.total'),
        builder: (context, total, _) => Text('Total: $total'),
      ),
      const Expanded(child: TramaScreen('cart/items')),
    ],
  ),
)
```

Uma escrita em um fragmento reconstrói os nós que leem o mesmo caminho em
todos os fragmentos. Sem o scope, as chaves são locais, então cada
fragmento funciona sozinho e nos testes.

Para compartilhar o estado com todas as rotas do app, coloque o scope em
`MaterialApp.builder`, acima do navigator:
`builder: (context, navigator) => TramaSharedScope(state: counter, child: navigator!)`.
[`examples/counter_four_ways`](https://github.com/arvidev/trama/tree/main/examples/counter_four_ways)
faz isso: as telas listam `count` em `shared` por meio de um mixin, e as
páginas Flutter leem o mesmo `TramaSharedState` com um `ListenableBuilder`.

## Seu próprio navigator {#your-own-navigator}

Cada `TramaScreen` navega, por padrão, com o `Navigator` da sua rota.
Para rotear pelo `go_router` ou outro roteador, dê ao trama um
`TramaNavigator` (`push` e `pop` são obrigatórios):
`TramaFlutter(navigator: (context) => AppNavigator(context))`, ou por
namespace com `navigators:`. Toda navegação também passa pelos
`NavigationMiddleware`s do registry.
