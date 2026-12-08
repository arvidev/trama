---
title: Edições ao vivo
description: Veja cada tela salva no app rodando. O trama link liga o base_sdui ao base_app em debug, fora do git, e o hot reload do Flutter faz o resto; o trama dev serve as exportações de um servidor local.
---

# Edições ao vivo

Enquanto você escreve uma tela, o app rodando pode mostrar cada save. Há
dois jeitos; os dois só existem em builds de debug, por meio de
`TramaDev.sourceOr`, para o qual o base_app já passa a sua fonte:

```dart
remote: TramaDev.sourceOr(const AssetSource('assets/trama')),
```

| | `trama link` | `trama dev` |
|---|---|---|
| O que roda | `flutter run` (a sua IDE) | um servidor, as exportações e o `flutter run` |
| Um save aparece | depois do hot reload da IDE (`r` num terminal) | depois da exportação, em cerca de um segundo |
| Precisa de | o base_sdui no disco, ao lado do app | o pacote de telas do projeto |
| Breakpoints na DSL ([VS Code](../tools/vscode.md)) | não (sem source maps) | sim |

## `trama link` {#trama-link}

O base_app nunca importa o base_sdui ([Arquitetura](../architecture.md#rules)).
O `trama link` o adiciona só para debug, em dois arquivos fora do git:

```bash
cd app
trama link ../base_sdui
flutter run -t lib/main_dev.dart
```

- **`lib/main_dev.dart`** liga o `TramaScreens` do base_sdui e depois
  executa o `main` de `lib/main.dart`:

  ```dart
  // Written by `trama link`; out of git. `trama unlink` removes it.
  // ignore_for_file: trama_lint/app_imports_sdui, depend_on_referenced_packages
  import 'package:base_sdui/acme_screens.dart';
  import 'package:trama/trama.dart' show basicCatalog;
  import 'package:trama_flutter/trama_flutter.dart';

  import 'main.dart' as app;

  Future<void> main() async {
    TramaDev.link(AcmeScreens.new, base: basicCatalog);
    await Future<void>.sync(app.main);
  }
  ```

- **`pubspec_overrides.yaml`**, só quando o app ainda não consegue
  importar o base_sdui (ele não é membro do mesmo workspace pub): uma
  entrada em `dependency_overrides` com o `path` dele. O `trama link`
  recusa quando esse arquivo já está no git, então a ligação nunca é
  commitada.

Os dois vão para o `.gitignore`. Na sua IDE, adicione uma configuração de
launch com `lib/main_dev.dart` como programa, e o hot reload ao salvar faz
o resto. O `trama unlink` remove os dois.

Com a ligação, o `TramaDev.sourceOr` exporta as telas em memória, como o
`trama export` faria sem gravar arquivos, e cada hot reload as exporta de
novo:

- as telas abertas que mudaram carregam de novo e mantêm o estado quando
  ele ainda cabe (as mesmas regras do `trama dev`);
- um módulo que falha mantém a última versão boa sob um aviso fino, e os
  erros dele vão para o console;
- os micro_sdui vêm junto: o base_sdui depende deles por path, então um
  save num micro_sdui também aparece. Para um micro_sdui em outro
  repositório, clone-o e adicione o `path` dele ao `pubspec_overrides.yaml`
  do app ([Multirepo](../add-to-your-app/multirepo.md#local-development)).

Os builds de release começam por `lib/main.dart`, que nunca importa o
base_sdui, e o `TramaDev.link` não faz nada fora do debug. A regra de lint
[`app_imports_sdui`](../tools/lint.md#app_imports_sdui) avisa qualquer
outro arquivo do app que o importe.

O que um hot reload não executa de novo fica como estava: um `final` de
nível de cima que as telas leem (use um hot restart, `R`). Um app de um
pacote só (as telas no `lib/` do app) liga a si mesmo: `trama link` sem
pasta.

## `trama dev` {#trama-dev}

O `trama dev` exporta os pacotes de telas a cada save, serve o resultado
em `localhost` e executa `flutter run` com `TRAMA_DEV_URL`, para que o app
leia as telas do computador. Ele não precisa de ligação e mantém os source
maps que a [extensão do VS Code](../tools/vscode.md) usa para os
breakpoints. Veja [`trama dev`](../tools/cli.md#trama-dev).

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
[referência da CLI](../tools/cli.md#trama-dev).
