---
title: Integrar a um app existente
description: Adicione o trama a um app Flutter que você já tem, na mão, passo a passo.
---

# Integrar a um app Flutter existente

O `trama create` começa um projeto novo. Para um app que você já tem, não
existe comando: você adiciona alguns arquivos na mão. Esta página lista
todos eles, em ordem, para que uma pessoa (ou um assistente de IA) possa
seguir passo a passo. O resultado é a mesma estrutura que o `trama create`
escreve.

## O plano {#the-plan}

Você adiciona três papéis ao app (veja [Pacotes](./packages.md)):

| Papel | Pacote único (dentro do app) | Pacotes separados |
|---|---|---|
| contratos | `lib/trama/contracts/contracts.dart` e `widgets.dart` | `contracts/lib/contracts.dart` e `widgets.dart` |
| telas | `lib/trama/screens/*.dart` e `lib/trama/catalog.dart` | `screens/lib/screens/*.dart` e `screens/lib/catalog.dart` |
| app | `lib/trama/host.dart` (+ builders e handlers em `lib/trama/`) | `app/lib/trama/host.dart` (o app existente) |
| telas exportadas | `assets/trama/<namespace>/` | `app/assets/trama/<namespace>/` |

Comece com o pacote único: tudo fica no seu app. Mova os contratos e as
telas para pacotes próprios quando outro pipeline ou outro time precisar
exportar as telas. Os passos abaixo mostram os dois; o namespace dos
exemplos é `shop`.

:::note
As telas e os contratos nunca importam o Flutter, `dart:ui` nem `dart:io`,
mesmo quando ficam dentro do app: o `trama export` os roda na Dart VM. A
regra de lint `screen_imports_flutter` pega isso enquanto você digita.
:::

## 1. Dependências {#1-dependencies}

Pacote único (o `pubspec.yaml` do seu app):

```bash
flutter pub add trama trama_flutter trama_components material_ui
flutter pub add --dev trama_cli trama_lint test
```

```yaml
dependencies:
  material_ui: ^1.11.1
  trama: ^0.0.1
  trama_components: ^0.0.1
  trama_flutter: ^0.0.1

dev_dependencies:
  test: ^1.25.0
  trama_cli: ^0.0.1
  trama_lint: ^0.0.1
```

Pacotes separados: o app recebe `trama_flutter`, `trama_components`,
`material_ui` e o pacote de contratos (`trama_cli` como dev dependency,
para o `trama capabilities`); os contratos recebem `trama`; as telas
recebem `trama` e os contratos, com `trama_cli` e `test` como dev
dependencies. Com um pub workspace na raiz, coloque `trama_cli` e
`trama_lint` também nas `dev_dependencies` da raiz, para o `trama dev` e o
lint.

```yaml
# contracts/pubspec.yaml
name: shop_contracts
environment:
  sdk: ^3.14.0
dependencies:
  trama: ^0.0.1
```

```yaml
# screens/pubspec.yaml
name: shop_screens
environment:
  sdk: ^3.14.0
dependencies:
  shop_contracts:
    path: ../contracts
  trama: ^0.0.1
dev_dependencies:
  test: ^1.25.0
  trama_cli: ^0.0.1
```

