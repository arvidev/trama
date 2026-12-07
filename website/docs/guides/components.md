---
title: Components
description: How components work in the app, the TramaContext API, swapping builders for your design system, icons, theme tokens and apps without Material.
---

# Components

A component has three parts, usually in two packages:

```text
contracts package (pure Dart)         screens package            app (Flutter)
  ComponentSpec  ─────────────────────► DSL widget (Node) ───────► builder (TramaContext)
  props, events, slots,                 used in Screen(build:)     registered with the spec
  children, bind
```

The step-by-step recipe is in [Create a component](../by-hand/component.md).
This page is the reference of the app side.

## The components of trama {#the-components-of-trama}

`trama` declares the components of the catalog with the names of Flutter
(`basicCatalog`), and `trama_components` draws them:

| Library | Module | What it draws |
|---|---|---|
| `package:trama_components/widgets.dart` | `widgetComponents` | the components that need no Material (layout, text and image, lists, grids, pages and slivers, the implicit animations, gestures, semantics, forms), with `flutter/widgets.dart` only; no Material, no icon font |
| `package:trama_components/material.dart` | `materialComponents` | every component: the ones above plus the Material ones on `material_ui` (`scaffold`, the app bars, navigation bars and drawers, tabs, `card`, `listTile`, the dialogs, `snackBar`, the buttons, `textField`...), the Material actions and every Material icon |

The list of every component, with its variants, events, slots, methods
and `bind`, is in the [components reference](../reference/components.md).

## What `TramaContext` offers {#what-tramacontext-offers}

A builder is `Widget Function(TramaContext c)`:

| Member | Returns | For |
|---|---|---|
| `value(name)` | the evaluated prop, `Object?` | any type |
| `string(name)`, `number(name)`, `integer(name)`, `flag(name)`, `list(name)`, `map(name)` | the prop converted, or `null` | typed reads |
| `has(name)` | whether the node sets the prop | telling absent from `null` |
| `children`, `child`, `lazyChildren` | `List<Widget>`, `Widget?`, `TramaChildren` | `ChildPolicy.many` and `one`, lazy lists |
| `lazyChildren` of a spec with the prop `feed` | `TramaChildren` that follow the feed | the slots by status, the next page near the end |
| `slot(name)` | `Widget?` | named single children |
| `slotList(name)` | `List<Widget>` | list slots, with `for` and `if` expanded |
| `template(name)` | `TramaTemplate?` | the slot of a Flutter builder: call `build(locals, child)` inside the builder |
| `variant` | `String?` | the named constructor (`tonal` for `FilledButton.tonal`) |
| `icon(name)` | `IconData?` | the icon of the registered `IconSet`s named by the prop |
| `expose(methods)` | `void` | methods that steps call with `"target": <id>` (`animateTo`, `requestFocus`) |
| `keep(key, create, dispose:)` | the kept object | a `ScrollController` or `FocusNode` the node owns while on screen |
| `handler(event)` | `VoidCallback?` (`null` without steps) | `onPressed`, `onTap` |
| `handlerWith(event)` | `ValueChanged<Object?>?` | `onChanged`: the value becomes `event` |
| `dispatch(event, [payload])` | `Future<void>` | firing from custom code |
| `hasHandler(event)` | `bool` | disabling a control without steps |
| `binding` | `TramaBinding?` (`value`, `set` returns the stored value) | inputs with `bind` |
| `id` | `String` | keys, semantics |
| `context` | `BuildContext` | `Theme.of`, `MediaQuery.of` |

`TramaStyle` converts the values of the protocol to Flutter (`color`,
`insets`, `alignment`, `duration`, `curve`, `fontWeight`, `borderRadius`,
`constraints`, `size`, `offset`, and `enumValue` for any Dart enum written
by name), and `TramaValues` the composite ones whose colors may be theme
tokens (`textStyle`, `decoration`, `shape`, `borderSide`, `gradient`), so
your components can take the same props as the catalog.

Good to know:

- Read during `build`, not inside callbacks: reads are the dependencies.
  In debug, reading a prop, the children, a slot or the `bind` after the
  build ended (in a callback, a `LayoutBuilder`) throws, since the node
  would not rebuild when it changes.
- In debug, reading a prop, event, slot or `bind` the spec does not
  declare throws (`ContractViolation`): spec and builder cannot drift
  apart.
