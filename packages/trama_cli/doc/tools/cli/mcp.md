<!-- Generated from https://trama.arvidev.com/tools/cli/mcp/; edit the site. -->

# trama mcp

An MCP server over stdio that gives an AI agent the tools of trama: the screens and catalog of the project, the checks of CI, the docs, and the running app to read and debug.

## Synopsis

```text
trama mcp [--project <dir>] [--vm-service <uri>]
```

## The protocol

It speaks MCP 2026-07-28, the stateless protocol: no `initialize` and no session, each request carries its protocol version and the capabilities of the client, and `server/discover` says what the server supports. Clients of the earlier versions (2024-11-05 to 2025-11-25) still initialize and use the same tools.

## Register it

In the MCP client of your agent; [`trama doctor`](https://trama.arvidev.com/tools/cli/doctor/) prints this entry with the folder of the project:

```json
{"mcpServers":{"trama":{"command":"trama","args":["mcp","--project","/path/to/project"]}}}
```

`trama` on the PATH comes from `dart pub global activate trama_cli`. `--project` is the root of the project, its app or its screens package; `--vm-service` is the URI `flutter run` prints, for the tools of the running app (by default, the app of `trama dev`).

## The project

|   |   |
| --- | --- |
| `trama_screens` | Lists the screens packages of the project, their modules (the classes that extend TramaModule, with the namespace) and their screens (the classes that extend Screen): the class, the file, the screen id and whether the export has it. |
| `trama_catalog` | The contracts the screens may use, from the catalog of the screens package merged with the basic one. |
| `trama_check` | Checks the screens as CI does (trama check --format json): every problem of the contracts, the protocol and the package, and whether the exported files are up to date. |
| `trama_export` | Exports the screens to JSON (trama export). |
| `trama_validate` | Checks one screen JSON document (the "sdui": 1 format the export writes) against the catalog of the screens package and its validators. |
| `trama_explain` | Explains a problem code of trama check (as "unknown-identifier"): what it means, its severity and how to fix it. |
| `trama_docs` | Searches the documentation and the skills of trama (the DSL, actions, services, forms, lists, navigation, testing, the protocol, the CLI). |

`trama_docs` searches a documentation written for agents, inside `trama_cli`: every page of this site as Markdown and the whole public API, generated from the code.

## The running app

|   |   |
| --- | --- |
| `trama_connect` | Connects to a running app (debug or profile) through its VM service and lists its screens. |
| `trama_sessions` | The trama screens open in the app (sessions, fragments, shared state groups), with load times and validation issues. |
| `trama_load` | How each screen loaded: time per stage, origin (memory, cache, bundled, network), 304, hash, the candidates and why one was chosen, failures. |
| `trama_actions` | The last action steps, requests, navigations, state changes, emits and errors of the app, newest last; steps carry "source", the place of the DSL (file:line:column). |
| `trama_state` | The state, env and params of a screen, or the value at "path" (as cart.items.0, or env.user). |
| `trama_write` | Writes a state path of a screen, through the state middlewares of the app (a veto changes nothing); logged with the author tool. |
| `trama_tree` | The node tree of a screen: types, if and for, how many instances, rebuild counts and their reason, errors. |

No call depends on an earlier one. `trama_connect` returns the handle of an app (`"app"`, the URI of its VM service); every other tool of the app takes it as an argument, and without it uses the app of `--vm-service` or the one `trama dev` runs. Several apps can be open at once.

## Debugging the actions

|   |   |
| --- | --- |
| `trama_breakpoints` | Lists, sets, adds and removes breakpoints. |
| `trama_pause` | Pauses trama at the next step of any sequence (the UI and timers go on). |
| `trama_wait_pause` | Waits for the next pause (a breakpoint, a step of next/in/out, trama_pause), up to "timeout" seconds, and returns it (with wholeApp: true when the whole app is stopped; then only this tool, trama_eval, trama_variables and trama_resume answer): where it stopped, the stack, the arguments and locals of the step, the result of the step before and the frame for trama_eval and trama_variables, with "source" and "stackSource", the places of the DSL (file:line:column). |
| `trama_resume` | Ends the pause: continue, or next (the next step of the same list or a shallower one), in (also inside run, if, onError, finally) or out (the next step of a shallower list). |
| `trama_eval` | Evaluates an expression of the trama language in the scope of the paused step (or "frame"), or of a screen ("session"). |
| `trama_variables` | The variables of the paused step (or "frame") or of a screen ("session"), page by page: an empty "path" gives the roots (locals, state, env, params); each child has the path of its own children. |

Values from the app come redacted, as in the logs. After the agent edits a screen, `trama_check` says what to fix.

Source: https://trama.arvidev.com/tools/cli/mcp/
