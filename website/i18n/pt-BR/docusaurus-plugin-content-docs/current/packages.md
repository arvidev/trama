---
title: Pacotes
description: Os seis pacotes do trama, para que serve cada um e quem depende de quem.
---

# Pacotes

O trama são seis pacotes, todos na mesma versão e lançados juntos. Três
deles são Dart puro (rodam na Dart VM, na web e num servidor), dois são
pacotes Flutter e um é um plugin do analyzer.

| Pacote | Para que serve | Depende de | Quem depende dele |
|---|---|---|---|
| [`trama_core`](https://pub.dev/packages/trama_core) | O núcleo em Dart puro: o protocolo JSON, expressões, contratos, registry, validação, manifesto, carregamento, a sessão que executa uma tela, middlewares e portas, a base da DSL e o runner da exportação. Sem Flutter, sem dependência de terceiros | o Dart SDK | todos os outros pacotes; ferramentas e servidores que leem telas |
| [`trama`](https://pub.dev/packages/trama) | Os contratos dos componentes (`basicCatalog`) e suas classes da DSL (`Text`, `Column`, `FilledButton`...), as ações Material (`Do.showDialog`...) e a exportação sobre eles. Reexporta o `trama_core` | `trama_core` | o pacote de contratos e o pacote de telas |
| [`trama_flutter`](https://pub.dev/packages/trama_flutter) | O renderizador Flutter: `TramaFlutter`, `TramaScope`, `TramaScreen`, `TramaPage`, `TramaView`, navegação nos dois sentidos, fragmentos, `AssetSource`, `TramaDev`. Usa só o `flutter/widgets.dart`, sem Material | `trama_core`, Flutter | o app |
| [`trama_components`](https://pub.dev/packages/trama_components) | Os builders dos componentes: `widgetComponents` (`widgets.dart`, sem Material) e `materialComponents` (`material.dart`, todos os componentes em Material, as ações Material e os ícones) | `trama`, `trama_flutter`, `material_ui` | o app (ou troque pelo seu design system) |
| [`trama_cli`](https://pub.dev/packages/trama_cli) | O executável `trama`: `create`, `dev`, `export`, `check`, `capabilities` e `doctor` | `trama_core` | o pacote de telas e o app, como `dev_dependency` |
| [`trama_lint`](https://pub.dev/packages/trama_lint) | Plugin do analyzer com regras de lint, quick fixes e assists para a DSL, na IDE, no `dart analyze` e no `flutter analyze` | `analysis_server_plugin` | o projeto, como `dev_dependency` |

## Seu projeto: três papéis {#your-project-three-roles}

Um projeto que usa o trama tem três papéis. Eles podem ser três pacotes (o
layout que o `trama create --layout three` escreve) ou pastas de um único
pacote Flutter (`--layout single`).

- **Contratos** (Dart puro): o que as telas podem usar do app além dos
  componentes do trama. Os specs (`ComponentSpec`, `ActionSpec`,
  `FunctionSpec`, `ServiceSpec`), um `TramaCatalog` que os lista e a DSL
  deles (uma classe de widget por componente, uma função por ação). Tanto
  as telas quanto o app dependem dele.
- **Telas** (Dart puro): um arquivo por tela em `lib/screens/`, cada um
  declarando `final screen = Screen(...)`, e um `lib/catalog.dart` com o
  catálogo contra o qual a exportação confere. Depende do `trama` e dos
  contratos, nunca do Flutter: o `trama export` roda esse pacote na Dart
  VM.
- **App** (Flutter): registra um builder para cada componente, um handler
  para cada ação e uma implementação para cada serviço dos contratos, numa
  só raiz de composição (`lib/trama/host.dart`), e mostra as telas.

```mermaid
flowchart TB
  subgraph project[Seu projeto]
    contracts["contratos<br/>specs + DSL"]
    screens["telas<br/>lib/screens/*.dart"]
    app["app (Flutter)<br/>lib/trama/host.dart"]
  end
  subgraph trama_pkgs[trama]
    core[trama_core]
    trama[trama]
    flutter[trama_flutter]
    components[trama_components]
    cli["trama_cli<br/>(dev)"]
    lint["trama_lint<br/>(dev)"]
  end
  screens --> contracts
  app --> contracts
  contracts --> trama
  screens --> trama
  screens -.-> cli
  app --> flutter
  app --> components
  app -.-> cli
  project -.-> lint
  trama --> core
  flutter --> core
  components --> trama
  components --> flutter
  cli --> core
```

As setas tracejadas são `dev_dependencies`.

| Pacote do seu projeto | `dependencies` | `dev_dependencies` |
|---|---|---|
| contratos | `trama` | |
| telas | `trama`, seus contratos | `trama_cli`, `test` |
| app | `trama_flutter`, `trama_components` (ou o seu design system), `material_ui` (para Material), seus contratos | `trama_cli` (para o `trama capabilities`), `flutter_test` |
| raiz de um workspace | | `trama_cli` (para o `trama dev`), `trama_lint` |

No layout de pacote único, o app Flutter depende de `trama`,
`trama_flutter`, `trama_components` e `material_ui`, com `trama_cli`,
`trama_lint` e `test` como `dev_dependencies`.

## Bibliotecas {#libraries}

| Biblioteca | Para |
|---|---|
| `package:trama/widgets.dart` | telas e contratos: a DSL (`Screen`, `state`, `param`, `Do`, as classes de widget, `Icons`) |
| `package:trama/trama.dart` | contratos, apps e servidores: documentos, specs, registry, sessão, carregamento, validação, manifesto, o `basicCatalog` e o spec de cada componente (`textSpec`, `filledButtonSpec`...) |
| `package:trama/export.dart` | o script de exportação e ferramentas: `runExport`, `ExportPlanner`, schemas, resumos |
| `package:trama/testing.dart` | testes: `FakeService`, `FakeNavigator`, `RecordingObserver`, `MemoryStorage`, `MapSource` |
| `package:trama_core/io.dart` | adaptadores de `dart:io`: `FileStorage`, `HttpTramaSource`, `HttpTramaService` |
| `package:trama_core/authoring.dart` | pacotes de classes da DSL: `failAuthoring`, `containsExpression` |
| `package:trama_core/renderer.dart` | renderizadores customizados: `expandNodes`, `TramaStore`, `Tracker`, `Scope`, `CancelToken` |
| `package:trama_flutter/trama_flutter.dart` | o app: o renderizador, reexportando o `package:trama_core/trama.dart` |
| `package:trama_components/material.dart` | o app em Material: `materialComponents`, `showTramaDialog`, `showTramaModalBottomSheet` |
| `package:trama_components/widgets.dart` | o app sem Material: `widgetComponents` |

As bibliotecas principais do `trama_core` e do `trama` compilam para a Dart
VM, mobile, desktop e web (JS e WASM); `io.dart` e `export.dart` precisam
do `dart:io`.

## Versões {#versions}

Os seis pacotes sempre compartilham uma versão e dependem uns dos outros
com `^<versão>`. O que fica estável entre versões e o que conta como quebra
de compatibilidade está em [Estabilidade](./guides/stability.md).