Se o seu app não usa Material, deixe o `material_ui` de fora e use o
`widgetComponents` de `package:trama_components/widgets.dart` com builders
do seu design system (veja [Componentes](./guides/components.md#without-material)).

## 2. Ligue o lint {#2-turn-on-the-lint}

```yaml
# analysis_options.yaml, na raiz do projeto
include: package:trama_lint/strict.yaml
```

Um `analysis_options.yaml` aninhado substitui o de cima, então cada pacote
de um workspace inclui o arquivo da raiz
(`include: ../analysis_options.yaml`). Reinicie o analysis server uma vez.
Detalhes em [Lint](./reference/lint.md).

## 3. Os contratos {#3-the-contracts}

O que as telas podem usar do app além dos componentes do trama. Comece com
o que você precisa; um catálogo vazio é válido.

```dart
// lib/trama/contracts/contracts.dart  (or contracts/lib/contracts.dart)
import 'package:trama/trama.dart';

const shopBadge = ComponentSpec(
  'shop.badge',
  props: {'label': Prop(PropType.string, required: true)},
);

const showToast = ActionSpec(
  'shop.toast',
  args: {'message': Prop(PropType.string, required: true)},
);

const shopApi = ServiceSpec('shop.api');

final shopCatalog = TramaCatalog(
  components: const [shopBadge],
  actions: const [showToast],
  services: const [shopApi],
);
```

```dart
// lib/trama/contracts/widgets.dart  (or contracts/lib/widgets.dart)
import 'package:trama/widgets.dart';

import 'contracts.dart';

export 'contracts.dart';

final class ShopBadge extends StatelessWidget {
  const ShopBadge({super.key, required this.label});

  final Object label;

  @override
  Widget build(BuildContext context) =>
      Node(shopBadge, key: key, props: {'label': label});
}

Action toast(Object message) => Do.call(showToast, {'message': message});
```

Os nomes do app carregam um namespace (`shop.badge`); nomes sem ponto
pertencem ao trama.

## 4. O catálogo e a primeira tela {#4-the-catalog-and-the-first-screen}

A exportação confere as telas contra o `basicCatalog` mesclado com o
`catalog` do pacote de telas:

```dart
// lib/trama/catalog.dart  (or screens/lib/catalog.dart)
import 'package:shop/trama/contracts/contracts.dart';
// separate packages: import 'package:shop_contracts/contracts.dart';

final catalog = shopCatalog;
```

```dart
// lib/trama/screens/home.dart  (or screens/lib/screens/home.dart)
import 'package:shop/trama/contracts/widgets.dart';
import 'package:trama/widgets.dart';

final screen = Screen(
  id: 'shop/home',
  build: () => Column(children: [
    const Text('Hello from trama'),
    const ShopBadge(label: 'New'),
    FilledButton(onPressed: toast('Hi!'), child: const Text('Say hi')),
  ]),
);
```

Cada arquivo da pasta de telas declara um `final screen` de nível
superior; arquivos cujo nome começa com `_` são helpers. O id é
`<namespace>/<caminho do arquivo sem .dart>`. Mais em
[Criar uma tela](./by-hand/screen.md).

## 5. A raiz de composição: `lib/trama/host.dart` {#5-the-composition-root-libtramahostdart}

Toda a ligação do trama no app vive numa função sem argumentos, a
`buildTrama()`, em `lib/trama/host.dart`. O `trama capabilities` a chama
para escrever o que uma build do app abre, e os seus testes a chamam para
montar a configuração real.

```dart
// lib/trama/host.dart
import 'package:material_ui/material_ui.dart';
import 'package:shop/trama/contracts/contracts.dart';
import 'package:trama_components/material.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'badge.dart';
import 'toast.dart';

TramaFlutter buildTrama({TramaService? api}) => TramaFlutter(
  registry: (TramaWidgets()
        ..use(materialComponents)
        ..component(const ComponentDefinition(shopBadge, badge))
        ..action(const ActionDefinition(showToast, toast))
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

O builder do componente e o handler da ação:

```dart
// lib/trama/badge.dart
import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';

Widget badge(TramaContext c) => Chip(label: Text(c.string('label') ?? ''));
```

```dart
// lib/trama/toast.dart
import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';

Object? toast(ActionCall call) {
  final context = call.buildContext;
  if (context != null && context.mounted) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(call.string('message') ?? '')));
  }
  return null;
}
```

### O que o registry aceita {#what-the-registry-takes}

O `TramaWidgets` lista tudo o que uma tela pode usar. Cada entrada une um
contrato (compartilhado com as telas) a uma implementação (só no app):

| Registro | Contrato | Implementação | Usado numa tela como |
|---|---|---|---|
| `component(ComponentDefinition(spec, builder))` | `ComponentSpec` | `Widget Function(TramaContext)` | um widget da DSL, um nó `{"type": "shop.badge"}` |
| `action(ActionDefinition(spec, handler))` | `ActionSpec` | `FutureOr<Object?> Function(ActionCall)` | `Do.call(spec, {...})`, um passo `{"do": "shop.toast"}` |
| `function(FunctionDefinition(spec, impl))` | `FunctionSpec` | `Object? Function(List<Object?>)` | uma expressão `shop.money(price)` |
| `service(spec, service)` | `ServiceSpec` | `TramaService` | `Do.get(shopApi, '/path')` |
| `use(module)` | | `void Function(TramaWidgets)` | um pacote dos itens acima |

Use exatamente um módulo base: `materialComponents` (todos os componentes em
Material, as ações Material e os ícones), `widgetComponents` (sem Material)
ou `coreWidgets` (nenhum componente). Middlewares de analytics, headers de
autenticação, estado persistido e logs também são registrados aqui; veja
[O app Flutter](./guides/flutter-app.md#middlewares-and-observers).

### `env` que muda: o usuário que entrou {#env-that-changes}

O `env` é o que toda tela lê como `env.<chave>`. O que o app sabe ao
abrir vai em `TramaFlutter(env: {...})`; o que chega depois (o usuário de
um login, uma feature flag buscada em tempo de execução) vai num
`ValueListenable` passado em `envListenable`:

```dart
final session = ValueNotifier<Map<String, Object?>>({'user': null});

