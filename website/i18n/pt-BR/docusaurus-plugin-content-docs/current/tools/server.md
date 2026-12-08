---
title: Servidor
description: trama_server, um pequeno back-end que serve as telas exportadas por trás dos JWTs do seu provedor de identidade e deixa o CI publicá-las e fazer rollback. Um ponto de partida para testes de usabilidade.
---

# Servidor

:::warning Um ponto de partida, não uma configuração de produção

O `trama_server`, a sua configuração de Docker e Caddy e o script de
publicação do `trama create --publish bff` são um **ponto de partida
mínimo, funcional e seguro para os primeiros testes de usabilidade** do
trama. Revise e adapte a segurança, a autenticação, o armazenamento, as
chaves e a operação deles à sua empresa antes de depender deles: o seu
modelo de ameaças, o seu provedor de identidade, os seus backups, o seu
monitoramento. O repositório é público e você o usa **por sua conta e
risco**, **sem garantia**: o projeto trama **não assume responsabilidade**
pela proteção das suas telas ou dos seus dados (por exemplo, impedir que
pessoas de fora da sua empresa baixem as suas telas para reutilizá-las em
outro lugar é tarefa sua).

:::

O `trama_server` (em `packages/trama_server` do repositório) fica na
frente dos arquivos do [`trama export`](./cli.md) para que um time
experimente o trama de ponta a ponta com autenticação: `docker compose up`
numa VPS, entrar no app, ler as telas, publicar pelo CI e fazer rollback.

```mermaid
flowchart TB
  app["App"] -->|"Bearer JWT"| caddy["Caddy · HTTPS"]
  ci["CI"] -->|"chave de publicação"| caddy
  caddy --> server["trama_server"]
  server --> volume[("volume de dados ou bucket S3")]
  server -.->|"chaves públicas (JWKS)"| idp["O seu provedor de identidade"]
```

Para que serve a autenticação: pessoas de fora da sua empresa não
conseguem baixar as suas telas. Ela **não** esconde o JSON de quem está
logado: o app o baixa para renderizá-lo, então uma tela nunca guarda um
segredo.

- **API de leitura** (o app): o manifesto e os arquivos de um namespace,
  por trás de um JWT do seu provedor de identidade (Supabase, Firebase
  Auth, Auth0, Amazon Cognito, Keycloak...). O servidor nunca emite tokens.
- **API de publicação** (CI): uma chave própria, usada pelo `curl` a partir
  de um script de shell.
