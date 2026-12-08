---
title: Components
description: The built-in components and their Flutter names, reusing parts of a screen, icons, theme tokens, and replacing the builders with your design system.
---

# Components

The built-in components have the names of Flutter. The rules:

- the class name in lower camel case is the `type` of the node
  (`FilledButton` is `filledButton`);
- the parameters of the constructor are the props, with the same names
  and values (`mainAxisAlignment: .center`);
- a callback is an event without `on` (`onPressed` is `pressed`) and
  takes an `Action`;
- a named constructor is a `variant` (`FilledButton.tonal` is
  `"variant": "tonal"`);
- a `Widget` parameter is a slot with the same name (`leading`, `title`),
  and a `List<Widget>` a list slot (`actions`);
- `key: const Key('pay')` becomes the node id `"id": "pay"`, used by
  tests and by `Do.method`.

```dart
Scaffold(
  appBar: AppBar(title: const Text('Orders')),
  body: ListView(
    children: [
      ListTile(
        leading: const Icon(Icons.receipt),
        title: const Text('Order #12'),
        onTap: Do.pushNamed('/orders/12'),
      ),
    ],
  ),
  floatingActionButton: FloatingActionButton(
    onPressed: Do.emit('order.new'),
    child: const Icon(Icons.add),
  ),
)
```

Each built-in component is a [contract](./contracts.md) like yours: a
class of `package:trama/widgets.dart` and a builder of
`trama_components`. Two sets of builders exist:

| Library | Set | Draws |
|---|---|---|
| `package:trama_components/widgets.dart` | `widgetComponents` | the components that need no Material: layout, text, images, lists, grids, pages, slivers, animations, gestures, semantics, forms |
| `package:trama_components/material.dart` | `materialComponents` | all of them, plus the Material ones (`scaffold`, app bars, navigation bars, tabs, `card`, `listTile`, dialogs, buttons, `textField`...) and the Material actions |

Register exactly one: `registry.use(materialComponents)` or
`registry.use(widgetComponents)`.

## The catalog {#the-catalog}

The components without Material take every parameter of their Flutter
constructor that has a JSON form, with the same name; the table lists the
variants, events, slots, methods and `bind`. The parameters left out are
code (controllers, callbacks that answer right away, custom clippers and
builders of transitions), deprecated ones and `restorationId`.