TramaFlutter buildTrama() => TramaFlutter(
  registry: registry,
  env: {'locale': 'en'},
  envListenable: session,
  ...
);

// depois do login, numa ação do app ou numa página nativa:
session.value = {'user': {'name': 'Ada', 'address': '12 Elm Street'}};
```

- `trama.env` é o `env` do construtor com o valor de `envListenable`
  por cima.
- Toda `TramaScreen` aberta (e portanto `TramaPage`, as telas em diálogos
  e sheets e as partes `defer`) recebe as chaves que mudaram sem carregar
  de novo, e só os nós que as leem se reconstroem, como com um estado.
- Uma tela aberta por outra tela (`Do.push`, `pushReplacement`, um
  diálogo ou um sheet com `screen:`) começa com o `env` da tela que a
  abriu: `TramaScreen('shop/home', env: {'tab': 'offers'})` passa
  `env.tab` ao produto que ela empilha. As chaves da raiz que mudarem
  depois continuam chegando. Uma tela aberta pelo Flutter
  (`openTramaScreen`, `TramaPage.route`) começa com o `env` da raiz (passe
  `env:` ao `TramaPage.route` para mais).
- Uma chave que a própria tela define (`TramaScreen(env:)`, herdada ou
  `controller.setEnv`) mantém o valor quando a raiz muda.

## 6. Coloque o `TramaScope` acima do app {#6-put-tramascope-above-the-app}

```dart
// lib/main.dart
import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'trama/host.dart';

void main() {
  final trama = buildTrama();
  runApp(TramaScope(
    trama: trama,
    child: MaterialApp(
      onGenerateRoute: trama.onGenerateRoute, // optional: screens by route name
      home: const HomePage(),
    ),
  ));
}
```

O `TramaFlutter` é imutável e não existe global: construa uma vez e coloque
acima do `MaterialApp` (ou do `MaterialApp.router`) para que toda rota o
encontre com `TramaScope.of(context)`.

## 7. Exporte para os assets {#7-export-into-the-assets}

```bash
# single package, at the root of the app
trama export --out assets/trama

# separate packages, in screens/
trama export --out ../app/assets/trama
```

Liste as duas pastas de cada namespace no `pubspec.yaml` do app:

```yaml
flutter:
  assets:
    - assets/trama/shop/
    - assets/trama/shop/files/
