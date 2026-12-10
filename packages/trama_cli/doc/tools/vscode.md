<!-- Generated from https://trama.arvidev.com/tools/vscode/; edit the site. -->

# VS Code extension

Breakpoints on the lines of the screen DSL, on top of the Dart and Flutter debug session.

## Set up

1. Install the `.vsix` of the extension (the releases of the [repository](https://github.com/arvidev/trama/releases) , or `npm run package` in `packages/trama_vscode` ) with **Extensions: Install from VSIX...** , next to the Dart extension.
2. Export as usual: the export writes a source map next to each screen.
3. Start the app in debug from VS Code (or [`trama dev --no-run`](https://trama.arvidev.com/tools/cli/dev/) and your launch configuration).

## What you can do

|   |   |
| --- | --- |
| Breakpoint on a line of the DSL | stops before the step written on that line, in every screen that has it |
| Condition, hit count, logpoint | the condition is a trama expression |
| Function breakpoint `foo.toast` | stops before every step that runs that action |
| Variables, watch, hover | arguments, locals, state, env and params; set value writes the state |
| Step over, into, out | through the steps, inside `run`, `if`, `onError` |

Only trama pauses: the UI keeps running. After editing a screen without exporting, VS Code says the source map is out of date; export again.

Source: https://trama.arvidev.com/tools/vscode/
