---
title: De onde vêm as telas
description: Como os arquivos do trama export chegam ao app (empacotados nos assets, de uma CDN ou do trama_server), quem os publica e o que fica no app.
---

# De onde vêm as telas

Até aqui o app leu as telas dos próprios assets, então uma tela nova
ainda precisava de um novo build do app. Esta seção tira os arquivos de
dentro do app: você publica, e os apps instalados carregam a versão nova.
**Ao fim desta página** você conhece os três lugares de onde um app lê
telas e qual configuração serve para você; as próximas páginas montam
cada uma.

O app nunca compila uma tela. O base_sdui exporta as suas telas para um
manifest e alguns arquivos JSON por namespace, e o app lê esses arquivos
enquanto roda.

```mermaid
flowchart LR
  base["base_sdui<br/>TramaScreens"] -->|"trama export<br/>(CI)"| files["manifest.json + files/<br/>por namespace"]
  files -->|"build das lojas"| bundled[("bundled<br/>assets do app")]
  files -->|"publicação"| remote[("remote<br/>CDN ou trama_server")]
  remote --> app["base_app<br/>TramaFlutter"]
  bundled --> app
  app <--> cache[("cache<br/>entre execuções")]
```

## As três fontes {#the-three-sources}

O `TramaFlutter` lê arquivos por caminho (`shop/manifest.json`,
`shop/files/home.<hash>.json`) por meio de três fontes:

- **`remote`**: onde a exportação é publicada (uma CDN, um servidor);
- **`bundled`**: a cópia nos assets do app, aberta quando o remote falha
  ou não tem uma versão que este app consiga abrir;
- **`cache`**: manifests e arquivos mantidos entre execuções.

No Android, iOS e desktop, o `package:trama_core/io.dart` tem adaptadores
prontos:

```dart
import 'dart:io';

import 'package:trama_core/io.dart';

TramaFlutter buildTrama(Directory cacheDir, List<int> cacheKey) => TramaFlutter(
  registry: (TramaWidgets()..use(materialComponents)).freeze(),
  remote: TramaDev.sourceOr(
    HttpTramaSource(Uri.parse('https://cdn.example.com/trama/')),
  ),
  bundled: const AssetSource('assets/trama'),
  // A chave vem do keystore da plataforma: veja
  // delivery/loading-and-cache.md#encrypted-cache.
  cache: StorageCache(
    FileStorage(Directory('${cacheDir.path}/trama')),
    key: cacheKey,
  ),
);
```

Na web, escreva um `TramaSource` sobre o `package:http`. A ordem de
carregamento e a checagem do hash estão em
[Carregamento, cache e fallback](./loading-and-cache.md).

## Três arranjos {#setups}

O mesmo app cresce por três arranjos sem mudar as telas:

| Arranjo | O app lê | Uma tela nova chega aos usuários | Serve para |
|---|---|---|---|
| Só empacotada | `assets/trama/` | na próxima versão nas lojas | testar o trama, telas que mudam junto com o app |
| Empacotada + CDN | um bucket ou CDN, depois o cache, depois os assets | depois de uma publicação, sem passar pelas lojas | telas públicas, marketing, fluxos que você ajusta com frequência |
| Empacotada + [trama_server](../tools/server.md) | o servidor com um token (`BearerAuthSource`), depois o cache, depois os assets | depois de publicar no servidor | telas que só usuários logados devem baixar |

A cópia empacotada continua em todos os arranjos: é o que uma instalação
nova abre offline, e a reserva quando a fonte remota falha.

## Quem publica {#who-publishes}

O pacote de telas (o **base_sdui**) exporta e publica, normalmente no
CI. Quando vários times escrevem telas, cada um no seu pacote, ele
continua sendo o único que publica: agrega os pacotes dos times e uma
execução de CI envia todos os namespaces ([Arquitetura](../architecture.md),
na seção 5).

- Cada namespace tem o seu `manifest.json`; os nomes dos arquivos levam o
  hash deles, então uma tela que não mudou mantém o seu arquivo, e uma
  publicação que mudou as telas de um time não muda nada para os outros.
- Dois módulos nunca podem dividir um namespace: a exportação falha.
- A exportação mantém candidatos mais antigos de cada tela para as
  versões do app que não conseguem abrir a mais nova
  ([Compatibilidade](../reference/compatibility.md)).

Como publicar: [Publicar numa CDN](../guides/publishing.md) e
[trama_server](../tools/server.md).

## A cópia empacotada {#bundled-copy}

O app leva uma cópia das telas em `assets/trama/` para o primeiro uso
offline. Quando o base_sdui fica no mesmo repositório, a exportação dele
escreve ali. Quando fica em outro repositório, o CI do app baixa a pasta
no ar de cada namespace (o `manifest.json` e os arquivos que ele lista)
para `assets/trama/<namespace>/` antes do build das lojas.

## Enquanto você desenvolve {#while-you-develop}

Em um build debug, o `TramaDev.sourceOr` toma o lugar da fonte remota: as
telas vêm do base_sdui ligado ao app, exportadas de novo em memória a
cada hot reload, ou do servidor do `trama dev`. Nada disso fica nos
builds de release. Veja [Edições ao vivo](../app/live-edits.md).

## Próximo passo {#next}

[Carregamento, cache e fallback](./loading-and-cache.md): a ordem em que
o app tenta as três fontes, e o cache entre execuções.
