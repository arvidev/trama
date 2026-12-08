---
name: trama-mcp
description: Use the tools of the trama MCP server (trama mcp) while writing and debugging trama screens - list screens, look up the catalog, check, validate and export screens, explain problem codes, search the docs, and read, pause and edit the state of the running app. Use when the trama_* tools are available or when setting up trama mcp for an agent.
---

# The trama MCP server

`trama mcp` serves, over stdio, tools that read the project and run the
commands of `trama` with their output as JSON. Register it in the MCP
client, at the root of the project (`trama doctor` prints the entry):

```json
{"mcpServers": {"trama": {"command": "trama", "args": ["mcp", "--project", "/path/to/shop"]}}}
```

| Tool | Use it to |
|---|---|
| `trama_screens` | list the screens packages: `modules` (`class`, `file`, `namespace`) and `screens` (`class`, `file`, `id`, `exported`) |
| `trama_catalog` | list what screens may use; with `name`, the contract of one component or action (props and types, variants, events, slots, methods, bind) |
| `trama_check` | check every screen as CI does: `{"exitCode", "problems": [...]}` |
| `trama_explain` | explain a problem code and how to fix it |
| `trama_validate` | check one screen JSON document against the catalog |
| `trama_export` | export the screens; a dry run unless `"dryRun": false`; `formSchemas` writes the JSON Schema of each form |
| `trama_docs` | search the docs and these skills (`query`), or read a page (`page`) |

## Workflow

1. Before writing a screen, `trama_screens` for the package, its modules
   and the existing screens, and `trama_catalog` (with `name`) for every
   component or action you are not sure of. Never guess a prop.
2. Write the screen class and add it to the `screens` of its module (see
   `trama-screens`); folders are free.
3. Run `trama_check`. For each error, read `code`, `source` (the file),
   `path` (where in the JSON) and `message`; `trama_explain` when the code
   is unclear. `unlisted-screen` names a screen class that no module lists:
   add `Name()` to the `screens` of its module. Fix and check again until `exitCode` is 0 or only
   `out-of-date` is left.
4. `out-of-date` means the exported JSON is behind the screens: run
   `trama_export` with `"dryRun": false` when the user wants the export
   written (CI checks it).
5. Look things up with `trama_docs` instead of guessing the API.

## Notes

- The first `trama_catalog` call compiles the screens package (a few
  seconds); later calls reuse it until a Dart file changes.
- `compile-error` means a Dart error in a screen or contract: run
  `dart analyze` in the screens package.

## Debugging the running app

With the app running under `trama dev` (it tells `trama mcp` where the
app is), or under `flutter run` (a linked app: `trama link`) after `trama_connect` with the VM service URI `flutter run`
prints, these tools reach the trama agent of the app (debug and profile
builds). Values come redacted by the app.

| Tool | Use it to |
|---|---|
| `trama_sessions` | list the open screens; their `id` is the `session` of the other tools |
| `trama_state`, `trama_write` | read the state (or one `path`) and write a path, through the middlewares of the app |
| `trama_tree` | the node tree, rebuilds and errors; with `node`, its props now |
| `trama_actions` | the last steps, requests, navigations and state changes; `errors`, `name`, `since` filter them |
| `trama_load` | how each screen loaded and which candidate was chosen |
| `trama_breakpoints` | `add`, `remove`, `set`: `{"id", "kind": "node", "node": "<key>"}`, `"action"` (`name` or `location`), `"expression"`, `"state"` (`path`), `"failure"`; any takes `condition`, `hitCondition`, `logMessage`, `wholeApp` |
| `trama_pause`, `trama_wait_pause` | pause at the next step; wait for a pause and get its frame, stack, args and locals |
| `trama_eval`, `trama_variables` | evaluate an expression or page the variables of the paused `frame` (or of a `session`) |
| `trama_resume` | `continue`, `next`, `in` or `out` |

Step locations come with `source`, the line of the DSL
(`screens/lib/home.dart:42:7`), read from the source maps of the
export; an action breakpoint takes `"location": "<file>:<line>"`. A
`warnings` entry means a file changed since the export: export again.

To see why a tap misbehaves: add a breakpoint on the node, ask the user
(or the test) to tap, `trama_wait_pause`, read `args`, `locals` and
`previous`, `trama_eval` what you suspect, then `trama_resume` with
`next` step by step. A logpoint (`logMessage`) logs to `trama_actions`
without stopping. With `wholeApp` the whole app stops in the Dart
debugger: only `trama_wait_pause`, `trama_eval`, `trama_variables` and
`trama_resume` answer then. Always resume before finishing: while paused,
every trama sequence of the app waits.
