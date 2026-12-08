# trama_server

> **A starting point, not a production setup.** `trama_server` and its
> Docker and Caddy setup are a minimal, functional and secure starting
> point for initial usability tests of trama. Review and adapt their
> security, authentication, storage, keys and operations to your company
> before you rely on them. The repository is public and you use it at
> your own risk, with no warranty: the trama project takes no
> responsibility for protecting your screens or data (keeping people
> outside your company from downloading your screens to reuse them
> elsewhere is your job).

A small back end that sits in front of the screens exported by
`trama export`:

- **Read API** for the app: `GET /trama/<namespace>/manifest.json` and
  `GET /trama/<namespace>/files/<file>`, behind
  `Authorization: Bearer <JWT>` from your identity provider (checked with
  its JWKS, issuer and audience), with access rules per namespace, public
  namespaces or screens (a login screen), negotiation by
  `x-trama-capabilities`, `ETag`/`304` and `Cache-Control: private`.
- **Publish API** for CI, with its own key, driven by `curl`: upload
  immutable files (hash checked), commit a manifest (every file checked,
  history kept, swapped at once), roll back, history, current.
  `trama create --publish bff` writes the script and the CI job that use
  it.
- **Hardening**: refuses to start without an authentication setting, body
  limits, rate limits, security headers, an access log without tokens or
  keys, `/healthz`, graceful shutdown.

The point of the authentication is that people outside your company cannot
download your screens. It does not hide the JSON from signed-in users: the
app downloads it to render it.

## Run it

On a VPS with Docker, a DNS name pointing to it and ports 80 and 443 open:

```bash
git clone https://github.com/arvidev/trama.git
cd trama/packages/trama_server
cp .env.example .env    # DOMAIN, TRAMA_AUTH_MODE, TRAMA_JWKS_URL...
docker compose up -d --build
curl https://$DOMAIN/healthz
```

Caddy gets the certificate of `DOMAIN` and forwards to the server, which
runs as a non-root user on a read-only file system; the screens live in the
`trama-data` volume, or in a bucket of any S3-compatible storage with
`TRAMA_STORAGE=s3` (see `.env.example`). Leave `DOMAIN=localhost` to try it on your machine
(`curl -k https://localhost/healthz`).

## Develop

```bash
fvm dart test
TRAMA_AUTH_MODE=none TRAMA_DATA_DIR=build/data PORT=8080 \
  fvm dart run bin/trama_server.dart
```

Configuration, access rules, provider setup and the HTTP contract of the
publish API: the [server page](../trama_cli/doc/tools/server.md) of the
documentation.
