---
title: Compatibilidade e versões
description: Requisitos, capabilities, candidatos e as flags de exportação que mantêm versões antigas do app abrindo telas.
---

# Compatibilidade e versões

As telas mudam todo dia; os apps atualizam quando os usuários querem. O
trama mantém os dois funcionando juntos: cada tela exportada diz o que
requer, cada app sabe o que consegue abrir, e o manifesto guarda versões
mais antigas de uma tela para os apps mais antigos.

## O que tem versão {#what-has-a-version}

| O quê | Formato | Onde aparece |
|---|---|---|
| pacotes | SemVer, os seis sempre na mesma versão | `pubspec.yaml` |
| protocolo do documento | inteiro `sdui`: o protocolo do SDK que exportou a tela | toda tela exportada |
| gramática das expressões | inteiro `expr`: a menor gramática de que a tela precisa | `requires.expr` |
| formato do manifesto | inteiro `manifest` | `manifest.json` |
| componentes, ações, funções e serviços | inteiro `version` por spec, `1` por padrão | `requires` e `capabilities.json` |

Aumente a `version` de um spec (o `int get version` da classe de um
componente ou de uma ação) quando telas novas dependem de uma mudança
(um parâmetro novo, um evento novo, um argumento novo). Prefira adicionar
parâmetros opcionais a mudar o significado dos que já existem.

## O manifesto {#the-manifest}

A exportação escreve um manifesto por módulo (cada módulo tem o seu
namespace); o `source` de uma tela é o arquivo da sua classe:

```json
{
  "manifest": 1,
  "namespace": "shop",
  "package": "shop_screens",
  "screens": [
    {
      "id": "shop/order_details",
      "source": "lib/orders/order_details_screen.dart",
      "params": {"orderId": {"required": true, "type": "string"}},
      "candidates": [
        {
          "file": "files/order_details.fca6291f0326.json",
          "hash": "fca6291f032687e35c2e169c66f0aae1ed897094098bfca35479526b221608ee",
          "bytes": 9390,
          "requires": {
            "sdui": 1, "expr": 1,
            "components": {"column": 1, "shop.orderLine": 1, "text": 1},
            "actions": {"fetch": 1, "push": 1, "shop.toast": 1},
            "functions": {"isEmpty": 1, "shop.money": 1},
            "services": {"shop.orders": 1}
          }
        }
      ]
    }
  ]
}
```

- Os **requisitos** listam o protocolo, a gramática e a versão de cada
  componente, ação, função e serviço que a tela usa (um nó com `fallback`
  não requer o seu componente). A exportação escreve o menor `expr` de que
  a tela precisa, então uma tela que não usa nada novo continua abrindo em
  apps mais antigos.
- As **capabilities** (`registry.capabilities`) dizem o que uma versão do
  app suporta. O JSON delas é o `capabilities.json` que a exportação lê.
- Os **candidatos** são as versões de uma tela, da mais nova para a mais
  antiga. O app abre o primeiro cujo `requires` ele satisfaz
  (`entry.select(capabilities)`); `requires.missingFrom(capabilities)`
  diz o que falta (`component shop.orderLine v2`). Uma categoria de
  `requires` que o app não conhece falha fechada: o candidato não é aberto.

Os arquivos levam o hash no nome e nunca mudam; só o manifesto é
reescrito. Publicar é copiar a pasta: os arquivos novos primeiro, o
manifesto por último.

## Estratégias de compatibilidade {#compatibility-strategies}

O trama não promete um prazo de vida para versões antigas do app. Cada
empresa escolhe por quanto tempo as atende e quando pede uma atualização;
estas peças são todas opcionais e se combinam:

| Estratégia | O que resolve | Como ligar |
|---|---|---|
| Candidatos por capabilities (padrão) | um app antigo abre a versão mais nova de uma tela que ele suporta | `--previous` com `--keep <n>`; nada no app |
| Armazenamento versionado | o manifesto guarda, para cada versão do app ainda atendida, o candidato mais novo que ela abre, e nada além disso | `--previous` com `--keep-for caps/app-3.1.json,caps/app-4.0.json`; apagar um arquivo libera os candidatos daquela versão na próxima exportação |
| Gate de compatibilidade | o CI falha antes de publicar um manifesto que tira de uma versão atendida uma tela que ela abria | `--require-compatible` (código de saída `3`, nada é escrito) com `--capabilities` ou `--keep-for` |
| Negociação no servidor | um back end seu escolhe o candidato de cada app | o app lê através do `CapabilitiesHeader`; o servidor responde com `manifest.select(capabilities)` |
| Fallback de nó | uma tela usa um componente novo e ainda abre, com o mesmo candidato, em apps que não o têm | `Fallback(child:, fallback:)` no DSL, `"fallback"` no JSON |
| Cópia embarcada | sem rede, ou sem candidato compatível no remoto | `bundled:` (assets embarcados no binário) |
| Atualização forçada | não sobrou nada que o app abra | `errorBuilder` e `onError` recebem um `TramaLoadError` do tipo `version` com `missing`; o app mostra a sua tela de atualização |

