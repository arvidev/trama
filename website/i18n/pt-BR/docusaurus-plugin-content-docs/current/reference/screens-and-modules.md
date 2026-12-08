---
title: Telas e módulos
description: Uma tela é uma classe que estende Screen; um TramaModule lista as telas de um namespace. Ids, opções, ciclo de vida e o que a exportação verifica.
---

# Telas e módulos

Uma **tela** é uma classe que estende `Screen`. Um **módulo** é uma classe
que estende `TramaModule` e lista as telas de um namespace. Ambos são
Dart puro e importam `package:trama/widgets.dart`.

## Uma tela {#a-screen}

```dart
import 'package:trama/widgets.dart';

final class OrderScreen extends Screen {
  OrderScreen() : super('shop/order');

  late final orderId = param<String>('orderId');
  late final loading = state('loading', false);

  @override
  List<ParamRef<Object?>> get params => [orderId];

  @override
  Action get onInit => loading.set(const .literal(true));

  @override
  Widget build() => Text(
    when(loading, const .literal('Loading'), .literal('Order $orderId'))
        .asText,
  );
}
```

- **O id** vai para o `super`: `<namespace>/<name>`, com letras
  minúsculas, dígitos, `_` e `-`. O nome pode ter `/`
  (`shop/cart/summary`). Um id inválido lança `AuthorException` no
  construtor.
- **`build()`** devolve o widget raiz. Ele roda uma vez, na exportação,
  para montar o documento. Não roda no dispositivo.
- **Handles** (estados, params, ações nomeadas, feeds, funções do
  documento) são campos `late final`. Cada um é criado uma vez, na
  primeira leitura, então podem se referir uns aos outros em qualquer
  ordem. Nenhum campo pode se chamar `id`, porque esconderia o id da tela.

## As opções de uma tela {#screen-options}

Toda opção é um getter com um padrão vazio. Sobrescreva só o que a tela
precisa.

| Getter | Tipo | O que é |
|---|---|---|
| `params` | `List<ParamRef<Object?>>` | os parâmetros que a tela recebe; veja [Estado e expressões](./state-and-expressions.md#params) |
| `extraState` | `List<StateRef<Object?>>` | estados a manter mesmo que nenhum nó os leia (um rascunho que só o app escreve) |
| `shared` | `List<StateRef<Object?>>` | estados que uma página Flutter pode compartilhar entre telas; veja [Estado compartilhado](../integrate.md#shared-state) |
| `onInit` | `Action?` | roda uma vez, depois do primeiro frame |
| `on` | `Map<String, Action>` | handlers por nome: `dispose`, e os eventos que o app envia com `controller.dispatch(name, data)` |
| `canPop` | `Value<bool>?` | se o usuário pode sair; veja [Proteção de saída](./navigation.md#exit-guard) |
| `onPopRequest` | `Action?` | roda quando o usuário tenta sair e `canPop` é falso |
| `build()` | `Widget` | o widget raiz (obrigatório) |

Os estados que `build()` ou uma ação leem entram no documento por conta
própria. `extraState` serve só para estados que nada lê.

```dart
@override
Map<String, Action> get on => {
  'refresh': Do.run(load).policy(.restart),
  'dispose': Do.emit('order.closed'),
};
```

## Um módulo {#a-module}

```dart
import 'package:shop_contracts/contracts.dart';
import 'package:trama/widgets.dart';

import 'cart/cart_screen.dart';
import 'home_screen.dart';
import 'order_screen.dart';

final class ShopModule extends TramaModule {
  @override
  String get namespace => 'shop';

  @override
  TramaCatalog get catalog => shopCatalog;

  @override
  List<Screen> get screens => [HomeScreen(), CartScreen(), OrderScreen()];
}
```

| Getter | Padrão | O que é |
|---|---|---|
| `namespace` | (obrigatório) | o primeiro segmento de todo id, e a pasta da exportação: letras minúsculas, dígitos e `_`, começando por uma letra |
| `catalog` | vazio | os [contratos](./contracts.md) do app que as telas podem usar, mesclados com os componentes embutidos |
| `validators` | nenhum | `TramaValidator`s extras que rodam em cada tela depois da validação do protocolo |
| `screens` | (obrigatório) | uma nova instância de cada classe de tela |

O módulo precisa de um construtor público sem argumentos: a exportação o
chama.

## Onde ficam os arquivos {#where-files-live}

Não há convenção de pastas. `trama export` (e `trama dev`,
`trama check`, `trama mcp`) varre todo o `lib/` do pacote atrás de
classes não abstratas que estendem `TramaModule` e `Screen`. Agrupe as
telas por funcionalidade se quiser:

```text
lib/
  shop_module.dart
  home_screen.dart
  order_screen.dart
  cart/cart_screen.dart
  cart/cart_state.dart      helpers shared by cart screens
```

Um arquivo sem classe `Screen` não é exportado, então os helpers podem
ficar em qualquer lugar.

## O que a exportação verifica {#what-the-export-checks}

| Código | Quando |
|---|---|
| `unlisted-screen` | uma classe `Screen` não abstrata que nenhum módulo lista. Adicione-a a `screens`, ou torne-a `abstract` se for uma classe base |
| `namespace` | um id que não começa com `<namespace>/`, ou um namespace inválido |
| `duplicate-id` | duas telas com o mesmo id |
| `duplicate-namespace` | dois módulos com o mesmo namespace |
| `no-screens` | um módulo sem telas |
| `dsl` | o DSL recusou algo ao montar a tela (veja abaixo) |

Um pacote pode ter vários módulos. Cada um é exportado para a sua própria
pasta: `<out>/<namespace>/manifest.json` e `<out>/<namespace>/files/`.

O DSL lança uma `AuthorException` ao montar uma tela, entre outros casos,
por: `==` em uma expressão, um `push` cujos params não batem com a tela de
destino, uma leitura de local fora dos passos que a preencheram, uma
expressão em uma prop de configuração, um param ou estado compartilhado
listado duas vezes, `init` em `on` e em `onInit`. `trama export` e
`trama dev` mostram o erro com o arquivo da tela.

## O documento de uma tela {#the-document-of-a-screen}

`OrderScreen().toJson()` monta o documento sem exportar. É o JSON que o
app recebe:

```dart
final json = OrderScreen().toJson();
final document = TramaDocument.parse(json); // runs in a test, see Testing
```

As chaves desse JSON estão descritas em [Protocolo](./protocol.md). O app
também pode mostrar um documento assim diretamente, sem arquivo:
`TramaScreen.document(document)`. Veja
[Integração em um app existente](../integrate.md#open-trama-from-flutter).
