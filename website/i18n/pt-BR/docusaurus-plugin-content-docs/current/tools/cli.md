---
title: CLI
description: Todos os comandos e opções do executável trama, seus códigos de saída e os códigos do trama check.
---

# Referência da CLI

O executável `trama` vem do pacote `trama_cli`. Ele cria projetos, exporta
e confere as telas de um pacote de telas, serve essas telas ao app em
execução enquanto você edita, grava as capabilities de um app e confere a
configuração. Ele não envia telemetria e usa a rede só através das
ferramentas que executa (`dart`, `flutter`).

## Instalar e executar {#install-and-run}

Globalmente (`~/.pub-cache/bin` precisa estar no `PATH`):

```bash
dart pub global activate trama_cli
trama <command>
```

Ou por projeto, como dev dependency:

```yaml
dev_dependencies:
  trama_cli: ^0.0.5
```

```bash
dart run trama_cli:trama <command>
```

Dentro de um projeto cujo `pubspec.lock` tem o `trama_cli` em outra versão,
o `trama` global executa `dart run trama_cli:trama` ali, então os comandos
sempre combinam com os pacotes do trama do projeto.

| Comando | O que faz |
|---|---|
| [`trama create <name>`](#trama-create) | um projeto Flutter novo cujas telas são escritas com trama, pronto para rodar |
| [`trama dev`](#trama-dev) | exporta as telas a cada save, serve ao app e executa `flutter run` |
| [`trama link`](#trama-link) | liga um base_sdui ao app em debug, fora do git: cada save aparece depois do hot reload, sem servidor |
| [`trama unlink`](#trama-link) | desfaz o `trama link` |
| [`trama export`](#trama-export) | converte as telas em arquivos JSON e um `manifest.json` |
| [`trama check`](#trama-check) | confere se os arquivos exportados estão em dia e reporta o que a exportação encontra, em texto ou JSON |
| [`trama capabilities`](#trama-capabilities) | grava o que uma build do app abre em `capabilities/<version>.json` |
| [`trama doctor`](#trama-doctor) | confere o Flutter e o pub cache no `PATH`, os assets das telas exportadas e o plugin de lint |
| [`trama mcp`](#trama-mcp) | um servidor MCP por stdio com as ferramentas do trama para agentes de IA |

O `trama export` também responde perguntas sobre os contratos sem
exportar: `--describe <file>` grava todo componente, ação, função e
serviço que as telas podem usar, `--schema <file>` grava o JSON Schema dos
documentos, `--form-schemas <dir>` o schema de cada formulário, e
`--validate <file>` confere um documento JSON. Veja
[`trama export`](#trama-export).

`trama help <command>` e `trama <command> --help` mostram o uso.

## `trama create` {#trama-create}

:::warning Um ponto de partida, não uma configuração de produção

O que o `trama create` grava (o template do projeto, o arquivo de CI, o
script de publicação do `--publish`) e os padrões de cache e de
autenticação do trama são um **ponto de partida mínimo, funcional e
seguro para os primeiros testes de usabilidade**. Revise e adapte a
segurança, a autenticação, o armazenamento, as chaves e a operação deles
à sua empresa antes de depender deles. O repositório é público e o uso é
**por sua conta e risco**: o projeto trama **não assume nenhuma
responsabilidade** pela proteção das suas telas ou dos seus dados (por
exemplo, impedir que pessoas de fora da sua empresa baixem as suas telas
para reutilizá-las em outro lugar é tarefa sua).

:::

```text
trama create <name> [--layout three|single] [--ci github|gitlab|none]
                    [--org <com.example>] [--platforms <ios,android,...>]
                    [--sample shop] [--skills]
                    [--publish s3|gcs|azure|firebase|bff]
```

| Opção | O que faz |
|---|---|
| `<name>` | o nome do projeto: um nome de pacote Dart (letras minúsculas, dígitos e `_`, começando com uma letra), que não seja palavra reservada nem um pacote de que o projeto depende. É o namespace das telas |
| `--layout` | `three`: app, contratos e telas em um pub workspace, as telas e o seu módulo (`<name>_module.dart`) em `screens/lib/`. `single`: um único pacote Flutter, com `lib/trama/contracts` e `lib/trama/screens` (as telas e o módulo); essa pasta é só a escolha do template, já que a exportação encontra os módulos em qualquer pasta de `lib/`. Perguntado quando falta |
| `--ci` | o arquivo de CI a gravar: `github` (`.github/workflows/trama.yml`), `gitlab` (`.gitlab-ci.yml`) ou `none`. Perguntado quando falta |
| `--org` | a organização do app, como em `flutter create --org` |
| `--platforms` | as plataformas do app, como em `flutter create --platforms` (padrão: as do `flutter create`) |
| `--sample shop` | adiciona uma mini loja: um catálogo sobre uma API de mentira, uma tela de produto, um formulário com guarda de saída e fragmentos do trama numa página Flutter |
| `--skills` | adiciona as [skills para agentes de IA](./ai-agents.md#skills) em `.claude/skills/` |
| `--publish` | adiciona `scripts/trama_publish.sh`, que publica as telas exportadas e faz rollback: em `s3`, `gcs`, `azure` ou `firebase` com a CLI oficial, ou em `bff`, um [trama_server](./server.md), com `curl` e a sua chave de publicação (`TRAMA_SERVER_URL`, `TRAMA_PUBLISH_KEY`). Com `--ci github` ou `gitlab`, adiciona também um job que publica na branch principal; veja [Publicar numa CDN](../guides/publishing.md) |

Sem um terminal interativo, `--layout` e `--ci` são obrigatórios; se faltar
um, o comando sai com o código 64. O comando executa `flutter create
--empty`, grava os arquivos do trama por cima, formata com `dart format`,
executa `flutter pub get` e exporta as telas para os assets do app. Ele
também adiciona o entitlement de cliente de rede do macOS e a permissão de
cleartext do Android em debug de que o `trama dev` precisa. O projeto passa
em `flutter analyze --fatal-warnings` (com o preset strict do `trama_lint`),
em `trama check` e no seu teste. Os arquivos de cada layout estão listados em
[Primeiros passos](../getting-started.md#2-create-a-project).

O CI gerado executa `dart analyze --fatal-warnings`,
`flutter analyze --fatal-warnings`, `trama check`, os testes e, quando
`capabilities/` já tem arquivos, `trama export --check --capabilities ...
--require-compatible`.

## `trama dev` {#trama-dev}

```text
trama dev [--port <port>] [-- <flutter run arguments>]
```

| Opção | O que faz |
|---|---|
| `--port` | a porta do servidor das telas, `7357` por padrão |
| `--no-run` | exporta e serve sem o `flutter run`: a sua IDE roda o app na sessão de debug dela com `--dart-define=TRAMA_DEV_URL=http://localhost:<porta>`, que os breakpoints da [extensão do VS Code](./vscode.md) precisam; Ctrl+C para |
| `-- <args>` | tudo depois de `--` vai para o `flutter run` (`-- -d chrome`) |

Na raiz de um projeto feito por `trama create` (ou dentro do seu `app/` ou
`screens/`):

1. exporta cada pacote de telas para `assets/trama` do app, e de novo a cada
   save, com um compilador residente (um save leva bem menos de um
   segundo). Só os arquivos que mudaram são gravados;
2. serve `assets/trama` em `http://localhost:<port>`, com os mesmos caminhos
   da produção (`<namespace>/manifest.json`, `<namespace>/files/...`), e
   avisa o app do que mudou com Server-Sent Events em `/events`;
3. executa `flutter run --dart-define=TRAMA_DEV_URL=http://<host>:<port>` no
   app, compartilhando o terminal: `r`, `R` e `q` vão para o Flutter. Quando
   o Flutter termina, o `trama dev` para os watchers, o servidor e os
   compiladores, e sai com o código de saída do `flutter run`. Ele também
   passa `--vmservice-out-file=.dart_tool/trama/vm_service_uri`, onde as
   ferramentas do depurador do [`trama mcp`](#trama-mcp) encontram o app.

Ele encontra o projeto a partir da pasta onde roda: `app/` e `screens/`
(três pacotes, também de dentro de qualquer um deles), um pacote Flutter
cujo `lib/` declara um `TramaModule` (em qualquer pasta), ou um app
Flutter com pacotes de telas (um `pubspec.yaml` e um `lib/` que declara um
`TramaModule` ou um `TramaScreens`) nas suas próprias pastas; quando alguns
deles declaram um `TramaScreens` (um base_sdui), só eles são exportados,
com os seus micro_sdui. Ele exporta de novo quando qualquer arquivo
`.dart` sob o `lib/` de um pacote de telas muda, e também observa os
pacotes de que ele depende por caminho (os contratos) e os micro_sdui de
um base_sdui.

O app lê o servidor através de `TramaDev.sourceOr`, só em builds de debug
(veja [Edições ao vivo](../app/live-edits.md)).
Uma tela com problema não é servida: o terminal imprime os problemas, e o
app mantém a última versão boa sob um aviso fino.

Como o app chega ao servidor depende do dispositivo, o que `-d` nomeia ou,
sem `-d`, o único conectado:

| Dispositivo | Endereço | Como |
|---|---|---|
| web, macOS, Linux, Windows, simulador de iOS | `localhost` | a mesma máquina |
| emulador de Android | `10.0.2.2` | o endereço do computador visto pelo emulador |
| celular Android | `localhost` | o `trama dev` executa `adb reverse tcp:<port> tcp:<port>` (o `adb` de `ANDROID_HOME`, `ANDROID_SDK_ROOT` ou do `PATH`) e o remove no final |
| iPhone, ou um celular Android sem `adb` | o IP do computador na rede local | o servidor escuta na rede e um aviso diz isso: mantenha os dois na mesma rede |

Com vários dispositivos e sem `-d`, ele usa `localhost` e avisa: passe `-d`
para ele escolher o endereço. Um app macOS precisa de
`com.apple.security.network.client` em
`macos/Runner/DebugProfile.entitlements`, e o Android 9 em diante precisa de
`<application android:usesCleartextTraffic="true"/>` em
`android/app/src/debug/AndroidManifest.xml` (só a build de debug).

Os eventos de `/events`, cada um com um `data` em JSON:

| Evento | Quando | Dados |
|---|---|---|
| `ready` | ao conectar | `{"namespaces": [...], "errors": [<error>...]}` |
| `change` | uma exportação mudou telas | `{"namespace": "shop", "screens": ["shop/home"], "removed": []}` |
| `error` | uma exportação falhou | `{"package", "namespace", "exitCode", "message", "problems": [...]}`, os problemas como o `trama check --format json` os dá |
| `fixed` | a exportação seguinte daquele pacote teve sucesso | `{"package", "namespace"}` |

## `trama link` {#trama-link}

```text
trama link [<base_sdui folder>]
trama unlink
```

Na pasta de um app Flutter (um base_app ou um micro_app), liga o
base_sdui da pasta, em debug e fora do git, para que o `flutter run`
mostre cada tela salva depois do hot reload, sem servidor:

1. quando o app ainda não consegue importar o base_sdui (ele não é membro
   do mesmo workspace pub), adiciona-o aos `dependency_overrides` do
   `pubspec_overrides.yaml` do app (ou da raiz do workspace dele), entre
   `# trama link: begin` e `# trama link: end`, e executa
   `flutter pub get`. Ele recusa quando esse arquivo está no git;
2. grava `lib/main_dev.dart`, que chama `TramaDev.link` com o
   `TramaScreens` do base_sdui (e o `basicCatalog` quando ele depende de
   `trama`) e depois o `main` de `lib/main.dart`;
3. adiciona os dois arquivos ao `.gitignore`.

Rode o app com `flutter run -t lib/main_dev.dart` (ou uma configuração de
launch com esse programa). Sem pasta, o próprio app precisa declarar o
`TramaScreens` (um pacote). O base_sdui precisa de um `TramaScreens`
público em uma biblioteca de `lib/`. O `trama unlink` remove
`lib/main_dev.dart` e as linhas entre os marcadores, e executa
`flutter pub get` quando removeu alguma. Veja
[Edições ao vivo](../app/live-edits.md).

## `trama export` {#trama-export}

```text
trama export [--out <dir>] [--previous <file>]
             [--keep <n> | --keep-for <file.json>[,...]]
             [--check | --dry-run] [--watch]
             [--capabilities <file.json>[,...]]
             [--require-compatible] [--summary <file.md>]
             [--schema <file.json>]
             [--manifest-schema <file.json>]
             [--capabilities-schema <file.json>]
             [--report <file.json>]
             [--form-schemas <dir>] [--no-source-map]
trama export --describe <file.json> | --validate <file.json>
```

Na raiz de um pacote de telas, ele varre todo o `lib/` (recursivamente,
em qualquer pasta). Quando uma classe não abstrata estende `TramaScreens`
(um base_sdui), ele exporta exatamente os `modules` dessa classe,
incluindo os dos micro_sdui que ela agrega, e também varre o `lib/` de
cada pacote de que ele depende por caminho ou git que declara telas, então
uma tela de um micro_sdui que nenhum módulo lista também é um erro
`unlisted-screen` (o `source` delas é a URI `package:`). Sem um
`TramaScreens`, ele cria todas as classes não abstratas que estendem
`TramaModule`. Ele converte em JSON as telas que cada módulo lista e grava,
por módulo:

```text
<dir>/<namespace>/manifest.json
<dir>/<namespace>/files/<path>.<hash>.json
<dir>/<namespace>/files/<path>.<hash>.map.json
```

| Opção | O que faz |
|---|---|
| `--out <dir>` | a raiz da saída, `build/trama` por padrão |
| `--previous <file>` | o manifesto publicado antes; mantém os candidatos mais antigos para apps mais antigos. Vale para o módulo do namespace desse manifesto |
| `--keep <n>` | máximo de candidatos por tela, 5 por padrão |
| `--keep-for <files>` | capabilities das versões do app ainda servidas (separadas por vírgula ou repetidas): mantém o candidato mais novo e o mais novo que cada versão abre, nada além disso. Precisa de `--previous`, não vale com `--keep` |
| `--check` | compara com o que há em `--out` e não grava nada; falha quando está desatualizado. Com `--previous`, compara o manifesto mesclado, e os arquivos dos candidatos antigos que ele mantém não contam como sobrando |
| `--dry-run` | planeja a exportação e mostra o que gravaria e removeria em `--out`, sem gravar nada lá; só falha com telas inválidas (código de saída 2). Não vale com `--check` nem com `--watch` |
| `--watch` | observa `lib/` e exporta de novo a cada save (debounce de 200 ms), sem sair em caso de erro. Não vale com `--check` |
| `--capabilities <files>` | `capabilities.json` de versões do app já lançadas (separados por vírgula ou repetidos): reporta qual candidato cada versão abre para cada tela |
| `--require-compatible` | código de saída 3, sem gravar nada, quando uma versão de `--capabilities` ou `--keep-for` abria uma tela do manifesto anterior (`--previous`, ou o que está em `--out`) e agora não abre nenhum candidato dela |
| `--summary <file>` | grava o resumo (telas novas, alteradas e removidas, novos requisitos, bytes) em Markdown; ele sempre é impresso |
| `--schema <file>` | grava um JSON Schema (Draft 2020-12) dos documentos do catálogo do pacote (os catálogos de todos os módulos mesclados com o básico) |
| `--manifest-schema <file>` | grava um JSON Schema do `manifest.json` |
| `--capabilities-schema <file>` | grava um JSON Schema dos arquivos de capabilities |
| `--report <file>` | grava todos os problemas encontrados como JSON, o objeto que o `trama check --format json` imprime |
| `--form-schemas <dir>` | grava o JSON Schema de cada formulário, `<dir>/<screen id>/<form id>.schema.json`; veja [As regras de um formulário para o back-end](../reference/forms-and-lists.md#the-rules-of-a-form-for-the-backend) |
| `--no-source-map` | não grava o mapa de origem (veja abaixo) |
| `--describe <file>` | grava os contratos do catálogo do pacote (componentes com props, variantes, eventos, slots e métodos; ações, funções, serviços) como JSON e sai sem exportar |
| `--validate <file>` | confere um documento JSON de tela contra o catálogo do pacote e os validadores dos seus módulos, mostra os problemas (também em `--report`) e sai sem exportar: 0 válido, 2 inválido, 64 quando o arquivo não existe |
| `--help` | mostra o uso |

`--describe` e `--validate` não exportam: não valem com `--check`,
`--dry-run` nem `--watch`.

**Mapas de origem.** Ao lado de cada tela, `<path>.<hash>.map.json` diz
onde cada passo de ação e cada nó com id foi escrito: o passo pela sua
`location` (o caminho JSON que o runtime dá a ele, como
`root.children[1].on.pressed[0]`), o nó como `@node:<id>`, cada um com até
três lugares `[file, line, column]` do pacote de telas, do mais
interno para fora (um helper, depois a linha que o chamou), mais o
SHA-256 de cada um desses arquivos. Não traz código-fonte, não muda o hash
da tela e não entra no manifesto: publique-o com as telas, e o DevTools do
trama o lê sob demanda; o app nunca o baixa. Um nó aponta para o primeiro
passo dos seus eventos (os widgets da DSL são `const`, então a linha deles
não é gravada). Uma tela sem nada para mapear não ganha arquivo. O
`trama check` compara os mapas como as telas, e um arquivo de tela que sai
leva o mapa junto. `--no-source-map` desliga (por exemplo para a cópia
empacotada no app, cerca de 40% do tamanho das telas); `TramaSourceMap` de
`package:trama_core` os lê.

Nenhuma pasta é especial: módulos e telas podem ficar em qualquer lugar
de `lib/`. Uma classe conta como módulo quando estende `TramaModule`
diretamente ou através de outras classes do pacote (um arquivo part
pertence à sua biblioteca), e a exportação a cria com o seu construtor sem
argumentos: um módulo privado, ou um cujo construtor exige argumentos, é um
erro de uso (código de saída 64). Cada módulo tem o seu namespace, e um
pacote pode ter vários. Todo id de tela começa com o `<namespace>/` do seu
módulo, duas telas de um módulo não compartilham um id, e um módulo lista
pelo menos uma tela. Uma classe não abstrata de `lib/` que estende `Screen`
e que nenhum módulo lista no `screens` é um erro (`unlisted-screen`),
apontado com o seu arquivo: adicione `Name()` ao `screens` de um módulo, ou
torne a classe `abstract`. Para cada tela, a exportação a gera duas vezes
(a saída precisa ser determinística), lê o resultado, valida contra o
`basicCatalog` mesclado com o `catalog` do seu módulo (e os `validators`
do módulo), confere os params de cada navegação, calcula os requisitos e o
SHA-256, e avisa sobre telas acima de 64 KiB e subárvores repetidas. O
`source` de cada tela no manifesto é o arquivo da sua classe, e o `source`
do seu mapa de origem é a linha do seu construtor (`super(id)`).

Os arquivos levam o hash no nome e nunca mudam; só o manifesto é regravado.
A exportação só apaga arquivos que um manifesto anterior do mesmo namespace
listou, e recusa uma pasta que não seja uma exportação. Ela grava
`.dart_tool/trama/export.dart`, que importa os arquivos que declaram os
módulos e chama `runExport(args, [ShopModule(), ...], declared: [...],
package: '...')` de `package:trama/export.dart`; as ferramentas que
envolvem a linha de comando importam a mesma biblioteca (`runExport`,
`parseExportOptions`, `ExportPlanner`, `planModule`,
`generateCatalogSchema`).

| Código de saída | Significado |
|---|---|
| `0` | sucesso |
| `1` | saída desatualizada (`--check`) |
| `2` | tela inválida (erro da DSL, erro de validação, id duplicado, um id fora do namespace, uma tela que nenhum módulo lista...) |
| `3` | uma versão do app perdeu uma tela que abria (`--require-compatible`) |
| `64` | erro de uso (opção desconhecida, nenhum módulo em `lib/`, um módulo privado ou um cujo construtor exige argumentos) |
| `70` | o script gerado não compilou (o pacote de telas tem um erro de compilação) |

## `trama check` {#trama-check}

```text
trama check [--format text|json] [export options]
```

`trama export --check` com as mesmas opções (exceto `--watch`): falha
quando os arquivos exportados em `--out` estão desatualizados, não grava
nada, e reporta o que a exportação encontra nas telas. Erros falham; avisos
só são reportados. Os códigos de saída são os do `trama export`.

`--format text` (o padrão) imprime o que o `trama export --check` imprime;
`--format json` imprime um objeto na saída padrão, para ferramentas:

```json
{
  "version": 1,
  "exitCode": 2,
  "problems": [
    {
      "severity": "error",
      "code": "unknown-prop",
      "message": "...",
      "source": "lib/home.dart",
      "screen": "shop/home",
      "path": "root.children[1].on.pressed[0].screen"
    }
  ]
}
```

`source`, `screen` e `path` (o caminho JSON dentro da tela) aparecem só
quando são conhecidos. O JSON vem do arquivo `--report` que a exportação
grava em `.dart_tool/trama/check.json`.

## `trama capabilities` {#trama-capabilities}

```text
trama capabilities [--host <file:function>] [--app-version <version>] [--out <dir>]
```

| Opção | O que faz |
|---|---|
| `--host` | a função sem argumentos que constrói o `TramaFlutter` do app (ou seu registry), `lib/trama/host.dart:buildTrama` por padrão |
| `--app-version` | o nome do arquivo, sem `.json`; por padrão, a `version` do `pubspec.yaml` |
| `--out` | a pasta dos arquivos de capabilities, `capabilities` por padrão |

Na raiz do app, ele gera `.dart_tool/trama/capabilities_test.dart`, que
chama a função do host, executa com `flutter test` e grava
`<out>/<app version>.json`. Quando os pacotes já estão resolvidos (um
`.dart_tool/package_config.json` no app ou acima dele), roda
`flutter test --no-pub --no-test-assets`, e um `flutter test` simples
quando isso falha. `trama export --capabilities` e `--keep-for`
leem esses arquivos; veja [Compatibilidade](../reference/compatibility.md).

## `trama doctor` {#trama-doctor}

Confere se o Flutter e o `~/.pub-cache/bin` estão no `PATH`, se cada pasta
de telas exportadas em `assets/` está declarada no `pubspec.yaml` do app, e
se o plugin `trama_lint` está habilitado no `analysis_options.yaml` (um
preset em `include:`, o plugin em `plugins:`, ou qualquer um dos dois num
arquivo que ele inclui por caminho). Sai com 1 só em caso de erro. A
última linha, `mcp` (sempre `info`), é a entrada que registra o
[`trama mcp`](#trama-mcp) da pasta atual num cliente MCP.

## `trama mcp` {#trama-mcp}

```text
trama mcp [--project <dir>] [--vm-service <uri>]
```

Executa um servidor MCP por stdio com as ferramentas de
[Agentes de IA](./ai-agents.md#the-mcp-server). `--project` é o
projeto (padrão: a pasta atual): a raiz de um projeto do `trama create`, o
`app/` ou o `screens/` dele, ou um pacote de telas. `--vm-service` é o VM
service de um app rodando para as
[ferramentas do depurador](./ai-agents.md#debugging-the-running-app)
(a URI que o `flutter run` imprime); por padrão elas usam o app que o
`trama dev` executa, que grava a URI em
`app/.dart_tool/trama/vm_service_uri`. Não escreve nada na saída padrão
além do protocolo e para quando o cliente fecha a conexão.

## Códigos do check {#check-codes}

Cada problema do `trama check --format json` tem um `code` estável. Os
mesmos códigos vêm do `tramaValidate` (no app e nos testes) e da exportação.

### Contratos e documentos {#contracts-and-documents}

| Código | Severidade | Significado |
|---|---|---|
| `unknown-component` | erro (aviso com `fallback`) | `type` que não está no catálogo |
| `unknown-variant` | erro | uma `variant` que o componente não declara |
| `unknown-prop` | aviso | uma prop que o componente não declara |
| `variant-prop` | aviso | uma prop que pertence a outro construtor do componente |
| `missing-prop` | erro | falta uma prop obrigatória |
| `prop-type` | erro | uma prop constante do tipo errado |
| `unknown-event` | erro | um evento que o componente não declara |
| `unknown-slot` | erro | um slot que o componente não declara |
| `slot-shape` | erro | uma lista onde o slot aceita um nó, ou o contrário |
| `children` | erro | mais filhos do que o componente aceita, ou um filho `for` onde ele aceita um só |
| `child-type` | erro | um filho de um tipo que o componente não aceita (um `tab` fora de um `tabBar`) |
| `bind-unsupported` | erro | `bind` num componente sem `bind` |
| `unknown-action` | erro | um `do` que não está registrado |
| `missing-arg` | erro | falta um argumento obrigatório |
| `unknown-arg` | aviso | um argumento que a ação não declara |
| `arg-type` | erro | um argumento constante do tipo errado |
| `node-arg` | erro | um argumento que deveria ser um nó (o `child` de um diálogo) e não é um válido |
| `method-unknown` | erro | um passo de método que o componente alvo não tem |
| `target-unknown` | erro | um `target` que não é o id de um nó do documento |
| `unknown-function` | erro | uma função que não está nem no catálogo nem em `functions` |
| `function-arity` | erro | um número errado de argumentos |
| `shadowed-function` | aviso | uma função do documento esconde uma embutida |
| `unknown-identifier` | erro | um nome que não é estado, nem raiz, nem local |
| `unknown-param` | erro | `params.x` não declarado |
| `read-only` | erro | gravar em `env` ou `params` |
| `undeclared-state` | aviso | `set` ou `bind` numa chave de estado que o documento não declara |
| `shared-unknown` | erro | uma chave em `shared` que `state` não declara |
| `sensitive-unknown` | erro | uma chave em `sensitive` que `state` não declara |
| `feed-unknown` | erro | um nome que não é um feed do documento |
| `feed-readonly` | erro | gravar no estado de um feed, que só as páginas dele gravam |
| `recursive-action` | erro ou aviso | uma ação que executa a si mesma por `run`: erro quando sempre faz isso, aviso quando só um ramo faz |
| `return-outside-action` | erro | `return` fora de `actions` e `popRequest` |
| `reserved-key` | aviso | uma chave `$...`, que os leitores ignoram |
| `service-not-constant` | erro | `fetch.service` é uma expressão |
| `unknown-service` | erro | o serviço não está no catálogo |
| `fetch-path` | erro | um caminho que sai da base do serviço: absoluto, com host, segmentos `.` ou `..` (também `%2e%2e`), `\`, `?` ou `#` |
| `navigation-target` | erro | uma navegação sem exatamente um entre `screen`, `route` (ou `child`, nos diálogos), ou com os argumentos de outro destino |
| `invalid-screen` | erro | o `screen` de uma navegação não é um id de tela |
| `route-match` | erro | um `until` constante vazio |
| `screen-missing-param` | erro | a tela de destino exige um param que não foi passado |
| `screen-param-type` | erro | um param constante do tipo errado |
| `screen-unknown-param` | aviso | a tela de destino não declara o param |

### O pacote inteiro {#the-whole-package}

| Código | Severidade | O que dispara |
|---|---|---|
| `duplicate-node-id` | erro | dois nós do JSON gerado com o mesmo id: a mesma `Key` duas vezes, ou um `StatelessWidget` com uma `Key` usado duas vezes |
| `duplicate-node-id` | aviso | um id que o runtime repete: uma `Key` no nó ou dentro do nó de um `ForEach`, ou dentro de um template usado mais de uma vez. Um passo `target` nele falha enquanto ele aparece mais de uma vez |
| `duplicate-item-key` | aviso; erro quando a lista é uma constante de 2+ itens | um `key:` de `ForEach` que não lê nem o item nem o índice |
| `unknown-screen` | erro | um `screen` constante de uma navegação (ou de um diálogo que abre uma tela) do namespace do módulo que a exportação não produz |
| `unknown-screen` | aviso | um `until` constante com o mesmo problema; o app pode nomear uma rota própria assim |
| `requires-grew` | aviso | com `--capabilities` ou `--keep-for`: uma versão listada abria a tela e não abre nenhum candidato dela agora (sem `--require-compatible`). Sem versões do app: uma tela cujo candidato mais novo exige mais do que o mais novo do manifesto publicado, e nenhum candidato mantido cobre isso |
| `lost-screen` | erro | com `--require-compatible`, uma versão do app não abre nenhum candidato de uma tela que abria (código de saída 3) |
| `out-of-date` | erro | um arquivo em `--out` está faltando, diferente ou sobrando; execute `trama export` |

A navegação é conferida só contra as telas do mesmo namespace: telas de
outro namespace pertencem a outro módulo ou pacote, e destinos `route` são
rotas do app.

### A exportação em si {#the-export-itself}

| Código | O que significa |
|---|---|
| `dsl` | a DSL lançou um erro ao gerar a tela, ou o construtor de uma tela lançou um erro quando o módulo a criou (uma `AuthorException`) |
| `load` | o getter `namespace` ou `screens` de um módulo lançou um erro |
| `format` | o JSON gerado não segue o protocolo (uma expressão inválida, por exemplo) |
| `id` | um id de tela inválido |
| `duplicate-id` | duas telas de um módulo têm o mesmo id |
| `namespace` | um namespace de módulo inválido, ou um id de tela que não começa com o namespace do seu módulo |
| `duplicate-namespace` | dois módulos do pacote têm o mesmo namespace |
| `no-screens` | um módulo não lista nenhuma tela |
| `unlisted-screen` | uma classe não abstrata de `lib/` estende `Screen` e nenhum módulo a lista no `screens` |
| `non-deterministic` | duas gerações da mesma tela diferem |
| `validator` | um `TramaValidator` dos `validators` de um módulo lançou um erro |
| `size` | uma tela acima de 64 KiB (aviso) |
| `repeated-subtree` | uma subárvore JSON de 300 bytes ou mais repetida duas ou mais vezes (aviso; use `ForEach`, uma `NamedAction` ou uma `DocFunction`) |
| `usage`, `compile-error`, `export-failed` | códigos de saída 64 e 70, ou uma falha que nada mais explica |