```

O `trama doctor` confere se toda pasta exportada em `assets/` está
declarada, se o Flutter e o `~/.pub-cache/bin` estão no `PATH` e se o
plugin de lint está ligado.

## De onde vêm as telas {#where-screens-come-from}

O `TramaFlutter` lê arquivos por caminho (`shop/manifest.json`,
`shop/files/home.<hash>.json`) por meio de `TramaSource`s:

- **`remote`**: onde a saída da exportação é publicada (um CDN, um blob
  storage). O núcleo do trama não tem cliente HTTP, então o app entrega uma
  source a ele.
- **`bundled`**: uma cópia que vai junto com o app, normalmente
  `AssetSource('assets/trama')`. Ela abre quando o lado remoto falha, não
  tem a tela ou não tem uma versão que este app consiga abrir.
- **`cache`**: guarda manifestos e arquivos entre execuções, normalmente
  `StorageCache(storage)`. Os arquivos de exportações antigas são apagados
  sozinhos quando chega um manifesto novo (`pruneCache: false` desliga).

No Android, iOS e desktop, o `package:trama_core/io.dart` tem adaptadores
prontos: `HttpTramaSource` (com `If-None-Match` e `304`) e `FileStorage`:

```dart
import 'dart:io';

import 'package:trama_core/io.dart';

TramaFlutter buildTrama(Directory cacheDir) => TramaFlutter(
  registry: (TramaWidgets()..use(materialComponents)).freeze(),
  remote: TramaDev.sourceOr(
    HttpTramaSource(Uri.parse('https://cdn.example.com/trama/')),
  ),
  bundled: const AssetSource('assets/trama'),
  cache: StorageCache(FileStorage(Directory('${cacheDir.path}/trama'))),
);
```

Na web, escreva um `TramaSource` sobre o `package:http` (ou qualquer
cliente):

```dart
final class CdnSource implements TramaSource {
  CdnSource(this.client, this.base);

  final http.Client client;
  final Uri base; // must end with "/"

