---
title: AI agents
description: The MCP server of trama and the skills that teach an AI coding agent to write screens.
---

# AI agents

An AI coding agent writes trama screens well when it can look up the
contracts, check its work and read the docs. trama gives it two things:

- **`trama mcp`**, an MCP server with tools over the project;
- **skills**, short guides in the Agent Skills format (`SKILL.md`).

## The MCP server {#the-mcp-server}

`trama mcp` serves its tools over stdio. Register it in the MCP client of
the agent with the project folder (`trama doctor` prints the entry with
the path of the current folder):

```json
{
  "mcpServers": {
    "trama": {"command": "trama", "args": ["mcp", "--project", "/path/to/shop"]}
  }
}
```

The project is found as `trama dev` finds it: the root of a project made
by `trama create`, its `app/` or `screens/`, or a screens package alone.

| Tool | What it does |
|---|---|
| `trama_screens` | lists the screens packages, each with `name`, `root`, `out`, its `modules` (`class`, `file`, `namespace`: the classes that extend `TramaModule`) and its `screens` (`class`, `file`, `id`, `exported`: the classes that extend `Screen`, and whether the export has them) |
| `trama_catalog` | the names of the components, actions, functions and services the screens may use; with `name`, the whole contract of one (props and types, variants, events, slots, locals, methods, `bind`) |
| `trama_check` | `trama check --format json`: every problem, with `code`, `source`, `screen` and `path` |
| `trama_explain` | what a problem code means and how to fix it |
| `trama_validate` | checks one screen JSON document against the catalog of the package |
| `trama_export` | exports the screens; a dry run unless `dryRun` is `false`; `formSchemas` writes the [JSON Schema of each form](../reference/forms-and-lists.md#the-rules-of-a-form-for-the-backend) |
| `trama_docs` | searches this documentation and the skills, or returns a page |

The tools above work on the files; [the debugger tools](#debugging-the-running-app)
work on the running app.

The tools run the same export as the command line, with the catalogs and
the validators of the modules of the project, and write nothing to the standard output
besides the protocol. The first `trama_catalog` compiles the screens
package (a few seconds); later calls reuse the result until a Dart file
changes.

## Debugging the running app {#debugging-the-running-app}

The same server reaches a running app (debug or profile build) through
its VM service and the trama agent the DevTools tab uses. Under
`trama dev` nothing else is needed: it runs `flutter run
--vmservice-out-file=app/.dart_tool/trama/vm_service_uri`, and the tools
read that file. For an app started otherwise, pass its VM service URI,
the `http://127.0.0.1:<port>/<code>=/` that `flutter run` prints, to
`trama mcp --vm-service <uri>` or to the tool `trama_connect`.

| Tool | What it does |
|---|---|
| `trama_connect` | connects to an app (by default the one of `trama dev`) and lists its screens |
| `trama_sessions` | the open screens, fragments and shared state groups, with load times and validation issues |
| `trama_load` | the stages of each load, the origin, `304`, the hash and why each candidate was chosen |
| `trama_actions` | the last steps, requests, navigations, state changes, emits and errors, filtered by `session`, `name`, `errors` or `since` |
| `trama_state` | the state, env and params of a screen, or one `path` of them |
| `trama_write` | writes a state path, through the `StateMiddleware`s of the app (a veto changes nothing) |
| `trama_tree` | the node tree with rebuild counts and errors; with `node`, its JSON and props now |
| `trama_breakpoints` | lists, sets, adds and removes breakpoints, as in the DevTools tab: on a node, an action step, an expression that turns true, a write to a state path or a failure, with `condition`, `hitCondition`, `logMessage` (a logpoint) and `wholeApp` |
| `trama_pause` | pauses trama at the next step |
| `trama_wait_pause` | waits for a pause and returns where it stopped, the stack, the arguments and locals, the step before and the `frame` |
| `trama_eval` | evaluates an expression in the scope of a paused frame or of a screen |
| `trama_variables` | pages the variables of a frame or a screen by path |
| `trama_resume` | `continue`, `next`, `in` or `out` |

Only trama pauses: the UI, timers and the VM service go on, and every
trama sequence of the app waits until `trama_resume`. Values come
redacted by the app, as the DevTools tab sees them: keys of
`RedactKey`, the `sensitive` marks of the document, JWT and `Bearer`
values. No tool runs an action or a service of the app.

Every step location the tools return (a pause, its stack and the step
before, the entries of `trama_actions`, the breakpoints) also comes as
`source`, the place of the DSL, as `screens/lib/home/home_screen.dart:42:7`.
The tools read it from the source maps (`files/*.map.json`) of the export
of the project: the one `trama dev` keeps in the assets of the app, or the
`--out` of `trama export`. An action breakpoint takes a line of the DSL
too: `{"id": "pay", "kind": "action", "location":
"screens/lib/cart/checkout_screen.dart:42"}` becomes one breakpoint per step
written on that line (or the next line below with steps). When a DSL file
changed after the export that wrote its map, the answer has a `warnings`
entry: export again (`trama dev` does it on save).

A breakpoint with `wholeApp` stops the whole app in the Dart debugger
(the UI freezes too). The commands of the agent wait until it resumes,
so the tools read the stopped app through the VM service: only
`trama_wait_pause`, `trama_eval`, `trama_variables` and `trama_resume`
answer until then.

## Skills {#skills}

The skills live in
[`packages/trama_cli/skills`](https://github.com/arvidev/trama/tree/main/packages/trama_cli/skills),
one folder each, with a short `SKILL.md` and `references/` the agent
reads when it needs the details:

| Skill | Teaches |
|---|---|
| `trama-screens` | a screen with the DSL: state, params, expressions, widgets, contracts |
| `trama-actions` | actions, services, navigation, named actions, errors |
| `trama-forms` | forms, validators, server errors, the JSON Schema of a form |
| `trama-lists` | lists with keys, feeds, pull to refresh |
| `trama-hybrid` | trama and Flutter on the same page, both ways |
| `trama-testing` | tests without Flutter and in the app |
| `trama-mcp` | the tools of `trama mcp`, to write screens and to debug the running app |

`trama create <name> --skills` copies them into `.claude/skills/` of the
new project. In an existing project, copy the `trama-*` folders into the
folder your agent loads skills from. Every Dart example in them compiles
and exports in a project made by `trama create`, and they match the
version of `trama_cli` they come with.
