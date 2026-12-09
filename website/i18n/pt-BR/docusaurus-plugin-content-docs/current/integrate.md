---
title: Adicione o trama a um app existente
description: Adicione o trama a um app Flutter que você já tem, um passo de cada vez, dos pacotes até uma tela do trama rodando dentro do app e aberta pela sua navegação.
---

# Adicione o trama a um app existente

O `trama create` começa um projeto novo. Esta página é para um app que
você já tem. **Ao fim** o seu app mostra uma tela do trama, abre essa
tela por um botão e mostra cada mudança quando você salva. Tudo fica
dentro do pacote do app; nada mais no app muda.

**Antes desta página:** leia [Como funciona](./concepts.md). Esta página
usa as três partes de lá (contratos, telas, app) sem explicar de novo.

Os exemplos usam um app cujo pacote é `shop`, e o namespace `shop`. Use
os seus nomes.

## O que você vai adicionar {#the-plan}

| Passo | Arquivo | Parte |
|---|---|---|
| 3 | `lib/trama/contracts/contracts.dart` | contratos |
| 4 | `lib/trama/screens/home.dart`, `lib/trama/screens/shop_module.dart` | as telas (base_sdui) |
| 5 | `assets/trama/shop/` | os arquivos exportados |
| 6 | `lib/trama/host.dart`, `lib/trama/toast.dart` | o app (base_app) |
| 7 e 8 | duas mudanças, em `lib/main.dart` e em uma página | o app |

Os nomes das pastas são uma convenção: o `trama export` encontra os
módulos em qualquer lugar de `lib/`. Quando outro time ou pipeline for
cuidar das telas, os contratos e as telas vão para pacotes próprios sem
mudar nada ([Monorepo](./add-to-your-app/monorepo.md)).

## 1. Adicione os pacotes {#1-dependencies}

```bash
flutter pub add trama trama_flutter trama_components material_ui
flutter pub add --dev trama_cli trama_lint test
```

Se o seu app não usa Material, deixe `material_ui` de fora; o passo 6 diz
o que muda.

## 2. Ligue o lint {#2-the-lint}

```yaml
# analysis_options.yaml
include: package:trama_lint/strict.yaml
```

Reinicie o analysis server uma vez. O lint pega, enquanto você digita, os
erros que a exportação só pegaria depois ([Lint](./tools/lint.md)).

## 3. Escreva os contratos {#3-the-contracts}

Os contratos dizem o que as telas podem usar do seu app. Comece com uma
ação, um toast, e o nome da sua API:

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

:::note
Contratos e telas nunca importam o Flutter, `dart:ui` ou `dart:io`, nem
dentro do pacote do app: o `trama export` os executa na Dart VM.
:::

## 4. Escreva uma tela e o módulo dela {#4-a-screen-and-its-module}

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

/// Every module the export publishes.
final class ShopScreens extends TramaScreens {
  @override
  List<TramaModule> get modules => [ShopModule()];
}
```

## 5. Exporte a tela {#5-export}

Na raiz do app:

```bash
dart run trama_cli:trama export --out assets/trama
```

(Com a CLI ativada globalmente, `trama export --out assets/trama`.)

Declare as duas pastas do namespace no `pubspec.yaml`:

```yaml
flutter:
  assets:
    - assets/trama/shop/
    - assets/trama/shop/files/
```

**Confira:** `assets/trama/shop/manifest.json` existe, e `files/` tem um
arquivo JSON para `home`.

## 6. Diga ao app o que as telas podem usar {#6-the-composition-root}

Primeiro o código Flutter do toast:

```dart
// lib/trama/toast.dart
import 'package:material_ui/material_ui.dart';
import 'package:shop/trama/contracts/contracts.dart';
import 'package:trama_flutter/trama_flutter.dart';

final class ShowToastHandler extends TramaActionHandler<ShowToast> {
  const ShowToastHandler();

  @override
  Object? handle(ShowToast action, ActionCall call) {
    final context = call.buildContext;
    if (context != null && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(action.message)));
    }
    return null;
  }
}
```

Depois uma função, `buildTrama()`, com toda a ligação do trama no app:

```dart
// lib/trama/host.dart
import 'package:material_ui/material_ui.dart';
import 'package:shop/trama/contracts/contracts.dart';
import 'package:trama_components/material.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'toast.dart';