  @override
  Future<SourceResponse> read(SourceRequest request) async {
    final response = await client.get(
      base.resolve(request.path),
      headers: request.metadata,
    );
    if (response.statusCode == 404) throw SourceNotFound(request.path);
    if (response.statusCode != 200) {
      throw StateError('CDN answered ${response.statusCode}');
    }
    return SourceResponse(response.bodyBytes);
  }
}
```

A ordem completa de carregamento (memória, remote, cache, bundled), a
conferência do SHA-256 e como as versões antigas do app escolhem
candidatos mais velhos estão em
[O app Flutter](./guides/flutter-app.md#loading-cache-and-fallback).

## 8. `TramaDev.sourceOr`: edição ao vivo em debug {#8-tramadevsourceor-live-edits-in-debug}

Envolva a source `remote` no `TramaDev.sourceOr`, como acima. O `trama dev`
roda o app com `--dart-define=TRAMA_DEV_URL=...`:

- em builds de release e profile, e sem `TRAMA_DEV_URL`, ele devolve a
  source que recebeu: nada do `trama dev` fica nessas builds;
- numa build de debug rodada pelo `trama dev`, ele lê do servidor do
  `trama dev` e, da source que recebeu, o que o servidor não serve (outro
  namespace) ou quando não consegue alcançá-lo;
- o app escuta o servidor: quando um save muda telas, as `TramaScreen`s
  abertas (e portanto `TramaPage`, `openTramaScreen`, fragmentos e partes
  `defer`) carregam de novo e mantêm cada chave de estado cujo valor ainda
  cabe na nova versão; um controller que o próprio app construiu não
  recarrega.

O `trama dev` encontra o projeto a partir da pasta em que roda: `app/` e
`screens/` lado a lado, um pacote Flutter com `lib/trama/screens/`, ou um
app Flutter com pacotes de telas (um `pubspec.yaml` e `lib/screens/`) em
pastas próprias.

### Rede em debug no macOS e no Android {#debug-network-on-macos-and-android}

O app em debug alcança o servidor do `trama dev` por HTTP simples:

- **macOS**: adicione a entitlement de cliente em
  `macos/Runner/DebugProfile.entitlements`:

  ```xml
  <key>com.apple.security.network.client</key>
  <true/>
  ```

- **Android 9 e posteriores** bloqueiam HTTP simples. Libere só na build de
  debug, em `android/app/src/debug/AndroidManifest.xml`:

  ```xml
  <manifest xmlns:android="http://schemas.android.com/apk/res/android">
      <application android:usesCleartextTraffic="true"/>
  </manifest>
  ```

O `trama create` escreve as duas; um app existente precisa delas na mão.
Como cada dispositivo alcança o computador (um emulador por `10.0.2.2`, um
celular por `adb reverse` ou pela rede local) está na
[referência da CLI](./reference/cli.md#trama-dev).

## 9. Abra telas trama a partir do Flutter {#9-open-trama-screens-from-flutter}

| Você quer | API |
|---|---|
| uma tela dentro de uma página (uma aba, uma seção, um corpo) | `TramaScreen('shop/home', params: {...})` |
| uma tela construída no app com a DSL | `TramaScreen.document(doc)` ou `TramaScreen.json(json)` |
| uma tela como rota própria, aguardando o seu `pop` | `await openTramaScreen(context, 'shop/size_picker', params: {...})` |
| o mesmo, construindo a rota você mesmo | `Navigator.of(context).push(TramaPage.route(id, trama: TramaScope.of(context)))` |
| uma tela por nome de rota (deep links) | `MaterialApp(onGenerateRoute: trama.onGenerateRoute)` e `Navigator.pushNamed(context, 'shop/order', arguments: {...})` |
| uma tela num diálogo geral | `await showTramaGeneralDialog(context, id, barrierDismissible: true)` |
| uma tela num diálogo ou bottom sheet Material | `showTramaDialog`, `showTramaModalBottomSheet` (`package:trama_components/material.dart`) |
| uma tela com qualquer presenter do registry | `await presentTramaScreen(context, 'cupertinoSheet', id)` |

```dart
final size = await openTramaScreen(context, 'shop/size_picker', params: {'sku': 'p1'});

