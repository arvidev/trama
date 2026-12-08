part of 'author.dart';

// The value classes of the DSL for the styles and configuration objects of
// Flutter that the components take (shapes, constraints, themes, button
// styles, grid delegates...), and [ByState], the value of a prop by widget
// state. Each one writes the JSON the builders of `trama_flutter` and
// `trama_components` read (`TramaStyle` and `TramaValues`).

/// The states of a widget that a [ByState] value names, with the names of
/// Flutter's `WidgetState`: the states the builders resolve.
enum WidgetState {
  /// The pointer is over the widget.
  hovered,

  /// The widget has the keyboard focus.
  focused,

  /// The widget is being pressed.
  pressed,

  /// The widget is selected (a checked checkbox, a selected chip).
  selected,

  /// The widget does not take input.
  disabled,

  /// The widget is in an error state (a field with an error).
  error,
}

/// A value by widget state, as Flutter's `WidgetStateProperty`: [orElse]
/// in every state not listed, and the value of the first listed state the
/// widget is in (`disabled`, then `error`, `pressed`, `hovered`, `focused`
/// and `selected`).
///
/// It is a [Value] of `T`, so a variable prop typed `Value<Color>` takes a
/// `Color`, a `Ref<Color>` or a value by state with the same API:
///
/// ```dart
/// Checkbox(
///   value: accepted,
///   fillColor: .byState({.selected: Color(0xFF2E7D32)}, orElse: Color(0xFF9E9E9E)),
/// )
/// ```
///
/// A configuration prop that Flutter takes as a `WidgetStateProperty`
/// (`trackOutlineWidth`, `thumbIcon`, the fields of a [ButtonStyle]) is
/// typed `ByState<T>?`: [ByState.all] is one value for every state, as
/// Flutter's `WidgetStatePropertyAll`.
///
/// ```dart
/// Switch(value: on, trackOutlineWidth: const .all(2))
/// ButtonStyle(
///   backgroundColor: ByState({.pressed: Color(0xFF1B5E20)}, orElse: Color(0xFF2E7D32)),
/// )
/// ```
///
/// It is written as the map by state of the protocol, `{"default": orElse,
/// "selected": ...}`, and [ByState.all] as the value itself.
final class ByState<T extends Object?> extends _Wire<T> {
  /// The value of each state of [states], and [orElse] in the others.
  const ByState(Map<WidgetState, T> this._states, {T? orElse})
    : _orElse = orElse,
      _all = null,
      _single = false,
      _dynamic = null;

  /// The same [value] in every state.
  const ByState.all(T value)
    : _states = null,
      _orElse = null,
      _all = value,
      _single = true,
      _dynamic = null;

  /// A computed value; the expression must result in a value or in a map
  /// by state. For the readers of a decoded node.
  const ByState._of(Expr<Object?> this._dynamic)
    : _states = null,
      _orElse = null,
      _all = null,
      _single = false;

  final Map<WidgetState, T>? _states;
  final T? _orElse;
  final T? _all;
  final bool _single;

  @override
  final Expr<Object?>? _dynamic;

  @override
  Object? get _constant {
    if (_single) return _all;
    final states = _states ?? const {};
    if (states.isEmpty && _orElse == null) {
      _fail('a ByState needs a state or an orElse');
    }
    return <String, Object?>{
      'default': ?_orElse,
      for (final MapEntry(:key, :value) in states.entries) key.name: value,
    };
  }

  @override
  String toString() => _single
      ? 'ByState.all($_all)'
      : 'ByState(${_states ?? _dynamic}, orElse: $_orElse)';
}

/// A size, written as `[width, height]`.
final class Size extends _Wire<Size> {
  /// A size of [width] by [height].
  const Size(double this.width, double this.height) : _dynamic = null;

  /// A size of [dimension] by [dimension].
  const Size.square(double dimension)
    : width = dimension,
      height = dimension,
      _dynamic = null;

  /// The expression must result in `[width, height]`.
  const Size._of(Expr<Object?> this._dynamic) : width = null, height = null;

  /// The value of [value], computed on the device: binds the prop to the
  /// state, `env` or a parameter.
  const Size.of(Expr<Size> value) : this._of(value);

  /// The width; `null` for [Size.of].
  final double? width;

  /// The height; `null` for [Size.of].
  final double? height;

  @override
  final Expr<Object?>? _dynamic;

  @override
  Object? get _constant => [width, height];
}

/// An offset, written as `[dx, dy]`.
final class Offset extends _Wire<Offset> {
  /// An offset of [dx] and [dy].
  const Offset(double this.dx, double this.dy) : _dynamic = null;

  /// The expression must result in `[dx, dy]`.
  const Offset._of(Expr<Object?> this._dynamic) : dx = null, dy = null;

  /// The value of [value], computed on the device: binds the prop to the
  /// state, `env` or a parameter.
  const Offset.of(Expr<Offset> value) : this._of(value);

  /// No offset.
  static const zero = Offset(0, 0);

  /// The horizontal offset; `null` for [Offset.of].
  final double? dx;

  /// The vertical offset; `null` for [Offset.of].
  final double? dy;

  @override
  final Expr<Object?>? _dynamic;

  @override
  Object? get _constant => [dx, dy];
}

/// The shadow of a text or an icon (Flutter's `Shadow`).
final class Shadow extends _Wire<Shadow> {
  /// A shadow of [color], moved by [offset] and blurred by [blurRadius].
  const Shadow({this.color, this.offset, this.blurRadius}) : _value = null;

  /// The expression must result in the map of the shadow.
  const Shadow._of(Expr<Object?> this._value)
    : color = null,
      offset = null,
      blurRadius = null;

  /// The value of [value], computed on the device: binds the prop to the
  /// state, `env` or a parameter.
  const Shadow.of(Expr<Shadow> value) : this._of(value);

  /// The color of the shadow.
  final Color? color;

  /// How far the shadow moves.
  final Offset? offset;

  /// How blurred the shadow is.
  final double? blurRadius;

  final Expr<Object?>? _value;

  @override
  Expr<Object?>? get _dynamic => _value;

  @override
  Object? get _constant => {
    'color': ?color,
    'offset': ?offset,
    'blurRadius': ?blurRadius,
  };
}

