# The documentation of trama, for agents

trama is a Server-Driven UI SDK for Flutter: screens are written in a Dart
DSL, exported to JSON by `trama export` and drawn by the app with its own
widgets. These pages are the documentation site (https://trama.arvidev.com) as Markdown and
the complete public API, generated from the code.

Search them with `trama_docs` ("query"), or read one with "page". Before
writing a screen, look its components up with `trama_catalog`; after, run
`trama_check`.


## Guide, in reading order

- `docs/guide/app/actions.md`: An action of your own
- `docs/guide/app/components.md`: A component of your own
- `docs/guide/app/contracts.md`: Contracts
- `docs/guide/app/dialogs.md`: Dialogs and sheets
- `docs/guide/app/go-router.md`: Navigation with go_router
- `docs/guide/app/navigator.md`: Navigation with Navigator
- `docs/guide/app/services.md`: Services
- `docs/guide/app/shared-state.md`: Shared and kept state
- `docs/guide/app/testing.md`: Testing in the app
- `docs/guide/app/theme.md`: Theme
- `docs/guide/delivery/auth.md`: Authentication
- `docs/guide/delivery/errors.md`: Errors and observability
- `docs/guide/delivery/local.md`: A local server for tests
- `docs/guide/delivery/remote.md`: From the assets to a server
- `docs/guide/delivery/secure-infra.md`: A secure remote infrastructure
- `docs/guide/delivery/server.md`: What the server serves
- `docs/guide/delivery/versions.md`: Versions of the app
- `docs/guide/first-screen/app.md`: Configure the app
- `docs/guide/first-screen/export.md`: Export the screen
- `docs/guide/first-screen/projects.md`: Create the projects
- `docs/guide/first-screen/run.md`: Run and change the screen
- `docs/guide/first-screen/screen.md`: Write the screen and the module
- `docs/guide/how-it-works.md`: How it works
- `docs/guide/introduction.md`: Introduction
- `docs/guide/packages.md`: Packages
- `docs/guide/screens/actions.md`: Actions and events
- `docs/guide/screens/built-in.md`: Built-in components and actions
- `docs/guide/screens/forms.md`: Forms and validation
- `docs/guide/screens/lists.md`: Lists
- `docs/guide/screens/params.md`: Screen parameters
- `docs/guide/screens/parts.md`: Reusable and deferred parts
- `docs/guide/screens/state.md`: State and expressions
- `docs/guide/screens/testing.md`: Testing screens
- `docs/guide/teams/app.md`: Splitting the app
- `docs/guide/teams/ci.md`: CI: export, check and publish
- `docs/guide/teams/combinations.md`: Combinations and contracts
- `docs/guide/teams/dev.md`: Develop app and screens together
- `docs/guide/teams/roles.md`: The roles
- `docs/guide/teams/sdui.md`: Splitting the screens

## Tools

- `docs/tools/cli/capabilities.md`: trama capabilities
- `docs/tools/cli/check.md`: trama check
- `docs/tools/cli/create.md`: trama create
- `docs/tools/cli/deploy.md`: trama deploy
- `docs/tools/cli/dev.md`: trama dev
- `docs/tools/cli/doctor.md`: trama doctor
- `docs/tools/cli/export.md`: trama export
- `docs/tools/cli/link.md`: trama link
- `docs/tools/cli/mcp.md`: trama mcp
- `docs/tools/cli/server.md`: trama server
- `docs/tools/cli/unlink.md`: trama unlink
- `docs/tools/devtools.md`: DevTools tab
- `docs/tools/overview.md`: Tools
- `docs/tools/lint.md`: trama_lint
- `docs/tools/server.md`: trama_server
- `docs/tools/vscode.md`: VS Code extension

## API, one page per library

- `docs/api/trama_export.md`: API: package:trama/export.dart
- `docs/api/trama_testing.md`: API: package:trama/testing.dart
- `docs/api/trama_trama.md`: API: package:trama/trama.dart
- `docs/api/trama_widgets.md`: API: package:trama/widgets.dart
- `docs/api/trama_components_material.md`: API: package:trama_components/material.dart
- `docs/api/trama_components_widgets.md`: API: package:trama_components/widgets.dart
- `docs/api/trama_core_io.md`: API: package:trama_core/io.dart
- `docs/api/trama_core_widgets.md`: API: package:trama_core/widgets.dart
- `docs/api/trama_flutter_testing.md`: API: package:trama_flutter/testing.dart
- `docs/api/trama_flutter_trama_flutter.md`: API: package:trama_flutter/trama_flutter.dart