final address = await showTramaModalBottomSheet(
  context,
  'address/picker',
  params: {'zip': zip},
  isScrollControlled: true,
);
```

O `openTramaScreen` e o `TramaPage.route(trama:)` constroem a rota com o
`TramaFlutter.pageRoute`. As funções `show*` usam os mesmos presenters das
ações `show*` de uma tela, então um diálogo fica igual aberto de qualquer
um dos lados. Cada uma completa com o valor que a tela passa ao
`Do.pop(value)`, ou `null` quando a pessoa apenas volta.

## 10. Abra rotas Flutter a partir de telas trama {#10-open-flutter-routes-from-trama-screens}

Uma tela abre uma rota do app com `Do.pushNamed('/profile',
arguments: {...}, into: result)`. O app constrói essa rota com, em ordem:

1. `TramaFlutter(onRoute: (settings) => ...)`: a rota inteira, ou `null`
   para passar adiante;
2. `TramaFlutter(pages: {'/profile': (context, arguments) => ProfilePage(...)})`:
   uma página, envolvida no `pageRoute` (também usável como diálogo com
   `showGeneralDialog` e `route`);
3. `Navigator.pushNamed(name, arguments: arguments)`: as rotas do seu
   `MaterialApp`.

```dart
TramaFlutter(
  registry: registry,
  onRoute: (settings) => switch (settings.name) {
    '/profile' => MaterialPageRoute(
      settings: settings,
      builder: (_) => ProfilePage(args: settings.arguments),
    ),
    _ => null,
  },
  pages: {'/payment': (context, arguments) => PaymentPage(order: arguments)},
  pageRoute: (page, settings) => MaterialPageRoute(
    settings: settings,
    builder: (_) => Scaffold(appBar: AppBar(), body: SafeArea(child: page)),
  ),
)
```

A página responde com `Navigator.pop(context, value)`; o valor cai no
`into:` da tela, normalizado para JSON. Num app híbrido, abra páginas
Flutter por nome de rota, nunca por id de tela.

## 11. Fragmentos trama dentro de páginas Flutter {#11-trama-fragments-inside-flutter-pages}

Uma `TramaScreen` é um widget: coloque em qualquer lugar de uma página. Para
conversar com ela, pegue o controller com `onController`. Ele chega depois
do frame e só enquanto a tela está montada (então `setState` é seguro,
mesmo quando a página sai); `null` chega quando a tela abre de novo com
outro id ou outros params. A tela é a dona dele, então não faça dispose.

```dart
class _CatalogPageState extends State<CatalogPage> {
  TramaController? catalog;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(actions: [
      IconButton(
        icon: const Icon(Icons.refresh),
        onPressed: catalog == null ? null : () => catalog!.dispatch('refresh'),
      ),
    ]),
    body: TramaScreen(
      'shop/catalog',
      onController: (controller) => setState(() => catalog = controller),
    ),
  );
}
```

| Da página | Chega na tela como |
|---|---|
| `controller.dispatch('refresh', data)` | o `Screen(on: {'refresh': ...})` roda, com `event` = data |
| `controller.setEnv('user', {...})` ou `TramaScreen(env: {...})` | os nós que leem `env.user` se reconstroem |
| `controller.write('filters.q', 'mug')` | os nós que leem `filters.q` se reconstroem |
| `controller.read('cart.total')`, `controller.watch('cart.total')` | o valor atual, ou um `ValueListenable` |
| `controller.run('reload', args: {...})` | uma ação nomeada da tela; devolve o `return` dela |
| `controller.call('list', 'jumpTo', {...})` | um método do nó com o id `list` |
| `controller.events`, `TramaScreen(onEvent:)` | o `Do.emit('order.placed', data)` desta tela |

## 12. Widgets Flutter dentro de telas trama {#12-flutter-widgets-inside-trama-screens}

A tela marca um lugar com `HostSlot`, com um filho para mostrar quando a
página não dá nada (assim a tela ainda funciona sozinha e nos testes):

```dart
HostSlot(name: 'promo', child: const Text('No offers today'))
```

A página o preenche pelo nome:

```dart
TramaScreen('cart/summary', hostSlots: {'promo': const PromoCarousel()})
```

As partes `defer` da tela e um nó mostrado num diálogo enxergam os mesmos
slots; outra tela dentro do slot não. Para um widget que toda tela do app
pode usar, registre um componente com um contrato.

## 13. Estado compartilhado entre fragmentos {#13-shared-state-between-fragments}

As telas listam em `shared` as chaves de estado que aceitam de fora, e as
declaram em `state` como de costume:

```dart
final cart = state<Map<String, Object?>>('cart', {'items': [], 'total': 0});

final screen = Screen(id: 'cart/summary', shared: [cart], build: ...);
```

A página coloca um `TramaSharedState` acima delas com `TramaSharedScope`, e
lê, escreve e observa como num controller:

```dart
final checkout = TramaSharedState();