/// The shape of a box with a border (Flutter's `ShapeBorder` and
/// `OutlinedBorder`): a [RoundedRectangleBorder], [StadiumBorder],
/// [CircleBorder], [ContinuousRectangleBorder] or [BeveledRectangleBorder],
/// written as a map with `type`, `side` and `borderRadius`.
///
/// ```dart
/// Card(shape: RoundedRectangleBorder(borderRadius: .circular(12)), child: ...)
/// ```
sealed class ShapeBorder extends _Wire<ShapeBorder> {
  const ShapeBorder._();

  /// The value of [value], computed on the device: binds the prop to the
  /// state, `env` or a parameter.
  const factory ShapeBorder.of(Expr<ShapeBorder> value) = _ShapeBorderOf;
}

final class _ShapeBorderOf extends ShapeBorder {
  const _ShapeBorderOf(this._dynamic) : super._();

  @override
  final Expr<Object?>? _dynamic;

  @override
  Object? get _constant => null;
}

/// The fields every shape writes: its [type], [side] and [borderRadius].
abstract final class _Shape extends ShapeBorder {
  const _Shape(this.side, this.borderRadius) : super._();

  /// The name of the shape in the JSON.
  String get _type;

  /// The line around the shape.
  final BorderSide? side;

  /// The radius of the corners, for the shapes that have them.
  final BorderRadius? borderRadius;

  @override
  Expr<Object?>? get _dynamic => null;

  @override
  Object? get _constant => {
    'type': _type,
    'side': ?side,
    'borderRadius': ?borderRadius,
  };
}

/// A rectangle with rounded corners (`roundedRectangle`).
final class RoundedRectangleBorder extends _Shape {
  /// A rectangle with the corners of [borderRadius] and the line [side].
  const RoundedRectangleBorder({BorderSide? side, BorderRadius? borderRadius})
    : super(side, borderRadius);

  @override
  String get _type => 'roundedRectangle';
}

/// A box with semicircles at the ends (`stadium`).
final class StadiumBorder extends _Shape {
  /// A stadium with the line [side].
  const StadiumBorder({BorderSide? side}) : super(side, null);

  @override
  String get _type => 'stadium';
}

/// A circle (`circle`).
final class CircleBorder extends _Shape {
  /// A circle with the line [side].
  const CircleBorder({BorderSide? side}) : super(side, null);

  @override
  String get _type => 'circle';
}

/// A rectangle with smooth continuous corners (`continuousRectangle`).
final class ContinuousRectangleBorder extends _Shape {
  /// A rectangle with the corners of [borderRadius] and the line [side].
  const ContinuousRectangleBorder({
    BorderSide? side,
    BorderRadius? borderRadius,
  }) : super(side, borderRadius);

  @override
  String get _type => 'continuousRectangle';
}

/// A rectangle with cut corners (`beveledRectangle`).
final class BeveledRectangleBorder extends _Shape {
  /// A rectangle with the corners of [borderRadius] cut and the line [side].
  const BeveledRectangleBorder({BorderSide? side, BorderRadius? borderRadius})
    : super(side, borderRadius);

  @override
  String get _type => 'beveledRectangle';
}

/// The constraints of a box (Flutter's `BoxConstraints`), written as a map
/// of `minWidth`, `maxWidth`, `minHeight` and `maxHeight`. A side not given
/// is unconstrained: `0` for the minimum, infinite for the maximum.
///
/// ```dart
/// ConstrainedBox(constraints: const BoxConstraints(maxWidth: 480), child: ...)
/// ```
final class BoxConstraints extends _Wire<BoxConstraints> {
  /// The given bounds; the others are unconstrained.
  const BoxConstraints({
    this.minWidth,
    this.maxWidth,
    this.minHeight,
    this.maxHeight,
  }) : _value = null;

  /// Exactly [width] and [height], when given.
  const BoxConstraints.tightFor({double? width, double? height})
    : minWidth = width,
      maxWidth = width,
      minHeight = height,
      maxHeight = height,
      _value = null;

  /// Exactly [size].
  BoxConstraints.tight(Size size)
    : minWidth = size.width,
      maxWidth = size.width,
      minHeight = size.height,
      maxHeight = size.height,
      _value = null;

  /// At most [size], from zero.
  BoxConstraints.loose(Size size)
    : minWidth = null,
      maxWidth = size.width,
      minHeight = null,
      maxHeight = size.height,
      _value = null;

  /// The expression must result in the map of the constraints.
  const BoxConstraints._of(Expr<Object?> this._value)
    : minWidth = null,
      maxWidth = null,
      minHeight = null,
      maxHeight = null;

  /// The value of [value], computed on the device: binds the prop to the
  /// state, `env` or a parameter.
  const BoxConstraints.of(Expr<BoxConstraints> value) : this._of(value);

  /// The minimum width.
  final double? minWidth;

  /// The maximum width.
  final double? maxWidth;

  /// The minimum height.
  final double? minHeight;

  /// The maximum height.
  final double? maxHeight;

  final Expr<Object?>? _value;

  @override
  Expr<Object?>? get _dynamic => _value;

  @override
  Object? get _constant => {
    'minWidth': ?minWidth,
    'maxWidth': ?maxWidth,
    'minHeight': ?minHeight,
    'maxHeight': ?maxHeight,
  };
}

/// The look of the icons below a widget (Flutter's `IconThemeData`),
/// written as a map of its fields.
final class IconThemeData extends _Wire<IconThemeData> {
  /// Creates the theme; every field is optional.
  const IconThemeData({
    this.color,
    this.size,
    this.fill,
    this.weight,
    this.grade,
    this.opticalSize,
    this.opacity,
    this.shadows,
    this.applyTextScaling,
  }) : _value = null;

  /// The expression must result in the map of the theme.
  const IconThemeData._of(Expr<Object?> this._value)
    : color = null,
      size = null,
      fill = null,
      weight = null,
      grade = null,
      opticalSize = null,
      opacity = null,
      shadows = null,
      applyTextScaling = null;

  /// The value of [value], computed on the device: binds the prop to the
  /// state, `env` or a parameter.
  const IconThemeData.of(Expr<IconThemeData> value) : this._of(value);

  /// The color of the icons.
  final Color? color;

  /// The size of the icons.
  final double? size;

