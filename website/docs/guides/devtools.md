---
title: DevTools
description: The trama tab of Flutter DevTools, panel by panel, breakpoints of every kind, pausing the whole app, redaction, the in-app inspector and what release builds keep.
---

# DevTools

`trama_flutter` brings a **trama** tab to Flutter DevTools. It answers the
questions a server-driven screen raises: how long the screen took to open
and where, where its document came from and why that version, what ran and
with what result, what the state is now, and why a node rebuilt. It also
pauses the actions of a screen at a breakpoint, step by step.

The same channel serves [VS Code](./debugging-vscode.md) (breakpoints on
the lines of the screen DSL) and the [MCP server](./ai-agents.md#debugging-the-running-app)
(AI agents reading and pausing the running app). This page is the tab and
the in-app inspector.

## Turning it on {#turning-it-on}

There is nothing to add. The support lives in `trama_flutter` and starts on
its own with the first `TramaFlutter` or `TramaController`:

- **Debug builds:** on.
- **Profile builds:** on, so you can measure a real build. Turn it off with
  `--dart-define=TRAMA_DEVTOOLS=false`.
- **Release builds:** not there. Every entry point is behind a compile-time
  constant, so the compiler drops the agent, its strings and its closures;
  a CI job builds the example app in release and fails if
  `ext.trama`, `TramaDevToolsAgent` or `trama:log` are in the binary.

Run the app (`flutter run`), open DevTools (the link `flutter run` prints,
or the DevTools button of your editor) and choose the **trama** tab. The
first time, DevTools asks whether to enable the extension of
`trama_flutter`; accept it once per project.

The app only records what is cheap until the tab connects: the loads, the
sessions and the registered actions. Following every step, checking the
documents and counting rebuilds start when a tab (or the
[inspector](#the-in-app-inspector)) connects, so a profile build measures
the app, not the tool.

## The panels {#the-panels}

### Sessions {#sessions}

Every open trama screen, grouped by the Flutter route that shows it:

- **page** (a `TramaPage`), **fragment** (a `TramaScreen` inside a Flutter
  page) or **defer** (the part of another screen, with its parent);
- the group of **shared state** it belongs to (a `TramaSharedScope`), and
  the other sessions of the group;
- the time to open the session and to draw the first frame;
- the **issues** of the document against the contracts of this app: the
  tab checks each screen as it opens, in debug and profile only (release
  never does).

Choose a session in the other panels to see only it.

### Load {#load}

One line per screen load, newest first, as in:

```text
market/cart  312 ms  manifest memory (40 s) · file remote 304 · sha ok · candidate files/cart.3c1d.json (files/cart.9f0e.json needs component market.deliveryEta v2)
  manifest 0.0 ms · fetch 188 ms · sha 2 ms · parse 41 ms · validate 9 ms · session 3 ms · first draw 69 ms
```

- **Stages:** reading the manifest, fetching the file, checking its SHA-256,
  parsing, checking the contracts, opening the session and drawing the
  first frame. The same `stages` reach every observer in
  `ScreenLoaded`, in release too, if you want them in your own monitoring.
- **Origins:** of the manifest (`memory` with its age, `remote`, `cache`,
  `bundled`) and of the file (`remote`, `cache`, `bundled`), with `304`
  when the CDN answered *not modified*, and the ETag.
- **Candidate:** the version of the screen this app opened and, for each
  newer one, what this app lacks to open it. It is the answer to "why does
  my phone show the old screen".
- **Attempts:** the origins that failed before the one that answered, in
  order, with the error (a `HashMismatch` drops the cached file).

### Actions {#actions}

One line per trigger (a tap, `init`, the app running an action), newest
first, with its duration and whether something failed. It opens into the
tree of its steps:

```text
12:01:03.120  tap  #checkout  (root.on.tap)  1204 ms  error
  set {path: paying, value: true}  0.0 ms  ok
  market.pay {amount: 120}  1180 ms  error {type: action, message: declined}
    market.api POST /pay  1170 ms  402
    onError set {path: error, value: declined}  0.0 ms  ok
  finally set {path: paying, value: false}  0.0 ms  ok
```

- Every step shows its name, location, arguments (evaluated), duration and
  result or error. `run`, `if`, `onError` and `finally` nest under the step
  that runs them.
- Requests to services and navigations sit under the step that made them.
- Filters: by action name, by errors, by session, services only.
- The app keeps the last 2,000 entries, so a tab opened late sees what
  already happened. It is a log, not time travel: nothing goes back.

### State {#state}

The `state`, `env` and `params` of a session as a tree, and the log of its
changes: when, path, old and new value and **who** wrote it (a step, with
its location, a `bind` of a field, the app through a controller, a feed, a
restore, or the tab).

A **double click** on a value of the state edits it (JSON). The write goes
through the `StateMiddleware`s of the app, like any other (a veto changes
nothing), and enters the log as written by the tab.

### Tree {#tree}

The nodes of the screen as the document has them, beside:

- `if` with whether the node shows now, and `for` with how many items;
- the **rebuilds** of each node since the tab connected (or since *Reset
  rebuilds*), and the state path that caused the last one (`parent` when
  the widget above rebuilt it): `#total  14 rebuilds  last: cart.items`;
- the **errors** reported for the node, in red;
- for a `hostSlot`, the type of the Flutter widget the page gives it
  (`host: DeliveryPassTile`), or `fallback`.

Choosing a node shows its JSON and, for each place it shows (each item of a
`for`), the value of each of its props right now.

### Breakpoints {#breakpoints-panel}

See [Breakpoints](#breakpoints) below.

### See it in the DSL {#see-it-in-the-dsl}

When a screen was exported with its source map (the default of `trama
export`; `--no-source-map` turns it off), the tab shows where each step and
node was written: `lib/screens/cart.dart:88` beside the steps in Actions,
the paused step and its stack, the breakpoints, and the nodes in Tree (the
in-app inspector shows it beside the steps too). With an IDE connected to
DevTools (VS Code with the Dart extension), an **Open in editor** button
jumps to that line; the tab finds the screens package in the folders of
your workspace. The map is read through the same sources as the screens,
only while a tool is connected; a release build never reads it. Without a
map nothing extra shows.

## Breakpoints {#breakpoints}

A breakpoint pauses **only trama** by default: the step waits, while the
UI scrolls, animates and takes input, timers and requests go on and the tab
keeps answering. While one sequence is paused, every other trama sequence
of the app waits before its next step, so nothing changes under you; writes
from outside steps (a `bind`, the app) still happen and enter the log.

| Kind | Stops |
|---|---|
| Step | before a step, by its location (`root.children[3].on.tap[1]`) or, with a source map, by `file:line` of the screen DSL (`lib/screens/cart.dart:88`; an empty line takes the next line below with steps) |
| Action | before any step of an action name (`market.pay`), in any screen or in one |
| Node | before the first step of any handler of a node, by its `id` |
| Expression | before any step where an expression, in the scope of that step, turns true (or, as an option, while it is true): `cart.total > 100` |
| State change | after the step that wrote a path or anything under it (`cart.items`); a write from outside steps stops before the next step of any sequence |
| Failure | when a step fails, before its `onError`, with `error` in the scope; optionally only steps without their own `onError` |

Every breakpoint also takes:

- a **screen**, to limit it to one screen;
- a **condition**, an expression in the scope of the step
  (`args.amount > 500`, with `args` the arguments of the step): it stops
  only when true;
- a **hit count**: `3` (the third hit), `%3` (every third), `>=3`;
- a **log message**, which turns it into a **logpoint**: the text, with
  `${expression}` parts, goes to the Actions log and nothing stops;
- **whole app**: stop the whole app in the Dart debugger instead (below).

An expression or condition that fails turns its breakpoint off, and the
panel says why.

While paused, the panel shows the step, its arguments, its locals (`event`,
`item`, the `as` of the steps before), the stack of `run`, and the result
of the step before. Then:

- **Continue**;
- **Next**: the next step of the same list or of a shallower one;
- **Step into**: the next step, even inside `run`, `if`, `onError` or
  `finally`;
- **Step out**: the next step of a shallower list;
- **Evaluate**: any expression in the scope of the step.

A pause ends by itself when its sequence is cancelled (a `restart` policy, a
`dispose`), when its screen closes and on hot reload. The time paused counts
neither in the duration of the step nor in the `timeout` of its action.
A tap during a pause follows the policy of its handler: `drop` ignores it
(the paused sequence is still running), `queue` waits, `restart` cancels
the paused one.

A pause asked by the [MCP server](./ai-agents.md#debugging-the-running-app)
shows the mark "paused by mcp".

### Pausing the whole app {#pausing-the-whole-app}

With **whole app**, a breakpoint stops the app in the Dart debugger instead:
the UI freezes, and your editor shows the Dart stack. Use it to see Dart
code: the handler of an action of your app, or the Flutter code that wrote
the shared state. A **state change** breakpoint with whole app stops right
inside the write, so the stack shows exactly who wrote, a step, a `bind`
or a widget of yours.

The app stops in a function named `_tramaBreak`, whose locals are the step,
its arguments, its locals and the whole pause, already redacted. While the
app is frozen the tab cannot answer; resume it from your editor (the
[VS Code extension](./debugging-vscode.md) does Next and Step into from
there too).

## Redaction {#redaction}

The tab never receives personal data or secrets: the app redacts what it
sends, with the same rules as the observers
([Keeping personal data out of observations](./flutter-app.md#redaction)):

- the keys picked by `TramaRegistry.redactKeys` (`password`, `token`,
  `cvv` and friends by default), at any depth;
- what the document marks as sensitive (`state(..., sensitive: true)` in the
  DSL), on top of the rules of the app;
- JWT and `Bearer` values in any text;
- the arguments, result and error of `sensitive` actions and the bodies of
  `sensitive` services;
- an expression you evaluate (or a prop in the Tree, or a logpoint) that
  names a sensitive state key answers `[REDACTED]`.

Long texts (over 4 KB), lists and maps (over 100 items) and deep nesting are
cut with a note of what was left out. Writing a redacted path from the tab
is allowed; reading it stays `[REDACTED]`.

The channel is the VM service of a debug or profile build: local, with an
authentication code in its URI. A profile build handed to QA exposes the
state to whoever has that URI; redaction is what protects it.

## The in-app inspector {#the-in-app-inspector}

`TramaInspectorOverlay` is the simple version of the tab, inside the app,
for a device without a computer at hand. It shows three tabs: **Load**
(time, origins, `304`, candidate and stages of the last load of the
screen), **Actions** (steps, requests, navigations, state changes and
errors, newest first) and **State**. No breakpoints, no editing.

```dart
TramaInspectorOverlay(
  controller: controller, // from TramaScreen(onController:) or trama.controller
  child: TramaView(controller: controller),
)
```

It shows the screen of `controller:` (without it, the one of the nearest
`TramaControllerScope` above it), reads the same records as the tab,
already redacted, and needs no tab connected. It defaults to `enabled: kDebugMode`; in profile pass
`enabled: true`. In release it returns its child with no extra widgets, and
its code is not compiled in.

If you registered `TramaInspectorObserver` before, remove it from the
registry and from the overlay: it is deprecated and goes away in 1.0.

## Release guarantees {#release-guarantees}

| | Debug | Profile | Release |
|---|---|---|---|
| The trama tab, `ext.trama.*` | yes | yes (unless `TRAMA_DEVTOOLS=false`) | not compiled in |
| Breakpoints, whole-app pause | yes | yes | not compiled in |
| Checking documents on load | after a tab connects | after a tab connects | never |
| In-app inspector | `enabled` | `enabled: true` | returns its child |
| `stages` in `ScreenLoaded` | yes | yes | yes (to your observers) |

In release the core of trama keeps one `null` check per step, where a
debugger could be.

## Under the hood {#under-the-hood}

The tab talks to the app with service extensions (`ext.trama.hello`,
`ext.trama.actions`, `ext.trama.setBreakpoints` and so on) and events
(`trama:log`, `trama:paused`). The protocol is documented for tool authors
in [`doc/devtools_protocol.md`](https://github.com/arvidev/trama/blob/main/packages/trama_flutter/doc/devtools_protocol.md).
To follow a real case from the first symptom to the cause, see
[Debug a screen](./debug-a-screen.md).