### 1. Escreva as capabilities de cada versão {#1-write-the-capabilities-of-each-release}

Cada versão do app escreve o que ela abre. Na raiz do app:

```bash
trama capabilities                       # capabilities/<version of pubspec.yaml>.json
trama capabilities --app-version app-4.0 --out ../caps
```

O `trama capabilities` gera `.dart_tool/trama/capabilities_test.dart`, que
chama o `buildTrama()` de `lib/trama/host.dart` (ou `--host
<file.dart>:<function>`, uma função sem argumentos que devolve o
`TramaFlutter` ou o registry dele), e o executa com `flutter test` (sem
`pub get` e sem os assets de teste quando os pacotes já estão resolvidos). Um
teste seu pode fazer o mesmo com
`jsonEncode(registry.capabilities.toJson())`. Faça commit dos arquivos: a
pasta de capabilities é a lista das versões do app que você ainda atende.

### 2. Exporte contra elas no CI {#2-export-against-them-in-ci}

```bash
trama export --out build/trama \
  --previous published/shop/manifest.json \
  --keep-for caps/app-3.1.json,caps/app-4.0.json \
  --require-compatible \
  --summary summary.md
```

- `--previous` é o manifesto publicado antes (baixe-o do CDN). A
  exportação mantém os candidatos mais antigos dele cujos requisitos
  diferem, mesmo um com o mesmo arquivo: subir a `version` de um spec sem
  mudar uma tela gera o mesmo arquivo com mais requisitos, e os apps que o
  abriam continuam abrindo a entrada antiga.
- `--keep <n>` mantém até `n` candidatos por tela (5 por padrão);
  `--keep-for` em vez disso mantém o candidato mais novo e o mais novo que
  cada versão listada abre, e nada além disso.
- `--capabilities` só reporta, por tela, qual candidato cada versão listada
  abre.
- `--require-compatible` falha com código de saída `3`, sem escrever nada,
  quando uma versão listada abria uma tela do manifesto anterior e não
  abriria nenhum candidato dela agora (`lost-screen`).
- Sem ele, o aviso `requires-grew` aponta cada versão listada que abria uma
  tela e não abriria nenhum candidato dela agora.
- Sem nenhuma versão do app listada, o `requires-grew` estima: avisa quando
  o candidato mais novo precisa de mais do que o publicado e nenhum
  candidato mantido cobre isso, como se os apps tivessem exatamente o que o
  candidato publicado pedia. Liste as versões lançadas com
  `--capabilities` para saber só das perdas reais.

O relatório de compatibilidade tem esta cara:

```text
trama: compatibility with 2 app versions:
  shop/order_details
    app 2.0: newest, fca6291f0326
    app 1.0: no candidate; missing component shop.orderLine v1, service shop.orders v1
```

Um job do GitHub Actions para o pacote de telas:

```yaml
jobs:
  screens:
    runs-on: ubuntu-latest
    defaults: {run: {working-directory: screens}}
    steps:
      - uses: actions/checkout@v4
      - uses: dart-lang/setup-dart@v1
      - run: dart pub get
      - run: dart analyze --fatal-warnings
      - run: dart test
      - run: curl -fsSL https://cdn.example.com/trama/shop/manifest.json -o published.json
      - run: >
          dart run trama_cli:trama export --out build/trama --previous published.json
          --keep-for caps/app-1.0.json,caps/app-2.0.json --require-compatible
          --summary summary.md
      - if: github.event_name == 'pull_request'
        run: gh pr comment ${{ github.event.number }} --body-file summary.md
      - if: github.ref == 'refs/heads/main'
        run: aws s3 sync build/trama/shop s3://my-cdn/trama/shop
```

Se você faz commit da exportação (telas embarcadas), rode
`trama check --out <assets>` no CI.

### 3. Recorra a um fallback dentro da tela {#3-fall-back-inside-a-screen}

```dart
Fallback(
  child: Rating(stars: const .literal(4)),
  fallback: const Text('4 / 5'),
)
```

O componente do `child` não é requerido pelo manifesto, e a exportação
reporta `unknown-component` como aviso em vez de erro. Um candidato só
atende apps antigos e novos.

