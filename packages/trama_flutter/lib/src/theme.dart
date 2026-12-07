import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Provides semantic design-system color and typography tokens to trama
/// component builders below it in the widget tree.
///
/// Screens reference color tokens with `@<name>` (such as `@primary` or
/// `@brand.accent` via `Color.token(...)` in the DSL) and text style tokens
/// with `style` (such as `headlineMedium` via `TextStyle.token(...)`).
///
/// Builders resolve them through `TramaStyle.colorOf` and
/// `TramaStyle.textStyleOf`. When using `trama_components`, tokens defined in
/// [TramaTheme] take precedence over Material 3 `ColorScheme` and `TextTheme`
/// roles, so a design system can override or extend standard Material roles.
///
/// ```dart
/// TramaTheme(
///   colors: const {
///     'brand.accent': Color(0xFF00897B),
///     'primary': Color(0xFF1565C0),
///   },
///   textStyles: const {
///     'hero': TextStyle(fontSize: 32, fontWeight: FontWeight.w700),
///   },
///   child: const TramaScreen('shop/home'),
/// )
/// ```
class TramaTheme extends InheritedWidget {
  /// Exposes [colors] and [textStyles] tokens to [child].
  const TramaTheme({
    super.key,
    this.colors = const {},
    this.textStyles = const {},
    required super.child,
  });

  /// Semantic color tokens keyed by name without the leading `@` (for example
  /// `'primary'` or `'brand.accent'`).
  final Map<String, Color> colors;

  /// Semantic text styles keyed by name (for example `'headlineMedium'` or
  /// `'hero'`).
  final Map<String, TextStyle> textStyles;

  /// Looks up the color token [name] (accepting an optional leading `@`).
  Color? color(String name) =>
      colors[name.startsWith('@') ? name.substring(1) : name];

  /// Looks up the typography token [name] (accepting an optional leading `@`).
  TextStyle? textStyle(String name) =>
      textStyles[name.startsWith('@') ? name.substring(1) : name];

  /// The nearest [TramaTheme], or `null` if none is above [context].
  static TramaTheme? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TramaTheme>();

  /// The nearest [TramaTheme]; throws a [FlutterError] if none is above
  /// [context].
  static TramaTheme of(BuildContext context) {
    final theme = maybeOf(context);
    if (theme == null) {
      throw FlutterError(
        'No TramaTheme found above this widget. Wrap the subtree in '
        'TramaTheme(colors: ..., textStyles: ..., child: ...).',
      );
    }
    return theme;
  }

  @override
  bool updateShouldNotify(TramaTheme oldWidget) =>
      !mapEquals(oldWidget.colors, colors) ||
      !mapEquals(oldWidget.textStyles, textStyles);
}
