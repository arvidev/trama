# trama for VS Code

Debug trama screens in VS Code. When a Dart or Flutter debug session runs
an app with the trama agent (debug and profile builds), the extension
starts a `trama` debug session under it. Breakpoints on the lines of the
screens DSL (the files of the screen classes, in any folder of `lib/` of
the screens package) are verified against the source maps that `trama
export` writes next to each screen (`files/<name>.<hash>.map.json`).

The extension only debugs. It needs the Dart extension and works with any
Dart or Flutter launch configuration; there is nothing to configure.

## Development

```sh
npm ci
npm test          # compiles and runs the tests headless (node --test)
npm run test:e2e  # the adapter against a real screen on the flutter-tester
                  # device (FLUTTER=<flutter binary> when not on PATH)
npm run package   # builds trama-vscode-<version>.vsix
```

`src/adapter.ts` is the debug adapter; it reaches the app only through
the `Agent` interface of `src/agent.ts`, so the tests drive it with a fake
agent (`test/fake_agent.ts`) and the end-to-end test with the VM service of
a running app (`test/vm_agent.ts`). `src/vscode_agent.ts` implements it over
the parent Dart session (`callService` and `dart.toolEvent`; while the whole
app is stopped, `evaluate` on the statics of `TramaDevToolsAgent`). The
protocol is `packages/trama_flutter/doc/devtools_protocol.md`.
