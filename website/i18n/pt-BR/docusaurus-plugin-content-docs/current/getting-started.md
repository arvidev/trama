---
title: Primeiros passos
description: Instale a CLI do trama, crie um projeto com trama create, rode com trama dev e leia a primeira tela linha por linha.
---

# Primeiros passos

Em cinco minutos você terá um app Flutter cuja tela inicial é escrita com
o trama, rodando em um dispositivo e mudando a cada vez que você salva.

## Requisitos {#requirements}

- Flutter 3.50 ou mais novo (Dart 3.14 ou mais novo).
- `~/.pub-cache/bin` no seu `PATH`, para o comando global `trama`.

## 1. Instale a CLI {#1-install-the-cli}

```bash
dart pub global activate trama_cli
trama --help
```

Dentro de um projeto, o `trama` global executa a versão do `trama_cli`
que está no `pubspec.lock` do projeto, então os comandos sempre
combinam com os pacotes do projeto. Sem o comando global, rode
`dart run trama_cli:trama <command>` a partir de um pacote que tenha o
`trama_cli` em seus `dev_dependencies`.

## 2. Crie um projeto {#2-create-a-project}

```bash
trama create shop
```

Ele faz duas perguntas. As opções respondem no lugar delas:

| Pergunta | Opção | Valores |
|---|---|---|
| O layout | `--layout` | `three`: app, contratos e telas como três pacotes de um pub workspace. `single`: um único pacote Flutter |
| O arquivo de CI | `--ci` | `github`, `gitlab` ou `none` |

```bash
trama create shop --layout three --ci github
```

