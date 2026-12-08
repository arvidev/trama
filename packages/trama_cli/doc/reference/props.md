---
title: The three kinds of props
description: Every prop is a variable (Value<T>), a text (String) or configuration (a plain type). What each kind takes and how the compiler checks it.
---

# The three kinds of props

Every prop of every component is one of three kinds. The kind decides
what a screen may pass, and the compiler checks it. No parameter of the
DSL takes `Object`.

| Kind | Type | Examples | Takes |
|---|---|---|---|
| **variable** | `Value<T>` | the `value` of a `Checkbox`, the `opacity` of an `Opacity`, the `index` of an `IndexedStack` | a state or any expression as it is, `.literal(x)`, `.when(...)`, `.match(...)`, `.byState(...)` |
| **text** | `String` | `data` of `Text`, `label`, `tooltip`, `semanticsLabel` | a constant, an interpolation, or `expr.asText` |
| **configuration** | the plain type | `maxLines`, `softWrap`, `padding`, `style`, `color`, enums | a constant, with Flutter's dot shorthands; a value class binds to the state with `X.of(expr)` |

## Variable props: `Value<T>` {#variable-props}

A variable prop follows the state. It takes a `Value<T>`:

```dart
// a state of the right type, as it is
Checkbox(value: accepted, onChanged: accepted.set(event.cast()))

// a constant
Switch(value: const .literal(true))

// one of two values
Opacity(
  opacity: .when(loading, then: .literal(0.4), orElse: .literal(1)),
  child: const Text('Body'),
)

// one value per key
Checkbox(
  value: accepted,
  fillColor: .match(status, {
    'error': const Color(0xFFC62828),
    'done': const Color(0xFF2E7D32),
  }, orElse: const Color.token('primary')),
)

// one value per widget state (hovered, focused, pressed, selected, disabled, error)
Checkbox(
  value: accepted,
  fillColor: .byState(
    {.selected: const Color(0xFF2E7D32)},
    orElse: const Color(0xFF9E9E9E),
  ),
)
```

| Written as | JSON |
|---|---|
| `accepted` (an `Expr<bool>`) | `{"$": "accepted"}` |
| `.literal(3)` | `3` |
| `.when(c, then: .literal('many'), orElse: .literal('few'))` | `{"$": "c ? 'many' : 'few'"}` |
| `.match(status, {'idle': .literal(0)}, orElse: .literal(1))` | `{"$": "status == 'idle' ? 0 : 1"}` |
| `.byState({.selected: a}, orElse: b)` | `{"default": b, "selected": a}` |
| `Color(0xFF2E7D32)` in a `Value<Color>` | `"#2E7D32"` |

`.when` and `.match` compile to the conditional of the expression
language. There is no new JSON format for them.

A value from a map has the type `Object?`. Give it the type of the prop
with `.cast<T>()` or `field<T>('key')`:
`Checkbox(value: task.field<bool>('done'))`.

## Text props: `String` {#text-props}

A text prop is a plain Dart `String`, so it stays `const` when it is a
constant.

```dart
const Text('Save')                 // a constant: "Save"
Text('Total $count')               // an interpolation: {"$": "'Total ${count}'"}
Text(name.asText)                  // an expression as the whole text: {"$": "name"}
Image.network(product['photo'].asText)
Image.network('https://cdn.example.com/${product['id']}.png')
```

`$count` inside a Dart string writes an interpolation of the document,
so the text follows the state. `.asText` writes the expression itself as
the whole text. `Text('$name')` and `Text(name.asText)` show the same
thing.

To pick between texts, build the expression and end with `.asText`:

```dart
Text(
  when(count.eq(const .literal(1)), const .literal('item'), const .literal('items'))
      .asText,
)
```

## Configuration props: plain types {#configuration-props}

Configuration is everything that is not content: `maxLines`, `softWrap`,
`textAlign`, paddings, styles, colors, durations, shapes. It takes the
plain type, as in Flutter, with dot shorthands:

```dart
const Text('Save', softWrap: false, textAlign: .center)
Padding(padding: const .all(16), child: const Text('In'))
Switch(value: wifi, trackOutlineWidth: const .all(2))
```

A configuration prop takes no expression. Passing one stops the export
with the path of the node.

The value classes of the DSL (`Color`, `EdgeInsets`, `TextStyle`,
`BorderRadius`, `Alignment`, `BoxDecoration`, `ShapeBorder`,
`ButtonStyle`...) have the names and constructors of Flutter. When one
must follow the state, `X.of(expr)` binds the whole value:

```dart
Icon(Icons.star, color: Color.of(env['brand'].cast()))
Text('Hi', style: TextStyle.of(env['titleStyle'].cast()))
```

Colors and text styles also take tokens of the theme of the app:

```dart
Container(
  padding: const .all(16),
  decoration: BoxDecoration(
    color: const Color.token('surfaceContainer'),
    borderRadius: .circular(12),
  ),
  child: const Text(
    'Spring offer',
    style: TextStyle.token('headlineMedium', color: Color.token('primary')),
  ),
)
```

See [Theme tokens](./components.md#theme-tokens).

## How a component declares each kind {#how-a-component-declares-each-kind}

A component of your app picks the kind of each prop in its class. The
field type, the read in `fromJson`, the write in `encode` and the read in
the Flutter builder follow from it:

| Kind | Field | `fromJson` | `encode` | Builder |
|---|---|---|---|---|
| variable | `Value<int>` | `r.require<int>('stars', PropType.integer)`, `r.integer`, `r.boolean`, `r.string`... | `w.value` | `s.watch(node.stars)` |
| text | `String` | `r.requireText('label')`, `r.text('label')` | `w.text` | `s.text(node.label)` |
| configuration | `double?`, `int?`, an enum... | `r.config.number('size')`, `r.config.integer`... | `w.config` | `node.size` |
| value class | `Color?`, `EdgeInsets?`... | `r.color('color')`, `r.insets(...)` | `w.value` | `s.raw(node.color)` with `TramaStyle` |

The full example is in [Contracts](./contracts.md). The full table, with
children, slots, templates and lambdas, is in the
[contributor guide to components](https://github.com/arvidev/trama/blob/main/doc/contributing/components.md).
