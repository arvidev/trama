## 0.0.7

- The README and the description say it plainly: an example back end, never for production. In production your screens are always served by your own server; this one reproduces an environment for tests.
- A copy of it ships inside `trama_cli` (`server/`), for `trama server`.

## 0.0.6

- No changes of its own; released with trama 0.0.6.

## 0.0.5

- S3-compatible storage: `TRAMA_STORAGE=s3` keeps the published screens in a bucket of Amazon S3, Cloudflare R2, MinIO, SeaweedFS or any S3-compatible service (`TRAMA_S3_ENDPOINT`, `TRAMA_S3_BUCKET`, `TRAMA_S3_ACCESS_KEY_ID`, `TRAMA_S3_SECRET_ACCESS_KEY`, `TRAMA_S3_REGION`, `TRAMA_S3_PREFIX`, `TRAMA_S3_PATH_STYLE`), with requests signed with AWS Signature Version 4. `disk` stays the default.

## 0.0.4

- No changes of its own; released with trama 0.0.4.

## 0.0.3

- First version of `trama_server`, a small, secure-by-default back end for the screens of `trama export`. It is a starting point for usability tests, to review and adapt to your company; it comes with no warranty.
- Read API: `GET /trama/<namespace>/manifest.json` and `/files/<file>` behind `Authorization: Bearer <JWT>` of your identity provider (JWKS URL, issuer and audience; RS/PS/ES/EdDSA, never `none`; `exp` required, clock skew, JWKS cache refreshed on key rotation), an `hs256` mode for local tests and an explicit `none` mode for local development.
- Access rules per namespace from a YAML file: claims, public namespaces and public screens. Without the file every namespace needs a valid token and nothing is public.
- Negotiation by `x-trama-capabilities` with the capabilities files of the released app versions; `ETag` and `304`, `Cache-Control: private`, strict path validation.
- Publish API for CI with its own key: immutable uploads checked against their hash, a manifest commit that checks every file, the last `TRAMA_KEEP` manifests kept, an atomic swap, rollback, history and current, in the format of `scripts/trama_publish.sh` (`trama create --publish bff`).
- Hardening: it refuses to start without an authentication setting; body limits, rate limits, security headers, a JSON access log without tokens or keys, `/healthz`, graceful shutdown.
- A Docker image (a static executable on `scratch`, non-root, read-only) and a docker compose setup with Caddy for automatic HTTPS.
