---
title: Server
description: trama_server, a small back end that serves the exported screens behind the JWTs of your identity provider and lets CI publish and roll them back. A starting point for usability tests.
---

# Server

:::warning A starting point, not a production setup

`trama_server`, its Docker and Caddy setup and the publish script of
`trama create --publish bff` are a **minimal, functional and secure
starting point for initial usability tests** of trama. Review and adapt
their security, authentication, storage, keys and operations to your
company before you rely on them: your threat model, your identity
provider, your backups, your monitoring. The repository is public and
you use it **at your own risk**, with **no warranty**: the trama project
takes **no responsibility** for protecting your screens or data (for
instance, keeping people outside your company from downloading your
screens to reuse them elsewhere is your job).

:::

`trama_server` (in `packages/trama_server` of the repository) sits in
front of the files of [`trama export`](./cli.md) so a team can try trama
end to end with authentication: `docker compose up` on a VPS, sign in on
the app, read the screens, publish from CI and roll back.

```mermaid
flowchart TB
  app["App"] -->|"Bearer JWT"| caddy["Caddy · HTTPS"]
  ci["CI"] -->|"publish key"| caddy
  caddy --> server["trama_server"]
  server --> volume[("data volume or S3 bucket")]
  server -.->|"public keys (JWKS)"| idp["Your identity provider"]
```

What the authentication is for: people outside your company cannot
download your screens. It does **not** hide the JSON from signed-in users:
the app downloads it to render it, so a screen never holds a secret.

- **Read API** (the app): the manifest and the files of a namespace,
  behind a JWT of your identity provider (Supabase, Firebase Auth, Auth0,
  Amazon Cognito, Keycloak...). The server never issues tokens.
