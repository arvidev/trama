<!-- Generated from https://trama.arvidev.com/tools/cli/server/; edit the site. -->

# trama server

Runs a local server of screens for tests, in Docker: a storage, the trama server and a gateway, with keys generated for this machine. Never for production.

## Synopsis

```text
trama server <up|down|status|logs|reset|token> [--dir <folder>]
```

```bash
dart run trama_cli:trama server up
```

## Description

The first `up` copies the server into the project (`local_server/`), writes its `.env` with a port and keys made for this machine and a `.gitignore` that keeps `.env` out of git, then starts it with `docker compose up --build --wait`. The files are yours: later runs keep what you changed. It needs Docker with Compose.

## Options

| Option | What it does |
| --- | --- |
| `up [--port 7370]` | starts it; `--port` is the port of the gateway, the first time |
| `down` | stops it and keeps the data |
| `status` | the services and their health |
| `logs [-f]` | the last lines of the logs |
| `reset` | stops it and deletes the published screens |
| `token [--subject] [--hours 24]` | prints a token it accepts, for the app |
| `--dir local_server` | the folder of the server in the project |

## Exit codes

|   |   |
| --- | --- |
| `0` | done |
| `64` | usage error |
| `66` | no server in the folder: run up first |
| `69` | no Docker with Compose |

## Used in

[A local server for tests](https://trama.arvidev.com/docs/delivery/local/)

Source: https://trama.arvidev.com/tools/cli/server/
