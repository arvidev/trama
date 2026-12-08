---
title: Carregamento, cache e fallback
description: Como o app escolhe a versão de uma tela que consegue abrir, guarda manifestos e arquivos entre execuções, criptografa o cache e envia um token a um back-end que exige um.
---

# Carregamento, cache e fallback

O que acontece entre `TramaScreen('shop/home')` e o documento na tela:
qual fonte é lida, o que é guardado, qual versão é escolhida e o que
acontece quando a rede falha. As três fontes são apresentadas em
[De onde vêm as telas](./where-screens-come-from.md).

## Como uma tela é carregada {#loading-cache-and-fallback}

```mermaid
flowchart TD
  start["TramaScreen('shop/home')<br/>repository.load(shop/home)"] --> mem{"manifest de shop em memória,<br/>mais novo que manifestMaxAge?"}
  mem -->|sim| cand
  mem -->|não| remote{"remoto<br/>shop/manifest.json"}
  remote -->|lido| saved["guardado no cache"] --> cand
  remote -->|falhou| cached["o cache<br/>último manifest visto"] --> cand
  cand["candidato: o mais novo cujo<br/>requires cabe em registry.capabilities"] --> hit{"arquivo no cache?<br/>shop/files/home.#lt;hash#gt;.json"}
  hit -->|sim| doc["a tela"]
  hit -->|não| fetch["arquivo remoto<br/>SHA-256 conferido, guardado no cache"] --> doc
  cand -.->|"nada utilizável"| bundled["o mesmo sobre bundled<br/>manifest e arquivos"]
  bundled -.->|"ainda nada"| err["TramaLoadError<br/>tipo load, ou version com missing"]
```