  /// The fill of the variable icon fonts, from 0 to 1.
  final double? fill;

  /// The stroke weight of the variable icon fonts.
  final double? weight;

  /// The grade of the variable icon fonts.
  final double? grade;

  /// The optical size of the variable icon fonts.
  final double? opticalSize;

  /// The opacity of the icons.
  final double? opacity;

  /// The shadows of the icons.
  final List<Shadow>? shadows;

  /// Whether the icons follow the text scale.
  final bool? applyTextScaling;

  final Expr<Object?>? _value;

  @override
  Expr<Object?>? get _dynamic => _value;

  @override
  Object? get _constant => {
    'color': ?color,
    'size': ?size,
    'fill': ?fill,
    'weight': ?weight,
    'grade': ?grade,
    'opticalSize': ?opticalSize,
    'opacity': ?opacity,
    'shadows': ?shadows,
    'applyTextScaling': ?applyTextScaling,
  };
}

/// The durations and curves of an animation of Flutter (`AnimationStyle`),
/// such as the `popUpAnimationStyle` of a menu; [noAnimation] turns the
/// animation off.
final class AnimationStyle extends _Wire<AnimationStyle> {
  /// Creates the style; a field not given keeps the default of the widget.
  const AnimationStyle({
    this.curve,
    this.duration,
    this.reverseCurve,
    this.reverseDuration,
  }) : _none = false,
       _value = null;

  const AnimationStyle._none()
    : curve = null,
      duration = null,
      reverseCurve = null,
      reverseDuration = null,
      _none = true,
      _value = null;

  /// The expression must result in `noAnimation` or the map of the style.
  const AnimationStyle._of(Expr<Object?> this._value)
    : curve = null,
      duration = null,
      reverseCurve = null,
      reverseDuration = null,
      _none = false;

  /// The value of [value], computed on the device: binds the prop to the
  /// state, `env` or a parameter.
  const AnimationStyle.of(Expr<AnimationStyle> value) : this._of(value);

  /// No animation; written as `noAnimation`.
  static const noAnimation = AnimationStyle._none();

  /// The curve of the forward animation.
  final Curve? curve;

  /// The duration of the forward animation.
  final Duration? duration;

  /// The curve of the reverse animation.
  final Curve? reverseCurve;

  /// The duration of the reverse animation.
  final Duration? reverseDuration;

  final bool _none;
  final Expr<Object?>? _value;

  @override
  Expr<Object?>? get _dynamic => _value;

  @override
  Object? get _constant => _none
      ? 'noAnimation'
      : {
          'duration': ?duration,
          'reverseDuration': ?reverseDuration,
          'curve': ?curve,
          'reverseCurve': ?reverseCurve,
        };
}

/// The animations of a chip (Flutter's `ChipAnimationStyle`), each an
/// [AnimationStyle].
final class ChipAnimationStyle extends _Wire<ChipAnimationStyle> {
  /// Creates the style; every field is optional.
  const ChipAnimationStyle({
    this.enableAnimation,
    this.selectAnimation,
    this.avatarDrawerAnimation,
    this.deleteDrawerAnimation,
  }) : _value = null;

  /// The expression must result in the map of the style.
  const ChipAnimationStyle._of(Expr<Object?> this._value)
    : enableAnimation = null,
      selectAnimation = null,
      avatarDrawerAnimation = null,
      deleteDrawerAnimation = null;

  /// The value of [value], computed on the device: binds the prop to the
  /// state, `env` or a parameter.
  const ChipAnimationStyle.of(Expr<ChipAnimationStyle> value) : this._of(value);

  /// The animation when the chip is enabled or disabled.
  final AnimationStyle? enableAnimation;

  /// The animation when the chip is selected or unselected.
  final AnimationStyle? selectAnimation;

  /// The animation of the avatar drawer.
  final AnimationStyle? avatarDrawerAnimation;

  /// The animation of the delete icon drawer.
  final AnimationStyle? deleteDrawerAnimation;

  final Expr<Object?>? _value;

  @override
  Expr<Object?>? get _dynamic => _value;

  @override
  Object? get _constant => {
    'enableAnimation': ?enableAnimation,
    'selectAnimation': ?selectAnimation,
    'avatarDrawerAnimation': ?avatarDrawerAnimation,
    'deleteDrawerAnimation': ?deleteDrawerAnimation,
  };
}

/// Flutter's `TextLeadingDistribution`, written by value name.
enum TextLeadingDistribution {
  /// Written as `proportional`.
  proportional,

  /// Written as `even`.
  even,
}

/// The minimum height of the lines of a text (Flutter's `StrutStyle`),
/// written as a map of its fields.
final class StrutStyle extends _Wire<StrutStyle> {
  /// Creates the strut; every field is optional.
  const StrutStyle({
    this.fontFamily,
    this.fontFamilyFallback,
    this.fontSize,
    this.height,
    this.leadingDistribution,
    this.leading,
    this.fontWeight,
    this.fontStyle,
    this.forceStrutHeight,
    this.package,
  }) : _value = null;

  /// The expression must result in the map of the strut.
  const StrutStyle._of(Expr<Object?> this._value)
    : fontFamily = null,
      fontFamilyFallback = null,
      fontSize = null,
      height = null,
      leadingDistribution = null,
      leading = null,
      fontWeight = null,
      fontStyle = null,
      forceStrutHeight = null,
      package = null;

  /// The value of [value], computed on the device: binds the prop to the
  /// state, `env` or a parameter.
  const StrutStyle.of(Expr<StrutStyle> value) : this._of(value);

  /// The font family of the strut.
  final String? fontFamily;

  /// The font families tried after [fontFamily].
  final List<String>? fontFamilyFallback;

  /// The size of the font.
  final double? fontSize;

  /// The height of a line, as a multiple of [fontSize].
  final double? height;

  /// How the space of [height] is spread above and below the text.
  final TextLeadingDistribution? leadingDistribution;

  /// The extra space between lines, as a multiple of [fontSize].
  final double? leading;

  /// The weight of the font.
  final FontWeight? fontWeight;

  /// Whether the font is italic.
  final FontStyle? fontStyle;

  /// Whether every line has exactly the height of the strut.
  final bool? forceStrutHeight;

  /// The package the font comes from.
  final String? package;

  final Expr<Object?>? _value;