TramaSharedScope(
  state: checkout,
  child: Column(children: [
    const TramaScreen('cart/summary'),
    ValueListenableBuilder(
      valueListenable: checkout.watch('cart.total'),
      builder: (context, total, _) => Text('Total: $total'),
    ),
    TextButton(
      onPressed: () => checkout.write('cart.coupon', 'WELCOME'),
      child: const Text('Apply coupon'),
    ),
    const Expanded(child: TramaScreen('cart/items')),
  ]),
)
```

- Uma escrita num fragmento reconstrói os nós que leem o mesmo caminho, em
  todos os fragmentos, e mais nada.
- Uma chave que o estado compartilhado não tem recebe o valor inicial da
  primeira tela que abre com ela; um valor passado a
  `TramaSharedState({...})` vence.
- Sem o scope, as chaves são locais: o fragmento funciona sozinho e nos
  testes.
- Diálogos e sheets abertos de baixo do scope o enxergam; páginas
  empilhadas no navigator não.

## 14. Integração com a navegação {#14-navigation-integration}

Cada `TramaScreen` navega com um `FlutterNavigator` sobre o `Navigator` da
própria rota: `Do.push` empilha, `Do.pop` desempilha a rota do nó que
disparou, e o valor volta a quem estava aguardando. Para rotear pelo que o
app já usa, dê ao trama um `TramaNavigator` (só `push` e `pop` são
obrigatórios; os outros métodos têm padrões construídos sobre eles). Do
mais específico ao mais geral:

1. `TramaScreen(navigator:)` e `TramaView(navigator:)`;
2. `TramaFlutter(navigators: {'checkout': (context) => CheckoutNavigator(context)})`,
   pelo namespace do id da tela;
3. `TramaFlutter(navigator: (context) => AppNavigator(context))`, para o app
   inteiro;
4. nada: um `FlutterNavigator`.

Com o `go_router`, coloque o `TramaScope` acima do `MaterialApp.router`, dê
uma rota às telas e mande a navegação delas para o router:

```dart
final router = GoRouter(routes: [
  GoRoute(
    path: '/sdui/:namespace/:screen',
    builder: (context, state) => Scaffold(
      body: TramaScreen(
        '${state.pathParameters['namespace']}/${state.pathParameters['screen']}',
        params: (state.extra as Map<String, Object?>?) ?? const {},
      ),
    ),
  ),
]);

final class GoRouterTramaNavigator extends TramaNavigator {
  GoRouterTramaNavigator(this.context);

  final BuildContext context;

  @override
  Future<Object?> push(
    NavigationTarget target, {
    ActionContext context = ActionContext.none,
  }) => switch (target) {
    ScreenTarget(:final id, :final params) =>
      GoRouter.of(this.context).push<Object?>('/sdui/${id.value}', extra: params),
    RouteTarget(:final name, :final arguments) =>
      GoRouter.of(this.context).push<Object?>(name, extra: arguments),
    NodeTarget() => throw ActionException('a node opens in a dialog'),
  };

  @override
  void pop([Object? result, ActionContext context = ActionContext.none]) =>
      GoRouter.of(this.context).pop(result);

  @override
  bool canPop({ActionContext context = ActionContext.none}) =>
      GoRouter.of(this.context).canPop();
}

// in buildTrama():
// TramaFlutter(..., navigator: (context) => GoRouterTramaNavigator(context))
```

Os diálogos continuam funcionando pelo `present` padrão do
`TramaNavigator`. Toda navegação também passa pelos `NavigationMiddleware`s
do registry, então um middleware pode barrar, reescrever ou registrar a
navegação.

## Checklist {#checklist}

- [ ] `trama`, `trama_flutter`, `trama_components` (ou o seu design
      system) e `material_ui` no app; `trama_cli` e `trama_lint` como
      dev dependencies.
- [ ] `include: package:trama_lint/strict.yaml` no `analysis_options.yaml`.
- [ ] contratos com um `TramaCatalog`, e um `catalog.dart` ao lado das
      telas.
- [ ] uma tela em `lib/trama/screens/` (ou `screens/lib/screens/`).
- [ ] `buildTrama()` em `lib/trama/host.dart`, registrando todos os
      contratos.
- [ ] `TramaScope` acima do `MaterialApp`.
- [ ] a exportação em `assets/trama/<namespace>/` e as duas pastas nos
      assets do `pubspec.yaml`.
- [ ] `TramaDev.sourceOr` em volta do `remote`, a entitlement do macOS e o
      manifest de debug do Android.
- [ ] `trama doctor` passa; `trama dev` mostra a tela.