- O cache é criptografado (AES-256-GCM) com uma chave que o app guarda no
  keystore da plataforma; veja [O cache criptografado](#encrypted-cache).
- Os arquivos têm o hash no nome e nunca mudam, então o cache nunca serve
  uma tela velha; só o manifesto é lido de novo (`manifestMaxAge`, 5
  minutos por padrão). O `StorageCache` guarda o `ETag` de cada manifesto,
  então a primeira leitura de uma nova execução do app manda
  `If-None-Match` e um `304` mantém o manifesto do cache sem baixá-lo
  (o `HttpTramaSource` responde com `SourceResponse.notModified` e sem
  bytes).
- Uma tela que precisa de uma versão de componente, ação, função ou
  serviço que o app não tem é pulada em favor de um candidato mais antigo
  (a exportação os mantém) e depois da cópia embarcada.
- `repository.expire()` esquece os manifestos em memória (pull to refresh,
  depois de um deploy); `repository.load(id)` pré-carrega uma tela.
- O cache é podado: logo depois que um manifesto novo é salvo no cache, o
  repositório apaga os arquivos em cache de que este app não precisa mais.
  Ele mantém, para cada tela de cada manifesto em cache, o candidato que
  este app escolhe com as suas capabilities, e também os arquivos das telas
  carregadas desde que o app abriu. Não há limite de tamanho, e a cópia
  embarcada nunca é tocada. A poda nunca apaga um arquivo que um
  carregamento está prestes a ler e nunca derruba um carregamento: uma
  falha chega aos observers como um `ErrorReported` do tipo `load`.
  Desligue com `TramaFlutter(pruneCache: false)` (ou
  `TramaRepository(pruneCache: false)`) e chame `repository.prune()` quando
  quiser; ele devolve os hashes apagados.
- Carregamentos concorrentes da mesma tela compartilham uma leitura só.
- Os observers veem `ScreenLoaded` (com a sua `origin`: remote, cache ou
  bundled) e `ScreenLoadFailed`.
- `capabilities:` do `TramaFlutter` finge ser um app mais antigo (testes);
  `repository:` substitui `remote`, `bundled` e `cache` por um
  `TramaRepository` pronto.

Para pedir uma atualização quando nada abre, olhe o tipo `version`:

```dart
errorBuilder: (context, error) =>
    error is TramaLoadError && error.kind == ErrorKind.version
        ? const UpdateAppView()
        : const RetryView(),
```

Por quanto tempo as versões antigas do app são atendidas é uma escolha de
cada empresa; veja [Compatibilidade e versões](../reference/compatibility.md).

### O cache criptografado {#encrypted-cache}

:::warning Um ponto de partida, não uma configuração de produção

O cache criptografado e o `BearerAuthSource` são padrões seguros para os
primeiros testes de usabilidade, não um projeto de segurança completo.
Revise e adapte o armazenamento da chave, a autenticação e o logout à sua
empresa; o uso é por sua conta e risco, e o projeto trama não assume
nenhuma responsabilidade pela proteção das suas telas ou dos seus dados.

:::

O `StorageCache` criptografa cada manifesto, arquivo de tela e `ETag`
antes que cheguem ao `TramaStorage`, com AES-256-GCM: um nonce aleatório a
cada escrita e a chave de armazenamento vinculada ao valor, então uma
entrada copiada para outra chave não abre. Só os valores são
criptografados; as chaves (`trama.cache/file/<sha256>`) não. O repositório
confere o SHA-256 de cada arquivo nos bytes já descriptografados, como
antes.

Ele precisa de uma chave de 32 bytes, passada como argumento. Gere-a uma
vez, na primeira execução, e guarde-a no keystore da plataforma (Keychain
no iOS e no macOS, Keystore no Android), por exemplo com o
[`flutter_secure_storage`](https://pub.dev/packages/flutter_secure_storage),
que o seu app adiciona por conta própria:

```dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';
import 'package:trama_core/io.dart';
import 'package:trama_flutter/trama_flutter.dart';

Future<List<int>> cacheKey() async {
  const keystore = FlutterSecureStorage();
  final stored = await keystore.read(key: 'trama.cache.key');
  if (stored != null) return base64Decode(stored);
  final key = EncryptedStorage.newKey();
  await keystore.write(key: 'trama.cache.key', value: base64Encode(key));
  return key;
}

final dir = await getApplicationCacheDirectory();
final trama = TramaFlutter(
  registry: registry,
  remote: HttpTramaSource(Uri.parse('https://cdn.example.com/trama/')),
  cache: StorageCache(
    FileStorage(Directory('${dir.path}/trama')),
    key: await cacheKey(),
  ),
);
```

- **Nunca coloque a chave no código-fonte**, em `--dart-define`, em um
  asset ou ao lado do cache: qualquer pessoa com o binário do app ou com o
  disco conseguiria lê-la.
- **Sem chave**, um `ArgumentError` é lançado na hora, dizendo como passar
  uma. `StorageCache(storage, encrypt: false)` guarda os bytes em texto
  puro (testes, um storage que já criptografa); uma chave com
  `encrypt: false` é recusada, então a escolha nunca fica ambígua.
- **Chave errada, bytes adulterados, um cache em texto puro da 0.0.2**: o
  valor conta como ausente. Ele é apagado e o repositório lê a fonte
  remota (e depois a cópia embarcada) como se o cache estivesse vazio.
  Nunca lança erro e nunca devolve os bytes guardados, então um app
  atualizado da 0.0.2, ou um cujo keystore foi apagado, simplesmente baixa
  as telas de novo.
- **Rotação**: passe a chave nova em `key:` e as antigas em
  `previousKeys:`. As escritas usam a chave nova; um valor que só uma chave
  antiga abre é devolvido e escrito de novo com a nova. Remova uma chave
  antiga depois que o cache teve tempo de migrar (uma versão depois): o
  que ainda estiver sob ela conta como ausente e é baixado de novo.
- **Logout**: `await cache.clear()` apaga todo manifesto, `ETag` e arquivo
  do cache; `trama.repository?.expire()` esquece os manifestos guardados
  em memória; e `HttpTramaSource.clearEtags()` (guarde uma referência à
  fonte) esquece os `ETag`s e os bytes que ele guarda em memória, para que
  um `304` do próximo usuário nunca receba os bytes lidos para o anterior.

`EncryptedStorage` é o decorator que o `StorageCache` usa, e recebe os
mesmos `key:` e `previousKeys:`. Envolva o storage do `PersistedState` com
ele para criptografar também o estado persistido:
`PersistedState(EncryptedStorage(storage, key: key), keys: ['cart'])`.

### Um back-end que exige um token {#authenticated-source}

Quando os manifestos vêm de um back-end que só responde a usuários
logados, envolva a fonte em um `BearerAuthSource`. Antes de cada leitura
ele pede o token atual a `token` e envia `authorization: Bearer <token>`
(`header:` e `scheme:` mudam os dois); sem token, não envia o header. Em
um `401` (`SourceUnauthorized`), ele roda `onUnauthorized` uma vez, pede o
token de novo e repete a leitura uma vez; um segundo `401` é uma leitura
que falhou, e o cache e a cópia embarcada respondem no lugar.

```dart
final trama = TramaFlutter(
  registry: registry,
  remote: BearerAuthSource(
    HttpTramaSource(Uri.parse('https://bff.example.com/trama/')),
    token: () => auth.accessToken,
    onUnauthorized: auth.refresh,
  ),
  cache: StorageCache(storage, key: await cacheKey()),
);
```

O token fica na requisição: ele nunca chega aos observers, aos logs, aos
erros nem ao cache. Veja
[Negociação no servidor](../reference/compatibility.md#back-end-with-a-token) para
combiná-lo com o `CapabilitiesHeader`.