  @override
  Expr<Object?>? get _dynamic => _value;

  @override
  Object? get _constant => {
    'fontFamily': ?fontFamily,
    'fontFamilyFallback': ?fontFamilyFallback,
    'fontSize': ?fontSize,
    'height': ?height,
    'leadingDistribution': ?leadingDistribution,
    'leading': ?leading,
    'fontWeight': ?fontWeight,
    'fontStyle': ?fontStyle,
    'forceStrutHeight': ?forceStrutHeight,
    'package': ?package,
  };
}

/// Where the height of the lines of a text applies (Flutter's
/// `TextHeightBehavior`), written as a map of its fields.
final class TextHeightBehavior extends _Wire<TextHeightBehavior> {
  /// Creates the behavior; a field not given keeps the default of Flutter.
  const TextHeightBehavior({
    this.applyHeightToFirstAscent,
    this.applyHeightToLastDescent,
    this.leadingDistribution,
  }) : _value = null;

  /// The expression must result in the map of the behavior.
  const TextHeightBehavior._of(Expr<Object?> this._value)
    : applyHeightToFirstAscent = null,
      applyHeightToLastDescent = null,
      leadingDistribution = null;

  /// The value of [value], computed on the device: binds the prop to the
  /// state, `env` or a parameter.
  const TextHeightBehavior.of(Expr<TextHeightBehavior> value) : this._of(value);

  /// Whether the height applies above the first line.
  final bool? applyHeightToFirstAscent;

  /// Whether the height applies below the last line.
  final bool? applyHeightToLastDescent;

  /// How the space of the height is spread above and below the text.
  final TextLeadingDistribution? leadingDistribution;

  final Expr<Object?>? _value;

  @override
  Expr<Object?>? get _dynamic => _value;

  @override
  Object? get _constant => {
    'applyHeightToFirstAscent': ?applyHeightToFirstAscent,
    'applyHeightToLastDescent': ?applyHeightToLastDescent,
    'leadingDistribution': ?leadingDistribution,
  };
}

/// Flutter's `MaterialTapTargetSize`, written by value name.
enum MaterialTapTargetSize {
  /// Written as `padded`.
  padded,

  /// Written as `shrinkWrap`.
  shrinkWrap,
}

/// Flutter's `IconAlignment`, written by value name.
enum IconAlignment {
  /// Written as `start`.
  start,

  /// Written as `end`.
  end,
}

/// The constants of Flutter's `VisualDensity`, written by name.
enum VisualDensity {
  /// Written as `standard`.
  standard,

  /// Written as `comfortable`.
  comfortable,

  /// Written as `compact`.
  compact,

  /// Written as `adaptivePlatformDensity`.
  adaptivePlatformDensity,
}

/// The style of a button (Flutter's `ButtonStyle`), written as a map of its
/// fields. The fields Flutter takes as a `WidgetStateProperty` are a
/// [ByState]: [ByState.all] for one value in every state.
///
/// ```dart
/// FilledButton(
///   style: ButtonStyle(
///     backgroundColor: ByState({.pressed: Color(0xFF1B5E20)}, orElse: Color(0xFF2E7D32)),
///     padding: .all(.symmetric(horizontal: 24)),
///   ),
///   onPressed: ...,
///   child: const Text('Save'),
/// )
/// ```
final class ButtonStyle extends _Wire<ButtonStyle> {
  /// Creates the style; every field is optional.
  const ButtonStyle({
    this.textStyle,
    this.backgroundColor,
    this.foregroundColor,
    this.overlayColor,
    this.shadowColor,
    this.surfaceTintColor,
    this.iconColor,
    this.elevation,
    this.padding,
    this.minimumSize,
    this.fixedSize,
    this.maximumSize,
    this.iconSize,
    this.side,
    this.shape,
    this.tapTargetSize,
    this.animationDuration,
    this.enableFeedback,
    this.alignment,
    this.iconAlignment,
  }) : _value = null;

  /// The expression must result in the map of the style.
  const ButtonStyle._of(Expr<Object?> this._value)
    : textStyle = null,
      backgroundColor = null,
      foregroundColor = null,
      overlayColor = null,
      shadowColor = null,
      surfaceTintColor = null,
      iconColor = null,
      elevation = null,
      padding = null,
      minimumSize = null,
      fixedSize = null,
      maximumSize = null,
      iconSize = null,
      side = null,
      shape = null,
      tapTargetSize = null,
      animationDuration = null,
      enableFeedback = null,
      alignment = null,
      iconAlignment = null;

  /// The value of [value], computed on the device: binds the prop to the
  /// state, `env` or a parameter.
  const ButtonStyle.of(Expr<ButtonStyle> value) : this._of(value);

  /// The style of the text.
  final ByState<TextStyle>? textStyle;

  /// The color that fills the button.
  final ByState<Color>? backgroundColor;

  /// The color of the text and the icon.
  final ByState<Color>? foregroundColor;

  /// The color of the highlight when pressed, hovered or focused.
  final ByState<Color>? overlayColor;

  /// The color of the shadow.
  final ByState<Color>? shadowColor;

  /// The color of the surface tint overlay.
  final ByState<Color>? surfaceTintColor;

  /// The color of the icon.
  final ByState<Color>? iconColor;

  /// The elevation.
  final ByState<double>? elevation;

  /// The padding around the content.
  final ByState<EdgeInsets>? padding;

  /// The minimum size.
  final ByState<Size>? minimumSize;

  /// The exact size.
  final ByState<Size>? fixedSize;

  /// The maximum size.
  final ByState<Size>? maximumSize;

  /// The size of the icon.
  final ByState<double>? iconSize;

  /// The outline.
  final ByState<BorderSide>? side;

  /// The shape.
  final ByState<ShapeBorder>? shape;

  /// The minimum size of the tap target.
  final MaterialTapTargetSize? tapTargetSize;

  /// The duration of the changes of shape and elevation.
  final Duration? animationDuration;

  /// Whether the button gives acoustic and haptic feedback.
  final bool? enableFeedback;

  /// The alignment of the content.
  final Alignment? alignment;

  /// Where the icon goes, before or after the label.
  final IconAlignment? iconAlignment;

  final Expr<Object?>? _value;

  @override
  Expr<Object?>? get _dynamic => _value;

