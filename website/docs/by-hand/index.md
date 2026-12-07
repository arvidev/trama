---
title: By hand, step by step
description: Where every file goes when you add a screen, a component, an action or a service, in both project layouts.
---

# By hand, step by step

There is no generator for screens, components, actions or services: each
one is a few lines in files you already have. These pages list the exact
files to touch, in order, for both layouts of
[`trama create`](../getting-started.md#2-create-a-project). They work the
same for an app you [integrated by hand](../integrate.md).

- [Create a screen](./screen.md)
- [Create a component](./component.md): a widget of your app the screens
  can use
- [Create an action](./action.md): something the app does when a screen
  asks
- [Create a service](./service.md): an HTTP API the screens call by name

## Where the files are {#where-the-files-are}

The examples use the namespace `shop`. Replace it with the name of your
project (in lowerCamelCase for specs: `myShop.badge` for `my_shop`).

| What | Three packages (`--layout three`) | One package (`--layout single`) |
|---|---|---|
| specs and catalog of the contracts | `contracts/lib/contracts.dart` | `lib/trama/contracts/contracts.dart` |
| DSL of the contracts | `contracts/lib/widgets.dart` | `lib/trama/contracts/widgets.dart` |
| import of the contracts | `package:shop_contracts/contracts.dart`, `.../widgets.dart` | `package:shop/trama/contracts/contracts.dart`, `.../widgets.dart` |
| catalog the export checks | `screens/lib/catalog.dart` | `lib/trama/catalog.dart` |
| screens | `screens/lib/screens/` | `lib/trama/screens/` |
| screen tests | `screens/test/` | `test/` |
| builders and handlers of the app | `app/lib/trama/` | `lib/trama/` |
| composition root | `app/lib/trama/host.dart` | `lib/trama/host.dart` |
| exported screens | `app/assets/trama/shop/` | `assets/trama/shop/` |
| export command | `trama export --out ../app/assets/trama` (in `screens/`) | `trama export --out assets/trama` (at the root) |

With `trama dev` running, a save of any of these files is exported and
shown in the app; a change in `host.dart` or in a builder needs a hot
reload (`r`) or a hot restart (`R`), as any Flutter code.

## The rule of the three sides {#the-rule-of-the-three-sides}

Everything a screen uses from the app has three sides:

```mermaid
flowchart LR
  spec["spec<br/>(contracts)"] --> dsl["DSL helper<br/>(contracts)"]
  dsl --> screen["screen<br/>(screens)"]
  spec --> impl["implementation<br/>(app)"]
  impl --> host["registered in<br/>host.dart"]
```

1. **The spec**, in the contracts: its name (with the namespace), its
   props or arguments and their types, and a `version`. Listed in the
   `TramaCatalog`, so the export checks the screens against it.
2. **The DSL helper**, in the contracts: a widget class or a function, so
   screens write it like Dart. Optional for services.
3. **The implementation**, in the app, registered in `buildTrama()`.

When the app lacks an implementation, screens that use it are not opened:
the app falls back to an older version of the screen or to its bundled
copy. When the screens use something the catalog does not list, the
export fails. Keep both sides in the same commit.
