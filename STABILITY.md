# Stability

[Português](STABILITY.pt-BR.md)

What trama keeps stable between versions, what counts as a breaking
change, and how apps and screens of different ages keep working together.

The packages are not published yet. Until 1.0.0 the API may change in any
version; the rules below hold from 1.0.0 on.

## 1. What has a version

| What | Format | Where it shows |
|---|---|---|
| Packages (`trama_core`, `trama`, `trama_flutter`, `trama_components`, `trama_cli`, `trama_lint`) | SemVer, all six always on the same version and released together | `pubspec.yaml` |
| Document protocol | integer `sdui`: the protocol of the SDK that exported the screen; it changes only when the format breaks, and `sdui: 1` freezes with 1.0.0 | every exported screen |
| Expression grammar | integer `expr`: the smallest grammar the screen needs | `requires.expr` |
| Manifest format | integer `manifest` | `manifest.json` |
| Components, actions, functions and services | integer `version` per spec | `requires` and `capabilities.json` |

One version for every package: `dart run
tool/version_sync/bin/version_sync.dart set <version>` (from the root of
the repository) moves all of them and their dependencies on each other to
`^<version>`, and CI fails when two of them differ.

The minimum Dart and Flutter versions go up only in a minor version, with a
note in the CHANGELOG.

## 2. What is public

- The libraries outside `lib/src/`: `package:trama_core/trama.dart`,
  `widgets.dart`, `authoring.dart`, `export.dart`, `io.dart` and
  `testing.dart`; `package:trama/trama.dart`, `widgets.dart`, `export.dart`
  and `testing.dart`; `package:trama_flutter/trama_flutter.dart`;
  `package:trama_components/widgets.dart` and `material.dart`.
- The commands of the `trama` executable (`trama_cli`): `export`, `check`,
  `capabilities` and `doctor`, their options and exit codes (`0` success,
  `1` out of date with `--check`, `2` invalid screen, `3` an app version
  lost a screen with `--require-compatible`, `64` usage error), and the
  JSON of `trama check --format json`.
- The JSON of the document, of `manifest.json` and of `capabilities.json`,
  and the JSON Schemas the export writes (`--schema`, `--manifest-schema`,
  `--capabilities-schema`).
- The codes of validation issues and export diagnostics.
- The rule codes of `trama_lint` (they go in `// ignore:` comments) and its
  presets `recommended.yaml` and `strict.yaml`.

Not public: anything under `lib/src/`, `package:trama_core/renderer.dart`,
members marked `@experimental` or `@internal`, the text of messages, the
summary of `--summary`, and the exact pixels drawn by `trama_components`.

## 3. What is a breaking change

- Removing or renaming a public symbol.
- Changing a signature in a way that breaks existing callers.
- Adding a member without a default implementation to a port the app
  implements (`TramaService`, `TramaSource`, `TramaStorage`,
  `TramaNavigator`, `TramaObserver` and the other interfaces).
- Adding a subtype to a `sealed` class.
- The same DSL source producing a document that behaves differently.
- Changing a documented default.
- Removing an option or an exit code of the export command.

A breaking change needs a new major version.

## 4. What is not a breaking change

- A new symbol, optional parameter, component, action, function or spec
  version.
- A new observation for observers.
- Different bytes in the exported JSON with the same behavior.
- A visual change of `trama_components` that changes no theme token.

## 5. Protocol

- Within one `sdui`, a document that opened keeps opening and behaves the
  same.
- The SDK reads only its own `sdui`. There are no converters from older
  formats: whoever updates the SDK exports the screens again and keeps the
  older files for older apps, or asks those users to update.
- New features come through `requires`, not through a new `sdui`. A key of
  `requires` the app does not know makes the candidate unopenable (fail
  closed).
- Keys starting with `$` (in the document, its nodes and its steps) are
  reserved for metadata, and readers ignore them. `{"$": "..."}` as a value
  is an expression.
- A new key in `manifest.json` is additive: readers ignore keys they do not
  know. A manifest format that breaks would come in a separate file, next to
  the current one.

## 6. Compatibility strategies

trama does not promise a lifetime for old app versions. It gives
strategies, and each company picks which app versions it serves:

| Strategy | How it works |
|---|---|
| Requirements per screen | each exported candidate lists in `requires` the protocol, the grammar and the version of every component, action, function and service it uses; an app opens only the candidates it satisfies |
| Node fallback | `Fallback(child:, fallback:)`: an app without the component of `child` shows `fallback` |
| Kept candidates | `--previous` keeps older candidates of each screen in the manifest (`--keep <n>`, 5 by default) |
| Versioned storage | `--keep-for caps/a.json,caps/b.json` keeps, for each listed app version, the newest candidate it opens, and nothing else; deleting a file frees its candidates on the next export |
| Compatibility gate | `--require-compatible` with `--capabilities` or `--keep-for`: exit code `3`, writing nothing, when a listed app version would lose a screen it opened |
| Server negotiation | `CapabilitiesHeader` sends the hash of the app capabilities; the server answers with `Manifest.select` |
| Bundled copy | the app ships screens in its binary, the last option when nothing else opens |
| Forced update | when nothing opens, loading fails with a `TramaLoadError` of kind `ErrorKind.version` and the list `missing`; the app shows its update screen |

The `capabilities/` folder of the company decides which app versions are
served: each released app writes its `capabilities.json` (`trama
capabilities` does it, or a test with `registry.capabilities.toJson()`),
and the export in CI keeps and guards them:

```yaml
- name: Export the screens
  working-directory: screens
  run: >-
    dart run trama_cli:trama export
    --previous published/shop/manifest.json
    --keep-for ../capabilities/app-3.1.json,../capabilities/app-4.0.json
    --require-compatible
```

Details and the server side are in the
[compatibility strategies guide](https://trama.arvidev.com/docs/reference/compatibility/#compatibility-strategies).

## 7. Deprecation and migration

- To remove a public symbol, a minor version marks it with `@Deprecated`
  and adds a `dart fix` rule; the next major removes it. `dart fix --apply`
  migrates the code.
- The rules live in `packages/<package>/lib/fix_data/*.yaml`, and each one
  has a case in `packages/<package>/test_fixes/` (the old code in `.dart`,
  the fixed code in `.dart.expect`); CI runs `dart fix --compare-to-golden`
  there. Rules stay after the symbol is removed, so code that skips versions
  is still fixed.
- They cover renaming a class, method, constructor or parameter, adding,
  removing or changing a parameter, and replacing an element with another.
  A replacement does not change the `import`, and a rename assumes the same
  library, so renames of the DSL stay in the same library.
- Each major comes with a migration guide in
  `packages/<package>/doc/migration/v<major>.md`.
- From 1.0.0 on, CI compares the public API of each package with its last
  version on pub.dev (`dart_apitool`) and fails on a breaking change
  without a new major.

## 8. Support

Only the newest version gets fixes; older majors are not maintained.

There is no RFC process: the maintainers decide changes in the open, in
issues and pull requests.