  @override
  Object? get _constant => {
    'textStyle': ?textStyle,
    'backgroundColor': ?backgroundColor,
    'foregroundColor': ?foregroundColor,
    'overlayColor': ?overlayColor,
    'shadowColor': ?shadowColor,
    'surfaceTintColor': ?surfaceTintColor,
    'iconColor': ?iconColor,
    'elevation': ?elevation,
    'padding': ?padding,
    'minimumSize': ?minimumSize,
    'fixedSize': ?fixedSize,
    'maximumSize': ?maximumSize,
    'iconSize': ?iconSize,
    'side': ?side,
    'shape': ?shape,
    'tapTargetSize': ?tapTargetSize,
    'animationDuration': ?animationDuration,
    'enableFeedback': ?enableFeedback,
    'alignment': ?alignment,
    'iconAlignment': ?iconAlignment,
  };
}

/// The style of a menu (Flutter's `MenuStyle`), written as a map of its
/// fields; the fields Flutter takes as a `WidgetStateProperty` are a
/// [ByState].
final class MenuStyle extends _Wire<MenuStyle> {
  /// Creates the style; every field is optional.
  const MenuStyle({
    this.backgroundColor,
    this.shadowColor,
    this.surfaceTintColor,
    this.elevation,
    this.padding,
    this.minimumSize,
    this.fixedSize,
    this.maximumSize,
    this.side,
    this.shape,
    this.visualDensity,
    this.alignment,
  }) : _value = null;

  /// The expression must result in the map of the style.
  const MenuStyle._of(Expr<Object?> this._value)
    : backgroundColor = null,
      shadowColor = null,
      surfaceTintColor = null,
      elevation = null,
      padding = null,
      minimumSize = null,
      fixedSize = null,
      maximumSize = null,
      side = null,
      shape = null,
      visualDensity = null,
      alignment = null;

  /// The value of [value], computed on the device: binds the prop to the
  /// state, `env` or a parameter.
  const MenuStyle.of(Expr<MenuStyle> value) : this._of(value);

  /// The color that fills the menu.
  final ByState<Color>? backgroundColor;

  /// The color of the shadow.
  final ByState<Color>? shadowColor;

  /// The color of the surface tint overlay.
  final ByState<Color>? surfaceTintColor;

  /// The elevation.
  final ByState<double>? elevation;

  /// The padding around the items.
  final ByState<EdgeInsets>? padding;

  /// The minimum size.
  final ByState<Size>? minimumSize;

  /// The exact size.
  final ByState<Size>? fixedSize;

  /// The maximum size.
  final ByState<Size>? maximumSize;

  /// The outline.
  final ByState<BorderSide>? side;

  /// The shape.
  final ByState<ShapeBorder>? shape;

  /// How compact the menu is.
  final VisualDensity? visualDensity;

  /// Where the menu opens, relative to its anchor.
  final Alignment? alignment;

  final Expr<Object?>? _value;

  @override
  Expr<Object?>? get _dynamic => _value;

  @override
  Object? get _constant => {
    'backgroundColor': ?backgroundColor,
    'shadowColor': ?shadowColor,
    'surfaceTintColor': ?surfaceTintColor,
    'elevation': ?elevation,
    'padding': ?padding,
    'minimumSize': ?minimumSize,
    'fixedSize': ?fixedSize,
    'maximumSize': ?maximumSize,
    'side': ?side,
    'shape': ?shape,
    'visualDensity': ?visualDensity,
    'alignment': ?alignment,
  };
}

/// The border of a text field (Flutter's `InputBorder`): an
/// [OutlineInputBorder], an [UnderlineInputBorder] or [InputBorder.none],
/// written as a map with `type`.
sealed class InputBorder extends _Wire<InputBorder> {
  const InputBorder._();

  /// No border; written as `{"type": "none"}`.
  static const InputBorder none = _NoInputBorder();

  @override
  Expr<Object?>? get _dynamic => null;
}

final class _NoInputBorder extends InputBorder {
  const _NoInputBorder() : super._();

  @override
  Object? get _constant => const {'type': 'none'};
}

/// A border around the whole field (`outline`).
final class OutlineInputBorder extends InputBorder {
  /// A border of [borderSide] with the corners of [borderRadius] and a gap
  /// of [gapPadding] around the floating label.
  const OutlineInputBorder({
    this.borderSide,
    this.borderRadius,
    this.gapPadding,
  }) : super._();

  /// The line of the border.
  final BorderSide? borderSide;

  /// The radius of the corners.
  final BorderRadius? borderRadius;

  /// The space around the floating label.
  final double? gapPadding;

  @override
  Object? get _constant => {
    'type': 'outline',
    'borderRadius': ?borderRadius,
    'borderSide': ?borderSide,
    'gapPadding': ?gapPadding,
  };
}

/// A line below the field (`underline`).
final class UnderlineInputBorder extends InputBorder {
  /// A line of [borderSide] with the corners of [borderRadius].
  const UnderlineInputBorder({this.borderSide, this.borderRadius}) : super._();

  /// The line.
  final BorderSide? borderSide;

  /// The radius of the top corners.
  final BorderRadius? borderRadius;

  @override
  Object? get _constant => {
    'type': 'underline',
    'borderRadius': ?borderRadius,
    'borderSide': ?borderSide,
  };
}

/// Flutter's `FloatingLabelBehavior`, written by value name.
enum FloatingLabelBehavior {
  /// Written as `never`.
  never,

  /// Written as `auto`.
  auto,

  /// Written as `always`.
  always,
}

/// The default decoration of the text fields of a widget (Flutter's
/// `InputDecorationTheme`), such as the `inputDecorationTheme` of a
/// `DropdownMenu`: the style fields of an `InputDecoration`.
final class InputDecorationTheme extends _Wire<InputDecorationTheme> {
  /// Creates the theme; every field is optional.
  const InputDecorationTheme({
    this.labelStyle,
    this.floatingLabelStyle,
    this.helperStyle,
    this.helperMaxLines,
    this.hintStyle,
    this.hintMaxLines,
    this.errorStyle,
    this.errorMaxLines,
    this.floatingLabelBehavior,
    this.isCollapsed,
    this.isDense,
    this.contentPadding,
    this.prefixStyle,
    this.prefixIconColor,
    this.suffixStyle,
    this.suffixIconColor,
    this.counterStyle,
    this.filled,
    this.fillColor,
    this.focusColor,
    this.hoverColor,
    this.iconColor,
    this.border,
    this.enabledBorder,
    this.focusedBorder,
    this.errorBorder,
    this.focusedErrorBorder,
    this.disabledBorder,
    this.alignLabelWithHint,
    this.constraints,
  }) : _value = null;

