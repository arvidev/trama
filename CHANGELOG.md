# Changelog

The changes of the repository as a whole. Each package keeps its own
`CHANGELOG.md` in `packages/<package>/`, and the reference app keeps
[`integration/CHANGELOG.md`](integration/CHANGELOG.md).

## 0.0.7

- A new documentation site, at the same address: plain HTML, light, in
  English and Brazilian Portuguese, with a new logo and color. The
  documentation is a path from the first screen (local, from the assets) to
  a server and to many teams and repositories, with two ways for each step
  (screens in the app or in a package of their own). The tools have their
  own part, with one page per command of the CLI. The old pages are gone and
  their addresses no longer work; the links of the READMEs point to the new
  ones.
- `trama server` and `trama deploy --local`: a local server for tests, in
  Docker, and the command that publishes the screens to it (`trama_cli`).
- `trama mcp`: the stateless MCP protocol (2026-07-28), the `app` handle in
  the debugger tools, and a new, detailed `doc/` (`trama_cli`).
- `trama_server` says plainly that it is an example, never for production.

## 0.0.6

- The trama tab of DevTools: its menus ("choose a session") open again
  instead of a grey box (`trama_flutter`).
- Tramarket: the gateway no longer repeats the headers of the services
  (`integration/`).

## 0.0.5

- A complete project to try trama end to end: **Tramarket**, in
  [`integration/`](integration/README.md). An invented grocery marketplace
  whose screens are written with the DSL, exported, published to
  `trama_server` through its publish API, kept in an S3 bucket (SeaweedFS)
  and served behind the token of the sign-in, with a JSON API and a gateway,
  all in Docker on your machine. `./run.sh project` brings it up and opens
  the app on the iOS simulator; `./run.sh` runs its unit and integration
  tests. See its [README](integration/README.md).