TramaFlutter buildTrama({TramaService? api}) => TramaFlutter(
  // O que as telas podem usar.
  registry: (TramaWidgets()
        ..use(materialComponents)
        ..handler(ShowToast.fromJson, const ShowToastHandler())
        ..service(shopApi, api ?? const NoBackend()))
      .freeze(),
  // De onde as telas vêm.
  remote: TramaDev.sourceOr(const AssetSource('assets/trama')),
  bundled: const AssetSource('assets/trama'),
  // A página em volta de uma tela que o trama abre como rota.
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

| Argumento | O que ele decide |
|---|---|
| `registry` | cada contrato ligado ao código Flutter que o desenha ou executa. O `materialComponents` traz os componentes embutidos desenhados com Material |
| `remote` e `bundled` | de onde os arquivos são lidos. Por enquanto os dois são os assets; a [seção 4](./delivery/where-screens-come-from.md) coloca uma CDN em `remote` |
| `TramaDev.sourceOr(...)` | em build de debug, deixa o passo 10 mostrar os seus saves; em release é a própria fonte que você passou |
| `pageRoute` | a rota que o trama monta quando uma tela é aberta com push: a sua transição, o seu `Scaffold` |

Sem Material: use `widgetComponents`
(`package:trama_components/widgets.dart`) no lugar de
`materialComponents`, com builders do seu design system
([Sem Material](./reference/components.md#without-material)). Tudo o que
o registry aceita está em
[O app Flutter](./reference/flutter-app.md#the-registry).

## 7. Coloque o `TramaScope` acima do app {#7-tramascope-above-the-app}

Monte o trama uma vez e coloque-o acima do `MaterialApp` (ou do
`MaterialApp.router`), para toda rota encontrá-lo:

```dart
// lib/main.dart
import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'trama/host.dart';

void main() {
  final trama = buildTrama();
  runApp(
    TramaScope(
      trama: trama,
      child: const MyApp(), // o seu app, sem mudar nada
    ),
  );
}
```

Não existe global: o `TramaFlutter` é um objeto imutável, e os widgets o
encontram com `TramaScope.of(context)`.

## 8. Mostre a tela {#8-show-the-screen}

Uma tela do trama é um widget. Coloque um `TramaScreen` onde cabe um
widget, por exemplo como corpo de uma página que você já tem:

```dart
Scaffold(
  appBar: AppBar(title: const Text('Shop')),
  body: const SafeArea(child: TramaScreen('shop/home')),
)
```

Rode o app (`flutter run`).

**Confira:** a página mostra "Hello from trama", e o botão mostra o
toast. O texto veio do JSON que está nos assets; o toast é o seu código
Flutter.

## 9. Abra pela sua navegação {#9-open-it}

Para abrir a tela como uma página própria, faça um push:

```dart
FilledButton(
  onPressed: () => openTramaScreen(context, 'shop/home'),
  child: const Text('Open the shop'),
)
```

O `openTramaScreen` empilha a tela no `Navigator`, dentro do `pageRoute`
do passo 6.

Se o seu app tem rotas nomeadas, `go_router`, `flutter_modular` ou outro
roteador, não pare aqui: [Rotas e roteadores](./app/routing.md) mostra
como registrar uma tela do trama em cada um deles, como passar parâmetros
e como receber um resultado de volta.

## 10. Veja cada save no app rodando {#10-live-edits}

Ligue as telas ao app para debug, uma vez:

```bash
dart run trama_cli:trama link
flutter run -t lib/main_dev.dart
```

O `trama link` escreve `lib/main_dev.dart`, fora do git. Rodando o app
por ele, um hot reload depois de cada save exporta as telas de novo em
memória e as telas abertas mostram a mudança.

**Confira:** mude `'Hello from trama'`, salve e faça o hot reload: o app
mostra o texto novo.

O `trama dev` faz o mesmo por um servidor local, sem o hot reload. Os
dois estão em [Edições ao vivo](./app/live-edits.md).

## 11. Build de release {#11-build-with-no-tree-shake-icons}

Todo `flutter build` de um app que usa o trama precisa de
`--no-tree-shake-icons`:

```bash
flutter build apk --no-tree-shake-icons
```

As telas enviam ícones como code points, então o Flutter não consegue
enxugar a fonte de ícones. Sem a flag o build para com um erro; o build
web não para, e os ícones das telas aparecem como caixas vazias
([Build do app](./reference/flutter-app.md#building-the-app)).

Antes de cada release, exporte de novo (`trama export --out assets/trama`)
para os assets terem as telas mais novas. O
`trama check --out assets/trama` falha no CI quando você esquece.

## Checklist {#checklist}

- [ ] `trama`, `trama_flutter`, `trama_components` e `material_ui` no
      app; `trama_cli`, `trama_lint` e `test` como dev dependencies.
- [ ] `include: package:trama_lint/strict.yaml`.
- [ ] Contratos com um `TramaCatalog`.
- [ ] Uma classe de tela, um `TramaModule` que a lista e um
      `TramaScreens`.
- [ ] A exportação em `assets/trama/<namespace>/`, as duas pastas nos
      assets do `pubspec.yaml`.
- [ ] `buildTrama()` em `lib/trama/host.dart`, registrando todo contrato.
- [ ] `TramaScope` acima do `MaterialApp`.
- [ ] Um `TramaScreen` em uma página, ou uma rota que abre a tela.
- [ ] `trama doctor` passa.
- [ ] `flutter build` com `--no-tree-shake-icons`.

## Próximos passos {#next}

1. [Rotas e roteadores](./app/routing.md): registre telas no seu roteador
   e navegue entre telas do trama e páginas Flutter.
2. [Flutter e trama na mesma página](./app/flutter-and-trama.md): coloque
   uma parte do trama dentro de uma página Flutter, um widget Flutter
   dentro de uma tela, e compartilhe estado.
3. [De onde vêm as telas](./delivery/where-screens-come-from.md): sirva
   as telas por uma CDN, para elas mudarem sem release nas lojas.
