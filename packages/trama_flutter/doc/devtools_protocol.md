# The trama DevTools protocol (version 1)

The app side of the trama DevTools tab (`TramaDevToolsAgent`, in
`lib/src/devtools/`) talks to tools over the VM service: commands are
service extensions `ext.trama.<command>` on the main isolate, and every event
goes to both the `Extension` stream (read by DevTools) and the `ToolEvent`
stream (the one the Dart debug adapter forwards to editors, as
`dart.toolEvent`). The tab, the VS Code extension and the MCP server use the
same protocol.

It exists only in debug and profile builds (`--dart-define=TRAMA_DEVTOOLS=false`
turns it off in profile); release builds do not have it.

## Rules

- Every command answers a JSON object: `{"ok": true, "data": ...}` or
  `{"ok": false, "error": "<text>"}`. Parameters are strings, as the VM
  service sends them (the VM adds `isolateId`); numbers are written as text
  and structured values (`breakpoints`, `value`) as JSON text.
- Call `hello` first. Before it the app only records: it does not validate
  documents, follow steps, count rebuilds or post events.
- Values are redacted as observers see them (`TramaRegistry.redactKeys`, the
  `sensitive` marks of the document, JWT and `Bearer` values). Texts longer
  than 4096 characters, lists and maps longer than 100 items and nesting
  deeper than 12 levels are cut with a note of what was left out.
- Durations are integers in microseconds; times (`at`, `opened`) are
  milliseconds since the epoch.
- Sessions are known by the `id` that `sessions` gives (an integer, sent as
  text in parameters).

## Commands

| Command | Parameters | `data` |
|---|---|---|
| `hello` | | `{protocol: 1, trama: "x.y.z", capabilities: [...]}` |
| `sessions` | | `{sessions: [Session], groups: [{id, sessions: [id]}]}` |
| `load` | `screen` (optional) | `[Load]`, oldest first, the last 100 |
| `actions` | | `[Entry]`, oldest first, the last 2000 |
| `state` | `session` | `{session, state, env, params}` |
| `write` | `session`, `path`, `value` (JSON) | like `state`, after the write |
| `tree` | `session` | `{session, root: Node, templates: [Node]}` |
| `node` | `session`, `node` (id) | `NodeDetail` |
| `resetRebuilds` | `session` | like `tree`, with the counts at zero |
| `setBreakpoints` | `breakpoints` (JSON list of Breakpoint); `author` (optional) | `[Breakpoint]` with `hits`, `verified` and `message` |
| `breakpoints` | | `[Breakpoint]` |
| `paused` | | `Pause`, or `null` |
| `resume` | `mode`: `continue`, `next`, `in` or `out`; `session` (optional, checked); `author` (optional) | `true` |
| `pauseAll` | `author` (optional) | `true` |
| `eval` | `expression`; `frame` or `session` (optional) | `{value}` |
| `variables` | `frame` or `session` (optional); `path`; `offset`, `count` | `{path, total, variables: [{name, path, value, expandable}]}` |
| `sourceMap` | `screen` | the source map of the screen (the JSON of its `.map.json`), or `null` when it has none |
| `locationsAt` | `file`, `line` | `[{screen, location}]`: the steps written at that line (or the next line below with steps) in every screen whose map was read |

`write` goes through the `StateMiddleware`s of the app (a veto changes
nothing) and enters the log with the author `tool`. `env` and `params` cannot
be written.

Expressions (of `eval`, conditions, expression breakpoints and logpoints)
see the locals of the step plus `args`, its evaluated arguments (`null`
for a sensitive step), and, after a failure, `error`.

`eval` and `variables` read the paused step of `frame` (the `frame` of the
Pause; an error when that pause ended), else the current pause, else with
`session` the screen scope of that session. An expression that names a
state key the document marks sensitive answers `[REDACTED]`.

`variables` pages the values by path: an empty `path` gives the roots
(`locals` while paused, `state`, `env`, `params`); each child has the `path`
to ask for its own children, segments joined by `.` (list indexes as
numbers: `state.cart.items.0`). Maps and lists show as `Map(n)` and
`List(n)` with `expandable: true`. `count` defaults to 100.

## Events

| Kind | When | Data |
|---|---|---|
| `trama:sessions` | a session opens, closes, shows or changes route | like `sessions` |
| `trama:load` | a screen loads or fails, or its validation and first frame are measured | `Load` |
| `trama:log` | every 100 ms with new or changed entries | `{entries: [Entry]}` |
| `trama:paused` | a sequence stopped before a step | `Pause` |
| `trama:resumed` | the pause ended | `Pause` plus `reason`: the `mode`, `cancelled`, `closed` or `reload` (whole app: `{pause, reason, wholeApp: true}`) |
| `trama:sourceMap` | the source map of a screen was read: the entries, pauses, nodes and breakpoints of that screen now have `source` | `{screen}` |
| `trama:breakpoint` | the app changed a breakpoint: an expression of it failed and turned it off | `Breakpoint` with `enabled: false` and `error` |

