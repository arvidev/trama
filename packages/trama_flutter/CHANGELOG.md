## 0.0.1

First public release.

- Renders trama screens in Flutter: loads the manifest, opens screens, binds actions, host actions and components to the app, and passes `env` down.
- A DevTools extension and an in-app overlay to inspect sessions, loads, actions, state and the node tree, with breakpoints, stepping and evaluation. Nothing of it reaches a release build.
- `trama_flutter/testing.dart` with `pumpTramaScreen` and `TramaTester`.
