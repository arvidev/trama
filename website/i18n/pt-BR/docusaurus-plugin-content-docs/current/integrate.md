---
title: Integrando a um app existente
description: Adicione o trama a um app Flutter que você já tem, passo a passo, e depois misture telas do trama e páginas Flutter nos dois sentidos.
---

# Integrando a um app existente

O `trama create` começa um projeto novo. Para um app que você já tem,
você adiciona alguns arquivos à mão. Esta página os lista em ordem. O
resultado tem a mesma forma de um projeto do `trama create`.

Onde os pacotes ficam depende da sua arquitetura: veja
[App monolítico](./add-to-your-app/monolith.md),
[Monorepo](./add-to-your-app/monorepo.md) e
[Multirepo](./add-to-your-app/multirepo.md).

Os exemplos usam o namespace `shop`. Para ver um app pronto que mistura
os dois mundos, olhe
[`examples/counter_four_ways`](https://github.com/arvidev/trama/tree/main/examples/counter_four_ways).

## O plano {#the-plan}

Você adiciona as três partes de [O que é o trama](./intro.md#how-the-pieces-fit):

| Parte | Dentro do app (um pacote) | Pacotes separados |
|---|---|---|
| contratos | `lib/trama/contracts/contracts.dart` | `contracts/lib/contracts.dart` |
| telas | `lib/trama/screens/` | `screens/lib/` |
| lado do app | `lib/trama/host.dart`, builders e handlers | `app/lib/trama/` |
| arquivos exportados | `assets/trama/shop/` | `app/assets/trama/shop/` |

Comece dentro do app. Mova os contratos e as telas para pacotes próprios
quando outro time ou pipeline precisar exportar as telas.

:::note
Telas e contratos nunca importam Flutter, `dart:ui` ou `dart:io`, nem
dentro do app: o `trama export` os executa na Dart VM. A regra de lint
`screen_imports_flutter` avisa enquanto você digita.
:::

## 1. Dependências {#1-dependencies}

```bash
flutter pub add trama trama_flutter trama_components material_ui
flutter pub add --dev trama_cli trama_lint test
```

Com pacotes separados: os contratos dependem de `trama`; as telas, de
`trama` e dos contratos, com `trama_cli` e `test` como dev dependencies;
o app, de `trama_flutter`, `trama_components`, `material_ui` e dos
contratos. Veja [Pacotes](./packages.md).

Se o app não usa Material, deixe `material_ui` de fora e use
`widgetComponents` com builders do seu design system (veja
[Sem Material](./reference/components.md#without-material)).

## 2. O lint {#2-the-lint}

```yaml
# analysis_options.yaml
include: package:trama_lint/strict.yaml
```

Reinicie o analysis server uma vez. Veja [Lint](./tools/lint.md).

## 3. Os contratos {#3-the-contracts}

Comece pelo que as telas precisam do app. Um catálogo vazio serve.

```dart
// lib/trama/contracts/contracts.dart
import 'package:trama/widgets.dart';

/// Shows a short message; the app does it.
final class ShowToast extends TramaAction {
  ShowToast({required this.message});

  factory ShowToast.fromJson(ArgsReader r) =>
      ShowToast(message: r.requireText('message'));

  final String message;

  @override
  String get name => 'shop.toast';

  @override
  void encode(ArgsWriter w) => w.text('message', message);
}

const shopApi = ServiceSpec('shop.api');

final shopCatalog = TramaCatalog(
  actions: [actionSpecOf(ShowToast.fromJson)],
  services: const [shopApi],
);
```

[Contratos](./reference/contracts.md) explica cada parte e adiciona um
componente.

## 4. Uma tela e seu módulo {#4-a-screen-and-its-module}

```dart
// lib/trama/screens/home.dart
import 'package:shop/trama/contracts/contracts.dart';
import 'package:trama/widgets.dart';

final class HomeScreen extends Screen {
  HomeScreen() : super('shop/home');

  @override
  Widget build() => Column(
    children: [
      const Text('Hello from trama'),
      FilledButton(
        onPressed: ShowToast(message: 'Hi!'),
        child: const Text('Say hi'),
      ),
    ],
  );
}
```

```dart
// lib/trama/screens/shop_module.dart
import 'package:shop/trama/contracts/contracts.dart';
import 'package:trama/widgets.dart';

import 'home.dart';

final class ShopModule extends TramaModule {
  @override
  String get namespace => 'shop';

  @override
  TramaCatalog get catalog => shopCatalog;

  @override
  List<Screen> get screens => [HomeScreen()];
}
```

## 5. A composition root {#5-the-composition-root}

Toda a ligação do trama fica em uma função sem argumentos,
`buildTrama()`, em `lib/trama/host.dart`. O `trama capabilities` a
chama, e seus testes também podem chamá-la.

```dart
// lib/trama/host.dart
import 'package:material_ui/material_ui.dart';
import 'package:shop/trama/contracts/contracts.dart';
import 'package:trama_components/material.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'toast.dart';

TramaFlutter buildTrama({TramaService? api}) => TramaFlutter(
  registry: (TramaWidgets()
        ..use(materialComponents)
        ..handler(ShowToast.fromJson, const ShowToastHandler())
        ..service(shopApi, api ?? const NoBackend()))
      .freeze(),
  remote: TramaDev.sourceOr(const AssetSource('assets/trama')),
  bundled: const AssetSource('assets/trama'),
  pageRoute: (page, settings) => MaterialPageRoute(
    settings: settings,
    builder: (_) => Scaffold(appBar: AppBar(), body: SafeArea(child: page)),
  ),
);

/// `shop.api` until the app has a backend: every request answers 503.
final class NoBackend implements TramaService {
  const NoBackend();

  @override
  Future<TramaResponse> send(TramaRequest request) async =>
      const TramaResponse(503, body: {'message': 'shop.api has no backend'});
}
```

O handler do `ShowToast` está em [Contratos](./reference/contracts.md#4-the-app-renders-them).

### O que o registry aceita {#what-the-registry-takes}

| Registro | Contrato | Implementação | Em uma tela |
|---|---|---|---|
| `node(X.fromJson, builder)` | uma classe `TramaWidget` | um `TramaBuilder<X>` | a classe como widget |
| `handler(Y.fromJson, handler)` | uma classe `TramaAction` | um `TramaActionHandler<Y>` | a classe como passo |
| `function(FunctionDefinition(spec, impl))` | um `FunctionSpec` | uma função Dart | `invoke(spec.name, [...])` |
| `service(spec, service)` | um `ServiceSpec` | um `TramaService` | `Do.get(spec, '/path')` |
| `use(set)` | | `void Function(TramaWidgets)` | um pacote de registros dos itens acima |

Use exatamente um conjunto base: `materialComponents`, `widgetComponents`
ou `coreWidgets` (nenhum componente). Middlewares para analytics,
headers de autenticação, estado persistido e logs também entram aqui;
veja [O app Flutter](./reference/flutter-app.md#middlewares-and-observers).

## 6. `TramaScope` acima do app {#6-tramascope-above-the-app}

```dart
// lib/main.dart
void main() {
  final trama = buildTrama();
  runApp(
    TramaScope(
      trama: trama,
      child: MaterialApp(
        onGenerateRoute: trama.onGenerateRoute, // optional: screens by route name
        home: const HomePage(),
      ),
    ),
  );
}
```

O `TramaFlutter` é imutável e não há global. Construa-o uma vez e
coloque-o acima do `MaterialApp` (ou do `MaterialApp.router`), para que
toda rota o encontre.

## 7. Exporte para os assets {#7-export-into-the-assets}

```bash
trama export --out assets/trama          # one package, at the root
trama export --out ../app/assets/trama   # separate packages, in screens/
```

Declare as duas pastas de cada namespace no `pubspec.yaml` do app:

```yaml
flutter:
  assets:
    - assets/trama/shop/
    - assets/trama/shop/files/
```

O `trama doctor` confere os assets, o `PATH` e o lint.

## 8. Edições ao vivo em debug {#8-live-edits-in-debug}

O `TramaDev.sourceOr(source)` em `buildTrama()` devolve `source` nos
builds de release e profile. Em um build debug executado pelo
`trama dev`, ele lê do servidor de desenvolvimento, então as telas
salvas aparecem no app em execução.

O app acessa o servidor de desenvolvimento por HTTP simples, o que exige
duas linhas que um app existente pode não ter:

- **macOS**, em `macos/Runner/DebugProfile.entitlements`:

  ```xml
  <key>com.apple.security.network.client</key>
  <true/>
  ```

- **Android**, em `android/app/src/debug/AndroidManifest.xml`:

  ```xml
  <manifest xmlns:android="http://schemas.android.com/apk/res/android">
      <application android:usesCleartextTraffic="true"/>
  </manifest>
  ```

Como um emulador ou um celular alcança o computador está na
[referência da CLI](./tools/cli.md#trama-dev).

## 9. Gere o build com `--no-tree-shake-icons` {#9-build-with-no-tree-shake-icons}

As telas enviam ícones como code points, então todo `flutter build` do
app precisa de `--no-tree-shake-icons`. Um build web sem a flag não
falha: os ícones das telas aparecem como caixas vazias. Veja
[Gerando o build do app](./reference/flutter-app.md#building-the-app).

## De onde vêm as telas {#where-screens-come-from}

O `TramaFlutter` lê arquivos por caminho (`shop/manifest.json`,
`shop/files/home.<hash>.json`) por meio de três fontes:

- **`remote`**: onde a exportação é publicada (uma CDN, um servidor);
- **`bundled`**: a cópia nos assets do app, aberta quando o remote falha
  ou não tem uma versão que este app consiga abrir;
- **`cache`**: manifests e arquivos mantidos entre execuções.

No Android, iOS e desktop, o `package:trama_core/io.dart` tem adaptadores
prontos:

```dart
import 'dart:io';

import 'package:trama_core/io.dart';

TramaFlutter buildTrama(Directory cacheDir, List<int> cacheKey) => TramaFlutter(
  registry: (TramaWidgets()..use(materialComponents)).freeze(),
  remote: TramaDev.sourceOr(
    HttpTramaSource(Uri.parse('https://cdn.example.com/trama/')),
  ),
  bundled: const AssetSource('assets/trama'),
  // A chave vem do keystore da plataforma: veja
  // reference/flutter-app.md#encrypted-cache.
  cache: StorageCache(
    FileStorage(Directory('${cacheDir.path}/trama')),
    key: cacheKey,
  ),
);
```

Na web, escreva um `TramaSource` sobre o `package:http`. A ordem de
carregamento e a checagem do hash estão em
[O app Flutter](./reference/flutter-app.md#loading-cache-and-fallback).

## `env` que muda {#env-that-changes}

`env` é o que toda tela lê como `env.<key>`. O que o app sabe na
inicialização vai em `TramaFlutter(env: {...})`. O que vem depois (o
usuário após um login, uma flag) vai em um `ValueListenable`:

```dart
final session = ValueNotifier<Map<String, Object?>>({'user': null});

TramaFlutter(
  registry: registry,
  env: {'locale': 'en'},
  envListenable: session,
);

// after the sign-in
session.value = {'user': {'name': 'Ada'}};
```

As telas abertas recebem as novas chaves sem carregar de novo, e só os
nós que as leem são reconstruídos.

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
   é passado; veja [Rotas nomeadas](./reference/flutter-app.md#named-routes)).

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
[contrato](./reference/contracts.md).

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

## Checklist {#checklist}

- [ ] `trama`, `trama_flutter`, `trama_components` e `material_ui` no
      app; `trama_cli` e `trama_lint` como dev dependencies.
- [ ] `include: package:trama_lint/strict.yaml`.
- [ ] contratos com um `TramaCatalog`.
- [ ] uma classe de tela e um `TramaModule` que a lista.
- [ ] `buildTrama()` em `lib/trama/host.dart`, registrando todos os
      contratos.
- [ ] `TramaScope` acima do `MaterialApp`.
- [ ] a exportação em `assets/trama/<namespace>/`, com as duas pastas nos
      assets.
- [ ] o entitlement do macOS e o manifest de debug do Android.
- [ ] `trama doctor` passa; `trama dev` mostra a tela.
- [ ] `flutter build` com `--no-tree-shake-icons`.