## Source maps

When a screen was exported with its source map (the default; not with
`--no-source-map`), the agent reads it once a tool is connected, from the
sources of the repository of the app (`<namespace>/` plus
`TramaSourceMap.pathFor(file)` of the candidate opened), and only when its
`hash` is the one of the document. From then on, every place that names a
step or a node of that screen also has `source`:
`{package, file, line, column}` (the file relative to the screens package),
the innermost place where it was written:

- `step` and `log` entries of `actions` and `trama:log`;
- the Pause (`source` of the step and `sources`, one per item of `stack`,
  `null` where unknown);
- the Nodes of `tree` (where their first handler was written);
- the Breakpoints with a `location` or `node`.

Without a map nothing changes: there is no `source`. To open a source in
the editor, a tool finds the folder of `package` in its workspace and asks
the IDE (DevTools uses the `Editor.navigateToCode` service of the Dart
Tooling Daemon, when the IDE registers it).

## Objects

**Session**: `id`, `screen`, `parent` (the session of the screen of a `defer`
part), `group` (shared state), `route`, `fragment` (not a `TramaPage`),
`opened`, `session` (time to open), `firstDraw`, `validate`, `issues`
(`[{code, severity, path, message}]`), `load` (id of its Load).

**Load**: `id`, `screen`, `at`, `session`, `duration`; when it failed `error`
and `attempts`; otherwise `origin`, `manifestOrigin`, `manifestAge`,
`notModified` (an HTTP `304`), `etag`, `hash`, `stages` (`manifest`, `fetch`,
`sha`, `parse`, `validate`, `session`, `firstDraw`), `candidates`
(`[{file, hash, requires, selected, missing}]`, newest first) and `attempts`
(`[{origin, path, error}]`).

**Entry**: `seq` (grows; an entry that changes keeps its `seq`), `kind`,
`session`, `at`, `invocation` and, by kind:

- `step`: `name`, `location`, `parent` (invocation of the step it is nested
  in), `trigger` (`{id, event, node, location}`), `depth`, `args`,
  `sensitive`, `status` (`running`, `ok`, `error`, `cancelled`), `result` or
  `error`, `duration`. Without a tab connected only registered actions have
  entries.
- `service`: `service`, `method`, `path`, `status` or `error`, `duration`.
- `navigation`: `action`, `request`, `result` or `error`, `duration`.
- `state`: `path`, `old`, `value`, `author` (`step`, `bind`, `app`, `feed`,
  `restore`, `tool`).
- `emit`: `name`, `data`.
- `error`: `errorKind` (the `ErrorKind`), `message`, `source`, `node`.
- `log`: `message` (the text of a logpoint, its `${}` parts evaluated and
  redacted), `breakpoint`, `location`.

**Node** (of `tree`): `id`, `location`, `type` or `use`, `slot`, `if`
(source), `for` (source), `shown`, `instances`, `rebuilds`, `reason` (the
state path that caused the last rebuild, or `parent`), `errors`, `host` (for
a `hostSlot`: the type of the widget the page gives, or `fallback`),
`children`.

**NodeDetail**: `session`, `id`, `json` (the node as in the document, its
child nodes as `#id`), `instances` (`[{key, rebuilds, reason, props}]`, the
props with their values now) and `errors`.

**Breakpoint**: `id` (chosen by the tool) and `kind`:

| `kind` | Fields | Stops |
|---|---|---|
| `action` | `location` (exact) or `name` (the value of `do`) | before the step |
| `node` | `node` (the id) | before the first step of any handler of the node |
| `expression` | `expression`; `mode`: `rising` (default) or `always` | before any step where the expression, in the scope of that step, turns true (`always`: is true) |
| `state` | `path` | after the step that wrote the path or what is under or over it (before the next step of its sequence); a write outside steps (`bind`, the app, the tab) before the next step of any sequence |
| `failure` | `unhandledOnly` (default false) | when a step fails, before its `onError`, with `error` in the scope; `unhandledOnly`: only steps without their own `onError` |