Outras opções: `--org` e `--platforms` vão para o `flutter create`;
`--sample shop` adiciona uma loja pequena (uma lista sobre uma API
falsa, uma tela de produto, um formulário e partes do trama dentro de uma
página Flutter); `--publish` adiciona um script que envia as telas;
`--skills` adiciona as [skills para agentes de IA](./tools/ai-agents.md).
Todas estão na [referência da CLI](./tools/cli.md#trama-create).

:::warning Um ponto de partida, não uma configuração de produção

O projeto, o arquivo de CI e o script de publicação que o `trama create`
grava, assim como os padrões de cache e de autenticação do trama, são um
ponto de partida mínimo, funcional e seguro para os primeiros testes de
usabilidade. Revise e adapte tudo isso à sua empresa antes de depender
deles; o uso é por sua conta e risco, e o projeto trama não assume nenhuma
responsabilidade pela proteção das suas telas ou dos seus dados.

:::

O `trama create` executa `flutter create --empty`, escreve os arquivos do
trama, executa `flutter pub get` e exporta as telas para os assets do
app, então o primeiro `flutter run` as abre até offline.

O nome do projeto é um nome de pacote Dart. Ele também é o namespace das
telas (`shop/home`) e, em lowerCamelCase, o prefixo dos nomes dos seus
componentes e ações (`shop.badge`, `shop.toast`).

### Três pacotes {#three-packages}

```text
shop/
  pubspec.yaml                  workspace: app, contracts, screens
  analysis_options.yaml         trama_lint strict
  contracts/
    lib/contracts.dart          ShopBadge, ShowToast, shop.api and shopCatalog
    lib/widgets.dart            what the screens import
  screens/
    lib/home.dart               HomeScreen
    lib/shop_module.dart        ShopModule: namespace, catalog, screens
    test/home_test.dart         tests without Flutter
  app/
    lib/main.dart
    lib/trama/host.dart         buildTrama(): the registry and the sources
    lib/trama/badge.dart        ShopBadgeBuilder
    lib/trama/toast.dart        ShowToastHandler
    assets/trama/shop/          the first export
```

### Um pacote {#one-package}

```text
shop/
  pubspec.yaml                  the Flutter app
  lib/main.dart
  lib/trama/host.dart
  lib/trama/badge.dart
  lib/trama/toast.dart
  lib/trama/contracts/contracts.dart
  lib/trama/contracts/widgets.dart
  lib/trama/screens/home.dart
  lib/trama/screens/shop_module.dart
  test/home_test.dart
  assets/trama/shop/
```

Nenhuma pasta é especial: o `trama export` varre todo o `lib/` atrás de
módulos. Os contratos e as telas nunca importam o Flutter, nem dentro do
app, porque a exportação os executa na Dart VM.

Escolha três pacotes se outro time ou pipeline puder publicar as telas um
dia. Escolha um pacote para começar pequeno.

## 3. Rode {#3-run-it}

Na raiz do projeto:

```bash
cd shop
trama dev
```

O `trama dev` faz três coisas:

1. exporta as telas para o `assets/trama` do app, e de novo a cada
   salvamento;
2. serve essa pasta em `http://localhost:7357` e avisa o app do que
   mudou;
3. executa `flutter run` no app, no mesmo terminal (`r`, `R` e `q` vão
   para o Flutter).

Os argumentos depois de `--` vão para o `flutter run`:

```bash
trama dev -- -d chrome
```

## 4. Edite e salve {#4-edit-and-save}

Abra `screens/lib/home.dart` (ou `lib/trama/screens/home.dart`), mude um
texto e salve. O app mostra a mudança em cerca de um segundo e mantém o
que você digitou no campo.

Uma tela com erro não é servida. O terminal mostra o erro, e o app
mantém a última versão boa até o próximo salvamento corrigir.

Sem servidor, ligue as telas ao app uma vez e deixe o hot reload da sua
IDE mostrar cada save:

```bash
cd app
trama link ../screens
flutter run -t lib/main_dev.dart
```

Em um único pacote, `trama link` sem pasta, na raiz. O `trama link`
escreve `lib/main_dev.dart` fora do git; o `trama unlink` o remove. Veja
[Edições ao vivo](./app/live-edits.md).

## 5. A primeira tela, linha por linha {#5-the-first-screen-line-by-line}

```dart
import 'package:shop_contracts/widgets.dart';
import 'package:trama/widgets.dart';

final class HomeScreen extends Screen {
  HomeScreen() : super('shop/home');

  late final name = state('name', '');

  late final steps = state('steps', [
    {'id': 'run', 'text': 'Run trama dev at the root of the project'},
    {'id': 'edit', 'text': 'Edit screens/lib/home.dart'},
    {'id': 'save', 'text': 'Save it: the app shows the change'},
  ]);

  @override
  Widget build() => SingleChildScrollView(
    padding: const .all(24),
    child: Column(
      crossAxisAlignment: .stretch,
      spacing: 16,
      children: [
        TextField(
          key: const Key('name'),
          bind: name,
          decoration: const InputDecoration(labelText: 'Your name'),
        ),
        Text(
          when(
            name.isEmpty,
            const .literal('Hello!'),
            .literal('Hello, $name!'),
          ).asText,
          style: const TextStyle(fontSize: 24, fontWeight: .bold),
        ),
        Visibility(
          visible: name.isNotEmpty,
          child: const ShopBadge(label: 'New here'),
        ),
        ForEach(
          steps,
          (step) => Text('${step['text']}'),
          key: (step) => step['id'],
        ),
        FilledButton(
          key: const Key('greet'),
          onPressed: ShowToast(message: 'Hello, $name!'),
          child: const Text('Say hello'),
        ),
      ],
    ),
  );
}
```

| Linha | O que faz |
|---|---|
| `import 'package:trama/widgets.dart'` | a DSL. Suas classes têm nomes do Flutter, mas montam um documento, não widgets |
| `class HomeScreen extends Screen` | a tela. `super('shop/home')` é o seu id: `<namespace>/<nome>` |
| `late final name = state('name', '')` | uma chave do estado da tela, com seu valor inicial. `name` é um `StateRef<String>` |
| `TextField(bind: name)` | digitar escreve em `name`; todo nó que lê `name` é reconstruído |
| `when(name.isEmpty, ..., ...).asText` | uma expressão, avaliada no dispositivo. `$name` dentro de uma string acompanha o estado |
| `Visibility(visible: name.isNotEmpty, ...)` | o filho só existe enquanto a condição é verdadeira |
| `ShopBadge(label: ...)` | um componente do seu app, declarado nos contratos e desenhado pelo `ShopBadgeBuilder` |
| `ForEach(steps, ..., key: ...)` | um nó por item de uma lista; a chave mantém a identidade de cada linha |
| `onPressed: ShowToast(...)` | uma ação do seu app, executada pelo `ShowToastHandler` |

O módulo lista a tela:

```dart
import 'package:shop_contracts/contracts.dart';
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

Uma nova tela entra em `screens`. Uma classe `Screen` que nenhum módulo
lista faz a exportação falhar com `unlisted-screen`. Mais em
[Telas e módulos](./reference/screens-and-modules.md).

## 6. Sem o `trama dev` {#6-without-trama-dev}

O `flutter run` sozinho (sem o `trama link`) mostra as telas da última
exportação. Para exportar à mão:

```bash
cd screens
trama export --out ../app/assets/trama
```

Antes de um commit, confira se a exportação está atualizada e rode os
testes:

```bash
trama check --out ../app/assets/trama
dart test
```

O arquivo de CI gerado roda o analyzer, o `trama check` e os testes.

Para gerar o build de release do app, passe `--no-tree-shake-icons`:

```bash
flutter build apk --no-tree-shake-icons
```

As telas enviam ícones como code points, então o Flutter não consegue
reduzir a fonte de ícones. Sem a flag, os builds de Android, iOS e macOS
param com um erro. Um build web não para: ele reduz a fonte em silêncio,
e os ícones das telas aparecem como caixas vazias. Veja
[Gerando o build do app](./reference/flutter-app.md#building-the-app).

## Próximos passos {#next-steps}

- Veja como uma tela vira um widget: [Contratos](./reference/contracts.md).
- Aprenda a DSL: [Telas e módulos](./reference/screens-and-modules.md).
- Adicione o trama a um app que você já tem:
  [Integrando a um app existente](./integrate.md).
- Publique as telas em uma CDN: [Publicar as telas](./guides/publishing.md).