  /// The expression must result in the map of the theme.
  const InputDecorationTheme._of(Expr<Object?> this._value)
    : labelStyle = null,
      floatingLabelStyle = null,
      helperStyle = null,
      helperMaxLines = null,
      hintStyle = null,
      hintMaxLines = null,
      errorStyle = null,
      errorMaxLines = null,
      floatingLabelBehavior = null,
      isCollapsed = null,
      isDense = null,
      contentPadding = null,
      prefixStyle = null,
      prefixIconColor = null,
      suffixStyle = null,
      suffixIconColor = null,
      counterStyle = null,
      filled = null,
      fillColor = null,
      focusColor = null,
      hoverColor = null,
      iconColor = null,
      border = null,
      enabledBorder = null,
      focusedBorder = null,
      errorBorder = null,
      focusedErrorBorder = null,
      disabledBorder = null,
      alignLabelWithHint = null,
      constraints = null;

  /// The value of [value], computed on the device: binds the prop to the
  /// state, `env` or a parameter.
  const InputDecorationTheme.of(Expr<InputDecorationTheme> value)
    : this._of(value);

  /// The style of the label.
  final TextStyle? labelStyle;

  /// The style of the label when it floats above the field.
  final TextStyle? floatingLabelStyle;

  /// The style of the help text.
  final TextStyle? helperStyle;

  /// The most lines of the help text.
  final int? helperMaxLines;

  /// The style of the hint.
  final TextStyle? hintStyle;

  /// The most lines of the hint.
  final int? hintMaxLines;

  /// The style of the error.
  final TextStyle? errorStyle;

  /// The most lines of the error.
  final int? errorMaxLines;

  /// When the label floats above the field.
  final FloatingLabelBehavior? floatingLabelBehavior;

  /// Whether the decoration takes no space of its own.
  final bool? isCollapsed;

  /// Whether the field is compact.
  final bool? isDense;

  /// The padding around the input.
  final EdgeInsets? contentPadding;

  /// The style of the prefix text.
  final TextStyle? prefixStyle;

  /// The color of the prefix icon.
  final Color? prefixIconColor;

  /// The style of the suffix text.
  final TextStyle? suffixStyle;

  /// The color of the suffix icon.
  final Color? suffixIconColor;

  /// The style of the counter.
  final TextStyle? counterStyle;

  /// Whether the field is filled with [fillColor].
  final bool? filled;

  /// The color that fills the field.
  final Color? fillColor;

  /// The color of the field when focused.
  final Color? focusColor;

  /// The color of the field when hovered.
  final Color? hoverColor;

  /// The color of the icon.
  final Color? iconColor;

  /// The border in every state not given below.
  final InputBorder? border;

  /// The border of an enabled field.
  final InputBorder? enabledBorder;

  /// The border of a focused field.
  final InputBorder? focusedBorder;

  /// The border of a field with an error.
  final InputBorder? errorBorder;

  /// The border of a focused field with an error.
  final InputBorder? focusedErrorBorder;

  /// The border of a disabled field.
  final InputBorder? disabledBorder;

  /// Whether the label aligns with the hint of a multiline field.
  final bool? alignLabelWithHint;

  /// The constraints of the field.
  final BoxConstraints? constraints;

  final Expr<Object?>? _value;

  @override
  Expr<Object?>? get _dynamic => _value;

  @override
  Object? get _constant => {
    'labelStyle': ?labelStyle,
    'floatingLabelStyle': ?floatingLabelStyle,
    'helperStyle': ?helperStyle,
    'helperMaxLines': ?helperMaxLines,
    'hintStyle': ?hintStyle,
    'hintMaxLines': ?hintMaxLines,
    'errorStyle': ?errorStyle,
    'errorMaxLines': ?errorMaxLines,
    'floatingLabelBehavior': ?floatingLabelBehavior,
    'isCollapsed': ?isCollapsed,
    'isDense': ?isDense,
    'contentPadding': ?contentPadding,
    'prefixStyle': ?prefixStyle,
    'prefixIconColor': ?prefixIconColor,
    'suffixStyle': ?suffixStyle,
    'suffixIconColor': ?suffixIconColor,
    'counterStyle': ?counterStyle,
    'filled': ?filled,
    'fillColor': ?fillColor,
    'focusColor': ?focusColor,
    'hoverColor': ?hoverColor,
    'iconColor': ?iconColor,
    'border': ?border,
    'enabledBorder': ?enabledBorder,
    'focusedBorder': ?focusedBorder,
    'errorBorder': ?errorBorder,
    'focusedErrorBorder': ?focusedErrorBorder,
    'disabledBorder': ?disabledBorder,
    'alignLabelWithHint': ?alignLabelWithHint,
    'constraints': ?constraints,
  };
}

/// How a grid places its children (Flutter's `SliverGridDelegate`): a
/// [SliverGridDelegateWithFixedCrossAxisCount] or a
/// [SliverGridDelegateWithMaxCrossAxisExtent].
///
/// ```dart
/// GridView(
///   gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2),
///   children: [...],
/// )
/// ```
sealed class SliverGridDelegate extends _Wire<SliverGridDelegate> {
  const SliverGridDelegate._(
    this.mainAxisSpacing,
    this.crossAxisSpacing,
    this.childAspectRatio,
    this.mainAxisExtent,
  );

  /// The value of [value], computed on the device: binds the prop to the
  /// state, `env` or a parameter.
  const factory SliverGridDelegate.of(Expr<SliverGridDelegate> value) =
      _SliverGridDelegateOf;

  /// The space between the children along the main axis.
  final double? mainAxisSpacing;

  /// The space between the children along the cross axis.
  final double? crossAxisSpacing;

  /// The ratio of the cross axis extent to the main axis extent of a child.
  final double? childAspectRatio;

