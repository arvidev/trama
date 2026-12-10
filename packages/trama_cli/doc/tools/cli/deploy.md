<!-- Generated from https://trama.arvidev.com/tools/cli/deploy/; edit the site. -->

# trama deploy

Publishes the exported screens to the local server of `trama server`: the files first, the manifest of each namespace last.

## Synopsis

```text
trama deploy --local <url> [--out build/trama] [--dir local_server]
```

```bash
dart run trama_cli:trama deploy --local http://127.0.0.1:7370
```

## Description

Reads every namespace of `--out`, sends each screen file (the source maps stay on this machine) and then the manifest, with the publish key of `local_server/.env` (or of `TRAMA_PUBLISH_KEY`). The key goes over plain http only to this machine.

## Options

| Option | What it does |
| --- | --- |
| `--local <url>` | the URL of the local server |
| `--out build/trama` | the folder `trama export` wrote |
| `--dir local_server` | the folder of the local server, where the key is |

## Exit codes

|   |   |
| --- | --- |
| `0` | published |
| `1` | the server refused a file or the manifest |
| `64` | usage error |
| `66` | no export, or no key |
| `69` | the server does not answer |

## Used in

[A local server for tests](https://trama.arvidev.com/docs/delivery/local/)

Source: https://trama.arvidev.com/tools/cli/deploy/
