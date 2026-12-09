# Changelog

The changes of Tramarket, the reference app of the repository.

## Unreleased

- The gateway no longer repeats the headers of the services (`x-frame-options: SAMEORIGIN, DENY, DENY...` in every answer, longer at each request): the default headers of `dart:io` are lists every response shares, and the gateway added to them. It clears them and sets the headers of the service instead.

## 0.0.5

- Debug the screens in VS Code: `.vscode/launch.json` at the root of the
  repository has a **Tramarket** configuration. F5 brings the back end up,
  deploys the screens, boots the simulator, runs `trama dev --no-run` and
  then the app in the debug session, so the trama extension stops on the
  breakpoints of `screens/lib` and a saved screen shows up in the app.
  **Tramarket: screens from trama_server** runs it against the published
  screens. See [Run it](README.md#run-it).
- The back end runs as a team would deploy it: a gateway on `:8790` in
  front of `trama_server` (with an S3 bucket on SeaweedFS) and the JSON API,
  whose sign-in issues the token both accept. Faults for the tests come from
  `x-test-*` headers of each request.
- The login of debug builds opens filled from
  `--dart-define=MARKET_EMAIL` and `MARKET_PASSWORD`.
- `./run.sh project` and `./run.sh project-stop` bring everything up and
  down.