| Component | Flutter | Variants | Events | Children, slots, methods, bind |
|---|---|---|---|---|
| `align`, `center`, `fractionallySizedBox` | `Align`, `Center`, `FractionallySizedBox` | | | one child |
| `aspectRatio`, `constrainedBox`, `opacity`, `fittedBox` | `AspectRatio`, `ConstrainedBox`, `Opacity`, `FittedBox` | | | one child |
| `clipOval`, `clipRRect` | `ClipOval`, `ClipRRect` | | | one child |
| `container`, `decoratedBox`, `padding`, `safeArea` | `Container`, `DecoratedBox`, `Padding`, `SafeArea` | | | one child |
| `sizedBox` | `SizedBox` | `expand`, `shrink`, `fromSize`, `square` | | one child |
| `column`, `row`, `stack`, `wrap`, `indexedStack` | `Column`, `Row`, `Stack`, `Wrap`, `IndexedStack` | | | many children |
| `expanded`, `flexible`, `spacer` | `Expanded`, `Flexible`, `Spacer` | | | one child (`spacer` none); inside `row` or `column` |
| `positioned` | `Positioned` | `fromRect`, `fromRelativeRect`, `fill`, `directional` | | one child; inside `stack` or `indexedStack` |
| `transform` | `Transform` | `rotate`, `translate`, `scale`, `flip` | | one child; `transform` is a list of 16 numbers |
| `visibility` | `Visibility` | `maintain` | | one child; `replacement` |
| `layoutBuilder` | `LayoutBuilder` | | | one child, a template with the local `constraints` |
| `text` | `Text` | `rich` | | `textSpan` (a `textSpan` node) |
| `textSpan` | `TextSpan` | | `tap`, `enter`, `exit` | `textSpan` children |
| `icon` | `Icon` | | | `icon` is a code point and a font (`{"codePoint": 58727, "fontFamily": "MaterialIcons"}`) |
| `image` | `Image` | `network`, `file`, `asset`, `memory` (`bytes` in base64) | | `frame`, `loading` (local `loadingProgress`), `error` (locals `error`, `stackTrace`) |
| `listView` | `ListView` (lazy) | | | many children (`for` repeats one); `prototypeItem`; `separator` (local `index`); `animateTo`, `jumpTo` |
| `gridView` | `GridView` (lazy) | `count`, `extent` | | many children; `animateTo`, `jumpTo` |
| `pageView` | `PageView` (lazy) | | `pageChanged` | many children; `animateToPage`, `jumpToPage`, `nextPage`, `previousPage`; `bind` (page) |
| `singleChildScrollView` | `SingleChildScrollView` | | | one child; `animateTo`, `jumpTo` |
| `customScrollView` | `CustomScrollView` | | | many slivers; `center` names the `id` of a sliver; `animateTo`, `jumpTo` |
| `sliverList`, `sliverGrid` | `SliverList`, `SliverGrid` (lazy) | `list`; `count`, `extent`, `list` | | many children; `separator` of `sliverList` |
| `sliverPadding`, `sliverToBoxAdapter` | `SliverPadding`, `SliverToBoxAdapter` | | | one child |
| `dismissible` | `Dismissible` | | `confirmDismiss` (answers with `return`), `dismissed`, `resize`, `update` | one child; `background`, `secondaryBackground` |
| `animatedContainer`, `animatedOpacity`, `animatedSize` | `AnimatedContainer`, `AnimatedOpacity`, `AnimatedSize` | | `end` | one child |
| `animatedCrossFade` | `AnimatedCrossFade` | | `end` | `firstChild`, `secondChild` |
| `animatedSwitcher` | `AnimatedSwitcher` | | | shows the first visible child: a branch of `if` or a new key of `for` fades in |
| `hero` | `Hero` | | | one child |
| `gestureDetector` | `GestureDetector` | | every callback (`tap`, `tapDown`, `longPressStart`, `panUpdate`, `scaleUpdate`...), with the details in `event` | one child |
| `semantics` | `Semantics` | | `tap`, `longPress`, `increase`, `setText`... | one child |
| `popScope` | `PopScope` | | `popInvokedWithResult` (`{"didPop": ..., "result": ...}`) | one child |
| `radioGroup` | `RadioGroup` | | `changed` | one child; `bind` (the selected value) |
| `form` | `Form` | | `changed`, `popInvokedWithResult` | one child; `validate` (gives whether every field is valid), `save`, `reset`, `clearError` |
| `formField` | `FormField` | | `saved`, `reset` | one child, a template with the local `field` (`value`, `errorText`, `hasError`, `isValid`, `hasInteractedByUser`); `validate`, `save`, `reset`, `clearError`, `didChange`; `bind` (any value) |
| `elevatedButton` | `ElevatedButton` | `icon` | `pressed`, `longPress`, `hover`, `focusChange` | one child; `icon`, `label`; `requestFocus`, `unfocus` |
| `filledButton` | `FilledButton` | `icon`, `tonal`, `tonalIcon` | `pressed`, `longPress`, `hover`, `focusChange` | one child; `icon`, `label`; `requestFocus`, `unfocus` |
| `outlinedButton`, `textButton` | `OutlinedButton`, `TextButton` | `icon` | `pressed`, `longPress`, `hover`, `focusChange` | one child; `icon`, `label`; `requestFocus`, `unfocus` |
| `floatingActionButton` | `FloatingActionButton` | `small`, `large`, `extended` | `pressed` | one child; `icon`, `label`; `requestFocus`, `unfocus` |
| `iconButton` | `IconButton` | `filled`, `filledTonal`, `outlined` | `pressed`, `longPress`, `hover` | `icon`, `selectedIcon`; `requestFocus`, `unfocus` |
| `popupMenuButton` | `PopupMenuButton` | | `opened`, `selected`, `canceled` | one child; `icon`, `items` (list of `popupMenuItem` and `popupMenuDivider`); `showButtonMenu`; `bind` (the chosen value) |
| `popupMenuItem`, `popupMenuDivider` | `PopupMenuItem`, `PopupMenuDivider` | | `tap` (the item) | one child |
| `segmentedButton` | `SegmentedButton` | | `selectionChanged` | `segments` (list of `buttonSegment`, read as data), `selectedIcon`; `bind` (list of values) |
| `actionChip` | `ActionChip` | `elevated` | `pressed` | `avatar`, `label`; `requestFocus`, `unfocus` |
| `chip` | `Chip` | | `deleted` | `avatar`, `label`, `deleteIcon`; `requestFocus`, `unfocus` |
| `choiceChip`, `filterChip` | `ChoiceChip`, `FilterChip` | `elevated` | `selected`; `deleted` (filter) | `avatar`, `label`, `deleteIcon` (filter); `requestFocus`, `unfocus`; `bind` (selected) |
| `inputChip` | `InputChip` | | `selected`, `deleted`, `pressed` | `avatar`, `label`, `deleteIcon`; `requestFocus`, `unfocus`; `bind` (selected) |
| `checkbox`, `switch` | `Checkbox`, `Switch` | | `changed`; `focusChange` and the image errors (switch) | `requestFocus`, `unfocus`; `bind` (boolean); `thumbIcon` of `switch` takes an icon or a map by state (`{'selected': Icons.check, 'default': Icons.close}`) |
| `checkboxListTile`, `switchListTile` | `CheckboxListTile`, `SwitchListTile` | | `changed`, `focusChange` | `title`, `subtitle`, `secondary`; `requestFocus`, `unfocus`; `bind` (boolean); `thumbIcon` of `switchListTile` as in `switch` |
| `radio`, `radioListTile` | `Radio`, `RadioListTile` | | `focusChange` (tile) | inside a `radioGroup`, which holds the value; `title`, `subtitle`, `secondary` (tile); `requestFocus`, `unfocus` |
| `slider` | `Slider` | | `changed`, `changeStart`, `changeEnd` | `requestFocus`, `unfocus`; `bind` (number) |
| `calendarDatePicker` | `CalendarDatePicker` | | `dateChanged`, `displayedMonthChanged` | `day`, `weekday` (templates with the local `details`); `bind` (the day, ISO 8601) |
| `dropdownButton` | `DropdownButton` | | `changed`, `tap` | `items` (list of `dropdownMenuItem`), `selectedItems` (list), `hint`, `disabledHint`, `underline`, `icon`; `requestFocus`, `unfocus`; `bind` (the chosen value) |
| `dropdownMenuItem` | `DropdownMenuItem` | | `tap` | one child |
| `dropdownMenu` | `DropdownMenu` | | `selected` | `dropdownMenuEntries` (list of `dropdownMenuEntry`, read as data), `label`, `leadingIcon`, `trailingIcon`, `selectedTrailingIcon`; `requestFocus`, `unfocus`, `open`, `close`; `bind` (the chosen value) |
| `textField` | `TextField` | | `changed`, `submitted`, `editingComplete`, `tap`, `tapOutside`, `tapUpOutside` | the widgets of `decoration` (`prefixIcon`, `suffixIcon`, `label`...); `requestFocus`, `unfocus`, `animateTo`, `jumpTo`; `bind` (text) |
| `textFormField` | `TextFormField` | | `changed`, `fieldSubmitted`, `saved`, `editingComplete`, `tap`, `tapOutside`, `tapUpOutside` | the widgets of `decoration`; `error` (a template with the local `errorText`); the methods of `textField` plus `validate`, `save`, `reset`, `clearError`; `bind` (text) |
| `dropdownButtonFormField` | `DropdownButtonFormField` | | `changed`, `tap`, `saved` | the slots of `dropdownButton` and of `decoration`; `error` (local `errorText`); `requestFocus`, `unfocus`, `validate`, `save`, `reset`, `clearError`; `bind` (the chosen value) |
| `dropdownMenuFormField` | `DropdownMenuFormField` | | `selected`, `saved` | the slots of `dropdownMenu`; `error` (local `errorText`); `requestFocus`, `unfocus`, `open`, `close`, `validate`, `save`, `reset`, `clearError`; `bind` (the chosen value) |
| `inputDatePickerFormField` | `InputDatePickerFormField` | | `dateSubmitted`, `dateSaved` | `requestFocus`, `unfocus`; `bind` (the day, ISO 8601, written when the field is submitted or the form is saved) |
| `scaffold` | `Scaffold` | | `drawerChanged`, `endDrawerChanged` | `appBar`, `body`, `floatingActionButton`, `drawer`, `endDrawer`, `bottomNavigationBar`, `bottomSheet`, `persistentFooterButtons` (list); `openDrawer`, `openEndDrawer`, `closeDrawer`, `closeEndDrawer` |
| `appBar` | `AppBar` | | | `leading`, `title`, `actions` (list), `flexibleSpace`, `bottom` |
| `sliverAppBar` | `SliverAppBar` | `medium`, `large` | `stretchTrigger` | the slots of `appBar` |
| `bottomAppBar` | `BottomAppBar` | | | one child; `shape` `circularNotchedRectangle` |
| `backButton`, `closeButton` | `BackButton`, `CloseButton` | | `pressed` (without it, the page pops) | |
| `bottomNavigationBar` | `BottomNavigationBar` | | `tap` | `items` (list of `bottomNavigationBarItem`, read as data); `bind` (index) |
| `navigationBar` | `NavigationBar` | | `destinationSelected` | `destinations` (list of `navigationDestination`); `bind` (index) |
| `navigationDrawer` | `NavigationDrawer` | | `destinationSelected` | many children (`navigationDrawerDestination` and others); `header`, `footer`; `bind` (index) |
| `drawer`, `drawerHeader` | `Drawer`, `DrawerHeader` | | | one child |
| `defaultTabController` | `DefaultTabController` | | | one child; `animateTo` |
| `tabBar` | `TabBar` | `secondary` | `tap`, `hover`, `focusChange` (`{"value", "index"}`) | `tabs` (list of `tab`); `animateTo`; `bind` (index) |
| `tabBarView` | `TabBarView` | | | many children; `animateTo`; `bind` (index) |
| `tab` | `Tab` | | | one child; `icon` |
| `card` | `Card` | `filled`, `outlined` | | one child |
| `listTile` | `ListTile` | | `tap`, `longPress`, `focusChange` | `leading`, `title`, `subtitle`, `trailing`; `requestFocus`, `unfocus` |
| `expansionTile` | `ExpansionTile` | | `expansionChanged` | many children; `leading`, `title`, `subtitle`, `trailing`; `expand`, `collapse`; `bind` (open) |
| `inkWell` | `InkWell` | | every callback, with the details in `event` | one child; `requestFocus`, `unfocus` |
| `divider`, `verticalDivider` | `Divider`, `VerticalDivider` | | | |
| `selectableText` | `SelectableText` | `rich` | `tap`, `selectionChanged` | `textSpan`; `requestFocus`, `unfocus` |
| `tooltip` | `Tooltip` | | `triggered` | one child; `richMessage` (a `textSpan` node) |
| `alertDialog` | `AlertDialog` | | | `icon`, `title`, `content`, `actions` (list) |
| `dialog` | `Dialog` | `fullscreen` | | one child |
| `simpleDialog`, `simpleDialogOption` | `SimpleDialog`, `SimpleDialogOption` | | `pressed` (the option) | many children, `title`; one child |
| `snackBar`, `snackBarAction` | `SnackBar`, `SnackBarAction` | | `visible`; `pressed` | `content`, `action` (a `snackBarAction`, read as data) |
| `circularProgressIndicator`, `linearProgressIndicator` | the progress indicators | | | |
| `refreshIndicator` | `RefreshIndicator` | `noSpinner` | `refresh` (the spinner stays until its steps end), `statusChange` | one child; `show` |
| `defer`, `builderChild` | (from `coreWidgets`) | | | `placeholder`, `error` |

