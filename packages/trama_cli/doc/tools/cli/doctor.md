<!-- Generated from https://trama.arvidev.com/tools/cli/doctor/; edit the site. -->

# trama doctor

Checks the setup: Flutter and the pub cache on the PATH, the assets of the exported screens and the lint plugin, and says how to register trama mcp.

## Synopsis

```text
trama doctor
```

```bash
dart run trama_cli:trama doctor
```

```text
trama doctor (trama_cli 0.0.7)
[ok] flutter: /Users/me/fvm/default/bin/flutter
[ok] pub-cache: /Users/me/.pub-cache/bin is on the PATH
[ok] trama_lint: plugin enabled in analysis_options.yaml
[info] mcp: to give an AI agent the tools of trama (screens, catalog, check, export, docs), register trama mcp in its MCP client: {"mcpServers":{"trama":{"command":"trama","args":["mcp","--project","/path/to/demo"]}}}
0 errors, 0 warnings
```

## Description

Each line is `[ok]`, `[info]`, `[warning]` or `[error]`, with what to do. It changes nothing.

## Used in

[Tools](https://trama.arvidev.com/tools/)

Source: https://trama.arvidev.com/tools/cli/doctor/
