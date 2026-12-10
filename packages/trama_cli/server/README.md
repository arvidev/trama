# The local server of trama

What `trama server up` copies into your project (`local_server/` by
default) and runs with Docker Compose: a storage (S3, SeaweedFS), the trama
server and a gateway, the only port your app uses.

FOR TESTS ON YOUR MACHINE, NEVER FOR PRODUCTION. The keys in `.env` are
generated for this machine; change anything here as you need.

    gateway   http://127.0.0.1:<TRAMA_LOCAL_PORT>   /trama/... and /publish/...
      └─ trama        trama_server: tokens (HS256), the publish API
           └─ storage SeaweedFS, an S3 bucket

- `docker-compose.yml`: the three services.
- `.env`: the port, the secrets and the token settings, generated on the
  first `trama server up`; never commit it.
- `gateway/`: the gateway. The `x-test-*` headers of a request inject a
  fault into it (`x-test-latency-ms`, `x-test-status`, `x-test-offline`,
  `x-test-corrupt`, `x-test-path`); `GET /__test/log` lists the requests.
- `trama_server/`: the code of the trama server, built into an image.