  /// The extent of each child along the main axis, instead of
  /// [childAspectRatio].
  final double? mainAxisExtent;

  Map<String, Object?> get _layout => {
    'mainAxisSpacing': ?mainAxisSpacing,
    'crossAxisSpacing': ?crossAxisSpacing,
    'childAspectRatio': ?childAspectRatio,
    'mainAxisExtent': ?mainAxisExtent,
  };
}

final class _SliverGridDelegateOf extends SliverGridDelegate {
  const _SliverGridDelegateOf(this._dynamic) : super._(null, null, null, null);

  @override
  final Expr<Object?>? _dynamic;

  @override
  Object? get _constant => null;
}

/// A grid with [crossAxisCount] children across.
final class SliverGridDelegateWithFixedCrossAxisCount
    extends SliverGridDelegate {
  /// A grid of [crossAxisCount] columns (or rows, for a horizontal grid).
  const SliverGridDelegateWithFixedCrossAxisCount({
    required this.crossAxisCount,
    double? mainAxisSpacing,
    double? crossAxisSpacing,
    double? childAspectRatio,
    double? mainAxisExtent,
  }) : super._(
         mainAxisSpacing,
         crossAxisSpacing,
         childAspectRatio,
         mainAxisExtent,
       );

  /// The number of children across.
  final int crossAxisCount;

  @override
  Expr<Object?>? get _dynamic => null;

  @override
  Object? get _constant => {'crossAxisCount': crossAxisCount, ..._layout};
}

/// A grid whose children are at most [maxCrossAxisExtent] across.
final class SliverGridDelegateWithMaxCrossAxisExtent
    extends SliverGridDelegate {
  /// A grid with as many children across as fit with at most
  /// [maxCrossAxisExtent] each.
  const SliverGridDelegateWithMaxCrossAxisExtent({
    required this.maxCrossAxisExtent,
    double? mainAxisSpacing,
    double? crossAxisSpacing,
    double? childAspectRatio,
    double? mainAxisExtent,
  }) : super._(
         mainAxisSpacing,
         crossAxisSpacing,
         childAspectRatio,
         mainAxisExtent,
       );

  /// The largest extent of a child across.
  final double maxCrossAxisExtent;

  @override
  Expr<Object?>? get _dynamic => null;

  @override
  Object? get _constant => {
    'maxCrossAxisExtent': maxCrossAxisExtent,
    ..._layout,
  };
}

/// How far beyond the visible area a scroll view builds its children
/// (Flutter's `ScrollCacheExtent`): [ScrollCacheExtent.pixels] or
/// [ScrollCacheExtent.viewport].
final class ScrollCacheExtent extends _Wire<ScrollCacheExtent> {
  /// [pixels] logical pixels beyond each edge; written as
  /// `{"pixels": pixels}`.
  const ScrollCacheExtent.pixels(double pixels)
    : _amount = pixels,
      _viewport = false,
      _value = null;

  /// [fraction] of the viewport beyond each edge; written as
  /// `{"viewport": fraction}`.
  const ScrollCacheExtent.viewport(double fraction)
    : _amount = fraction,
      _viewport = true,
      _value = null;

  /// The expression must result in a number of pixels, `{"pixels": n}`
  /// or `{"viewport": n}`.
  const ScrollCacheExtent._of(Expr<Object?> this._value)
    : _amount = 0,
      _viewport = false;

  /// The value of [value], computed on the device: binds the prop to the
  /// state, `env` or a parameter.
  const ScrollCacheExtent.of(Expr<ScrollCacheExtent> value) : this._of(value);

  final double _amount;
  final bool _viewport;
  final Expr<Object?>? _value;

  @override
  Expr<Object?>? get _dynamic => _value;

  @override
  Object? get _constant => {_viewport ? 'viewport' : 'pixels': _amount};
}

/// A range of days (Flutter's `DateTimeRange`), the `initialDateRange` of
/// `Do.showDateRangePicker`: [start] and [end] are ISO 8601 days, each a
/// constant or an expression. Written as `{"start": ..., "end": ...}`.
///
/// ```dart
/// Do.showDateRangePicker(
///   initialDateRange: DateTimeRange(start: checkIn, end: checkOut),
///   firstDate: const .literal('2026-01-01'),
///   lastDate: const .literal('2026-12-31'),
///   into: stay,
/// )
/// ```
final class DateTimeRange extends _Wire<DateTimeRange> {
  /// The days from [start] to [end].
  const DateTimeRange({
    required Value<String> this.start,
    required Value<String> this.end,
  }) : _value = null;

  const DateTimeRange._of(Expr<Object?> this._value) : start = null, end = null;

  /// The value of [value], computed on the device: binds the prop to the
  /// state, `env` or a parameter.
  const DateTimeRange.of(Expr<DateTimeRange> value) : this._of(value);

  /// The first day; `null` for [DateTimeRange.of].
  final Value<String>? start;

  /// The last day; `null` for [DateTimeRange.of].
  final Value<String>? end;

  final Expr<Object?>? _value;

  @override
  Expr<Object?>? get _dynamic => _value;

  @override
  Object? get _constant => {'start': start, 'end': end};
}

/// Flutter's `Brightness`, written by value name.
enum Brightness {
  /// Written as `dark`.
  dark,

  /// Written as `light`.
  light,
}

/// Flutter's `SystemUiOverlayStyle`: the look of the system bars (the
/// status bar and the navigation bar), the `systemOverlayStyle` of an
/// `AppBar` and a `SliverAppBar`. [light] and [dark] are the constants of
/// Flutter; the constructor takes the fields of Flutter, applied over
/// [dark].
///
/// ```dart
/// AppBar(systemOverlayStyle: .light)
/// AppBar(
///   systemOverlayStyle: const SystemUiOverlayStyle(
///     statusBarColor: Color(0x00000000),
///     statusBarIconBrightness: Brightness.dark,
///   ),
/// )
/// ```
final class SystemUiOverlayStyle extends _Wire<SystemUiOverlayStyle> {
  /// The given fields over [dark].
  const SystemUiOverlayStyle({
    this.statusBarColor,
    this.statusBarBrightness,
    this.statusBarIconBrightness,
    this.systemNavigationBarColor,
    this.systemNavigationBarDividerColor,
    this.systemNavigationBarIconBrightness,
    this.systemStatusBarContrastEnforced,
    this.systemNavigationBarContrastEnforced,
  }) : _name = null,
       _value = null;