- `binding.set(value)` returns what the state holds afterwards. When a
  `StateMiddleware` normalizes or vetoes the write, show the returned
  value.
- `TramaStyle.alignment` returns an `AlignmentGeometry`: the directional
  names (`topStart`, `centerEnd`) follow the text direction.
- A builder that throws breaks only its node: the error is reported (kind
  `build`) and the node shows the error placeholder.
- A node whose `type` the app does not have shows its `fallback` node, or
  an empty box (a note in debug), and reports `unknownComponent`.

## How props are written {#how-props-are-written}

```json
{"type": "textField", "id": "email", "bind": "email",
 "keyboardType": "emailAddress",
 "decoration": {"labelText": "E-mail", "errorText": {"$": "emailError"}},
 "slots": {"prefixIcon": {"type": "icon", "icon": "mail"}},
 "on": {"submitted": [{"do": "unfocus", "target": "email"}]}}
```

- Every prop accepts a constant or an expression `{"$": "..."}`.
- A Dart `enum` is written by value name (`"clipBehavior": "hardEdge"`).
- `Color` is `#RRGGBB`, `#AARRGGBB` or a token `@name`; `EdgeInsets` is a
  number, `[horizontal, vertical]` or `[left, top, right, bottom]`;
  `Alignment` is a name of `Alignment` or `AlignmentDirectional`, or
  `[x, y]`; `Duration` is milliseconds; `TextStyle` is the name of a
  `TextTheme` style or a map of its fields (with `theme` to start from a
  style); `BoxDecoration`, `ButtonStyle` and `InputDecoration` are maps
  of their fields.
- A `Widget` parameter is a slot with the same name; a `List<Widget>` is a
  list slot; a builder (`errorBuilder`) is a slot (`error`) whose nodes
  read the parameters of the builder as locals, and
  `{"type": "builderChild"}` shows its `child`.
- A controller becomes `bind` (the text of `textField`, the value of
  `checkbox`) or the `id` of the node, whose methods a step calls with
  `target` (`animateTo`, `jumpTo`, `requestFocus`, `unfocus`).
- `enabled` is the extra prop of the buttons, the chips, `checkbox`,
  `switch`, `slider`, `segmentedButton` and `dropdownButton`: a `null`
  callback in Flutter.
- A builder that returns a list of widgets becomes a list slot: the
  `itemBuilder` of `popupMenuButton` is `items`.
- Dates are ISO 8601 text (`2026-12-04`) and times `HH:mm`.
- A function that answers at once is an expression over locals named
  after its parameters: `"selectableDayPredicate": {"$": "day != '2026-12-25'"}`.

## Swapping a builder for your design system {#swapping-a-builder-for-your-design-system}

Screens say `"type": "filledButton"`; which widget that becomes is up to
the app. Register a builder of your own for the **same spec** after
`materialComponents`, with `override: true`:

```dart
Widget brandButton(TramaContext c) {
  final onPressed = (c.flag('enabled') ?? true) ? c.handler('pressed') : null;
  return switch (c.variant) {
    'tonal' => BrandSecondaryButton(onPressed: onPressed, child: c.child),
    _ => BrandPrimaryButton(onPressed: onPressed, child: c.child),
  };
}

final registry = (TramaWidgets()
      ..use(materialComponents)
      ..component(
        const ComponentDefinition(filledButtonSpec, brandButton),
        override: true,
      ))
    .freeze();
```

- Use the spec from `package:trama/trama.dart` (`filledButtonSpec`,
  `textSpec`, `textFieldSpec`...): a different spec under a name of the
  catalog is rejected, so the capabilities of the app do not change.
- Each name can be overridden once.
- `buttonStyleOf` and `inputDecorationOf` of `trama_components` read
  `ButtonStyle` and `InputDecoration` as the catalog does.

## Components of your own {#components-of-your-own}

Names of the app carry a namespace (`shop.card`); the builder stays in the
app and the spec in the contracts:

```dart
const shopCard = ComponentSpec(
  'shop.card',
  props: {
    'title': Prop(PropType.string, required: true),
    'subtitle': Prop(PropType.string),
  },
  events: {'tap'},
  slots: {'leading'},
);

Widget buildShopCard(TramaContext c) => Card(
  child: ListTile(
    leading: c.slot('leading'),
    title: Text(c.string('title') ?? ''),
    subtitle: c.has('subtitle') ? Text(c.string('subtitle') ?? '') : null,
    onTap: c.handler('tap'),
  ),
);
```

