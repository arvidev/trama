---
title: Components
description: Every component of the catalog of trama, with its Flutter widget, variants, events, slots, methods and bind.
---

# Components reference

The components of trama have the names of Flutter: the `type` is the class
name in lower camel case (`Container` is `container`), the props are the
parameters of the constructor (`mainAxisAlignment`), the events are the
callbacks without `on` (`onPressed` is `pressed`) and a named constructor
is a `variant` (`FilledButton.tonal` is `"variant": "tonal"`). Their specs
are in `basicCatalog` of `package:trama` (`textSpec`, `filledButtonSpec`...),
their DSL classes in `package:trama/widgets.dart`, and their builders in
`trama_components`: `widgetComponents` draws the ones without Material,
`materialComponents` draws all of them. How props are written in JSON is
in [Components](../guides/components.md#how-props-are-written).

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
| `icon` | `Icon` | | | `icon` is a registered name |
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
| `checkbox`, `switch` | `Checkbox`, `Switch` | | `changed`; `focusChange` and the image errors (switch) | `requestFocus`, `unfocus`; `bind` (boolean) |
| `checkboxListTile`, `switchListTile` | `CheckboxListTile`, `SwitchListTile` | | `changed`, `focusChange` | `title`, `subtitle`, `secondary`; `requestFocus`, `unfocus`; `bind` (boolean) |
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

The contracts are written by `tool/catalog_gen` from the constructors of
the Flutter SDK, so a prop has exactly the name and the values of Flutter.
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
