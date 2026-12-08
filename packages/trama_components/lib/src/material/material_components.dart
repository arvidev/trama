import 'package:material_ui/material_ui.dart';
import 'package:trama/trama.dart';
import 'package:trama_flutter/trama_flutter.dart';

import '../components/buttons.dart' show buttonMaterial;
import '../components/forms.dart' show formMaterial;
import '../components/interaction.dart' show interactionMaterial;
import '../components/layout.dart' show layoutMaterial;
import '../components/navigation.dart' show navigationMaterial;
import '../components/scrolling.dart' show scrollingMaterial;
import '../components/support.dart' show TokenFallbacks;
import '../components/surfaces.dart' show surfaceMaterial;
import '../components/text.dart' show textMaterial;
import '../widgets/widget_components.dart' show registerWidgets;
import 'material_presenters.dart';

/// Every component of `package:trama` drawn with Material: [coreWidgets]
/// (built-in functions, the SDK effects, `defer` and `builderChild`), the
/// components of `widgetComponents` (with the Material theme as the
/// fallback of the tokens) and the Material ones, each registered with its
/// class from `package:trama`; the presenters
/// `dialog` ([presentMaterialDialog]), `adaptiveDialog`
/// ([presentMaterialAdaptiveDialog]), `modalBottomSheet`
/// ([presentMaterialModalBottomSheet]) and `snackBar`
/// ([presentMaterialSnackBar]); the feed placeholder (a
/// `CircularProgressIndicator` while a page loads, the message and a
/// `TextButton` to try again when it fails); and the Material actions
/// ([materialActions]: `showDialog`, `showAdaptiveDialog`,
/// `showModalBottomSheet`,
/// `showSnackBar`, `hideCurrentSnackBar`, `removeCurrentSnackBar`,
/// `clearSnackBars`, `showDatePicker`, `showDateRangePicker` and
/// `showTimePicker`).
///
/// | Component | Material widget |
/// |---|---|
/// | `scaffold` | `Scaffold`, with the methods `openDrawer`, `openEndDrawer`, `closeDrawer` and `closeEndDrawer` |
/// | `appBar`, `sliverAppBar` | `AppBar`, `SliverAppBar` (variants `medium` and `large`); `bottom` and the `appBar` of `scaffold` take the height their node asks for |
/// | `bottomAppBar`, `backButton`, `closeButton` | `BottomAppBar`, `BackButton`, `CloseButton` |
/// | `bottomNavigationBar`, `navigationBar`, `navigationDrawer` | the bars and drawer of destinations, bound to the selected index with `bind`; `bottomNavigationBarItem` and `navigationDrawerDestination` are read as data |
/// | `drawer`, `drawerHeader` | `Drawer`, `DrawerHeader` |
/// | `defaultTabController`, `tabBar`, `tabBarView`, `tab` | the tabs of Material; `tabBar` and `tabBarView` use the `defaultTabController` above or a controller of their own, follow `bind` and have the method `animateTo` |
/// | `card`, `listTile`, `expansionTile`, `inkWell` | `Card` (variants `filled` and `outlined`), `ListTile`, `ExpansionTile` (bound to whether it is open, with `expand` and `collapse`), `InkWell` |
/// | `divider`, `verticalDivider` | `Divider`, `VerticalDivider` |
/// | `selectableText`, `tooltip` | `SelectableText` (variant `rich`), `Tooltip` (with `richMessage`) |
/// | `alertDialog`, `dialog`, `simpleDialog`, `simpleDialogOption` | the dialogs of Material, drawn in place or as the content of `showDialog`; `alertDialog` has the variant `adaptive` (the Cupertino dialog on iOS and macOS), for `showAdaptiveDialog` |
/// | `snackBar`, `snackBarAction` | `SnackBar`, `SnackBarAction`; `showSnackBar` hands the snack bar to the `ScaffoldMessenger` |
/// | `circularProgressIndicator`, `linearProgressIndicator`, `refreshIndicator` | the progress indicators of Material 3 (`circularProgressIndicator` with the variant `adaptive`); `refreshIndicator` (variants `noSpinner` and `adaptive`) holds the spinner until the steps of `refresh` end, and has the method `show` |
/// | `elevatedButton`, `filledButton`, `outlinedButton`, `textButton` | the buttons of Material 3 and their named constructors (`icon`, `tonal`, `tonalIcon`), with `requestFocus` and `unfocus` |
/// | `floatingActionButton`, `iconButton` | `FloatingActionButton` (variants `small`, `large`, `extended`) and `IconButton` (variants `filled`, `filledTonal`, `outlined`) |
/// | `popupMenuButton`, `popupMenuItem`, `popupMenuDivider` | `PopupMenuButton` with the items of the list slot `items`, bound to the chosen value with `bind`, with the method `showButtonMenu` |
/// | `segmentedButton`, `buttonSegment` | `SegmentedButton`, bound to the list of selected values; `buttonSegment` is read as data |
/// | `actionChip`, `chip`, `choiceChip`, `filterChip`, `inputChip` | the chips of Material 3; the selectable ones are bound to whether they are selected with `bind` |
/// | `checkbox`, `checkboxListTile`, `switch`, `switchListTile` | bound to a state boolean with `bind`; the variant `adaptive` is the Cupertino control on iOS and macOS |
/// | `radio`, `radioListTile` | `Radio` and `RadioListTile`, with the variant `adaptive`; the `radioGroup` above them holds the value |
/// | `slider` | `Slider`, bound to a state number with `bind`, with the variant `adaptive` |
/// | `calendarDatePicker` | `CalendarDatePicker`, bound to the day as ISO 8601 text, with the templates `day` and `weekday` |
/// | `dropdownButton`, `dropdownMenuItem` | `DropdownButton` with the items of the list slot `items`, bound to the chosen value with `bind` |
/// | `dropdownMenu`, `dropdownMenuEntry` | `DropdownMenu`, bound to the chosen value, with the methods `open` and `close`; `dropdownMenuEntry` is read as data |
/// | `textField` | `TextField`, bound to a state text with `bind`, with `inputFormatters` and the methods `requestFocus`, `unfocus`, `animateTo` and `jumpTo` |
/// | `textFormField`, `dropdownButtonFormField`, `dropdownMenuFormField` | the form fields of Material: a `validator` expression over the local `value`, the slot `error` as a template with the local `errorText` and the methods `validate`, `save`, `reset` and `clearError` of `FormFieldState`; bound with `bind`, `reset` brings back the value the field had when it appeared |
/// | `inputDatePickerFormField` | `InputDatePickerFormField`, bound to the day as ISO 8601 text, written to the state when the field is submitted or the form is saved |
/// | `icon` | `Icon`, with the `IconData` built from the code point of the node |
///
/// The other components without Material (`text`, `container`, `listView`,
/// `animatedContainer`...) are those of `widgetComponents`, with the
/// Material theme as the fallback of the color and text style tokens.
///
/// A `textField` bound with `bind` always shows what the state holds: when
/// a `StateMiddleware` normalizes or vetoes the text, the field shows the
/// stored value at once, keeping the cursor at the same distance from the
/// end of the text. `enabled: false` on a button, a chip, `checkbox`,
/// `switch`, `slider`, `segmentedButton` or `dropdownButton` draws it
/// disabled, as a `null` callback does in Flutter.
///
/// Icons travel as code points and the app builds each `IconData` from
/// them, so it keeps the whole MaterialIcons font: build the app with
/// `flutter build --no-tree-shake-icons`.
///
/// Apply it once, then add the components of your design system:
///
/// ```dart
/// final registry = (TramaWidgets()
///       ..use(materialComponents)
///       ..node(shop.Card.fromJson, const ShopCardBuilder()))
///     .freeze();
/// ```
///
/// To swap one of them for a design system's own, register it afterwards
/// with its node class and `override: true` (once per name). Screens do not
/// change: they still say `"type": "filledButton"`.
///
/// ```dart
/// final class BrandButtonBuilder extends TramaBuilder<t.FilledButton> {
///   const BrandButtonBuilder();
///
///   @override
///   Widget build(BuildContext context, t.FilledButton node, TramaBuildScope s) =>
///       BrandButton(
///         onPressed: (s.watch(node.enabled) ?? true)
///             ? s.handler(node.onPressed)
///             : null,
///         child: s.child(node.child),
///       );
/// }
///
/// TramaWidgets()
///   ..use(materialComponents)
///   ..node(t.FilledButton.fromJson, const BrandButtonBuilder(), override: true);
/// ```
void materialComponents(TramaWidgets registry) {
  registry
    ..use(coreWidgets)
    ..reserve(basicCatalog)
    ..presenter('dialog', presentMaterialDialog)
    ..presenter('adaptiveDialog', presentMaterialAdaptiveDialog)
    ..presenter('modalBottomSheet', presentMaterialModalBottomSheet)
    ..presenter('snackBar', presentMaterialSnackBar)
    ..feedPlaceholder(_feedPlaceholder, override: true)
    ..use(materialActions);
  registerWidgets(
    registry,
    const TokenFallbacks(colors: _colors, styles: _styles),
  );
  registry.nodes([
    ...layoutMaterial(),
    ...textMaterial(),
    ...scrollingMaterial(),
    ...interactionMaterial(),
    ...buttonMaterial(),
    ...formMaterial(),
    ...navigationMaterial(),
    ...surfaceMaterial(),
  ]);
}