Each component is a hand-written class of `package:trama/widgets.dart`
whose `fromJson` is its contract, written after the constructor of the
Flutter widget, so a prop has exactly the name and the values of Flutter.
`inputFormatters` is a list of the formatters of Flutter (`digitsOnly`,
`singleLineFormatter`, `allow` and `deny` with a `pattern`, `lengthLimit`
with `maxLength`).

`appBar` in the `appBar` slot of `scaffold`, and a `tabBar` in `bottom`,
take the height their node asks for (the `toolbarHeight`, the tallest
`tab`), as a `PreferredSizeWidget` does in Flutter; another node there
takes the height of a toolbar.

Accessibility follows Flutter: `semantics` names and describes any
subtree (a `gestureDetector` with an icon needs one to be announced as a
button), `checkbox` and `image` take `semanticLabel`, the progress
indicators `semanticsLabel`.

## Reusing parts of a screen {#reusing-parts-of-a-screen}

**A `StatelessWidget` of the DSL** groups widgets, as in Flutter. It is
inlined where it is used:

```dart
final class PriceTag extends StatelessWidget {
  const PriceTag(this.price, {super.key});

  final String price; // a text: 'Free' or '\$$total'

  @override
  Widget build(BuildContext context) =>
      Text(price, style: const TextStyle.token('titleMedium'));
}
```

