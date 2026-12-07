---
title: Primeiros passos
description: Instale a CLI do trama, crie um projeto com trama create, rode com trama dev e entenda a primeira tela.
---

# Primeiros passos

Em cinco minutos você terá um app Flutter cuja tela inicial é escrita com o
trama, rodando num dispositivo e mudando enquanto você salva.

## Requisitos {#requirements}

- Flutter 3.50 ou mais novo (Dart 3.14 ou mais novo).
- `~/.pub-cache/bin` no seu `PATH`, para o comando `trama` ativado
  globalmente (o `dart pub global activate` avisa quando não está).

## 1. Instale a CLI {#1-install-the-cli}

```bash
dart pub global activate trama_cli
trama --help
```

Dentro de um projeto, o `trama` global roda a versão do `trama_cli` do
`pubspec.lock` do projeto quando ela difere da sua, então os comandos
sempre combinam com os pacotes trama do projeto. Sem a ativação global,
todo comando também roda como `dart run trama_cli:trama <comando>` a partir
de um pacote que tenha o `trama_cli` nas `dev_dependencies`.

## 2. Crie um projeto {#2-create-a-project}

```bash
trama create shop
```

Ele faz duas perguntas, que as opções respondem no lugar:

| Pergunta | Opção | Valores |
|---|---|---|
| O layout | `--layout` | `three`: três pacotes (app, contratos, telas) num pub workspace. `single`: um pacote Flutter |
| O arquivo de CI | `--ci` | `github` (`.github/workflows/trama.yml`), `gitlab` (`.gitlab-ci.yml`) ou `none` |

Sem um terminal interativo (um CI, um script), as duas opções são
obrigatórias. `--org` e `--platforms` vão para o `flutter create`, e
`--sample shop` adiciona uma mini loja: uma lista sobre uma API falsa, uma
tela de produto, um formulário com guarda de saída e fragmentos trama
dentro de uma página Flutter.

```bash
trama create shop --layout three --ci github --sample shop
```

O `trama create` roda `flutter create --empty`, escreve os arquivos do
trama por cima, formata, roda `flutter pub get` e exporta as telas para os
assets do app, então o primeiro `flutter run` já as abre, até offline.

O nome do projeto é um nome de pacote Dart (letras minúsculas, dígitos e
`_`). Ele também é o namespace das telas (`shop/home`) e, em lowerCamelCase,
o namespace dos componentes, ações e serviços dos contratos (`myShop.badge`
para `my_shop`).

### Três pacotes (`--layout three`) {#three-packages---layout-three}

```text
shop/
  pubspec.yaml                  workspace: app, contracts, screens
  analysis_options.yaml         trama_lint strict; cada pacote o inclui
  README.md
  .github/workflows/trama.yml   ou .gitlab-ci.yml, ou nada
  contracts/
    lib/contracts.dart          shop.badge, shop.toast, shop.api e shopCatalog
    lib/widgets.dart            ShopBadge(...) e toast(...) para a DSL
  screens/
    lib/catalog.dart            o catálogo contra o qual a exportação confere
    lib/screens/home.dart       a primeira tela
    test/home_test.dart         a tela numa TramaSession, sem Flutter
  app/
    lib/main.dart
    lib/trama/host.dart         buildTrama(), a raiz de composição
    lib/trama/badge.dart        o builder de shop.badge
    lib/trama/toast.dart        a ação shop.toast, feita pelo app
    assets/trama/shop/          a primeira exportação
```

### Um pacote (`--layout single`) {#one-package---layout-single}

```text
shop/
  pubspec.yaml                  o app Flutter
  analysis_options.yaml
  lib/main.dart
  lib/trama/host.dart           buildTrama()
  lib/trama/badge.dart
  lib/trama/toast.dart
  lib/trama/contracts/contracts.dart
  lib/trama/contracts/widgets.dart
  lib/trama/catalog.dart        o catálogo contra o qual a exportação confere
  lib/trama/screens/home.dart   a primeira tela
  test/home_test.dart
  assets/trama/shop/            a primeira exportação
```

O `trama export` lê `lib/trama/screens/` quando o pacote não tem
`lib/screens/`. Os contratos e as telas ficam dentro do app, mas ainda
assim nunca importam o Flutter: a exportação os roda na Dart VM.

Escolha três pacotes quando as telas puderem um dia ser publicadas por um
pipeline separado (ou por outro time), e um pacote para começar pequeno. Os
dois layouts passam no `flutter analyze --fatal-warnings` com o preset
strict do `trama_lint`, no `trama check` e no teste deles.

## 3. Rode com `trama dev` {#3-run-it-with-trama-dev}

Na raiz do projeto (ou dentro de `app/` ou `screens/`):

```bash
cd shop
trama dev
```

O `trama dev`:

1. exporta todos os pacotes de telas para o `assets/trama` do app, e de
   novo a cada save (com um compilador residente, então um save leva bem
   menos de um segundo);
2. serve o `assets/trama` em `http://localhost:7357`, com os mesmos
   caminhos da produção, e avisa o app do que mudou;
3. roda `flutter run --dart-define=TRAMA_DEV_URL=http://<host>:<porta>` no
   app, compartilhando o terminal: `r`, `R` e `q` vão para o Flutter.

Os argumentos depois de `--` vão para o `flutter run`, e `--port` muda a
porta:

```bash
trama dev -- -d chrome
trama dev --port 8080
```

O app lê o servidor pelo `TramaDev.sourceOr` no `lib/trama/host.dart`,
só em builds de debug. Como ele alcança o computador a partir de um
emulador ou de um celular está na [referência da CLI](./reference/cli.md#trama-dev).

## 4. Edite e salve {#4-edit-and-save}

Abra `screens/lib/screens/home.dart` (ou `lib/trama/screens/home.dart`),
mude um texto e salve. O app mostra a mudança em cerca de um segundo e
mantém o que você digitou no campo: as telas abertas carregam de novo e
mantêm o estado quando a nova versão é compatível.

Uma tela com problema não é servida. O terminal lista o problema, e o app
mantém a última versão boa sob um fino aviso amarelo até o próximo save
corrigir.

## 5. A primeira tela, explicada {#5-the-first-screen-explained}

```dart
import 'package:shop_contracts/widgets.dart';
import 'package:trama/widgets.dart';

/// What the field holds; the text and the button read it.
final name = state('name', '');

/// The steps listed below, each with the `id` that keys it.
final steps = state('steps', [
  {'id': 'run', 'text': 'Run trama dev at the root of the project'},
  {'id': 'edit', 'text': 'Edit screens/lib/screens/home.dart'},
  {'id': 'save', 'text': 'Save it: the app shows the change'},
]);

final screen = Screen(
  id: 'shop/home',
  build: () => SingleChildScrollView(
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
          when(name.isEmpty, 'Hello!', 'Hello, $name!'),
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
          onPressed: toast('Hello, $name!'),
          child: const Text('Say hello'),
        ),
      ],
    ),
  ),
);
```

- **`import 'package:trama/widgets.dart'`** é a DSL. As classes dela têm os
  nomes e parâmetros do Flutter, mas constroem um documento, não widgets. O
  arquivo nunca importa o Flutter.
- **`state('name', '')`** declara uma chave do estado da tela com o valor
  inicial. `name` é uma referência tipada (`StateRef<String>`): lê-la num
  widget cria uma expressão que o app avalia no dispositivo.
- **`Screen(id: 'shop/home', build: ...)`** é a tela. O id é
  `<namespace>/<caminho do arquivo>`; o `final screen` de nível superior é
  o que o `trama export` procura em cada arquivo de `lib/screens/`.
- **`TextField(bind: name)`** lê e escreve o estado: digitar muda `name`, e
  todo nó que lê `name` se reconstrói.
- **`when(name.isEmpty, 'Hello!', 'Hello, $name!')`** é uma expressão. O
  `$name` dentro de uma string Dart interpola a expressão, então o texto
  acompanha o campo. `==` numa expressão não é permitido; use `.eq()`.
- **`Visibility(visible: name.isNotEmpty, ...)`** mostra um nó apenas
  enquanto a condição é verdadeira.
- **`ShopBadge`** é um componente do seu app: o spec dele está nos
  contratos, o builder em `app/lib/trama/badge.dart`.
- **`ForEach(steps, ..., key: ...)`** repete um nó para cada item de uma
  lista no estado; a chave mantém a identidade de cada linha quando a lista
  muda.
- **`onPressed: toast(...)`** executa uma ação do seu app, a `shop.toast`,
  declarada nos contratos e feita por `app/lib/trama/toast.dart`.

O JSON exportado está em `app/assets/trama/shop/files/home.<hash>.json`; o
[guia do protocolo](./guides/protocol.md) explica cada chave.

## 6. Sem o `trama dev` {#6-without-trama-dev}

O `flutter run` sozinho mostra as telas da última exportação. Exporte-as
para o app e rode de novo:

```bash
cd screens
trama export --out ../app/assets/trama
```

No layout de pacote único, rode `trama export --out assets/trama` na raiz.
Antes de um commit, confira se a exportação está em dia e rode os testes:

```bash
trama check --out ../app/assets/trama
dart test
```

O arquivo de CI gerado roda `dart analyze --fatal-warnings`,
`flutter analyze --fatal-warnings`, `trama check`, os testes e, quando o app
já tem arquivos em `capabilities/`, `trama export --check --capabilities ...
--require-compatible`.

## 7. Publique as telas {#7-publish-the-screens}

O app abre as telas de `assets/trama`. Para mudá-las sem uma nova versão do
app, envie essa pasta para um CDN e, no `buildTrama()`, passe ao
`TramaDev.sourceOr` um `TramaSource` que leia dele, no lugar do
`AssetSource`; os assets continuam como `bundled`, a cópia que abre
offline. Veja [Integrar a um app existente](./integrate.md#where-screens-come-from)
para uma source por HTTP e o cache, e
[Compatibilidade e versões](./guides/compatibility.md) para manter
funcionando as versões antigas do app.

## Próximos passos {#next-steps}

- Construa um app inteiro, de um formulário à publicação:
  [Construa um app do zero](./tutorials/index.md).
- Adicione uma tela, um componente, uma ação ou um serviço:
  [Na mão, passo a passo](./by-hand/index.md).
- Aprenda a DSL: [Escrevendo telas](./guides/dsl.md),
  [Ações](./guides/actions.md),
  [Navegação e diálogos](./guides/navigation.md).
- Ligue as regras de lint no seu editor: [Lint](./reference/lint.md).