/// Maps Material 3 [ColorScheme] roles to semantic token names resolved by
/// `@<token>` colors in `materialComponents` (for example `@primary`,
/// `@onSurface`, `@surfaceContainer`, `@error`, `@outline`).
///
/// Screens automatically adapt to light and dark themes when they use semantic
/// color tokens instead of hardcoded hex values. Tokens provided via
/// `TramaTheme` take precedence over this map.
Map<String, Color> materialColorTokens(ColorScheme scheme) => <String, Color>{
  'primary': scheme.primary,
  'onPrimary': scheme.onPrimary,
  'primaryContainer': scheme.primaryContainer,
  'onPrimaryContainer': scheme.onPrimaryContainer,
  'secondary': scheme.secondary,
  'onSecondary': scheme.onSecondary,
  'secondaryContainer': scheme.secondaryContainer,
  'onSecondaryContainer': scheme.onSecondaryContainer,
  'tertiary': scheme.tertiary,
  'onTertiary': scheme.onTertiary,
  'tertiaryContainer': scheme.tertiaryContainer,
  'onTertiaryContainer': scheme.onTertiaryContainer,
  'error': scheme.error,
  'onError': scheme.onError,
  'errorContainer': scheme.errorContainer,
  'onErrorContainer': scheme.onErrorContainer,
  'surface': scheme.surface,
  'onSurface': scheme.onSurface,
  'onSurfaceVariant': scheme.onSurfaceVariant,
  'surfaceContainerLowest': scheme.surfaceContainerLowest,
  'surfaceContainerLow': scheme.surfaceContainerLow,
  'surfaceContainer': scheme.surfaceContainer,
  'surfaceContainerHigh': scheme.surfaceContainerHigh,
  'surfaceContainerHighest': scheme.surfaceContainerHighest,
  'outline': scheme.outline,
  'outlineVariant': scheme.outlineVariant,
  'inverseSurface': scheme.inverseSurface,
  'onInverseSurface': scheme.onInverseSurface,
  'inversePrimary': scheme.inversePrimary,
  'scrim': scheme.scrim,
};

