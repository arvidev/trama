---
title: Flutter e trama na mesma página
description: Coloque uma tela do trama dentro de uma página Flutter e converse com ela, coloque um widget Flutter dentro de uma tela do trama, compartilhe estado entre os dois e dê a todas as telas dados do app.
---

# Flutter e trama na mesma página

[Rotas e roteadores](./routing.md) navegou entre páginas inteiras: uma
página Flutter abre uma tela do trama, uma tela abre uma página Flutter.
Esta página mistura os dois **dentro de uma mesma página**. **Ao fim**
você consegue colocar uma parte do trama em uma página Flutter, um widget
Flutter em uma tela do trama, e fazer os dois lerem o mesmo estado.

Cada seção funciona sozinha; leia a que você precisa.

| Eu quero | Seção |
|---|---|
| que uma parte da minha página Flutter seja uma tela do trama | [trama dentro de uma página Flutter](#trama-inside-flutter) |
| que o meu código Flutter leia ou mude essa parte | [Converse com a tela](#talk-to-the-screen) |
| um widget Flutter no meio de uma tela do trama | [Flutter dentro de uma tela do trama](#flutter-inside-trama) |
| que uma página Flutter e telas do trama mostrem o mesmo dado | [Estado compartilhado](#shared-state) |
| que toda tela conheça o usuário, o idioma, uma flag | [Dados do app: `env`](#env) |

Um app pronto que faz tudo isso:
[`examples/counter_four_ways`](https://github.com/arvidev/trama/tree/main/examples/counter_four_ways).

## trama dentro de uma página Flutter {#trama-inside-flutter}

O `TramaScreen` é um widget. Coloque-o onde cabe um widget: uma aba, um
card, uma seção de uma lista.

```dart
Scaffold(
  appBar: AppBar(title: const Text('Cart')),
  body: Column(
    children: [
      const Expanded(child: TramaScreen('cart/items')),
      const CheckoutBar(), // um widget Flutter
    ],
  ),
)
```

Ele carrega a tela pelo id, mostra o `placeholder` do app enquanto
carrega e aceita `params:` como uma página inteira.

Um `Do.pop` dentro dele fecha a rota da página que o contém. Para receber
um valor de volta de uma tela, abra-a como uma página própria
([Rotas e roteadores](./routing.md#params-and-results)).

## Converse com a tela {#talk-to-the-screen}

Pegue o controller da tela com `onController`:

```dart
TramaScreen(
  'shop/catalog',
  onController: (controller) => setState(() => catalog = controller),
)
```

| A partir da página | O que acontece na tela |
|---|---|
| `controller.write('filters.q', 'mug')` | os nós que leem `filters.q` são reconstruídos |
| `controller.read('cart.total')` | devolve o valor atual |
| `controller.watch('cart.total')` | um `ValueListenable` do valor, para um `ValueListenableBuilder` |
| `controller.dispatch('refresh', data)` | executa a entrada `'refresh'` do getter `on` da tela, com `event` = data |
| `controller.run('reload', args: {...})` | executa uma ação nomeada da tela e devolve o valor dela |
| `controller.setEnv('user', {...})` | os nós que leem `env.user` são reconstruídos |

O outro sentido, da tela para a página, é um evento: a tela executa
`Do.emit('added', data)` e a página escuta com `TramaScreen(onEvent: ...)`
ou `controller.events`.

## Flutter dentro de uma tela do trama {#flutter-inside-trama}

A tela marca um lugar com `HostSlot`, com um filho para quando a página
não entrega nada:

```dart
// a tela
const HostSlot(name: 'promo', child: Text('No offers today'))
```

A página preenche pelo nome:

```dart
// a página
TramaScreen('cart/summary', hostSlots: {'promo': const PromoCarousel()})
```

Use um slot para um widget que pertence a **uma página**. Para um widget
que qualquer tela pode usar em qualquer lugar, escreva um componente com
um [contrato](../reference/contracts.md): aí as próprias telas o
posicionam, sem slot.

## Estado compartilhado {#shared-state}

Por padrão, o estado de uma tela é só dela. Para uma página Flutter e uma
ou mais telas lerem e escreverem os mesmos valores, faça duas coisas.

**1. A tela lista as chaves de estado que aceita de fora:**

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

**2. A página coloca um `TramaSharedState` acima delas:**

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

Uma escrita em uma tela reconstrói os nós que leem o mesmo caminho em
todas as telas abaixo do scope, e os widgets Flutter que o observam. Sem
o scope as chaves são locais, então cada tela continua funcionando
sozinha e em testes.

Para compartilhar o estado com todas as rotas do app, coloque o scope no
`MaterialApp.builder`, acima do navigator:

```dart
MaterialApp(
  builder: (context, navigator) =>
      TramaSharedScope(state: checkout, child: navigator!),
)
```

## Dados do app: `env` {#env}

O `env` é um dado somente leitura que **toda** tela lê como
`env.<chave>`: o usuário, o idioma, feature flags. O que o app sabe ao
iniciar vai em `TramaFlutter(env: {...})`. O que chega depois (o usuário
após o login, uma flag) vai em um `ValueListenable`:

```dart
final session = ValueNotifier<Map<String, Object?>>({'user': null});

TramaFlutter(
  registry: registry,
  env: {'locale': 'en'},
  envListenable: session,
);

// depois do login
session.value = {'user': {'name': 'Ada'}};
```

As telas abertas recebem as chaves novas sem carregar de novo, e só os
nós que as leem são reconstruídos. Uma tela recebe mais chaves com
`TramaScreen('shop/home', env: {'tab': 'offers'})`.

Como uma tela lê: [env](../reference/state-and-expressions.md#env).

## Qual eu uso? {#which-one}

| O dado ou o widget | Use |
|---|---|
| pertence a uma tela | o estado da tela |
| é passado uma vez, quando a tela abre | `params` |
| é o mesmo para o app inteiro e as telas só leem | `env` |
| é lido e escrito pelo Flutter e pelas telas | estado compartilhado |
| é um widget Flutter que uma página fornece | `HostSlot` |
| é um widget Flutter que qualquer tela pode usar | um componente com contrato |

## Próximo passo {#next}

[Edições ao vivo](./live-edits.md): veja cada tela salva no app rodando,
com `trama link` ou `trama dev`.