### 4. Peça uma atualização {#4-ask-for-an-update}

Quando nenhum candidato abre e não há cópia embarcada, o carregamento
falha com um `TramaLoadError` do tipo `ErrorKind.version`, cujo `missing`
lista o que falta ao app:

```dart
TramaScreen(
  'shop/home',
  errorBuilder: (context, error) =>
      error is TramaLoadError && error.kind == ErrorKind.version
          ? const UpdateAppView()
          : const RetryView(),
)
```

## Negociação no servidor {#server-negotiation}

Quando um back end seu serve os manifestos, ele pode responder a cada app
com o candidato que ele abre. O app envia o hash das suas capabilities:

```dart
final registry = (TramaWidgets()..use(materialComponents)).freeze();
final trama = TramaFlutter(
  registry: registry,
  remote: CapabilitiesHeader(
    HttpTramaSource(Uri.parse('https://bff.example.com/trama/')),
    registry.capabilities,
  ),
);
```

Toda requisição de manifesto leva `x-trama-capabilities: <hash>`, o
`Capabilities.hash` (SHA-256 do JSON das capabilities com chaves
ordenadas e sem espaços). Um servidor Dart indexa os arquivos de
capabilities das suas versões lançadas por esse hash:

```dart
final released = [
  for (final file in Directory('caps').listSync().whereType<File>())
    Capabilities.fromJson(jsonDecode(file.readAsStringSync()) as Map<String, Object?>),
];
final byHash = {for (final app in released) app.hash: app};

Manifest manifestFor(Manifest published, String? hash) {
  final app = byHash[hash];
  return app == null ? published : published.select(app);
}
```

O `select` deixa cada tela com o candidato que aquele app abre, ou só com o
mais novo quando ele não abre nenhum (assim o app reporta o que lhe
falta). Um servidor em outra linguagem valida os arquivos com os JSON
Schemas de `trama export --manifest-schema` e `--capabilities-schema`, e
aplica a mesma regra: o primeiro candidato cujo `requires` o app satisfaz,
sendo que uma chave de `requires` que ele não conhece significa que o
candidato não abre.

### Um back-end que exige um token {#back-end-with-a-token}

Quando `bff.example.com` só responde a usuários logados, envolva a fonte
em um `BearerAuthSource`. Ele pede ao app o token atual antes de cada
leitura e o envia como `authorization: Bearer <token>`; ele se combina com
o `CapabilitiesHeader` em qualquer ordem:

```dart
final registry = (TramaWidgets()..use(materialComponents)).freeze();
final trama = TramaFlutter(
  registry: registry,
  remote: BearerAuthSource(
    CapabilitiesHeader(
      HttpTramaSource(Uri.parse('https://bff.example.com/trama/')),
      registry.capabilities,
    ),
    token: () => auth.accessToken,  // null when signed out: no header
    onUnauthorized: auth.refresh,   // runs once on a 401
  ),
);
```

O servidor confere o token e responde `401 Unauthorized` quando ele está
ausente, expirado ou inválido. O `HttpTramaSource` transforma o `401` em um
`SourceUnauthorized`; o `BearerAuthSource` então chama `onUnauthorized`
uma vez (leituras concorrentes compartilham essa chamada), pede o token de
novo e repete a leitura uma vez. Um segundo `401` é uma leitura que falhou
como qualquer outra: o app abre o manifesto do cache, depois a cópia
embarcada, e o `SourceUnauthorized` fica nos `attempts` do `ScreenLoaded`
ou do `TramaLoadError`. Uma fonte sua (sobre o `package:http` na web)
lança `SourceUnauthorized` em um `401`, ou passa `isUnauthorized:` para
reconhecer o próprio erro. `header:` e `scheme:` mudam o nome do header e
o prefixo `Bearer`.

O token só viaja na requisição: ele não está no `SourceUnauthorized`, nas
observações, nos logs nem no cache. O token vai junto também nas leituras
dos arquivos de tela; quando eles são servidos por um CDN público, faça o
back-end redirecionar essas leituras em vez de guardá-las em cache por
usuário.

## Quando o protocolo muda {#when-the-protocol-changes}

O SDK lê apenas o protocolo com o qual foi construído; não existem
conversores de formatos mais antigos. Quando o trama passa para um
protocolo novo, atualize as telas, exporte com o SDK novo e continue
publicando a pasta de manifesto antiga (ou os candidatos antigos, com
`--keep-for`) para as versões do app que você ainda atende, ou peça a esses
usuários que atualizem. Os recursos novos chegam pelo `requires`, não por
um `sdui` novo.

O que o próprio trama promete entre versões está em
[Estabilidade](./stability.md).