/// Maps Material 3 [TextTheme] roles to semantic token names resolved by the
/// `style` prop of `text` in `materialComponents` (`displayLarge` through
/// `labelSmall`).
///
/// Styles provided via `TramaTheme` take precedence over this map.
Map<String, TextStyle> materialTextStyles(TextTheme theme) =>
    <String, TextStyle>{
      if (theme.displayLarge case final s?) 'displayLarge': s,
      if (theme.displayMedium case final s?) 'displayMedium': s,
      if (theme.displaySmall case final s?) 'displaySmall': s,
      if (theme.headlineLarge case final s?) 'headlineLarge': s,
      if (theme.headlineMedium case final s?) 'headlineMedium': s,
      if (theme.headlineSmall case final s?) 'headlineSmall': s,
      if (theme.titleLarge case final s?) 'titleLarge': s,
      if (theme.titleMedium case final s?) 'titleMedium': s,
      if (theme.titleSmall case final s?) 'titleSmall': s,
      if (theme.bodyLarge case final s?) 'bodyLarge': s,
      if (theme.bodyMedium case final s?) 'bodyMedium': s,
      if (theme.bodySmall case final s?) 'bodySmall': s,
      if (theme.labelLarge case final s?) 'labelLarge': s,
      if (theme.labelMedium case final s?) 'labelMedium': s,
      if (theme.labelSmall case final s?) 'labelSmall': s,
    };

Map<String, Color> _colors(BuildContext context) =>
    materialColorTokens(Theme.of(context).colorScheme);

Map<String, TextStyle> _styles(BuildContext context) =>
    materialTextStyles(Theme.of(context).textTheme);

