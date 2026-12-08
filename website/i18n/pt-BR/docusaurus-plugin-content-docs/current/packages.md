---
title: Pacotes
description: Os seis pacotes do trama, o que cada um faz, quando você depende dele e como se relacionam.
---

# Pacotes

O trama são seis pacotes. Eles sempre compartilham uma versão e são
lançados juntos.

```text
                trama_core            pure Dart: protocol, expressions, session, export runner
               /          \
           trama          trama_flutter
   (DSL + export)          (renderer)
               \          /
            trama_components         Flutter builders of the built-in components

   trama_cli    the `trama` command (dev dependency)
   trama_lint   analyzer rules (dev dependency)
```

## trama_core {#trama_core}

**O que faz.** O núcleo em Dart puro, sem Flutter e sem dependência de
terceiros. Tem o protocolo JSON, a linguagem de expressões, os contratos
(`ComponentSpec`, `ActionSpec`, `TramaCatalog`), o registry, a validação,
o manifest, o carregamento com cache e fallback, a sessão que executa uma
tela, middlewares e observers, a base da DSL (`Screen`, `TramaModule`,
`TramaWidget`, `TramaAction`, `Value`, `Do`) e o runner da exportação.

**Quando você depende dele.** Raramente de forma direta: `trama` e
`trama_flutter` o reexportam. Dependa dele em um servidor ou ferramenta
Dart que lê, valida ou serve telas sem a DSL, ou para
`package:trama_core/io.dart` (`HttpTramaSource`, `HttpTramaService`,
`FileStorage`).

## trama {#trama}

**O que faz.** A DSL dos componentes embutidos: `Text`, `Column`,
`FilledButton`, `ListView`, `TextFormField` e o resto, com os nomes e
parâmetros do Flutter. Também `Icons`, as ações do Material
(`Do.showDialog`, `Do.showSnackBar`...), o `basicCatalog` (os contratos
dos componentes embutidos) e a exportação sobre eles.

**Quando você depende dele.** No pacote de contratos e no pacote de
telas. Em um projeto de pacote único, o app também depende dele.

## trama_flutter {#trama_flutter}

**O que faz.** O renderer. `TramaFlutter` (a composition root),
`TramaScope`, `TramaScreen`, `TramaPage`, `TramaView`, as classes base
`TramaBuilder` e `TramaActionHandler`, a navegação nos dois sentidos,
fragments, `AssetSource` e `TramaDev`. Usa só `flutter/widgets.dart`,
sem Material.

**Quando você depende dele.** No app Flutter.

## trama_components {#trama_components}

**O que faz.** Os builders Flutter dos componentes embutidos, em dois
conjuntos: `materialComponents` (`package:trama_components/material.dart`,
todos os componentes em Material, mais os diálogos, sheets e pickers do
Material) e `widgetComponents` (`package:trama_components/widgets.dart`,
os componentes que não precisam de Material).

**Quando você depende dele.** No app Flutter, a menos que seu design
system desenhe todos os componentes por conta própria.

## trama_cli {#trama_cli}

**O que faz.** O comando `trama`: `create`, `dev`, `export`, `check`,
`capabilities`, `doctor` e `mcp`. Também traz a documentação e as skills
para agentes de IA que o `trama mcp` consulta. Veja
[CLI](./tools/cli.md).

**Quando você depende dele.** Como `dev_dependency` do pacote de telas
(para `trama export` e `trama check`), do app (para
`trama capabilities`) e da raiz do workspace (para `trama dev`). Você
também pode ativá-lo globalmente.

## trama_lint {#trama_lint}

**O que faz.** Um plugin do analyzer com regras de lint, quick fixes e
assists para a DSL. Roda na IDE, no `dart analyze` e no
`flutter analyze`. Veja [Lint](./tools/lint.md).

**Quando você depende dele.** Como `dev_dependency` do projeto, com
`include: package:trama_lint/strict.yaml` no `analysis_options.yaml`.

## De que cada papel depende {#what-each-part-depends-on}

Os papéis estão em [Arquitetura](./architecture.md).

| Papel | `dependencies` | `dev_dependencies` |
|---|---|---|
| contratos | `trama` | |
| base_sdui | `trama`, seus contratos, cada micro_sdui (path ou git, sem versão) | `trama_cli`, `test` |
| micro_sdui | `trama`, seus contratos | `test` |
| base_app | `trama_flutter`, `trama_components`, `material_ui` (para Material), seus contratos | `trama_cli`, `flutter_test` |
| micro_module, micro_app | `trama_flutter`, seus contratos quando registra builders ou handlers | `flutter_test` |
| raiz do workspace | | `trama_cli`, `trama_lint` |

Em um projeto de pacote único, o app depende de `trama`,
`trama_flutter`, `trama_components` e `material_ui`, com `trama_cli`,
`trama_lint` e `test` como `dev_dependencies`.

Os contratos e as telas nunca dependem do Flutter: o `trama export` os
executa na Dart VM. O lado do app nunca depende de um base_sdui ou de um
micro_sdui: ele lê os arquivos exportados deles
([`app_imports_sdui`](./tools/lint.md#app_imports_sdui)).

## Bibliotecas {#libraries}

| Import | Para |
|---|---|
| `package:trama/widgets.dart` | telas e contratos: a DSL (`Screen`, `TramaModule`, `state`, `param`, `Do`, as classes de widget, `Icons`, `TramaWidget`, `TramaAction`) |
| `package:trama/trama.dart` | documentos, specs, o registry, a sessão, a validação, o manifest, `basicCatalog` |
| `package:trama/export.dart` | a exportação em código e em testes: `runExport`, `planModule` |
| `package:trama/testing.dart` | testes: `TestModule`, `FakeService`, `FakeNavigator`, `RecordingObserver`, `MemoryStorage`, `MapSource` |
| `package:trama_core/io.dart` | adaptadores de `dart:io`: `HttpTramaSource`, `HttpTramaService`, `FileStorage` |
| `package:trama_core/renderer.dart` | escrever um renderer próprio |
| `package:trama_flutter/trama_flutter.dart` | o app: o renderer, reexportando o `trama_core` |
| `package:trama_flutter/testing.dart` | testes de widget: `pumpTramaScreen` |
| `package:trama_components/material.dart` | `materialComponents`, `showTramaDialog`, `showTramaModalBottomSheet` |
| `package:trama_components/widgets.dart` | `widgetComponents`, sem Material |

Um arquivo Flutter que usa a DSL e o Flutter importa a DSL com um
prefixo, porque os nomes são os mesmos:
`import 'package:trama/widgets.dart' as t;`.

## Versões {#versions}

Os seis pacotes compartilham uma versão e dependem uns dos outros com
`^<version>`. O que permanece estável entre versões está em
[Estabilidade](./reference/stability.md).