  const SystemUiOverlayStyle._named(String this._name)
    : statusBarColor = null,
      statusBarBrightness = null,
      statusBarIconBrightness = null,
      systemNavigationBarColor = null,
      systemNavigationBarDividerColor = null,
      systemNavigationBarIconBrightness = null,
      systemStatusBarContrastEnforced = null,
      systemNavigationBarContrastEnforced = null,
      _value = null;

  /// The expression must result in `light`, `dark` or the map of the
  /// fields.
  const SystemUiOverlayStyle._of(Expr<Object?> this._value)
    : statusBarColor = null,
      statusBarBrightness = null,
      statusBarIconBrightness = null,
      systemNavigationBarColor = null,
      systemNavigationBarDividerColor = null,
      systemNavigationBarIconBrightness = null,
      systemStatusBarContrastEnforced = null,
      systemNavigationBarContrastEnforced = null,
      _name = null;

  /// The value of [value], computed on the device: binds the prop to the
  /// state, `env` or a parameter.
  const SystemUiOverlayStyle.of(Expr<SystemUiOverlayStyle> value)
    : this._of(value);

  /// Flutter's `SystemUiOverlayStyle.light`: light icons, for a dark bar.
  static const light = SystemUiOverlayStyle._named('light');

  /// Flutter's `SystemUiOverlayStyle.dark`: dark icons, for a light bar.
  static const dark = SystemUiOverlayStyle._named('dark');

  /// The color of the status bar.
  final Color? statusBarColor;

  /// The brightness of the status bar, on iOS.
  final Brightness? statusBarBrightness;

  /// The brightness of the icons of the status bar.
  final Brightness? statusBarIconBrightness;

  /// The color of the navigation bar.
  final Color? systemNavigationBarColor;

  /// The color of the line above the navigation bar.
  final Color? systemNavigationBarDividerColor;

  /// The brightness of the icons of the navigation bar.
  final Brightness? systemNavigationBarIconBrightness;

  /// Whether the system keeps the status bar readable over the app.
  final bool? systemStatusBarContrastEnforced;

  /// Whether the system keeps the navigation bar readable over the app.
  final bool? systemNavigationBarContrastEnforced;

  final String? _name;
  final Expr<Object?>? _value;

  @override
  Expr<Object?>? get _dynamic => _value;

  @override
  Object? get _constant =>
      _name ??
      {
        'statusBarColor': ?statusBarColor,
        'statusBarBrightness': ?statusBarBrightness,
        'statusBarIconBrightness': ?statusBarIconBrightness,
        'systemNavigationBarColor': ?systemNavigationBarColor,
        'systemNavigationBarDividerColor': ?systemNavigationBarDividerColor,
        'systemNavigationBarIconBrightness': ?systemNavigationBarIconBrightness,
        'systemStatusBarContrastEnforced': ?systemStatusBarContrastEnforced,
        'systemNavigationBarContrastEnforced':
            ?systemNavigationBarContrastEnforced,
      };
}

/// What a text field lets the user type (Flutter's `TextInputFormatter`):
/// a [FilteringTextInputFormatter] or a [LengthLimitingTextInputFormatter],
/// written as a map with `type`.
///
/// ```dart
/// TextField(
///   bind: phone,
///   inputFormatters: [
///     FilteringTextInputFormatter.digitsOnly,
///     const LengthLimitingTextInputFormatter(11),
///   ],
/// )
/// ```
sealed class TextInputFormatter extends _Wire<TextInputFormatter> {
  const TextInputFormatter._();

  /// The value of [value], computed on the device: binds the prop to the
  /// state, `env` or a parameter.
  const factory TextInputFormatter.of(Expr<TextInputFormatter> value) =
      _TextInputFormatterOf;

  @override
  Expr<Object?>? get _dynamic => null;
}

final class _TextInputFormatterOf extends TextInputFormatter {
  const _TextInputFormatterOf(this._value) : super._();

  final Expr<Object?> _value;

  @override
  Expr<Object?>? get _dynamic => _value;

  @override
  Object? get _constant => null;
}

/// Keeps (with [FilteringTextInputFormatter.allow]) or removes (with
/// [FilteringTextInputFormatter.deny]) what matches a pattern.
final class FilteringTextInputFormatter extends TextInputFormatter {
  /// Keeps only the text that matches [filterPattern] (a `String` or a
  /// `RegExp`, written as its source).
  const FilteringTextInputFormatter.allow(this.filterPattern)
    : _type = 'allow',
      replacementString = null,
      super._();

  /// Removes the text that matches [filterPattern] (a `String` or a
  /// `RegExp`, written as its source), putting [replacementString] in its
  /// place.
  const FilteringTextInputFormatter.deny(
    this.filterPattern, {
    this.replacementString,
  }) : _type = 'deny',
       super._();

  const FilteringTextInputFormatter._named(this._type)
    : filterPattern = null,
      replacementString = null,
      super._();

  /// Only digits; written as `{"type": "digitsOnly"}`.
  static const digitsOnly = FilteringTextInputFormatter._named('digitsOnly');

  /// No line breaks; written as `{"type": "singleLineFormatter"}`.
  static const singleLineFormatter = FilteringTextInputFormatter._named(
    'singleLineFormatter',
  );

  final String _type;

  /// The pattern to keep or remove: a `String` or a `RegExp`.
  final Pattern? filterPattern;

  /// What takes the place of the text removed by
  /// [FilteringTextInputFormatter.deny].
  final String? replacementString;

  @override
  Object? get _constant {
    final pattern = filterPattern;
    return {
      'type': _type,
      if (pattern != null)
        'pattern': pattern is RegExp ? pattern.pattern : '$pattern',
      'replacementString': ?replacementString,
    };
  }
}

/// Stops the text at [maxLength] characters (`lengthLimit`).
final class LengthLimitingTextInputFormatter extends TextInputFormatter {
  /// At most [maxLength] characters.
  const LengthLimitingTextInputFormatter(this.maxLength) : super._();

  /// The largest number of characters.
  final int maxLength;

  @override
  Object? get _constant => {'type': 'lengthLimit', 'maxLength': maxLength};
}
