---
title: Integrando a um app existente
description: Adicione o trama a um app Flutter que você já tem, passo a passo, e depois misture telas do trama e páginas Flutter nos dois sentidos.
---

# Integrando a um app existente

O `trama create` começa um projeto novo. Para um app que você já tem,
você adiciona alguns arquivos à mão. Esta página os lista em ordem. O
resultado tem a mesma forma de um projeto do `trama create`.

Esta página é o lado **trama ↔ app**: como o base_app inicia o trama e
mostra as telas. De onde vêm os arquivos exportados (assets, CDN,
servidor) é o outro lado: [De onde vêm as telas](./delivery/where-screens-come-from.md).
Os papéis (base_app, base_sdui, contratos...) estão em
[Arquitetura](./architecture.md); onde cada um fica, em
[App monolítico](./add-to-your-app/monolith.md),
[Monorepo](./add-to-your-app/monorepo.md) e
[Multirepo](./add-to-your-app/multirepo.md).

Os exemplos usam o namespace `shop`.

## O plano {#the-plan}

Você adiciona três papéis da [Arquitetura](./architecture.md):

| Papel | Dentro do app (um pacote) | Pacotes separados |
|---|---|---|
| contratos | `lib/trama/contracts/contracts.dart` | `contracts/lib/contracts.dart` |
| base_sdui | `lib/trama/screens/` | `screens/lib/` |
| base_app | `lib/trama/host.dart`, builders e handlers | `app/lib/trama/` |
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

/// Every module the export publishes; `trama link` links it in debug.
final class ShopScreens extends TramaScreens {
  @override
  List<TramaModule> get modules => [ShopModule()];
}
```

O `ShopScreens` é a entrada do base_sdui: o `trama export` exporta os
módulos dele e, mais tarde, os módulos de cada micro_sdui que ele agrega
([Arquitetura](./architecture.md#screens-side)).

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
builds de release e profile. Em um build debug, ele mostra cada tela
salva no app em execução: a partir do base_sdui ligado com `trama link`
(o hot reload do Flutter exporta as telas de novo em memória, sem servidor) ou do
servidor do `trama dev`. O app nunca importa o base_sdui no git. Veja
[Edições ao vivo](./app/live-edits.md).

## 9. Gere o build com `--no-tree-shake-icons` {#9-build-with-no-tree-shake-icons}

As telas enviam ícones como code points, então todo `flutter build` do
app precisa de `--no-tree-shake-icons`. Um build web sem a flag não
falha: os ícones das telas aparecem como caixas vazias. Veja
[Gerando o build do app](./reference/flutter-app.md#building-the-app).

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

## Próximos passos {#next}

- Misture telas do trama e páginas Flutter nos dois sentidos, e
  compartilhe estado: [Flutter e trama juntos](./app/flutter-and-trama.md).
- Divida o lado do app por time: [micro_module e micro_app](./app/modules.md).
- Sirva as telas de uma CDN ou de um servidor, com cache:
  [De onde vêm as telas](./delivery/where-screens-come-from.md).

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
- [ ] com `trama dev`: o entitlement do macOS e o manifest de debug do Android
      ([Edições ao vivo](./app/live-edits.md#trama-dev)).
- [ ] `trama doctor` passa; `trama link` (ou `trama dev`) mostra a tela.
- [ ] `flutter build` com `--no-tree-shake-icons`.