- **Publish API** (CI): its own key, driven by `curl` from a shell script.
- **Storage**: a folder (the Docker volume) or a bucket of an
  S3-compatible storage, with the layout of a
  [published bucket](../guides/publishing.md#how-a-publication-works)
  (see [Configuration](#configuration)).

## Run it on a VPS {#run-it-on-a-vps}

You need a machine with Docker, a DNS name pointing to it
(`screens.example.com`) and ports 80 and 443 open.

```bash
git clone https://github.com/arvidev/trama.git
cd trama/packages/trama_server
cp .env.example .env
```

Edit `.env`: `DOMAIN=screens.example.com`, the
[authentication](#authentication) of your provider and, to publish from
CI, a key:

```bash
openssl rand -hex 32   # paste as TRAMA_PUBLISH_KEY=...; keep it as a CI secret too
```

Then:

```bash
docker compose up -d --build
curl https://screens.example.com/healthz   # {"status":"ok"}
docker compose logs -f trama               # one JSON line per request
```

[Caddy](https://caddyserver.com) gets and renews the certificate of
`DOMAIN` and forwards to the server, which is not reachable otherwise. The
server runs as a non-root user (65532), on a read-only file system with
no capabilities; only the `trama-data` volume is writable (with
`TRAMA_STORAGE=s3` the server writes nothing to disk). Update with
`git pull && docker compose up -d --build`.

**On your machine**, leave `DOMAIN=localhost`: Caddy uses a certificate
of its own local authority (`curl -k https://localhost/healthz`, or trust
`docker compose exec caddy cat /data/caddy/pki/authorities/local/root.crt`).
For an emulator or a phone on your network, `DOMAIN=:80` serves plain
HTTP to any host name (`http://<your ip>/trama/`); never expose it
beyond a local network. Set `HTTP_PORT`/`HTTPS_PORT` when 80 or 443 are
taken.

Without Docker, from `packages/trama_server`:

```bash
TRAMA_AUTH_MODE=none TRAMA_DATA_DIR=build/data PORT=8080 \
  dart run bin/trama_server.dart
```

## How the app connects {#how-the-app-connects}

The app reads `https://<DOMAIN>/trama/<namespace>/manifest.json` and the
files it lists, as from a CDN, and sends the token of the signed-in user
in `Authorization: Bearer <token>`. Point the remote source at the prefix
and wrap it in a `BearerAuthSource`, which asks your auth client for the
current token before every request (a token expires; a fixed `headers:`
map does not follow it):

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

Put `CapabilitiesHeader` inside it (around the `HttpTramaSource`) for
[negotiation](#negotiation). A `401` means the token is missing, expired
or not for this server: `BearerAuthSource` calls `onUnauthorized` (refresh
it, or sign the user out) and retries once; a second `401` falls back to
the cache and the bundled copy. The screens shown before sign-in (a login
screen) come from a [public namespace](#access-rules). See
[A back end that requires a token](../delivery/loading-and-cache.md#authenticated-source).

To publish from CI, `trama create --publish bff` writes a script and a
CI job that drive the [publish API](#the-publish-api) with `curl`; see
[Publish to trama_server](../guides/publishing.md#bff).

## Authentication {#authentication}

The server refuses to start until `TRAMA_AUTH_MODE` says how tokens are
checked:

| Mode | What it checks | For |
|---|---|---|
| `jwks` | the signature with the public keys of `TRAMA_JWKS_URL`, `iss` = `TRAMA_JWT_ISSUER`, the audience in `TRAMA_JWT_AUDIENCE` | everything but local tests |
| `hs256` | the signature with the shared secret `TRAMA_JWT_HS256_SECRET` (32+ characters); `iss` and the audience when set | **local testing only** (logged at start) |
| `none` | nothing: every namespace is public | **local development only** (logged at start) |

Every token needs `exp`; `exp`, `nbf` and `iat` are checked with
`TRAMA_JWT_CLOCK_SKEW_SECONDS` (60) of tolerance. Only the algorithms of
`TRAMA_JWT_ALGORITHMS` (`RS256,ES256`; also `RS384`, `RS512`, `PS256`,
`PS384`, `PS512`, `ES384`, `ES512`, `EdDSA`) are accepted; `none` and,
in `jwks` mode, the HMAC ones never are. The key must match the algorithm
(an RSA key for `RS256`, a P-256 key for `ES256`) and its `kid`; RSA keys
under 2048 bits, keys not for signatures and headers that point to other
keys (`jku`, `x5u`, `jwk`) are ignored, and a `crit` header is refused.
The keys are kept for `TRAMA_JWKS_CACHE_SECONDS` (600); a `kid` the server
does not know reads the JWKS again (at most every 30 seconds), so key
rotation works, and the previous keys stay in use while the provider is
unreachable.

The usual settings (check your provider's documentation):

| Provider | `TRAMA_JWKS_URL` | `TRAMA_JWT_ISSUER` | `TRAMA_JWT_AUDIENCE` |
|---|---|---|---|
| Supabase (signing keys) | `https://<ref>.supabase.co/auth/v1/.well-known/jwks.json` | `https://<ref>.supabase.co/auth/v1` | `authenticated` |
| Firebase Auth | `https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com` | `https://securetoken.google.com/<project id>` | `<project id>` |
| Auth0 | `https://<tenant>/.well-known/jwks.json` | `https://<tenant>/` (with the slash) | the identifier of your API |
| Amazon Cognito | `https://cognito-idp.<region>.amazonaws.com/<pool id>/.well-known/jwks.json` | `https://cognito-idp.<region>.amazonaws.com/<pool id>` | the app client id |
| Keycloak | `https://<host>/realms/<realm>/protocol/openid-connect/certs` | `https://<host>/realms/<realm>` | your client, added by an audience mapper |

- **Supabase**: the asymmetric JWT signing keys (ES256 or RS256). A
  project still on the legacy JWT secret can use `hs256` to try things
  locally; move to signing keys for anything else.
- **Firebase Auth**: send `await user.getIdToken()`.
- **Auth0**: ask for an access token of your API (`audience`).
- **Amazon Cognito**: an ID token has the app client id in `aud`; an access
  token has it in `client_id`, so set `TRAMA_JWT_AUDIENCE_CLAIM=client_id`
  (and `token_use: access` in the [rules](#access-rules) if you want only
  access tokens).
- **Keycloak**: tokens carry `aud: account` until you add an audience
  mapper to the client; realm roles are in `realm_access.roles`.

## Access rules {#access-rules}

`TRAMA_ACCESS_FILE` (YAML, or JSON) says who reads each namespace;
`config/access.example.yaml` is a start. With docker compose, the
`config/` folder is mounted read only at `/config`:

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

A claim is a name or a dotted path (`app_metadata.roles`); a top-level
claim with that exact name wins (`https://example.com/roles` of Auth0). A
list of values accepts any of them; a claim that is a list needs one of
them; `scope` and `scp` are split at spaces.

**The safe default**: without `TRAMA_ACCESS_FILE`, every namespace needs a
valid token, any valid token (of your issuer and audience) reads every
namespace, and nothing is public. With a file, a namespace it does not
list is denied to everyone unless `default: authenticated`. An invalid
file stops the server.

| Namespace | No token | Invalid or expired token | Valid token, granted | Valid token, not granted |
|---|---|---|---|---|
| `public: true` | `200` | `200` (the token is ignored) | `200` | `200` |
| with `public_screens` | `200`, only them | `401` | `200`, everything | `200`, only them |
| protected | `401` | `401` | `200` | `403` |

**Public screens** inside a protected namespace get a manifest that lists
only them, and only their files are served. The app keeps a manifest
for a few minutes (`manifestMaxAge`), so after sign-in it may still hold
the short one: prefer a namespace of its own (`login`) for what shows
before sign-in.

## Negotiation {#negotiation}

Put the capabilities files of your released app versions
(`app/capabilities/*.json`, from `trama capabilities`) in
`config/capabilities/` and set `TRAMA_CAPABILITIES_DIR=/config/capabilities`;
restart after adding one. A manifest request with
`x-trama-capabilities: <hash>` of a known version gets, for each screen,
only the candidate that version opens (`Manifest.select`, as in
[server negotiation](../reference/compatibility.md#server-negotiation));
an unknown hash gets the whole manifest.

## Caching {#caching}

| What | `Cache-Control` | `ETag` |
|---|---|---|
| `manifest.json` | `private, no-cache` (`public, no-cache` in a public namespace) | SHA-256 of the body sent; `If-None-Match` answers `304` |
| `files/...` | `private, max-age=31536000, immutable` (`public` in a public namespace) | the hash in the name |

`private` keeps protected screens out of shared caches (a CDN or a proxy).
`Vary: authorization, x-trama-capabilities` is set where it applies. A
`304` needs the same authentication as a `200`.

## The publish API {#the-publish-api}

On when `TRAMA_PUBLISH_KEY` is set (`403` otherwise). Every request sends
`Authorization: Bearer <TRAMA_PUBLISH_KEY>`; the key is compared in
constant time and is not a JWT (a JWT is refused here, and the key is
refused by the read API). It does what
[`scripts/trama_publish.sh`](../guides/publishing.md#how-a-publication-works)
does on a bucket: files are immutable and never deleted, a manifest is
published only when every file it lists is there with its hash and size,
and `manifest.json` is replaced at once (temporary file and rename).

| Method and path | Body | Success | Errors |
|---|---|---|---|
| `PUT /publish/<ns>/files/<file>` | the file | `201 {"status":"created"}`; `200 {"status":"unchanged"}` when the same file is there | `400 bad-name`, `400 source-map`, `413`, `422 hash-mismatch`, `422 bad-json`, `409 conflict` |
| `HEAD /publish/<ns>/files/<file>` | | `200` when it is there | `404` |
| `POST /publish/<ns>/manifest` | `manifest.json` | `201 {"status":"published","id":"<id>"}` | `400 bad-manifest`, `413`, `422 wrong-namespace`, `422 bad-file`, `422 missing-files` (`details.missing`, `details.mismatched`) |
| `POST /publish/<ns>/rollback` | | `200 {"status":"rolled-back","id":"<id>"}`: the previous kept manifest | `409 oldest`, `409 unknown-live`, `409 missing-copy` |
| `POST /publish/<ns>/rollback?id=<id>` | | `200`, that one | `404 unknown-id`, `409 missing-copy` |
| `GET /publish/<ns>/history` | | `200` text, oldest first, `* <id>` for the live one and `  <id>` for the others; JSON `{"manifests":[...],"live":"<id>"}` with `Accept: application/json` | |
| `GET /publish/<ns>/current` | | `200` the live manifest | `404` nothing published |

- `<ns>` is a namespace (`[a-z][a-z0-9_]*`); `<file>` is
  `files/<screen path>.<first 12 hex of its SHA-256>.json`, as the export
  names it (`files/home.5713e4190c7c.json`, `files/cards/bill.0e1f2a3b4c5d.json`).
  Source maps (`*.map.json`) are not published: skip them, or export with
  `--no-source-map`.
- `<id>` is the UTC time and the start of the SHA-256 of the manifest,
  `20261207T120000Z-0eb663c40a3c`, the format of the script. The last
  `TRAMA_KEEP` (10) manifests are kept in `manifests/<id>.json` and listed
  in `manifests/index.txt`; the live one is the last id whose hash is that
  of `manifest.json`.
- Every error answers `{"error":"<code>","message":"...","details":...}`.
  Every route also answers `401` (no or wrong key, with
  `WWW-Authenticate`), `404` (bad namespace or route), `405` (method) and
  `429` (too many failures or requests, with `Retry-After`).
- Bodies are capped by `TRAMA_MAX_FILE_BYTES` and
  `TRAMA_MAX_MANIFEST_BYTES` (1 MiB each); Caddy caps them at 2 MB.

[`trama create --publish bff`](../guides/publishing.md#bff) writes
`scripts/trama_publish.sh`, which does all of this (and keeps the key off
the command line). By hand, from a POSIX shell with `curl`:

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

Use `--data-binary`, not `-d`, which drops newlines and changes the hash.
The operations of a namespace run one at a time inside one server
process: run a single instance per volume, and one CI job at a time.

## Configuration {#configuration}

Environment variables (`.env` with docker compose):

| Variable | Default | |
|---|---|---|
| `TRAMA_AUTH_MODE` | (required) | `jwks`, `hs256` or `none` |
| `TRAMA_JWKS_URL` | | `jwks`: the JWKS of your provider, `https` (`http` only on localhost) |
| `TRAMA_JWT_ISSUER` | | the exact `iss`; required by `jwks` |
| `TRAMA_JWT_AUDIENCE` | | accepted audiences, comma separated; required by `jwks` |
| `TRAMA_JWT_AUDIENCE_CLAIM` | `aud` | the claim of the audience (`client_id` for Cognito access tokens) |
| `TRAMA_JWT_ALGORITHMS` | `RS256,ES256` | accepted algorithms in `jwks` mode |
| `TRAMA_JWT_CLOCK_SKEW_SECONDS` | `60` | tolerance of `exp`, `nbf`, `iat` (at most 300) |
| `TRAMA_JWKS_CACHE_SECONDS` | `600` | how long the keys are kept |
| `TRAMA_JWT_HS256_SECRET` | | `hs256`: the shared secret, 32+ characters |
| `TRAMA_ACCESS_FILE` | | the [access rules](#access-rules); without it, any valid token reads everything |
| `TRAMA_CAPABILITIES_DIR` | | the capabilities files for [negotiation](#negotiation) |
| `TRAMA_PUBLISH_KEY` | | the key of the publish API, 32+ characters (`openssl rand -hex 32`); off without it |
| `TRAMA_KEEP` | `10` | manifests kept for rollback |
| `TRAMA_MAX_FILE_BYTES` | `1048576` | the largest screen file |
| `TRAMA_MAX_MANIFEST_BYTES` | `1048576` | the largest manifest |
| `TRAMA_RATE_LIMIT_PER_MINUTE` | `600` | requests per minute and client address (`0`: off) |
| `TRAMA_AUTH_FAILURES_PER_MINUTE` | `30` | failed tokens or keys per minute and address before `429` (`0`: off) |
| `TRAMA_TRUST_PROXY` | `false` | take the client address from the last `X-Forwarded-For` (docker compose sets it: Caddy writes that header) |
| `TRAMA_CORS_ORIGINS` | | web origins allowed to call the read API (`https://app.example.com`), for Flutter web |
| `TRAMA_STORAGE` | `disk` | where the screens live: `disk` (the folder `TRAMA_DATA_DIR`) or `s3` (a bucket, below) |
| `TRAMA_DATA_DIR` | `/data` | the folder of the namespaces (`disk`) |
| `TRAMA_S3_ENDPOINT` | | `s3`: the URL of the object storage (`https://s3.us-east-1.amazonaws.com`, `http://minio:9000`) |
| `TRAMA_S3_BUCKET` | | `s3`: the bucket |
| `TRAMA_S3_ACCESS_KEY_ID`, `TRAMA_S3_SECRET_ACCESS_KEY` | | `s3`: the keys, with read, write and delete on the bucket |
| `TRAMA_S3_REGION` | `us-east-1` | `s3`: the region the requests are signed for |
| `TRAMA_S3_PREFIX` | | `s3`: a folder above the namespaces, ending with `/` (`screens/`) |
| `TRAMA_S3_PATH_STYLE` | `false` | `s3`: the bucket in the path (`<endpoint>/<bucket>/...`), for MinIO, SeaweedFS and most local servers |
| `TRAMA_BIND`, `PORT` | `0.0.0.0`, `8080` | where it listens |
| `TRAMA_SHUTDOWN_SECONDS` | `10` | how long a stop waits for the requests in flight |
| `DOMAIN`, `HTTP_PORT`, `HTTPS_PORT` | `localhost`, `80`, `443` | Caddy (docker compose) |

A wrong value stops the server with the list of problems (exit code 78).

The data folder has the layout of a bucket, one folder per namespace:
`shop/manifest.json`, `shop/files/...`, `shop/manifests/<id>.json`,
`shop/manifests/index.txt`. A folder written by `trama export` can be
copied in as it is (owned by user 65532); the publish API is the safer way.

With `TRAMA_STORAGE=s3` the same keys are objects of a bucket of any
S3-compatible storage (Amazon S3, Cloudflare R2, MinIO, SeaweedFS...),
under `TRAMA_S3_PREFIX`. The server signs its requests with AWS Signature
Version 4 and writes each object in one `PutObject`, so an app reads the
old manifest or the new one, never a part. Keep the bucket private: the
server reads it with its keys and serves the screens behind the token.
The Tramarket reference app (`integration/` of the repository) runs it
against SeaweedFS in Docker.

## Hardening in place {#hardening}

- Refuses to start without `TRAMA_AUTH_MODE`; `hs256` and `none` log a
  warning at start.
- Strict names: a namespace, `manifest.json` or `files/<name>.<hash>.json`;
  escapes (`%`), backslashes and empty segments are `404`, and the storage
  refuses paths and links that leave its folder.
- Separate credentials for reading (JWT) and publishing (key, constant-time
  comparison).
- Body limits, an in-memory rate limit per client address and a stricter
  one for failed tokens and keys.
- `X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY`,
  `Referrer-Policy: no-referrer`, `Content-Security-Policy: default-src 'none'`;
  Caddy adds `Strict-Transport-Security`. No `Server` or `X-Powered-By`.
- An access log of one JSON line per request (time, client address,
  method, path, status, duration, kind of authentication, reason of a
  refusal) that never holds headers, queries, bodies, tokens or keys.
- `GET /healthz` for the health check; `SIGTERM` finishes the requests in
  flight.
- Non-root user, read-only file system, no Linux capabilities, memory and
  process limits (docker compose).

## What is not covered {#not-covered}

- **Sign-in and tokens**: the server never issues, refreshes or revokes
  tokens. A token stays valid until its `exp`; there is no revocation list
  or introspection.
- **Hiding screens from signed-in users**: whoever may read a namespace
  gets its JSON. Keep secrets out of screens, and per-user data in your
  API (`fetch`), not in screens.
- **More than one instance**: rate limits and publish locks live in
  memory. With an `s3` storage several instances read the same bucket,
  but publish from one of them only.
- **Backups** of the volume, **monitoring**, metrics and alerts, an audit
  trail of publications beyond the access log, rotation of the publish key
  without a restart.
- **DDoS protection** or a WAF, compression, a CDN in front of protected
  screens, signed manifests.
- **A security review**: none was done. Have yours.