/// Reads a `ButtonStyle` written as a map of its fields; each field is a
/// value or a map by widget state (`default`, `pressed`, `hovered`,
/// `focused`, `disabled`, `selected`, `error`).
ButtonStyle? buttonStyleOf(TramaValues values, Object? json) {
  if (json is! Map) return null;
  WidgetStateProperty<T?>? states<T>(String name, T? Function(Object?) read) =>
      _statesOf(json[name], read);

  double? number(Object? value) => value is num ? value.toDouble() : null;
  return ButtonStyle(
    textStyle: states('textStyle', values.textStyle),
    backgroundColor: states('backgroundColor', values.color),
    foregroundColor: states('foregroundColor', values.color),
    overlayColor: states('overlayColor', values.color),
    shadowColor: states('shadowColor', values.color),
    surfaceTintColor: states('surfaceTintColor', values.color),
    iconColor: states('iconColor', values.color),
    elevation: states('elevation', number),
    padding: states('padding', TramaStyle.insets),
    minimumSize: states('minimumSize', TramaStyle.size),
    fixedSize: states('fixedSize', TramaStyle.size),
    maximumSize: states('maximumSize', TramaStyle.size),
    iconSize: states('iconSize', number),
    side: states('side', values.borderSide),
    shape: states('shape', values.shape),
    tapTargetSize: TramaStyle.enumValue(
      MaterialTapTargetSize.values,
      json['tapTargetSize'],
    ),
    animationDuration: TramaStyle.duration(json['animationDuration']),
    enableFeedback: json['enableFeedback'] is bool
        ? json['enableFeedback'] as bool
        : null,
    alignment: TramaStyle.alignment(json['alignment']),
    iconAlignment: TramaStyle.enumValue(
      IconAlignment.values,
      json['iconAlignment'],
    ),
  );
}

/// The `InputDecoration` of the map [json], with the widget fields from
/// [slot].
InputDecoration _decorationOf(
  Map<String, Object?> json,
  TramaValues values,
  Widget? Function(String name) slot,
) {
  String? text(String name) =>
      json[name] is String ? json[name] as String : null;
  int? integer(String name) =>
      json[name] is num ? (json[name] as num).round() : null;
  bool? flag(String name) => json[name] is bool ? json[name] as bool : null;
  InputBorder? border(String name) {
    final raw = json[name];
    if (raw is! Map) return null;
    final side = values.borderSide(raw['borderSide']) ?? const BorderSide();
    final radius = TramaStyle.borderRadius(raw['borderRadius']);
    return switch (raw['type']) {
      'none' => InputBorder.none,
      'underline' => UnderlineInputBorder(
        borderSide: side,
        borderRadius: radius is BorderRadius
            ? radius
            : const BorderRadius.only(
                topLeft: Radius.circular(4),
                topRight: Radius.circular(4),
              ),
      ),
      _ => OutlineInputBorder(
        borderSide: side,
        borderRadius: radius is BorderRadius
            ? radius
            : const BorderRadius.all(Radius.circular(4)),
        gapPadding: raw['gapPadding'] is num
            ? (raw['gapPadding'] as num).toDouble()
            : 4,
      ),
    };
  }

  return InputDecoration(
    icon: slot('icon'),
    label: slot('label'),
    labelText: text('labelText'),
    labelStyle: values.textStyle(json['labelStyle']),
    floatingLabelStyle: values.textStyle(json['floatingLabelStyle']),
    helper: slot('helper'),
    helperText: text('helperText'),
    helperStyle: values.textStyle(json['helperStyle']),
    helperMaxLines: integer('helperMaxLines'),
    hintText: text('hintText'),
    hintStyle: values.textStyle(json['hintStyle']),
    hintMaxLines: integer('hintMaxLines'),
    error: slot('error'),
    errorText: text('errorText'),
    errorStyle: values.textStyle(json['errorStyle']),
    errorMaxLines: integer('errorMaxLines'),
    floatingLabelBehavior: TramaStyle.enumValue(
      FloatingLabelBehavior.values,
      json['floatingLabelBehavior'],
    ),
    isCollapsed: flag('isCollapsed'),
    isDense: flag('isDense'),
    contentPadding: TramaStyle.insets(json['contentPadding']),
    prefix: slot('prefix'),
    prefixIcon: slot('prefixIcon'),
    prefixText: text('prefixText'),
    prefixStyle: values.textStyle(json['prefixStyle']),
    prefixIconColor: values.color(json['prefixIconColor']),
    suffix: slot('suffix'),
    suffixIcon: slot('suffixIcon'),
    suffixText: text('suffixText'),
    suffixStyle: values.textStyle(json['suffixStyle']),
    suffixIconColor: values.color(json['suffixIconColor']),
    counter: slot('counter'),
    counterText: text('counterText'),
    counterStyle: values.textStyle(json['counterStyle']),
    filled: flag('filled'),
    fillColor: values.color(json['fillColor']),
    focusColor: values.color(json['focusColor']),
    hoverColor: values.color(json['hoverColor']),
    iconColor: values.color(json['iconColor']),
    border: border('border'),
    enabledBorder: border('enabledBorder'),
    focusedBorder: border('focusedBorder'),
    errorBorder: border('errorBorder'),
    focusedErrorBorder: border('focusedErrorBorder'),
    disabledBorder: border('disabledBorder'),
    enabled: flag('enabled') ?? true,
    semanticCounterText: text('semanticCounterText'),
    alignLabelWithHint: flag('alignLabelWithHint'),
    constraints: TramaStyle.constraints(json['constraints']),
  );
}