- **Armazenamento**: uma pasta (o volume do Docker) ou um bucket de um
  armazenamento compatível com S3, com a estrutura de um
  [bucket publicado](../guides/publishing.md#how-a-publication-works)
  (veja [Configuração](#configuration)).

## Executar numa VPS {#run-it-on-a-vps}

Você precisa de uma máquina com Docker, um nome DNS apontando para ela
(`screens.example.com`) e as portas 80 e 443 abertas.

```bash
git clone https://github.com/arvidev/trama.git
cd trama/packages/trama_server
cp .env.example .env
```

Edite o `.env`: `DOMAIN=screens.example.com`, a
[autenticação](#authentication) do seu provedor e, para publicar pelo CI,
uma chave:

```bash
openssl rand -hex 32   # paste as TRAMA_PUBLISH_KEY=...; keep it as a CI secret too
```

Depois:

```bash
docker compose up -d --build
curl https://screens.example.com/healthz   # {"status":"ok"}
docker compose logs -f trama               # one JSON line per request
```

O [Caddy](https://caddyserver.com) obtém e renova o certificado do
`DOMAIN` e encaminha para o servidor, que não é acessível de outro modo. O
servidor roda como um usuário não root (65532), num sistema de arquivos
somente leitura e sem capabilities; só o volume `trama-data` aceita
escrita (com `TRAMA_STORAGE=s3`, o servidor não grava nada em disco). Atualize com `git pull && docker compose up -d --build`.

**Na sua máquina**, deixe `DOMAIN=localhost`: o Caddy usa um certificado
da sua própria autoridade local (`curl -k https://localhost/healthz`, ou
confie em
`docker compose exec caddy cat /data/caddy/pki/authorities/local/root.crt`).
Para um emulador ou um celular na sua rede, `DOMAIN=:80` serve HTTP sem
TLS para qualquer nome de host (`http://<your ip>/trama/`); nunca exponha
isso além de uma rede local. Defina `HTTP_PORT`/`HTTPS_PORT` quando a 80 ou
a 443 estiverem ocupadas.

Sem Docker, a partir de `packages/trama_server`:

```bash
TRAMA_AUTH_MODE=none TRAMA_DATA_DIR=build/data PORT=8080 \
  dart run bin/trama_server.dart
```

## Como o app se conecta {#how-the-app-connects}

O app lê `https://<DOMAIN>/trama/<namespace>/manifest.json` e os arquivos
que ele lista, como de uma CDN, e envia o token do usuário logado em
`Authorization: Bearer <token>`. Aponte a fonte remota para o prefixo e
envolva-a num `BearerAuthSource`, que pede o token atual ao seu cliente de
autenticação antes de cada requisição (um token expira; um mapa fixo em
`headers:` não acompanha isso):

```dart
final trama = TramaFlutter(
  registry: registry,
  remote: BearerAuthSource(
    HttpTramaSource(Uri.parse('https://screens.example.com/trama/')),
    token: () => auth.accessToken,  // the current token; null: no header
    onUnauthorized: auth.refresh,   // runs once on a 401, then one retry
  ),
);
```

Coloque o `CapabilitiesHeader` dentro dele (em volta do `HttpTramaSource`)
para a [negociação](#negotiation). Um `401` significa que o token está
faltando, expirou ou não é para este servidor: o `BearerAuthSource` chama
`onUnauthorized` (renove o token, ou deslogue o usuário) e tenta de novo
uma vez; um segundo `401` cai para o cache e a cópia embarcada. As telas
mostradas antes do login (uma tela de login) vêm de um
[namespace público](#access-rules). Veja
[Um back-end que exige um token](../delivery/loading-and-cache.md#authenticated-source).

Para publicar pelo CI, o `trama create --publish bff` grava um script e um
job de CI que usam a [API de publicação](#the-publish-api) com `curl`; veja
[Publicar no trama_server](../guides/publishing.md#bff).

## Autenticação {#authentication}

O servidor se recusa a iniciar enquanto `TRAMA_AUTH_MODE` não disser como
os tokens são conferidos:

| Modo | O que confere | Para |
|---|---|---|
| `jwks` | a assinatura com as chaves públicas de `TRAMA_JWKS_URL`, `iss` = `TRAMA_JWT_ISSUER`, a audience em `TRAMA_JWT_AUDIENCE` | tudo, exceto testes locais |
| `hs256` | a assinatura com o segredo compartilhado `TRAMA_JWT_HS256_SECRET` (32+ caracteres); `iss` e a audience quando definidos | **só testes locais** (registrado no log ao iniciar) |
| `none` | nada: todo namespace é público | **só desenvolvimento local** (registrado no log ao iniciar) |

Todo token precisa de `exp`; `exp`, `nbf` e `iat` são conferidos com
`TRAMA_JWT_CLOCK_SKEW_SECONDS` (60) de tolerância. Só os algoritmos de
`TRAMA_JWT_ALGORITHMS` (`RS256,ES256`; também `RS384`, `RS512`, `PS256`,
`PS384`, `PS512`, `ES384`, `ES512`, `EdDSA`) são aceitos; `none` e, no
modo `jwks`, os de HMAC nunca são. A chave precisa combinar com o
algoritmo (uma chave RSA para `RS256`, uma chave P-256 para `ES256`) e com
o seu `kid`; chaves RSA abaixo de 2048 bits, chaves que não são para
assinatura e headers que apontam para outras chaves (`jku`, `x5u`, `jwk`)
são ignorados, e um header `crit` é recusado. As chaves são guardadas por
`TRAMA_JWKS_CACHE_SECONDS` (600); um `kid` que o servidor não conhece faz
ele ler o JWKS de novo (no máximo a cada 30 segundos), então a rotação de
chaves funciona, e as chaves anteriores continuam em uso enquanto o
provedor está inacessível.

As configurações usuais (confira a documentação do seu provedor):

| Provedor | `TRAMA_JWKS_URL` | `TRAMA_JWT_ISSUER` | `TRAMA_JWT_AUDIENCE` |
|---|---|---|---|
| Supabase (signing keys) | `https://<ref>.supabase.co/auth/v1/.well-known/jwks.json` | `https://<ref>.supabase.co/auth/v1` | `authenticated` |
| Firebase Auth | `https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com` | `https://securetoken.google.com/<project id>` | `<project id>` |
| Auth0 | `https://<tenant>/.well-known/jwks.json` | `https://<tenant>/` (com a barra) | o identificador da sua API |
| Amazon Cognito | `https://cognito-idp.<region>.amazonaws.com/<pool id>/.well-known/jwks.json` | `https://cognito-idp.<region>.amazonaws.com/<pool id>` | o app client id |
| Keycloak | `https://<host>/realms/<realm>/protocol/openid-connect/certs` | `https://<host>/realms/<realm>` | o seu client, adicionado por um audience mapper |

- **Supabase**: as JWT signing keys assimétricas (ES256 ou RS256). Um
  projeto ainda no JWT secret legado pode usar `hs256` para testar
  localmente; migre para signing keys para qualquer outra coisa.
- **Firebase Auth**: envie `await user.getIdToken()`.
- **Auth0**: peça um access token da sua API (`audience`).
- **Amazon Cognito**: um ID token tem o app client id em `aud`; um access
  token o tem em `client_id`, então defina
  `TRAMA_JWT_AUDIENCE_CLAIM=client_id` (e `token_use: access` nas
  [regras](#access-rules) se você quiser só access tokens).
- **Keycloak**: os tokens trazem `aud: account` até você adicionar um
  audience mapper ao client; os papéis do realm ficam em
  `realm_access.roles`.

## Regras de acesso {#access-rules}

`TRAMA_ACCESS_FILE` (YAML, ou JSON) diz quem lê cada namespace;
`config/access.example.yaml` é um começo. Com docker compose, a pasta
`config/` é montada somente leitura em `/config`:

```yaml title="config/access.yaml"
# Namespaces not listed: deny (the default) or authenticated.
default: deny
namespaces:
  login:
    public: true                   # anyone, without a token
  shop:
    allow: authenticated           # any valid token
  backoffice:
    allow:                         # one entry is enough...
      - role: admin
      - app_metadata.roles: [editor, admin]
        email_verified: true       # ...and every claim of it must match
  wallet:
    public_screens: [wallet/intro] # without a token, only this screen
    allow: authenticated
```

Uma claim é um nome ou um caminho com pontos (`app_metadata.roles`); uma
claim de primeiro nível com exatamente esse nome tem prioridade
(`https://example.com/roles` do Auth0). Uma lista de valores aceita
qualquer um deles; uma claim que é uma lista precisa ter um deles; `scope`
e `scp` são divididos nos espaços.

**O padrão seguro**: sem `TRAMA_ACCESS_FILE`, todo namespace exige um token
válido, qualquer token válido (do seu issuer e da sua audience) lê todo
namespace, e nada é público. Com um arquivo, um namespace que ele não
lista é negado a todos, a menos que `default: authenticated`. Um arquivo
inválido impede o servidor de iniciar.

| Namespace | Sem token | Token inválido ou expirado | Token válido, com acesso | Token válido, sem acesso |
|---|---|---|---|---|
| `public: true` | `200` | `200` (o token é ignorado) | `200` | `200` |
| com `public_screens` | `200`, só elas | `401` | `200`, tudo | `200`, só elas |
| protegido | `401` | `401` | `200` | `403` |

**Telas públicas** dentro de um namespace protegido recebem um manifesto
que lista só elas, e só os arquivos delas são servidos. O app guarda um
manifesto por alguns minutos (`manifestMaxAge`), então depois do login ele
ainda pode ter o curto: prefira um namespace próprio (`login`) para o que
aparece antes do login.

## Negociação {#negotiation}

Coloque os arquivos de capabilities das versões lançadas do seu app
(`app/capabilities/*.json`, do `trama capabilities`) em
`config/capabilities/` e defina `TRAMA_CAPABILITIES_DIR=/config/capabilities`;
reinicie depois de adicionar um. Uma requisição de manifesto com
`x-trama-capabilities: <hash>` de uma versão conhecida recebe, para cada
tela, só o candidato que essa versão abre (`Manifest.select`, como na
[negociação no servidor](../reference/compatibility.md#server-negotiation));
um hash desconhecido recebe o manifesto inteiro.

## Cache {#caching}

| O quê | `Cache-Control` | `ETag` |
|---|---|---|
| `manifest.json` | `private, no-cache` (`public, no-cache` num namespace público) | SHA-256 do corpo enviado; `If-None-Match` responde `304` |
| `files/...` | `private, max-age=31536000, immutable` (`public` num namespace público) | o hash no nome |

`private` mantém as telas protegidas fora de caches compartilhados (uma CDN
ou um proxy). `Vary: authorization, x-trama-capabilities` é definido onde
se aplica. Um `304` exige a mesma autenticação que um `200`.

## A API de publicação {#the-publish-api}

Ligada quando `TRAMA_PUBLISH_KEY` está definida (`403` caso contrário). Toda
requisição envia `Authorization: Bearer <TRAMA_PUBLISH_KEY>`; a chave é
comparada em tempo constante e não é um JWT (um JWT é recusado aqui, e a
chave é recusada pela API de leitura). Ela faz o que o
[`scripts/trama_publish.sh`](../guides/publishing.md#how-a-publication-works)
faz num bucket: os arquivos são imutáveis e nunca apagados, um manifesto só
é publicado quando todo arquivo que ele lista está lá com o seu hash e o
seu tamanho, e o `manifest.json` é trocado de uma vez (arquivo temporário e
rename).

| Método e caminho | Corpo | Sucesso | Erros |
|---|---|---|---|
| `PUT /publish/<ns>/files/<file>` | o arquivo | `201 {"status":"created"}`; `200 {"status":"unchanged"}` quando o mesmo arquivo já está lá | `400 bad-name`, `400 source-map`, `413`, `422 hash-mismatch`, `422 bad-json`, `409 conflict` |
| `HEAD /publish/<ns>/files/<file>` | | `200` quando ele está lá | `404` |
| `POST /publish/<ns>/manifest` | `manifest.json` | `201 {"status":"published","id":"<id>"}` | `400 bad-manifest`, `413`, `422 wrong-namespace`, `422 bad-file`, `422 missing-files` (`details.missing`, `details.mismatched`) |
| `POST /publish/<ns>/rollback` | | `200 {"status":"rolled-back","id":"<id>"}`: o manifesto guardado anterior | `409 oldest`, `409 unknown-live`, `409 missing-copy` |
| `POST /publish/<ns>/rollback?id=<id>` | | `200`, aquele | `404 unknown-id`, `409 missing-copy` |
| `GET /publish/<ns>/history` | | `200` em texto, do mais antigo para o mais novo, `* <id>` para o que está no ar e `  <id>` para os outros; JSON `{"manifests":[...],"live":"<id>"}` com `Accept: application/json` | |
| `GET /publish/<ns>/current` | | `200` o manifesto no ar | `404` nada publicado |

- `<ns>` é um namespace (`[a-z][a-z0-9_]*`); `<file>` é
  `files/<screen path>.<first 12 hex of its SHA-256>.json`, como a
  exportação o nomeia (`files/home.5713e4190c7c.json`,
  `files/cards/bill.0e1f2a3b4c5d.json`). Mapas de origem (`*.map.json`) não
  são publicados: pule-os, ou exporte com `--no-source-map`.
- `<id>` é a hora UTC e o começo do SHA-256 do manifesto,
  `20261207T120000Z-0eb663c40a3c`, o formato do script. Os últimos
  `TRAMA_KEEP` (10) manifestos são guardados em `manifests/<id>.json` e
  listados em `manifests/index.txt`; o que está no ar é o último id cujo
  hash é o do `manifest.json`.
- Todo erro responde `{"error":"<code>","message":"...","details":...}`.
  Toda rota também responde `401` (chave ausente ou errada, com
  `WWW-Authenticate`), `404` (namespace ou rota inválidos), `405` (método)
  e `429` (falhas ou requisições demais, com `Retry-After`).
- Os corpos são limitados por `TRAMA_MAX_FILE_BYTES` e
  `TRAMA_MAX_MANIFEST_BYTES` (1 MiB cada); o Caddy os limita a 2 MB.

O [`trama create --publish bff`](../guides/publishing.md#bff) grava
`scripts/trama_publish.sh`, que faz tudo isso (e mantém a chave fora da
linha de comando). À mão, num shell POSIX com `curl`:

```sh
base=https://screens.example.com/publish/shop
auth="Authorization: Bearer $TRAMA_PUBLISH_KEY"
export=screens/build/publish/shop

cd "$export"
for file in $(find files -name '*.json' ! -name '*.map.json'); do
  # Upload only what the server does not have.
  curl -fsS -o /dev/null -I -H "$auth" "$base/$file" 2>/dev/null && continue
  curl -fsS -X PUT -H "$auth" -H 'Content-Type: application/json' \
    --data-binary @"$file" "$base/$file"
done
curl -fsS -X POST -H "$auth" -H 'Content-Type: application/json' \
  --data-binary @manifest.json "$base/manifest"   # {"status":"published","id":"..."}

curl -fsS -H "$auth" "$base/history"
curl -fsS -X POST -H "$auth" "$base/rollback"     # or "$base/rollback?id=<id>"
curl -fsS -H "$auth" "$base/current" > live.json  # for trama export --previous
```

Use `--data-binary`, não `-d`, que remove as quebras de linha e muda o
hash. As operações de um namespace rodam uma de cada vez dentro de um
processo do servidor: rode uma única instância por volume, e um job de CI
de cada vez.

## Configuração {#configuration}

Variáveis de ambiente (`.env` com docker compose):

| Variável | Padrão | |
|---|---|---|
| `TRAMA_AUTH_MODE` | (obrigatória) | `jwks`, `hs256` ou `none` |
| `TRAMA_JWKS_URL` | | `jwks`: o JWKS do seu provedor, `https` (`http` só em localhost) |
| `TRAMA_JWT_ISSUER` | | o `iss` exato; obrigatória no `jwks` |
| `TRAMA_JWT_AUDIENCE` | | as audiences aceitas, separadas por vírgula; obrigatória no `jwks` |
| `TRAMA_JWT_AUDIENCE_CLAIM` | `aud` | a claim da audience (`client_id` para access tokens do Cognito) |
| `TRAMA_JWT_ALGORITHMS` | `RS256,ES256` | os algoritmos aceitos no modo `jwks` |
| `TRAMA_JWT_CLOCK_SKEW_SECONDS` | `60` | a tolerância de `exp`, `nbf`, `iat` (no máximo 300) |
| `TRAMA_JWKS_CACHE_SECONDS` | `600` | por quanto tempo as chaves são guardadas |
| `TRAMA_JWT_HS256_SECRET` | | `hs256`: o segredo compartilhado, 32+ caracteres |
| `TRAMA_ACCESS_FILE` | | as [regras de acesso](#access-rules); sem ele, qualquer token válido lê tudo |
| `TRAMA_CAPABILITIES_DIR` | | os arquivos de capabilities para a [negociação](#negotiation) |
| `TRAMA_PUBLISH_KEY` | | a chave da API de publicação, 32+ caracteres (`openssl rand -hex 32`); desligada sem ela |
| `TRAMA_KEEP` | `10` | os manifestos guardados para rollback |
| `TRAMA_MAX_FILE_BYTES` | `1048576` | o maior arquivo de tela |
| `TRAMA_MAX_MANIFEST_BYTES` | `1048576` | o maior manifesto |
| `TRAMA_RATE_LIMIT_PER_MINUTE` | `600` | requisições por minuto e endereço de cliente (`0`: desligado) |
| `TRAMA_AUTH_FAILURES_PER_MINUTE` | `30` | tokens ou chaves com falha por minuto e endereço antes do `429` (`0`: desligado) |
| `TRAMA_TRUST_PROXY` | `false` | pega o endereço do cliente do último `X-Forwarded-For` (o docker compose a define: o Caddy grava esse header) |
| `TRAMA_CORS_ORIGINS` | | as origens web que podem chamar a API de leitura (`https://app.example.com`), para Flutter web |
| `TRAMA_STORAGE` | `disk` | onde ficam as telas: `disk` (a pasta `TRAMA_DATA_DIR`) ou `s3` (um bucket, abaixo) |
| `TRAMA_DATA_DIR` | `/data` | a pasta dos namespaces (`disk`) |
| `TRAMA_S3_ENDPOINT` | | `s3`: a URL do armazenamento de objetos (`https://s3.us-east-1.amazonaws.com`, `http://minio:9000`) |
| `TRAMA_S3_BUCKET` | | `s3`: o bucket |
| `TRAMA_S3_ACCESS_KEY_ID`, `TRAMA_S3_SECRET_ACCESS_KEY` | | `s3`: as chaves, com leitura, escrita e exclusão no bucket |
| `TRAMA_S3_REGION` | `us-east-1` | `s3`: a região para a qual as requisições são assinadas |
| `TRAMA_S3_PREFIX` | | `s3`: uma pasta acima dos namespaces, terminada em `/` (`screens/`) |
| `TRAMA_S3_PATH_STYLE` | `false` | `s3`: o bucket no caminho (`<endpoint>/<bucket>/...`), para MinIO, SeaweedFS e a maioria dos servidores locais |
| `TRAMA_BIND`, `PORT` | `0.0.0.0`, `8080` | onde ele escuta |
| `TRAMA_SHUTDOWN_SECONDS` | `10` | quanto tempo uma parada espera pelas requisições em andamento |
| `DOMAIN`, `HTTP_PORT`, `HTTPS_PORT` | `localhost`, `80`, `443` | Caddy (docker compose) |

Um valor errado impede o servidor de iniciar, com a lista dos problemas
(código de saída 78).

A pasta de dados tem a estrutura de um bucket, uma pasta por namespace:
`shop/manifest.json`, `shop/files/...`, `shop/manifests/<id>.json`,
`shop/manifests/index.txt`. Uma pasta gravada pelo `trama export` pode ser
copiada para lá como está (com dono 65532); a API de publicação é o
caminho mais seguro.

Com `TRAMA_STORAGE=s3`, as mesmas chaves são objetos de um bucket de
qualquer armazenamento compatível com S3 (Amazon S3, Cloudflare R2, MinIO,
SeaweedFS...), abaixo de `TRAMA_S3_PREFIX`. O servidor assina as
requisições com a AWS Signature Version 4 e grava cada objeto em um único
`PutObject`, então um app lê o manifest antigo ou o novo, nunca uma parte.
Mantenha o bucket privado: o servidor o lê com as chaves dele e entrega as
telas atrás do token. O app de referência Tramarket (`integration/` do
repositório) roda assim, com o SeaweedFS no Docker.

## Proteções em vigor {#hardening}

- Recusa iniciar sem `TRAMA_AUTH_MODE`; `hs256` e `none` registram um aviso
  no log ao iniciar.
- Nomes estritos: um namespace, `manifest.json` ou
  `files/<name>.<hash>.json`; escapes (`%`), barras invertidas e segmentos
  vazios são `404`, e o armazenamento recusa caminhos e links que saem da
  sua pasta.
- Credenciais separadas para leitura (JWT) e publicação (chave, comparação
  em tempo constante).
- Limites de corpo, um rate limit em memória por endereço de cliente e um
  mais rígido para tokens e chaves com falha.
- `X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY`,
  `Referrer-Policy: no-referrer`, `Content-Security-Policy: default-src 'none'`;
  o Caddy adiciona `Strict-Transport-Security`. Sem `Server` nem
  `X-Powered-By`.
- Um log de acesso de uma linha JSON por requisição (hora, endereço do
  cliente, método, caminho, status, duração, tipo de autenticação, motivo
  de uma recusa) que nunca guarda headers, queries, corpos, tokens ou
  chaves.
- `GET /healthz` para o health check; `SIGTERM` termina as requisições em
  andamento.
- Usuário não root, sistema de arquivos somente leitura, sem capabilities
  do Linux, limites de memória e de processos (docker compose).

## O que não está coberto {#not-covered}

- **Login e tokens**: o servidor nunca emite, renova ou revoga tokens. Um
  token continua válido até o seu `exp`; não há lista de revogação nem
  introspecção.
- **Esconder telas de usuários logados**: quem pode ler um namespace recebe
  o JSON dele. Mantenha segredos fora das telas, e os dados de cada usuário
  na sua API (`fetch`), não nas telas.
- **Mais de uma instância**: os rate limits e os locks de publicação vivem
  em memória. Com o armazenamento `s3`, várias instâncias leem o mesmo
  bucket, mas publique por uma só.
- **Backups** do volume, **monitoramento**, métricas e alertas, uma trilha
  de auditoria das publicações além do log de acesso, rotação da chave de
  publicação sem reiniciar.
- **Proteção contra DDoS** ou um WAF, compressão, uma CDN na frente de
  telas protegidas, manifestos assinados.
- **Uma revisão de segurança**: nenhuma foi feita. Faça a sua.