Any kind takes `screen` (only that screen), `condition` (an expression in
the scope of the step; the breakpoint stops only when it is true),
`hitCondition` (`3`: the third hit, `%3`: every third, `>=3`, `>3`, `==3`),
`logMessage` (a logpoint: the text, with `${expression}` parts, goes to the
log as a `log` entry and nothing stops), `wholeApp` (stop the whole app in
the Dart debugger instead of only trama) and `enabled` (default true). A
hit is counted when the breakpoint is reached and its condition is true. An
expression or condition that fails turns the breakpoint off (`enabled:
false`, `error`) and posts `trama:breakpoint`.

Answered with `hits`, `error` and `verified`: whether a screen open now has
the step or node of an `action` or `node` breakpoint with a location
(`false` with a `message` when none has it; it still applies to screens
opened later); the other kinds are always verified. Fields this version
does not know are ignored.

`author` names the tool that set a breakpoint or asked to pause, so the
others can tell: the MCP server sends `author: mcp`, and the tab shows
"paused by mcp". The tab sends none. A breakpoint may carry its own
`author`; otherwise it takes the `author` of `setBreakpoints`.

**Pause**: `pause` (id), `reason` (`breakpoint`, `step`, `pause`, `state`,
`failure`), `author` (who caused it: the `author` of the breakpoint, of
`pauseAll` or of the `resume` that stepped; `null` for the tab), `error` (for `failure`), `change` (for `state`: `{path, old,
value, author}`), `wholeApp` (true when the whole app is stopped),
`breakpoint` (id), `session`, `screen`, `location`, `name`, `invocation`,
`parent`, `level` (0 for the steps of the event, one more inside each `run`,
`if`, `onError`, `finally`), `depth` (`run` levels), `runs` (the names of the
`run` actions, outermost first), `stack` (the location of the step and of
each step it is nested in, innermost first), `frame` (the id for `eval` and
`variables`), `trigger`, `sensitive`, `args`, `locals` and `previous`
(`{location, name, result | error}` of the step before, in the same
sequence).

## Pausing

Only trama pauses: the step waits on a future, the UI, timers and the VM
service go on. While a sequence is paused every other sequence of every
session waits before its next step. A pause ends with `resume`, when its
sequence is cancelled (`restart` policy, the screen closes), when its session
is disposed and on hot reload, which also releases the waiting sequences.
`next` stops at the next step of the same list or of a shallower one, `in` at
the next step even inside `run`, `if`, `onError` or `finally`, `out` at the
next step of a shallower list, all in the same sequence. The time a step
spent paused is not part of its `duration` nor of the `timeout` of its
action.

## Pausing the whole app

A breakpoint with `wholeApp` (and the Next, Step into and Step out that
follow it) stops the whole app in the Dart debugger instead (D49): the UI
freezes and the `ext.trama.*` commands wait in the queue until the isolate
resumes. Before stopping, the agent posts `trama:paused` (with
`wholeApp: true`) on both streams and then calls `debugger()` inside
`_tramaBreak`, so a debugger client (VS Code) stops there:

```dart
// package:trama_flutter/src/devtools/agent.dart
@pragma('vm:never-inline')
void _tramaBreak(
  String location, // the step, as `root.on.tap[1]`
  Object? args, // its arguments, redacted
  Object? locals, // its locals, redacted
  Map<String, Object?> pause, // the Pause, as trama:paused gives it
);
```

A `state` breakpoint with `wholeApp` stops right inside the write, so the
Dart stack shows who wrote (a step, a `bind` or Flutter code of the app);
its Pause has only `reason: state`, `change` and `wholeApp`.

While the app is stopped, a tool uses the VM service `evaluate` on the
library `package:trama_flutter/src/devtools/agent.dart` (or
`evaluateInFrame` on the `_tramaBreak` frame) with these statics of
`TramaDevToolsAgent`:

| Static | Type | Use |
|---|---|---|
| `TramaDevToolsAgent.pausedJson` | `String?` | the Pause as JSON text; `null` when the app is not stopped by trama |
| `TramaDevToolsAgent.evalJson(String expression)` | `String` | the answer of `eval` (`{ok, data}` or `{ok, error}`, as JSON text) in the scope of the stopped step |
| `TramaDevToolsAgent.variablesJson(String path)` | `String` | the answer of `variables` for `path`, as JSON text |
| `TramaDevToolsAgent.command` | `String?` | set it to `continue` (the default), `next`, `in` or `out` before resuming the isolate |

So "next step" in an editor is: `evaluate` `TramaDevToolsAgent.command =
'next'`, then `resume` the isolate (not a Dart step over, which would go
into the interpreter). After the resume the agent reads and clears
`command`, clears `pausedJson` and posts `trama:resumed` with
`wholeApp: true`. Release builds have none of this.