A design system usually publishes a **module**, a plain function that
registers its components:

```dart
void shopDesignSystem(TramaWidgets registry) => registry
  ..component(const ComponentDefinition(shopCard, buildShopCard))
  ..component(const ComponentDefinition(shopRating, rating));

final registry = (TramaWidgets()
      ..use(materialComponents)
      ..use(shopDesignSystem))
    .freeze();
```

The screens package lists the specs in its catalog, so the export checks
the props and records that the screen requires `shop.card`; an app
without it falls back to an older candidate or to the bundled copy.

### Fields that take personal data {#sensitive-components}

A component whose value is personal data or a secret (a password, a card
number, a document) declares `sensitive: true` in its spec:

```dart
const passwordField = ComponentSpec(
  'shop.passwordField',
  bind: PropType.string,
  events: {'submitted'},
  sensitive: true,
);
```

The export then marks, in the document of every screen that uses it, the
state its `bind` writes, the state its event handlers write from `event`
(`Do.set(draft, event)`) and the `emit` of those handlers that sends
`event` (`"sensitive": true`). Observers, logs and the inspector see
`[REDACTED]` for them; the screen and the builder keep the real value. See
[Keeping personal data out of observations](./flutter-app.md#redaction).

## Icons {#icons}

`materialComponents` registers `materialIcons`, an `IconSet` with every
Material icon by the name of its constant in `Icons` (`refresh`,
`arrow_back`, `shopping_cart`). An icon set of the app takes a prefix:

```dart
registry.icons(const IconSet({'logo': BrandIcons.logo}, prefix: 'brand'));
```

```json
{"type": "icon", "icon": "brand.logo", "size": 32}
```

A name no icon set has is a warning at export (`unknown-icon`) and shows
`Icons.help_outline`. With the whole map, Flutter no longer trims the
icon font: an app that imports `material.dart` ships the whole font.
`widgets.dart` registers no icon set and brings no font.

## Theme tokens {#theme-tokens}

The colors of every component resolve `@<token>` against the active
Material 3 `ColorScheme` (`materialColorTokens`), and text styles resolve
`TextTheme` names (`materialTextStyles`), so screens follow light and dark
themes. Supported color tokens include `@primary`, `@onPrimary`,
`@primaryContainer`, `@secondary`, `@tertiary`, `@error`, `@surface`,
`@onSurface`, `@onSurfaceVariant`, `@surfaceContainerLowest` to
`@surfaceContainerHighest`, `@outline`, `@outlineVariant`,
`@inverseSurface`, `@inversePrimary` and `@scrim`; text styles go from
`displayLarge` to `labelSmall`.

`TramaTheme` overrides them or adds tokens of your design system, for the
subtree below it:

```dart
TramaTheme(
  colors: const {
    'primary': Color(0xFF1565C0),
    'brand.accent': Color(0xFF00897B),
  },
  textStyles: const {
    'hero': TextStyle(fontSize: 32, fontWeight: FontWeight.w700),
  },
  child: const TramaScreen('shop/home'),
)
```

In a builder of your own, resolve a color with
`TramaStyle.colorOf(c.context, c.value('color'))` and a typography token
with `TramaStyle.textStyleOf(c.context, c.string('style'))`.

## Without Material {#without-material}

An app with another look imports `package:trama_components/widgets.dart`
and adds its own builders for the components that need Material.
`widgetComponents` already brings `coreWidgets` and reserves the names of
`basicCatalog` for their specs:

```dart
import 'package:trama/trama.dart';
import 'package:trama_components/widgets.dart';
import 'package:trama_flutter/trama_flutter.dart';

final registry = (TramaWidgets()
      ..use(widgetComponents)
      ..icons(const IconSet({'add': BrandIcons.add}))
      ..component(const ComponentDefinition(filledButtonSpec, buildButton))
      ..component(const ComponentDefinition(textFieldSpec, buildTextField)))
    .freeze();
```

Without Material, theme tokens come from the nearest `TramaTheme` only. A
screen that uses a component the app did not register is skipped for a
compatible candidate, exactly as with design system components.

When a `TramaRegistry` is built by hand (a server, a test), reserve the
basic names before registering builders for them:
`registry.reserve(basicCatalog)`. `widgetComponents` and
`materialComponents` already do it.
