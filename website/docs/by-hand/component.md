---
title: Create a component
description: Add a component of your app (spec, DSL widget, Flutter builder, registration) by hand, in either project layout.
---

# Create a component

A component is a widget of your app that screens can use: a product card,
a rating, a chart. As an example, a `shop.rating` that shows stars and
lets the user pick a value.

| Step | Three packages | One package |
|---|---|---|
| 1. spec and catalog | `contracts/lib/contracts.dart` | `lib/trama/contracts/contracts.dart` |
| 2. DSL widget | `contracts/lib/widgets.dart` | `lib/trama/contracts/widgets.dart` |
| 3. Flutter builder | `app/lib/trama/rating.dart` | `lib/trama/rating.dart` |
| 4. registration | `app/lib/trama/host.dart` | `lib/trama/host.dart` |
| 5. use | `screens/lib/screens/*.dart` | `lib/trama/screens/*.dart` |

## 1. The spec {#1-the-spec}

```dart
// contracts.dart
const shopRating = ComponentSpec(
  'shop.rating',
  props: {
    'max': Prop(PropType.integer),
    'size': Prop(PropType.oneOf(['small', 'large'])),
  },
  events: {'change'},
  bind: PropType.integer,
);

final shopCatalog = TramaCatalog(
  components: const [shopBadge, shopRating], // add it here
  actions: const [showToast],
  services: const [shopApi],
);
```

| Field | What it declares |
|---|---|
| name | `namespace.name`; names without a dot belong to trama |
| `props` | `Prop(type, required:)` with `PropType.string`, `number`, `integer`, `boolean`, `color`, `insets`, `list`, `map`, `any` or `oneOf([...])` |
| `events` | names without `on` (`tap`, `change`), fired by the builder |
| `slots` | named child widgets (`leading`, `trailing`) |
| `children` | `ChildPolicy.none` (default), `one` or `many` |
| `bind` | the type of a value the component reads and writes in the state (inputs) |
| `sensitive` | `true` when the value is personal data or a secret (password, card number): observers see `[REDACTED]` for the state it binds and the `event` its handlers write or emit ([more](../guides/components.md#sensitive-components)) |
| `version` | an integer, `1` by default; raise it when new screens depend on a change |

## 2. The DSL widget {#2-the-dsl-widget}

So screens write `ShopRating(...)` like a Flutter widget:

```dart
// widgets.dart
final class ShopRating extends StatelessWidget {
  const ShopRating({super.key, this.bind, this.max, this.size, this.onChanged});

  final Ref<int?>? bind;
  final Object? max;
  final String? size;
  final Action? onChanged;

  @override
  Widget build(BuildContext context) => Node(
    shopRating,
    key: key,
    bind: bind,
    props: {'max': max, 'size': size},
    on: {'change': onChanged},
  );
}
```

- Props are `Object` (or `Object?`) so they take constants and
  expressions: `ShopRating(max: settings['stars'])`. `null` props are left
  out.
- `Node` checks props, events, slots, children and `bind` against the spec
  while the screen is generated, so a typo fails the export with a clear
  message.
- Slots are `Widget?` fields passed as `slots: {'leading': leading}`;
  children as `children: [...]` or `child:`.

## 3. The Flutter builder {#3-the-flutter-builder}

```dart
// app/lib/trama/rating.dart
import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';

Widget rating(TramaContext c) {
  final binding = c.binding;
  final change = c.handlerWith('change');
  final value = (binding?.value as num?)?.toInt() ?? 0;
  final size = c.string('size') == 'large' ? 40.0 : 24.0;
  return Row(mainAxisSize: MainAxisSize.min, children: [
    for (var i = 1; i <= (c.integer('max') ?? 5); i++)
      IconButton(
        iconSize: size,
        icon: Icon(i <= value ? Icons.star : Icons.star_border),
        onPressed: () {
          binding?.set(i);
          change?.call(i);
        },
      ),
  ]);
}
```

Read props, children and the binding while building, not inside
callbacks: what the builder reads is what the node depends on. In debug,
reading something the spec does not declare throws, so spec and builder
cannot drift apart. The full `TramaContext` API is in
[Components](../guides/components.md#what-tramacontext-offers).

## 4. Register it {#4-register-it}

```dart
// host.dart, inside buildTrama()
registry: (TramaWidgets()
      ..use(materialComponents)
      ..component(const ComponentDefinition(shopBadge, badge))
      ..component(const ComponentDefinition(shopRating, rating)) // here
      ..action(const ActionDefinition(showToast, toast))
      ..service(shopApi, api ?? const NoBackend()))
    .freeze(),
```

and `import 'rating.dart';` at the top of `host.dart`. Registering the
same name twice throws; `override: true` replaces a registration on
purpose.

## 5. Use it in a screen {#5-use-it-in-a-screen}

```dart
final stars = state('stars', 3);

ShopRating(
  bind: stars,
  max: 5,
  onChanged: toast('Thanks for rating'),
)
```

```json
{"type": "shop.rating", "bind": "stars", "max": 5,
 "on": {"change": [{"do": "shop.toast", "message": "Thanks for rating"}]}}
```

## When the component changes {#when-the-component-changes}

- Adding an optional prop or event is safe; raise `version` when new
  screens depend on it. Apps released before it then open an older
  candidate of those screens (or their bundled copy) instead of a screen
  they would draw wrong.
- To keep a single version of a screen working in apps that do not have
  the component yet, wrap it in `Fallback(child: ShopRating(...),
  fallback: const Text('3 / 5'))`.
- Changing the meaning of a prop is a breaking change for old screens:
  prefer a new prop.

See [Compatibility and versions](../guides/compatibility.md).

## Checklist {#checklist}

- [ ] the spec is in the `TramaCatalog` of the contracts;
- [ ] the DSL widget passes every prop, slot and event of the spec to
      `Node`;
- [ ] the builder is registered in `buildTrama()` with the same spec;
- [ ] `trama export` (or `trama dev`) accepts the screen that uses it.
