---
title: Lint
description: O plugin de analyzer trama_lint, cada regra com um exemplo ruim e um bom, os presets, a supressão e os assists.
---

# Referência do lint

`trama_lint` é um plugin de analyzer (`analysis_server_plugin`) com regras
de lint, quick fixes e assists para telas escritas com a DSL. Seus
diagnósticos aparecem na IDE, no `dart analyze` e no `flutter analyze`, sem
nenhum processo extra. Ele pega, enquanto você digita, o que de outro modo
só falharia quando a tela fosse exportada ou aberta: `==` numa expressão,
um `ForEach` sem key, uma classe de tela que nenhum módulo lista, um nome
de componente sem namespace.

## Habilitar {#enable-it}

Adicione-o às `dev_dependencies` e inclua um preset no
`analysis_options.yaml` da raiz do projeto (ou do pub workspace):

```yaml
# pubspec.yaml
dev_dependencies:
  trama_lint: ^0.0.6
```

```yaml
# analysis_options.yaml
include: package:trama_lint/strict.yaml
```

Depois reinicie o analysis server (no VS Code, "Dart: Restart Analysis
Server"); ele só lê os plugins quando inicia. Os plugins exigem Dart 3.10 ou
mais novo.

| Preset | Severidades |
|---|---|
| `recommended.yaml` | cada regra com a sua própria severidade (abaixo) |
| `strict.yaml` | o mesmo, com as regras `info` elevadas a avisos, então `dart analyze --fatal-warnings` falha nelas |

Notas sobre a configuração:

- Só os arquivos `analysis_options.yaml` que incluem um preset rodam o
  plugin. Um `analysis_options.yaml` aninhado (de um pacote num workspace)
  substitui o de cima, então ele também inclui o preset.
- Uma entrada `trama_lint:` em `plugins:` substitui a do preset, com suas
  severidades. Para mudar uma severidade, copie a entrada do preset e edite
  seus `diagnostics:`:

  ```yaml
  plugins:
    trama_lint:
      version: ^0.0.6
      diagnostics:
        input_action_without_debounce: error
        screen_id_mismatch: false
  ```

- Para carregar o plugin de uma pasta local (um fork, um monorepo), mantenha
  o preset e adicione um override:

  ```yaml
  include: package:trama_lint/strict.yaml

  plugins:
    dependency_overrides:
      trama_lint:
        path: ../trama_lint
  ```

## Suprimir um diagnóstico {#suppress-a-diagnostic}

O nome do plugin vem antes do código:

```dart
// ignore: trama_lint/missing_foreach_key
ForEach(tags, (tag) => Chip(label: Text('$tag'))),
```

```dart
// ignore_for_file: trama_lint/unhandled_request_error
```

## Regras {#rules}

| Código | Severidade | Quick fix |
|---|---|---|
| [`avoid_expr_equality`](#avoid_expr_equality) | erro | usar `.eq()` / `.neq()` |
| [`avoid_expr_null_comparison`](#avoid_expr_null_comparison) | erro | usar `.isNull` / `.isNotNull` |
| [`unhandled_request_error`](#unhandled_request_error) | aviso | adicionar `.onError(...)` |
| [`unused_state`](#unused_state) | aviso | remover o estado |
| [`unused_param`](#unused_param) | aviso | remover o parâmetro e sua entrada em `params` |
| [`missing_foreach_key`](#missing_foreach_key) | aviso | adicionar `key: (item) => item['id']` |
| [`duplicate_node_key`](#duplicate_node_key) | erro | |
| [`app_name_needs_namespace`](#app_name_needs_namespace) | erro | adicionar o namespace |
| [`screen_imports_flutter`](#screen_imports_flutter) | erro | remover o import |
| [`app_imports_sdui`](#app_imports_sdui) | erro | |
| [`screen_not_exported`](#screen_not_exported) | aviso | |
| [`screen_id_mismatch`](#screen_id_mismatch) | aviso | mudar o namespace do id |
| [`dsl_import_needs_prefix`](#dsl_import_needs_prefix) | aviso | importar a DSL `as dsl` |
| [`input_action_without_debounce`](#input_action_without_debounce) | info (aviso no `strict`) | adicionar `.debounce(...)` |
| [`result_after_on_error`](#result_after_on_error) | info (aviso no `strict`) | envolver em `Do.when(x.isNotNull, ...)` |

### `avoid_expr_equality` {#avoid_expr_equality}

`==` e `!=` numa `Expr` comparam os objetos Dart enquanto a tela é gerada (e
lançam erro), em vez dos valores no dispositivo. Comparar com `null` é a
próxima regra.

```dart
Visibility(visible: count == 0, child: empty); // bad
Visibility(visible: count.eq(const .literal(0)), child: empty); // good
```

### `avoid_expr_null_comparison` {#avoid_expr_null_comparison}

`== null` e `!= null` numa `Expr` nunca chegam ao `==` da DSL: o Dart
compara com `null` por identidade. O resultado é uma constante fixada
enquanto a tela é gerada (`false` para `==`, `true` para `!=`), e a
exportação a aceita. Uma `Expr?` anulável comparada com `null` é uma
checagem de null comum do Dart e não é reportada.

```dart
Visibility(visible: failure != null, child: message); // bad: always shown
Visibility(visible: failure.isNotNull, child: message); // good
```

### `unhandled_request_error` {#unhandled_request_error}

Uma requisição (`Do.get`, `Do.post`, `Do.put`, `Do.patch`, `Do.delete`,
`Do.fetch`, `fetch`) sem `onError` interrompe a sequência quando falha. O
`onError` vale para o último passo antes dele, então em
`Do.get(...).then(b).onError(h)` ele trata `b`, não a requisição; em
`Do.all`, `Do.parallel`, `Do.unawaited`, `Do.when` e `If` ele trata o
grupo inteiro. As requisições no
`load:` de um `feed` são tratadas pelo feed. Uma requisição devolvida por
uma função auxiliar ou guardada numa variável é seguida até onde o mesmo
arquivo a usa (`on: {'refresh': reload()}` aponta a requisição dentro de
`reload`); uma usada só por outros arquivos fica a cargo deles.

```dart
onPressed: Do.post(api, '/orders', body: draft), // bad
onPressed: Do.post(api, '/orders', body: draft)
    .onError((e) => Do.set(failure, e.message)), // good
```

### `unused_state` {#unused_state}

Um campo `late final` de estado de uma classe de tela (ou um `state(...)`
público de nível superior de um arquivo que declara uma classe de tela) que
a biblioteca nunca lê nem grava. Liste-o no getter `extraState` para
mantê-lo no documento mesmo assim: isso conta como uso. Estados privados e
locais são reportados pelo analyzer (`unused_element`,
`unused_local_variable`).

```dart
final class HomeScreen extends Screen {
  HomeScreen() : super('shop/home');

  late final draft = state('draft', ''); // bad: never used

  @override
  List<StateRef<Object?>> get extraState => [draft]; // good

  @override
  Widget build() => const Text('Home');
}
```

### `unused_param` {#unused_param}

Um `param(...)` que só é listado no getter `params`: quem abre a tela
ainda precisa passá-lo. Conferido nos campos `late final` das classes de
tela, e nos params locais, privados ou públicos de nível superior de um
arquivo que declara uma classe de tela.

```dart
final class ProductScreen extends Screen {
  ProductScreen() : super('shop/product');

  late final productId = param<String>('id');

  @override
  List<ParamRef<Object?>> get params => [productId];

  @override
  Widget build() => const Text('Product'); // bad
  // Widget build() => Text('Product $productId'); // good
}
```

### `missing_foreach_key` {#missing_foreach_key}

Sem `key:`, os itens de um `ForEach` perdem o estado (foco, scroll,
animação) quando a lista muda.

```dart
ForEach(tasks, (task) => TaskRow(task)); // bad
ForEach(tasks, (task) => TaskRow(task), key: (task) => task['id']); // good
```

### `duplicate_node_key` {#duplicate_node_key}

Dois `key: Key('x')` com o mesmo valor num mesmo build (o método
`build()` de uma classe `Screen` ou de um `StatelessWidget`, ou uma árvore
de widgets): o documento teria dois nós com o mesmo `id`.

```dart
Column(children: [
  Text('a', key: const Key('title')),
  Text('b', key: const Key('title')), // bad
]);
```

### `app_name_needs_namespace` {#app_name_needs_namespace}

Nomes sem ponto pertencem ao trama; os componentes e as ações de um app
(o `type` de uma classe `TramaWidget`, o `name` de uma classe
`TramaAction`) e suas funções (`FunctionSpec`) se chamam
`namespace.name`, senão o registry os recusa. A regra lê o literal que o
getter `type` ou `name` devolve. O fix usa o namespace das outras classes,
specs e telas do arquivo.

```dart
@override
String get type => 'badge'; // bad, in a TramaWidget
@override
String get type => 'shop.badge'; // good
const money = FunctionSpec('shop.money', minArgs: 1, maxArgs: 1); // good
```

### `screen_imports_flutter` {#screen_imports_flutter}

Uma tela ou um módulo (uma biblioteca de `lib/`, em qualquer pasta, que
declara uma classe que estende `Screen` ou `TramaModule`) ou um contrato
(uma biblioteca de `lib/` que declara uma classe de componente ou de ação,
que estende `TramaWidget` ou `TramaAction`, ou um `FunctionSpec` ou
`ServiceSpec` de nível de cima) importando
`package:flutter/...`, `dart:ui` ou `dart:io`: `trama export` os executa na
Dart VM, sem Flutter.

```dart
// lib/home/home_screen.dart, which declares a class extending Screen
import 'package:flutter/material.dart'; // bad
import 'package:trama/widgets.dart'; // good
```

### `app_imports_sdui` {#app_imports_sdui}

Uma biblioteca de `lib/` de um pacote Flutter (um base_app, um
micro_module ou um micro_app: seu `pubspec.yaml` depende do SDK do
Flutter) que importa uma biblioteca de outro pacote que exporta uma classe
que estende `Screen`, `TramaModule` ou `TramaScreens`: um base_sdui ou um
micro_sdui. O app lê as telas como arquivos exportados e nunca leva o
código delas ([Arquitetura](../architecture.md#rules)). Abra as telas pelo
id, com os ids guardados nos contratos. O `lib/main_dev.dart`, que o
[`trama link`](./cli.md#trama-link) escreve fora do git para debug,
ignora a regra.

```dart
// app/lib/home_page.dart
import 'package:wallet_sdui/wallet_sdui.dart'; // bad: a micro_sdui
import 'package:shop_contracts/contracts.dart'; // good: walletEntry
```

### `screen_not_exported` {#screen_not_exported}

Uma classe não abstrata que estende `Screen` e que nenhum `TramaModule` do
pacote lista no seu `screens`: `trama export` e `trama check` falham com
`unlisted-screen` até que um módulo a liste. Os módulos são lidos em
qualquer lugar de `lib/`, como a exportação os encontra. Classes abstratas
(bases de outras telas) ficam de fora, assim como um pacote sem módulos (um
app que monta telas no dispositivo). Corrija adicionando `Name()` ao
`screens` de um módulo, ou tornando a classe `abstract`.

```dart
// lib/cart/cart_screen.dart
final class CartScreen extends Screen {
  CartScreen() : super('shop/cart');

  @override
  Widget build() => const Text('Cart');
}

// lib/shop_module.dart
final class ShopModule extends TramaModule {
  @override
  String get namespace => 'shop';

  @override
  List<Screen> get screens => [HomeScreen()]; // bad: CartScreen is missing
  // List<Screen> get screens => [HomeScreen(), CartScreen()]; // good
}
```

### `screen_id_mismatch` {#screen_id_mismatch}

O id que uma classe de tela passa ao `super(...)` começa com o namespace
de um módulo do pacote (o `namespace` das classes de `lib/` que estendem
`TramaModule`, em qualquer pasta); a exportação reporta qualquer outro id
como `namespace`. O caminho do arquivo não importa. O quick fix muda o
namespace do id.

```dart
// the package has one module, with the namespace "shop"
final class CartSummaryScreen extends Screen {
  CartSummaryScreen() : super('promo/cart/summary'); // bad
  // CartSummaryScreen() : super('shop/cart/summary'); // good

  @override
  Widget build() => const Text('Summary');
}
```

### `dsl_import_needs_prefix` {#dsl_import_needs_prefix}

O Flutter e a DSL compartilham `Text`, `Column`, `Key` e os outros nomes de
widget, então um arquivo de um app híbrido que importa os dois sem prefixo
fica com nomes ambíguos. O fix adiciona `as dsl` e prefixa os nomes que o
arquivo já usa da DSL.

```dart
import 'package:flutter/material.dart';
import 'package:trama/widgets.dart'; // bad
import 'package:trama/widgets.dart' as dsl; // good
```

### `input_action_without_debounce` {#input_action_without_debounce}

Um `onChanged:` cuja ação faz uma requisição (direto ou por uma
`NamedAction` da mesma biblioteca) a executa a cada tecla digitada.

```dart
TextField(bind: query, onChanged: Do.run(search)); // bad
TextField(
  bind: query,
  onChanged: Do.run(search)
      .debounce(const Duration(milliseconds: 300), policy: .restart),
); // good
```

### `result_after_on_error` {#result_after_on_error}

Quando uma requisição falha e seu `onError` trata a falha, a sequência
segue com o `into:` (ou `.into(...)`, ou o `result:` de `fetch`) da
requisição valendo `null`. Um `then` depois do `onError` que o lê precisa de
uma guarda: um `Do.when`, `If` ou `when` cuja condição o lê, ou
`.orElse(...)` sobre o que ele lê. O `onError` vale para o último passo
antes dele, como em `unhandled_request_error`; um handler que lê ou grava o
local, e um passo que o preenche de novo, encerram a checagem.

```dart
Do.get(api, '/orders', into: response)
    .onError((e) => Do.set(failure, e.message))
    .then(Do.set(orders, response.body)); // bad
Do.get(api, '/orders', into: response)
    .onError((e) => Do.set(failure, e.message))
    .then(Do.when(response.isNotNull,
        then: Do.set(orders, response.body))); // good
```

## Assists {#assists}

Os assists "Wrap with widget" do Dart só conhecem os widgets do Flutter; os
widgets da DSL têm os seus. Ponha o cursor no nome de um widget da DSL (ou
selecione-o inteiro) e abra as code actions:

- **Wrap with Visibility, Column, Row, Padding, Center or
  GestureDetector**: `Visibility(visible: const .literal(true), ...)`,
  `Padding(padding: EdgeInsets.all(8), ...)` e
  `GestureDetector(onTap: Do.nothing, ...)` deixam o placeholder
  selecionado. O widget precisa ser um que o arquivo enxerga (com o prefixo
  do seu import); `GestureDetector` não é oferecido num contexto constante.
- **Wrap with ForEach**: para um item de uma lista de widgets, fora de um
  contexto constante; a lista sobre a qual repetir é escolhida entre as
  listas da DSL que o arquivo declara (e os parâmetros em volta), e a key é
  `(item) => item['id']`.
- **Remove this node, keeping its child**: quando um único argumento contém
  widgets (`child:`, ou um `children:` com um item).
- **Extract to a NamedAction**: com o cursor em `Do` ou num método dele,
  move a cadeia (com seus `then`, `onError`, `whenComplete` e `into`) para
  uma `NamedAction<void>` de nível de cima e a chama com `Do.run(...)`. Não
  é oferecido quando a cadeia lê uma variável local, um parâmetro (como o
  item de um `ForEach`), um membro da classe, ou um local da sequência que
  ela mesma não preenche, nem quando tem um `Do.returns`.