/// A `WidgetStateProperty` written as one value for every state, or as a
/// map by state (`default`, `pressed`, `hovered`, `focused`, `disabled`,
/// `selected`, `error`), each value read with [read].
WidgetStateProperty<T?>? _statesOf<T>(Object? raw, T? Function(Object?) read) {
  if (raw == null) return null;
  if (!StatesType.isStateMap(raw)) {
    final value = read(raw);
    return value == null ? null : WidgetStatePropertyAll<T?>(value);
  }
  final map = raw as Map;
  final fallback = read(map['default']);
  return WidgetStateProperty.resolveWith((current) {
    for (final (state, name) in const [
      (WidgetState.disabled, 'disabled'),
      (WidgetState.error, 'error'),
      (WidgetState.pressed, 'pressed'),
      (WidgetState.hovered, 'hovered'),
      (WidgetState.focused, 'focused'),
      (WidgetState.selected, 'selected'),
    ]) {
      if (current.contains(state) && map.containsKey(name)) {
        return read(map[name]);
      }
    }
    return fallback;
  });
}

/// The values of [context] with the Material theme as the fallback of the
/// tokens, for the builders of `src/components/`. Not exported.
TramaValues materialValuesOf(BuildContext context) => TramaValues(
  context,
  colors: _colors(context),
  textStyles: _styles(context),
);

/// The `InputDecoration` of the map [json], with the widget fields from
/// [slot], for the builders of `src/components/`. Not exported.
InputDecoration decorationFromJson(
  Map<String, Object?> json,
  TramaValues values,
  Widget? Function(String name) slot,
) => _decorationOf(json, values, slot);

// The height of a tab with only a text or an icon, and with both, as the
// `Tab` of Material.
const double _tabHeight = 46;
const double _textAndIconTabHeight = 72;

/// The height the node of [config] asks for in a `PreferredSize` slot
/// (`appBar`, `tabBar`...), or [fallback]: an `appBar` its `toolbarHeight`
/// plus its `bottom`, a `tabBar` the height of its tallest `tab` plus the
/// indicator. Not exported.
double preferredHeightOf(TramaConfig config, double fallback) {
  switch (config.type) {
    case 'appBar':
      final bottom = config.configs('bottom');
      return (config.number('toolbarHeight') ?? kToolbarHeight) +
          (bottom.isEmpty
              ? 0
              : preferredHeightOf(bottom.first, kTextTabBarHeight));
    case 'tabBar':
      var tallest = _tabHeight;
      for (final tab in config.configs('tabs')) {
        if (tab.type != 'tab') continue;
        final labelled = tab.has('text') || tab.children.isNotEmpty;
        final height =
            tab.number('height') ??
            (labelled && tab.configs('icon').isNotEmpty
                ? _textAndIconTabHeight
                : _tabHeight);
        if (height > tallest) tallest = height;
      }
      return tallest + (config.number('indicatorWeight') ?? 2);
    default:
      return fallback;
  }
}

/// The feed placeholder of `materialComponents`: a
/// `CircularProgressIndicator` while a page is on its way, the message and
/// a `TextButton` that tries again when it fails.
Widget _feedPlaceholder(BuildContext context, FeedPlaceholder placeholder) {
  if (!placeholder.failed) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: placeholder.footer
            ? const SizedBox.square(
                dimension: 24,
                child: CircularProgressIndicator(strokeWidth: 3),
              )
            : const CircularProgressIndicator(),
      ),
    );
  }
  return Padding(
    padding: const EdgeInsets.all(16),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        Text(
          placeholder.message ?? 'Something went wrong',
          textAlign: TextAlign.center,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
        TextButton(
          onPressed: placeholder.retry,
          child: const Text('Try again'),
        ),
      ],
    ),
  );
}