**A helper function** that returns a widget or an action works the same
way. Helpers shared by several screens go in any file of `lib/`.

The export warns about repeated subtrees of 300 bytes or more
(`repeated-subtree`); the fix is a `ForEach`, a named action or a
document function.

**`Fallback`** shows another node in apps that lack a component. See
[Contracts](./contracts.md#when-the-app-does-not-have-a-component).

**`Defer`** fills a place with another screen, loaded after this one
opens: a banner owned by another team, a slow section. It has its own
state and params.

```dart
Defer(
  source: 'promo/banner',
  params: {'placement': const .literal('home')},
  placeholder: const SizedBox(height: 120),
  error: const SizedBox.shrink(),
)
```

**`HostSlot`** is a place that the Flutter page showing the screen fills
with a widget of its own (`TramaScreen(hostSlots: {'promo': ...})`). Its
child shows when the page gives nothing. See
[Flutter widgets inside trama screens](../app/flutter-and-trama.md#flutter-inside-trama).

```dart
const HostSlot(name: 'promo', child: Text('No offers today'))
```

## Icons {#icons}

An icon travels as the fields of Flutter's `IconData`: a code point and a
font. `Icons` of `package:trama/widgets.dart` lists about 150 common
Material icons with the names of Flutter. Any other glyph is written with
its code point, as in Flutter:

```dart
const Icon(Icons.search)
const Icon(IconData(0xe5d5, fontFamily: 'MaterialIcons'))
const Icon(IconData(0xe900, fontFamily: 'BrandIcons', fontPackage: 'brand_icons'))
```

```json
{"type": "icon", "icon": {"codePoint": 58727, "fontFamily": "MaterialIcons"}}
```

The app builds the `IconData` from the code point, so any glyph of a font
it ships works without a table of names. In exchange, Flutter cannot trim
the icon font: every `flutter build` needs `--no-tree-shake-icons`.
Without it, Android, iOS and macOS builds stop with an error, and a web
build trims the font silently: the icons of the screens show as empty
boxes. See [Building the app](./flutter-app.md#building-the-app).

## Theme tokens {#theme-tokens}

`Color.token('primary')` and `TextStyle.token('titleMedium')` name a
token of the theme of the app instead of a fixed value. With
`materialComponents`, color tokens resolve against the Material 3
`ColorScheme` (`primary`, `onPrimary`, `primaryContainer`, `secondary`,
`tertiary`, `error`, `surface`, `onSurface`, `surfaceContainerLowest` to
`surfaceContainerHighest`, `outline`...) and text tokens against the
`TextTheme` (`displayLarge` to `labelSmall`), in light and dark.

`TramaTheme` adds or overrides tokens for the subtree below it:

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
`TramaStyle.colorOf(context, s.raw(node.color))` and a text style with
`TramaStyle.textStyleOf(context, s.raw(node.style))`.

## Replacing a builder with your design system {#replacing-a-builder}

Screens say `"type": "filledButton"`; the app decides which widget that
becomes. Register a builder of your own for the same class, after the
set, with `override: true`:

```dart
import 'package:trama/widgets.dart' as t;

final class BrandButtonBuilder extends TramaBuilder<t.FilledButton> {
  const BrandButtonBuilder();

  @override
  Widget build(BuildContext context, t.FilledButton node, TramaBuildScope s) {
    final enabled = s.watch(node.enabled) ?? true;
    final onPressed = enabled ? s.handler(node.onPressed) : null;
    final child = s.child(node.child);
    return switch (node.variant) {
      'tonal' => BrandSecondaryButton(onPressed: onPressed, child: child),
      _ => BrandPrimaryButton(onPressed: onPressed, child: child),
    };
  }
}

final registry = (TramaWidgets()
      ..use(materialComponents)
      ..node(t.FilledButton.fromJson, const BrandButtonBuilder(), override: true))
    .freeze();
```

The class stays the one of `package:trama`, so the contract and the
capabilities of the app do not change. Each name can be overridden once.
A Flutter file that uses both the DSL and Flutter imports the DSL with a
prefix (`as t`), because the names are the same.

## Without Material {#without-material}

An app with another look uses `widgetComponents` and registers its own
builders for the components that need Material:

```dart
import 'package:trama/widgets.dart' as t;
import 'package:trama_components/widgets.dart';
import 'package:trama_flutter/trama_flutter.dart';

final registry = (TramaWidgets()
      ..use(widgetComponents)
      ..node(t.FilledButton.fromJson, const BrandButtonBuilder())
      ..node(t.TextField.fromJson, const BrandTextFieldBuilder()))
    .freeze();
```

Without Material, theme tokens come only from the nearest `TramaTheme`.
A screen that uses a component the app did not register is skipped for a
compatible version, as with your own components.

## Components that hold personal data {#sensitive-components}

A component whose value is personal data or a secret (a password, a card
number) overrides `sensitive` in its class:

```dart
@override
bool get sensitive => true;
```

The export then marks the state its `bind` writes, and the state its
event handlers write from `event`, as sensitive. Observers, logs and
DevTools see `[REDACTED]`; the screen and the builder keep the real
value. See [Keeping personal data out of observations](./flutter-app.md#redaction).

## The Material actions in JSON {#the-material-actions-in-json}

`materialComponents` implements the Material actions of `package:trama`.
`showDialog` and `showModalBottomSheet` show a node of the screen
(`child`, with its state), another trama screen (`screen`) or a page of
the app (`route`), with the options of the functions of Flutter; `as`
receives the value of the `pop` inside them:

```json
{"do": "showDialog", "as": "ok", "barrierDismissible": false,
 "child": {"type": "alertDialog",
   "slots": {"title": {"type": "text", "data": "Delete?"},
             "actions": [{"type": "textButton", "on": {"pressed": [{"do": "pop", "result": true}]},
                          "children": [{"type": "text", "data": "Delete"}]}]}}}
{"do": "showModalBottomSheet", "screen": "address/picker", "showDragHandle": true, "as": "address"}
```

`showSnackBar` takes a `snackBar` node in `child`, or the shortcut
`content` (the text) and `action` (the label of its button); `as`
receives why it closed (`action`, `timeout`, `swipe`, `dismiss`, `hide`,
`remove`). `hideCurrentSnackBar`, `removeCurrentSnackBar` and
`clearSnackBars` act on the `ScaffoldMessenger` of the screen. A sequence
cancelled by `restart` or by the screen going away closes its snack bar.

```json
{"do": "showSnackBar", "content": "Saved", "action": "Undo", "as": "why"}
```

`showDatePicker`, `showDateRangePicker` and `showTimePicker` open the
pickers of Material with the parameters of Flutter; dates go as ISO 8601
text, a range as `{"start": ..., "end": ...}` and a time as `HH:mm`, and
`as` receives the choice in the same form, or `null` when the user
cancels. The pickers use the `MaterialLocalizations` of the app:

```json
{"do": "showDatePicker", "firstDate": "2026-01-01", "lastDate": "2026-12-31",
 "initialDate": {"$": "due"}, "as": "day"}
{"do": "showTimePicker", "initialTime": "08:30", "as": "time"}
```

The presenters behind them are `dialog` (over `showDialog`),
`modalBottomSheet` (over `showModalBottomSheet`) and `snackBar` (over
`ScaffoldMessenger.showSnackBar`). A Flutter page opens a trama screen with
the first two and gets the value of its `pop`:

```dart
final confirmed = await showTramaDialog(
  context,
  'orders/confirm_cancel',
  params: {'orderId': order.id},
);

final filters = await showTramaModalBottomSheet(
  context,
  'search/filters',
  isScrollControlled: true,
  showDragHandle: true,
);
```

The screen in the dialog sees the `TramaSharedScope` of the page. Swap a
presenter with `registry.presenter('dialog', ..., override: true)`.
