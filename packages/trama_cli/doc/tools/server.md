<!-- Generated from https://trama.arvidev.com/tools/server/; edit the site. -->

# trama_server

An example back end (a BFF) for the screens, to reproduce an environment in tests: it serves the exported files behind a token and takes publications.

> **Never for production:** In production your screens are always served by your own server, designed for your company. This one exists for tests, as when a company evaluates trama.

## Running it

- On your machine, with a storage and a gateway: [trama server](https://trama.arvidev.com/docs/delivery/local/) .
- From the repository ( `packages/trama_server` ), with Docker Compose and Caddy for HTTPS: clone [github.com/arvidev/trama](https://github.com/arvidev/trama) and follow its README.

## The APIs

|   |   |
| --- | --- |
| `GET /trama/<ns>/manifest.json`, `GET /trama/<ns>/files/<file>` | the screens, with `Authorization: Bearer <JWT>`, ETag/304 and negotiation by `x-trama-capabilities` |
| `PUT /publish/<ns>/files/<file>`, `POST /publish/<ns>/manifest` | publish, with the publish key: the files, then the manifest |
| `POST /publish/<ns>/rollback`, `GET /publish/<ns>/history`, `GET /publish/<ns>/current` | roll back, the kept manifests, the live one |
| `GET /healthz` | health |

## Environment variables

| Variable | Default | Rule |
| --- | --- | --- |
| `PORT` | 8080 | 1–65535 |
| `TRAMA_BIND` | 0.0.0.0 | the address it listens on |
| `TRAMA_STORAGE` | disk | disk or s3 |
| `TRAMA_DATA_DIR` | /data | the folder of the namespaces (disk) |
| `TRAMA_S3_ENDPOINT` | — | required with s3; the URL of the storage |
| `TRAMA_S3_BUCKET` | — | required with s3 |
| `TRAMA_S3_ACCESS_KEY_ID` | — | required with s3 |
| `TRAMA_S3_SECRET_ACCESS_KEY` | — | required with s3 |
| `TRAMA_S3_REGION` | us-east-1 | s3 |
| `TRAMA_S3_PREFIX` | (empty) | a folder above the namespaces; ends with / |
| `TRAMA_S3_PATH_STYLE` | false | the bucket in the path of the URL |
| `TRAMA_AUTH_MODE` | — | required: jwks, hs256 or none |
| `TRAMA_JWKS_URL` | — | required with jwks; https (http only on localhost) |
| `TRAMA_JWT_ISSUER` | — | required with jwks |
| `TRAMA_JWT_AUDIENCE` | — | required with jwks; a list |
| `TRAMA_JWT_AUDIENCE_CLAIM` | aud | the claim of the audience |
| `TRAMA_JWT_ALGORITHMS` | — | a list; only RS*/ES*/PS* (jwksAlgorithms) |
| `TRAMA_JWKS_CACHE_SECONDS` | 600 | 30–86400 |
| `TRAMA_JWT_CLOCK_SKEW_SECONDS` | 60 | up to 300 |
| `TRAMA_JWT_HS256_SECRET` | — | required with hs256; at least 32 characters; local tests only |
| `TRAMA_ACCESS_FILE` | — | access rules; without it every namespace needs a valid token |
| `TRAMA_CAPABILITIES_DIR` | — | capabilities of the released apps, for negotiation |
| `TRAMA_PUBLISH_KEY` | — | at least 32 characters; without it the publish API is off |
| `TRAMA_KEEP` | 10 | manifests kept for rollback, 1–1000 |
| `TRAMA_MAX_FILE_BYTES` | 1 MiB | 1 KiB–64 MiB |
| `TRAMA_MAX_MANIFEST_BYTES` | 1 MiB | 1 KiB–64 MiB |
| `TRAMA_RATE_LIMIT_PER_MINUTE` | 600 | per address; 0 turns it off |
| `TRAMA_AUTH_FAILURES_PER_MINUTE` | 30 | failed authentications before 429; 0 turns it off |
| `TRAMA_TRUST_PROXY` | false | use the last X-Forwarded-For (only behind a proxy) |
| `TRAMA_CORS_ORIGINS` | (empty) | web origins that may read (CORS) |
| `TRAMA_SHUTDOWN_SECONDS` | 10 | wait on shutdown, up to 300 |

Source: https://trama.arvidev.com/tools/server/
