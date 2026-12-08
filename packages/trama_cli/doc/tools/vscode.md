---
title: VS Code extension
description: Breakpoints on the lines of the screen DSL, the stack of trama steps, variables, evaluate and stepping, inside your Flutter debug session.
---

# VS Code extension

A trama screen runs from JSON, so a breakpoint on a line of
`lib/cart/cart_screen.dart` is never hit by the Dart VM: the screens
package is not in the app. The **trama** extension for VS Code closes that
gap. It runs next to the Dart extension and adds a `trama` debug session
under your Flutter debug session, which stops on the lines of the DSL.

## Set up

1. Install the trama extension next to the Dart extension: its `.vsix` is
   built from `packages/trama_vscode` of the repository with
   `npm run package`; install it with **Extensions: Install from VSIX...**.
2. Export the screens as usual. `trama export` writes, next to each screen,
   a source map (`files/<name>.<hash>.map.json`) with the file, line and
   column of each step and of each node with an `id`. It has no source code;
   `--no-source-map` turns it off.
3. Open the screens package (or a workspace with it and the app) and start
   the app with your usual launch configuration, in debug or profile mode.
   The maps of a base_sdui point into its micro_sdui too
   (`../wallet/lib/...`), so a breakpoint in a file of a micro_sdui works
   when the workspace has that folder.

Nothing else to configure. When the app starts, its trama agent says hello
and the extension starts a `trama` session under the Flutter one. Hot
restart starts it again.

## What you can do

| In VS Code | In trama |
|---|---|
| Breakpoint on a line of the DSL | Stops before the step written on that line, in every screen that has it. An empty line moves to the next line with a step. A line of a helper stops in every screen that calls it. |
| Condition, hit count, logpoint | The condition is a trama expression (`args.amount > 500`); the hit count is `3`, `%3` or `>=3`; a logpoint writes `${expression}` parts to the debug console and does not stop. |
| Function breakpoint `shop.pay` | Stops before every step that runs the action `shop.pay`. |
| Function breakpoint `node:checkout` | Stops before the first step of any handler of the node `checkout`. |
| Breakpoints panel, **Failed steps** | Stops when a step fails, before its `onError`; **Failed steps without onError** only for the ones that have none. |
| Call stack | The paused step, the line that called the helper that wrote it, and the steps it is nested in (`run`, `if`, `onError`, `finally`). |
| Variables | `Arguments` of the step, `Locals` (`event`, `item`, the `as` values), `State`, `Env` and `Params`. Lists and maps open by path. |
| Set Value on a state variable | Writes the state through the state middlewares of the app; locals, `env` and `params` are read only. |
| Break on Value Change on a state variable | Stops after the step that writes that path (or under it); a write outside steps stops before the next step. |
| Watch, hover, debug console | Trama expressions in the scope of the paused step (`cart.total * 2`). |
| Continue, Step Over, Step Into, Step Out, Pause | Continue; the next step of the same list; the next step even inside `run`, `if`, `onError` or `finally`; the next step of the list above; stop before the next step anywhere. |

Only trama pauses: the UI of the app keeps running, scrolls and animates,
and every other sequence waits before its next step. A breakpoint that the
DevTools tab sets to pause the whole app stops the Dart session instead; the
trama session shows the same step, and Step Over in it goes on in trama.

Values follow the redaction of the app: keys of `redactKeys`, what the
document marks as sensitive and tokens show as `[REDACTED]`.

## When the map is out of date

The map stores the SHA-256 of each source file. After you edit a screen
without exporting, the breakpoints still work on the old lines and VS Code
shows "source map out of date; run the export"; the debug console says it
once per file. Export again.

A screen of another team, whose package is not in your workspace, can still
pause (Pause, Step Into, a function breakpoint): the app reads its map, and
its steps show in the call stack as text (`team_screens lib/banner.dart:7`).
A screens file of the workspace that has no map of its own (the map was
published, not exported here) is verified by the maps the app read.

## Next

- [Testing](../reference/testing.md): the same screens under `flutter test`.
- [Navigation](../reference/navigation.md) and [actions](../reference/actions.md): what the steps
  in the call stack are.
