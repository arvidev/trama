<!-- Generated from https://trama.arvidev.com/docs/packages/; edit the site. -->

# Packages

Each part of a project takes a few packages. This page says which one goes where, what it is for and when it comes in.

trama needs **Dart 3.14** and **Flutter 3.50** or newer.

## The packages

| Package | Part | Section of pubspec.yaml | What it is for | When you add it |
| --- | --- | --- | --- | --- |
| [`trama`](https://pub.dev/packages/trama) | base_sdui | `dependencies` | Writes screens: `package:trama/widgets.dart` has `Screen`, `TramaModule`, the built-in components and actions. | From the first screen. |
| [`trama_cli`](https://pub.dev/packages/trama_cli) | base_sdui | `dev_dependencies` | The command line: [`trama export`](https://trama.arvidev.com/tools/cli/export/) turns the screens into files. | From the first screen: without the export there are no files. |
| [`trama_flutter`](https://pub.dev/packages/trama_flutter) | base_app | `dependencies` | Loads and draws screens: `TramaFlutter`, `TramaScope`, `TramaScreen`, `AssetSource`. | From the first screen. |
| [`trama_components`](https://pub.dev/packages/trama_components) | base_app | `dependencies` | Ready Flutter builders for the built-in components: `materialComponents` draws them with Material, `widgetComponents` without it. | When the app draws the built-in components with these builders instead of writing one builder per component. |
| [`trama_core`](https://pub.dev/packages/trama_core) | base_app | `dependencies` | Only `package:trama_core/io.dart`: `HttpTramaSource` (screens over HTTP), `FileStorage` (cache on disk), `HttpTramaService` (a JSON API as a service). Everything else of trama_core already comes through trama and trama_flutter. | When the screens come from a server (section 5). |
| [`trama_lint`](https://pub.dev/packages/trama_lint) | base_sdui | `dev_dependencies` | Lint rules for screens while you type ([Tools](https://trama.arvidev.com/tools/)). | Optional. |

The first screen uses four of them: `trama` and `trama_cli` on the screens side, `trama_flutter` and `trama_components` on the app side.

## What each import gives

| Import | Where | What it gives |
| --- | --- | --- |
| `package:trama/widgets.dart` | base_sdui | Everything to write screens and modules. |
| `package:trama/testing.dart` | tests of base_sdui | Fakes and helpers to test screens. |
| `package:trama/export.dart` | tests of base_sdui | Runs the checks of the export inside a test. |
| `package:trama_flutter/trama_flutter.dart` | base_app | Everything to load, draw and navigate screens. |
| `package:trama_flutter/testing.dart` | tests of base_app | Widget tests of screens inside the app. |
| `package:trama_components/material.dart` | base_app | `materialComponents`, `materialActions` and the Material helpers. |
| `package:trama_components/widgets.dart` | base_app | `widgetComponents`: the components without Material. |
| `package:trama_core/io.dart` | base_app | `HttpTramaSource`, `FileStorage`, `HttpTramaService`. |

## Next

[First screen: create the projects](https://trama.arvidev.com/docs/first-screen/projects/).

Source: https://trama.arvidev.com/docs/packages/
