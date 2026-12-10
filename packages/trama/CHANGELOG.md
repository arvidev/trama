## 0.0.7

- No changes of its own; released with trama 0.0.7.
- The links of the README point to the new documentation site, and the API reference link to the documentation of the package on pub.dev.

## 0.0.6

- No changes of its own; released with trama 0.0.6.

## 0.0.5

- No changes of its own; released with trama 0.0.5.

## 0.0.4

- Released with trama 0.0.4: `TramaScreens` (the modules of a base_sdui, exported by `package:trama/widgets.dart`), `trama link` and the reload with no server. `runExport` takes `packages:` (the micro_sdui folders, for their source maps).

## 0.0.3

- Released with trama 0.0.3 (encrypted cache, `BearerAuthSource`, runtime hardening and `trama_server`).
- New `example/main.dart`: a screen, its module and the export of the module in memory.
- A shorter package description, within the 180 characters pub.dev shows.

## 0.0.2

Breaking: the maps of the Material actions are typed.

- `Do.showDialog`, `showAdaptiveDialog` (`animationStyle`), `showModalBottomSheet` (`shape`, `constraints`, `sheetAnimationStyle`) and `showSnackBar` (`snackBarAnimationStyle`), and their action classes, take the value classes `ShapeBorder`, `BoxConstraints` and `AnimationStyle` (`sheetAnimationStyle: AnimationStyle.noAnimation`); a decoded step reads them with `r.shape`, `r.constraints` and `r.animationStyle` and keeps `noAnimation` as it is.
- `initialDateRange` of `Do.showDateRangePicker` and `ShowDateRangePicker` is a `DateTimeRange(start: ..., end: ...)`.
- The wire format does not change.

Breaking: the styles and configuration objects are typed, and the props of a value of any type are generic.

- The props that took a JSON map take the value classes of the DSL, as in Flutter: `shape: RoundedRectangleBorder(borderRadius: .circular(12))` (and `customBorder`, `collapsedShape`, `checkboxShape`, `avatarBorder`, `indicatorShape`), `constraints: BoxConstraints(maxWidth: 480)`, `iconTheme: IconThemeData(size: 20)`, `chipAnimationStyle`, `popUpAnimationStyle` and `expansionAnimationStyle`, `strutStyle: StrutStyle(height: 1.2)`, `textHeightBehavior`, `menuStyle`, `inputDecorationTheme`, `gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2)`, `scrollCacheExtent: ScrollCacheExtent.pixels(200)`, `systemOverlayStyle: SystemUiOverlayStyle(statusBarIconBrightness: Brightness.dark)`, `inputFormatters: [FilteringTextInputFormatter.digitsOnly]` and the `shadows` of `Icon`. `dismissThresholds` is a `Map<DismissDirection, double>`.
- The `style` of the buttons, `SegmentedButton`, `DropdownMenuEntry`, `BackButton` and `CloseButton` is a `ButtonStyle` (with `.of` to bind it), no longer a `Value<Map>`.
- The props by widget state take `ByState`: the colors of the forms and the `color` of the chips take `.byState({.selected: ...}, orElse: ...)` again, the `overlayColor` of `InkWell`, `TabBar` and `NavigationBar` is a `Value<Color>`, their `labelTextStyle` and the one of `PopupMenuItem` a `Value<TextStyle>`; `thumbIcon` is a `ByState<IconData>?`, `innerRadius`, `radioInnerRadius` and `trackOutlineWidth` are `ByState<double>?` (`.all(4)` or `ByState({.selected: 6}, orElse: 4)`).
- `PopupMenuButton<T>`, `PopupMenuItem<T>`, `SegmentedButton<T>`, `ButtonSegment<T>`, `RadioGroup<T>`, `Radio<T>`, `RadioListTile<T>`, `DropdownButton<T>`, `DropdownMenuItem<T>`, `DropdownMenu<T>`, `DropdownMenuEntry<T>` and `DropdownMenuFormField<T>` are generic, as in Flutter: their values are `Value<T>` and their `bind` a `Ref<T?>`. `FormField` and `DropdownButtonFormField` bind a `Ref<T?>`, the date pickers a `Ref<String?>`.
- `visualDensity` is a `VisualDensity` (`visualDensity: .compact`), no longer a text.
- The wire format does not change.

Breaking: the Material actions are typed.

- `selectableDayPredicate` of `Do.showDatePicker`, `ShowDatePicker`, `CalendarDatePicker` and `InputDatePickerFormField` is a `Value<bool?> Function(Expr<String> day)` (the range picker: `Expr<String>`, `Expr<String?>`, `Expr<String?>`); `validator` a `Value<String?> Function(Expr<Object?>)`; `semanticFormatterCallback` a `Value<String?> Function(Expr<Object?>)`; `filterCallback` a `Value<List<Object?>?> Function(...)`; `searchCallback` a `Value<int?> Function(...)`.
- `params` of `Do.showDialog`, `showAdaptiveDialog` and `showModalBottomSheet` is a `Map<String, Value<Object?>>`; the action classes hold a `Value<Map<String, Object?>>` read as a variable prop, so the parameters may hold expressions.

Breaking: typed props in the text group (`Text`, `TextSpan`, `Icon`, `Image`, `SelectableText`); the other groups follow.

- Text props are `String`: `Text('Total $count')`, and `Text(name.asText)` where a screen passed an expression (`Text(name)`), which keeps the export the same. `Image.network(src)` takes a text, so `Image.network(product['photo'].asText)` and `'$cdn/$id.png'` work.
- Configuration props take the plain type and no expression: `maxLines: 2`, `textDirection: .rtl`, `strutStyle: {...}`, `centerSlice: [1, 2, 3, 4]`, `headers: {'Accept': 'image/png'}`.

Breaking: screens are classes and modules list them (see `trama_core`).

- `package:trama/widgets.dart` re-exports `Screen` (now an abstract class with getters) and the new `TramaModule`.
- `runExport(args, modules, declared: [...])` of `package:trama/export.dart` takes the modules; `ScreenEntry` is gone.
- New `planModule(module)` in `package:trama/export.dart`: the export of a module planned in memory over the basic catalog, for tests. `package:trama/testing.dart` re-exports `TestModule`, to export one screen alone.

Breaking: the components are classes, the generated code is gone, icons by code point.

- `Icon`, `Image` and `SelectableText` (text group) and `Switch`, `SwitchListTile` (forms group) are node classes; with them every basic component is a hand-written class. `widgets.g.dart`, `specs.g.dart` (`iconSpec`, `generatedSpecs`...), `icons.g.dart` and `materialIconNames` are deleted; `basicCatalog` is the specs derived from `basicNodes` plus the core ones.
- `Icons` of the DSL is a hand-written list of 154 common Material icons by code point (any other glyph: `IconData(0xe5d5, fontFamily: 'MaterialIcons')`). The `thumbIcon` of the switches takes an icon or a map by state of icons. Exported screens write `{"codePoint": ..., "fontFamily": "MaterialIcons"}` where they wrote an icon name.
- `materialPresentations` registers handler classes.

## 0.0.1

First public release.

- The Dart DSL to write screens: nodes, actions, expressions, forms, `env` and components.
- Export to JSON, with the manifest, content hashes and source maps that link steps and nodes to the DSL line.
- `trama/testing.dart` with helpers to test screens.
