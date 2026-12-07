part of 'author.dart';

abstract class _Wire {
  Object? get _constant;
  Expr<Object?>? get _dynamic;
}

/// How a `Row` or `Column` places its children along the main axis (`mainAxisAlignment`).
///
/// The constants have the names of Flutter and are written with them;
/// `.dynamic(expr)` takes an expression that results in one of the
/// names, to choose the value at run time.
final class MainAxisAlignment implements _Wire {
  const MainAxisAlignment._(this._constant) : _dynamic = null;

  /// A computed value; the expression must result in one of the names.
  const MainAxisAlignment.dynamic(Expr<Object?> this._dynamic)
    : _constant = null;

  @override
  final Object? _constant;
  @override
  final Expr<Object?>? _dynamic;

  /// Written as `start`.
  static const start = MainAxisAlignment._('start');

  /// Written as `end`.
  static const end = MainAxisAlignment._('end');

  /// Written as `center`.
  static const center = MainAxisAlignment._('center');

  /// Written as `spaceBetween`.
  static const spaceBetween = MainAxisAlignment._('spaceBetween');

  /// Written as `spaceAround`.
  static const spaceAround = MainAxisAlignment._('spaceAround');

  /// Written as `spaceEvenly`.
  static const spaceEvenly = MainAxisAlignment._('spaceEvenly');
}

/// How a `Row` or `Column` places its children along the cross axis (`crossAxisAlignment`).
///
/// The constants have the names of Flutter and are written with them;
/// `.dynamic(expr)` takes an expression that results in one of the
/// names, to choose the value at run time.
final class CrossAxisAlignment implements _Wire {
  const CrossAxisAlignment._(this._constant) : _dynamic = null;

  /// A computed value; the expression must result in one of the names.
  const CrossAxisAlignment.dynamic(Expr<Object?> this._dynamic)
    : _constant = null;

  @override
  final Object? _constant;
  @override
  final Expr<Object?>? _dynamic;

  /// Written as `start`.
  static const start = CrossAxisAlignment._('start');

  /// Written as `end`.
  static const end = CrossAxisAlignment._('end');

  /// Written as `center`.
  static const center = CrossAxisAlignment._('center');

  /// Written as `stretch`.
  static const stretch = CrossAxisAlignment._('stretch');

  /// Written as `baseline`.
  static const baseline = CrossAxisAlignment._('baseline');
}

/// Whether a `Row` or `Column` takes the most or the least space (`mainAxisSize`).
///
/// The constants have the names of Flutter and are written with them;
/// `.dynamic(expr)` takes an expression that results in one of the
/// names, to choose the value at run time.
final class MainAxisSize implements _Wire {
  const MainAxisSize._(this._constant) : _dynamic = null;

  /// A computed value; the expression must result in one of the names.
  const MainAxisSize.dynamic(Expr<Object?> this._dynamic) : _constant = null;

  @override
  final Object? _constant;
  @override
  final Expr<Object?>? _dynamic;

  /// Written as `min`.
  static const min = MainAxisSize._('min');

  /// Written as `max`.
  static const max = MainAxisSize._('max');
}

/// The horizontal alignment of a text (`textAlign`).
///
/// The constants have the names of Flutter and are written with them;
/// `.dynamic(expr)` takes an expression that results in one of the
/// names, to choose the value at run time.
final class TextAlign implements _Wire {
  const TextAlign._(this._constant) : _dynamic = null;

  /// A computed value; the expression must result in one of the names.
  const TextAlign.dynamic(Expr<Object?> this._dynamic) : _constant = null;

  @override
  final Object? _constant;
  @override
  final Expr<Object?>? _dynamic;

  /// Written as `left`.
  static const left = TextAlign._('left');

  /// Written as `right`.
  static const right = TextAlign._('right');

  /// Written as `center`.
  static const center = TextAlign._('center');

  /// Written as `justify`.
  static const justify = TextAlign._('justify');

  /// Written as `start`.
  static const start = TextAlign._('start');

  /// Written as `end`.
  static const end = TextAlign._('end');
}

/// Whether a text is italic (`fontStyle` of a `TextStyle`).
///
/// The constants have the names of Flutter and are written with them;
/// `.dynamic(expr)` takes an expression that results in one of the
/// names, to choose the value at run time.
final class FontStyle implements _Wire {
  const FontStyle._(this._constant) : _dynamic = null;

  /// A computed value; the expression must result in one of the names.
  const FontStyle.dynamic(Expr<Object?> this._dynamic) : _constant = null;

  @override
  final Object? _constant;
  @override
  final Expr<Object?>? _dynamic;

  /// Written as `normal`.
  static const normal = FontStyle._('normal');

  /// Written as `italic`.
  static const italic = FontStyle._('italic');
}

/// A direction, such as the `scrollDirection` of a list.
///
/// The constants have the names of Flutter and are written with them;
/// `.dynamic(expr)` takes an expression that results in one of the
/// names, to choose the value at run time.
final class Axis implements _Wire {
  const Axis._(this._constant) : _dynamic = null;

  /// A computed value; the expression must result in one of the names.
  const Axis.dynamic(Expr<Object?> this._dynamic) : _constant = null;

  @override
  final Object? _constant;
  @override
  final Expr<Object?>? _dynamic;

  /// Written as `horizontal`.
  static const horizontal = Axis._('horizontal');

  /// Written as `vertical`.
  static const vertical = Axis._('vertical');
}

/// How an image fills its box (`fit`).
///
/// The constants have the names of Flutter and are written with them;
/// `.dynamic(expr)` takes an expression that results in one of the
/// names, to choose the value at run time.
final class BoxFit implements _Wire {
  const BoxFit._(this._constant) : _dynamic = null;

  /// A computed value; the expression must result in one of the names.
  const BoxFit.dynamic(Expr<Object?> this._dynamic) : _constant = null;

  @override
  final Object? _constant;
  @override
  final Expr<Object?>? _dynamic;

  /// Written as `fill`.
  static const fill = BoxFit._('fill');

  /// Written as `contain`.
  static const contain = BoxFit._('contain');

  /// Written as `cover`.
  static const cover = BoxFit._('cover');

  /// Written as `fitWidth`.
  static const fitWidth = BoxFit._('fitWidth');

  /// Written as `fitHeight`.
  static const fitHeight = BoxFit._('fitHeight');

  /// Written as `none`.
  static const none = BoxFit._('none');

  /// Written as `scaleDown`.
  static const scaleDown = BoxFit._('scaleDown');
}

/// The kind of keyboard of a text field (`keyboardType`).
///
/// The constants have the names of Flutter and are written with them;
/// `.dynamic(expr)` takes an expression that results in one of the
/// names, to choose the value at run time.
final class TextInputType implements _Wire {
  const TextInputType._(this._constant) : _dynamic = null;

  /// A computed value; the expression must result in one of the names.
  const TextInputType.dynamic(Expr<Object?> this._dynamic) : _constant = null;

  @override
  final Object? _constant;
  @override
  final Expr<Object?>? _dynamic;

  /// Written as `text`.
  static const text = TextInputType._('text');

  /// Written as `multiline`.
  static const multiline = TextInputType._('multiline');

  /// Written as `number`.
  static const number = TextInputType._('number');

  /// Written as `phone`.
  static const phone = TextInputType._('phone');

  /// Written as `datetime`.
  static const datetime = TextInputType._('datetime');

  /// Written as `emailAddress`.
  static const emailAddress = TextInputType._('emailAddress');

  /// Written as `url`.
  static const url = TextInputType._('url');

  /// Written as `visiblePassword`.
  static const visiblePassword = TextInputType._('visiblePassword');

  /// Written as `name`.
  static const name = TextInputType._('name');

  /// Written as `streetAddress`.
  static const streetAddress = TextInputType._('streetAddress');

  /// Written as `none`.
  static const none = TextInputType._('none');

  /// Written as `webSearch`.
  static const webSearch = TextInputType._('webSearch');

  /// Written as `twitter`.
  static const twitter = TextInputType._('twitter');
}

/// The weight of a text (`fontWeight` of a `TextStyle`).
///
/// The constants have the names of Flutter and are written with them;
/// `.dynamic(expr)` takes an expression that results in one of the
/// names, to choose the value at run time.
final class FontWeight implements _Wire {
  const FontWeight._(this._constant) : _dynamic = null;

  /// A computed value; the expression must result in one of the names.
  const FontWeight.dynamic(Expr<Object?> this._dynamic) : _constant = null;

  @override
  final Object? _constant;
  @override
  final Expr<Object?>? _dynamic;

  /// Written as `w100`.
  static const w100 = FontWeight._('w100');

  /// Written as `w200`.
  static const w200 = FontWeight._('w200');

  /// Written as `w300`.
  static const w300 = FontWeight._('w300');

  /// Written as `w400`.
  static const w400 = FontWeight._('w400');

  /// Written as `w500`.
  static const w500 = FontWeight._('w500');

  /// Written as `w600`.
  static const w600 = FontWeight._('w600');

  /// Written as `w700`.
  static const w700 = FontWeight._('w700');

  /// Written as `w800`.
  static const w800 = FontWeight._('w800');

  /// Written as `w900`.
  static const w900 = FontWeight._('w900');

  /// The same as [w400].
  static const normal = FontWeight._('normal');

  /// The same as [w700].
  static const bold = FontWeight._('bold');
}

/// Where a child is aligned in its box (`alignment`), with the names of
/// Flutter's `Alignment`; [AlignmentDirectional] has the directional ones.
/// `Alignment(x, y)` is written as `[x, y]`, both from -1 to 1, and
/// `.dynamic(expr)` takes an expression with a name or a pair.
class Alignment implements _Wire {
  /// The point [x], [y] of the box, from `-1` (left, top) to `1` (right,
  /// bottom); written as `[x, y]`.
  const Alignment(double x, double y)
    : _name = null,
      _x = x,
      _y = y,
      _dynamic = null;

  const Alignment._(String this._name) : _x = 0, _y = 0, _dynamic = null;

  /// A computed value; the expression must result in a name or `[x, y]`.
  const Alignment.dynamic(Expr<Object?> this._dynamic)
    : _name = null,
      _x = 0,
      _y = 0;

  final String? _name;
  final double _x;
  final double _y;

  @override
  final Expr<Object?>? _dynamic;

  @override
  Object? get _constant => _name ?? [_x, _y];

  /// Written as `topLeft`.
  static const topLeft = Alignment._('topLeft');

  /// Written as `topCenter`.
  static const topCenter = Alignment._('topCenter');

  /// Written as `topRight`.
  static const topRight = Alignment._('topRight');

  /// Written as `centerLeft`.
  static const centerLeft = Alignment._('centerLeft');

  /// Written as `center`.
  static const center = Alignment._('center');

  /// Written as `centerRight`.
  static const centerRight = Alignment._('centerRight');

  /// Written as `bottomLeft`.
  static const bottomLeft = Alignment._('bottomLeft');

  /// Written as `bottomCenter`.
  static const bottomCenter = Alignment._('bottomCenter');

  /// Written as `bottomRight`.
  static const bottomRight = Alignment._('bottomRight');
}

/// The directional alignments of Flutter's `AlignmentDirectional`, whose
/// start and end follow the text direction.
abstract final class AlignmentDirectional {
  /// Written as `topStart`.
  static const topStart = Alignment._('topStart');

  /// Written as `topCenter`.
  static const topCenter = Alignment._('topCenter');

  /// Written as `topEnd`.
  static const topEnd = Alignment._('topEnd');

  /// Written as `centerStart`.
  static const centerStart = Alignment._('centerStart');

  /// Written as `center`.
  static const center = Alignment._('center');

  /// Written as `centerEnd`.
  static const centerEnd = Alignment._('centerEnd');

  /// Written as `bottomStart`.
  static const bottomStart = Alignment._('bottomStart');

  /// Written as `bottomCenter`.
  static const bottomCenter = Alignment._('bottomCenter');

  /// Written as `bottomEnd`.
  static const bottomEnd = Alignment._('bottomEnd');
}

/// Padding or margin: one value, `[horizontal, vertical]` or `[left, top, right, bottom]`.
///
/// `EdgeInsets.all(16)` → `16`, `EdgeInsets.symmetric(horizontal: 16,
/// vertical: 8)` → `[16, 8]`, `EdgeInsets.only(top: 8)` and
/// `EdgeInsets.fromLTRB(...)` → `[l, t, r, b]`. `EdgeInsets.dynamic(expr)`
/// computes it at runtime, as from `env`:
///
/// ```dart
/// Padding(padding: const .symmetric(horizontal: 16), child: ...)
/// Container(padding: .dynamic(env['spacing']), child: ...)
/// ```
final class EdgeInsets implements _Wire {
  /// The same [value] on every side.
  const EdgeInsets.all(double value)
    : _sides = 1,
      _a = value,
      _b = 0,
      _c = 0,
      _d = 0,
      _dynamic = null;

  /// [horizontal] on left and right, [vertical] on top and bottom.
  const EdgeInsets.symmetric({double horizontal = 0, double vertical = 0})
    : _sides = 2,
      _a = horizontal,
      _b = vertical,
      _c = 0,
      _d = 0,
      _dynamic = null;

  /// Each side on its own; the others are zero.
  const EdgeInsets.only({
    double left = 0,
    double top = 0,
    double right = 0,
    double bottom = 0,
  }) : _sides = 4,
       _a = left,
       _b = top,
       _c = right,
       _d = bottom,
       _dynamic = null;

  /// Left, top, right and bottom.
  const EdgeInsets.fromLTRB(
    double left,
    double top,
    double right,
    double bottom,
  ) : _sides = 4,
      _a = left,
      _b = top,
      _c = right,
      _d = bottom,
      _dynamic = null;

  /// The expression must result in a number, `[h, v]` or `[l, t, r, b]`.
  const EdgeInsets.dynamic(Expr<Object?> this._dynamic)
    : _sides = 0,
      _a = 0,
      _b = 0,
      _c = 0,
      _d = 0;

  /// No space.
  static const zero = EdgeInsets.all(0);

  final int _sides;
  final double _a;
  final double _b;
  final double _c;
  final double _d;

  @override
  final Expr<Object?>? _dynamic;

  @override
  Object? get _constant => switch (_sides) {
    1 => _a,
    2 => [_a, _b],
    _ => [_a, _b, _c, _d],
  };
}

/// A color, written as `#RRGGBB`, `#AARRGGBB`, or a semantic theme token
/// `@<name>`.
///
/// `Color(0xFF2196F3)` → `#2196F3`, `Color(0x802196F3)` → `#802196F3`,
/// `Color.token('primary')` → `@primary`. `Color.dynamic(expr)` takes an
/// expression that results in such a text, for colors that come from the
/// state or from `env` (themes, brands).
final class Color implements _Wire {
  /// A color from an ARGB [value], as `Color(0xFF2196F3)`.
  const Color(int value) : _value = value, _token = null, _dynamic = null;

  /// A semantic theme color token, written as `@<name>` (such as
  /// `Color.token('primary')` → `@primary` or `Color.token('brand.accent')`).
  const Color.token(String name) : _value = 0, _token = name, _dynamic = null;

  /// The expression must result in `#RRGGBB`, `#AARRGGBB` or `@<token>`.
  const Color.dynamic(Expr<Object?> this._dynamic) : _value = 0, _token = null;

  final int _value;
  final String? _token;

  @override
  final Expr<Object?>? _dynamic;

  @override
  Object? get _constant {
    final token = _token;
    if (token != null) {
      return token.startsWith('@') ? token : '@$token';
    }
    final argb = _value & 0xFFFFFFFF;
    if (argb >> 24 == 0xFF) {
      return '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
    }
    return '#${argb.toRadixString(16).padLeft(8, '0').toUpperCase()}';
  }
}

/// An icon, by the name of a registered icon set: use the constants of
/// `Icons` (`package:trama/widgets.dart`), `IconData('brand.logo')` for an
/// icon set of the app, or `IconData.dynamic(expr)` for a name computed at
/// run time.
final class IconData implements _Wire {
  /// The icon [name], such as `refresh` or `brand.logo`.
  const IconData(String name) : _constant = name, _dynamic = null;

  /// The expression must result in an icon name.
  const IconData.dynamic(Expr<Object?> this._dynamic) : _constant = null;

  @override
  final Object? _constant;
  @override
  final Expr<Object?>? _dynamic;
}

/// The style of a text (`style`), written as a map with the fields of
/// Flutter's `TextStyle`. [TextStyle.token] starts from a style of the
/// `TextTheme` (written as its name alone, or as `theme` in the map when
/// fields override it):
///
/// ```dart
/// Text('Welcome', style: const TextStyle.token('headlineMedium', color: Color.token('primary')))
/// ```
final class TextStyle implements _Wire {
  /// Creates the style; every field is optional.
  const TextStyle({
    this.color,
    this.backgroundColor,
    this.fontSize,
    this.fontWeight,
    this.fontStyle,
    this.letterSpacing,
    this.height,
    this.fontFamily,
  }) : token = null;

  /// Starts from the `TextTheme` style [token] (such as `headlineMedium`)
  /// and overrides the given fields.
  const TextStyle.token(
    String this.token, {
    this.color,
    this.backgroundColor,
    this.fontSize,
    this.fontWeight,
    this.fontStyle,
    this.letterSpacing,
    this.height,
    this.fontFamily,
  });

  /// The name of the `TextTheme` style it starts from.
  final String? token;

  /// The color of the text.
  final Color? color;

  /// The color behind the text.
  final Color? backgroundColor;

  /// The size of the text.
  final Object? fontSize;

  /// The weight of the text.
  final FontWeight? fontWeight;

  /// Whether the text is italic.
  final FontStyle? fontStyle;

  /// The space between letters.
  final Object? letterSpacing;

  /// The height of a line, as a multiple of the font size.
  final Object? height;

  /// The font family.
  final Object? fontFamily;

  @override
  Expr<Object?>? get _dynamic => null;

  @override
  Object? get _constant {
    final fields = <String, Object?>{
      'color': ?color,
      'backgroundColor': ?backgroundColor,
      'fontSize': ?fontSize,
      'fontWeight': ?fontWeight,
      'fontStyle': ?fontStyle,
      'letterSpacing': ?letterSpacing,
      'height': ?height,
      'fontFamily': ?fontFamily,
    };
    if (fields.isEmpty && token != null) return token;
    return {'theme': ?token, ...fields};
  }
}

/// The radius of the corners of a box (`borderRadius`).
final class BorderRadius implements _Wire {
  /// The same [radius] on every corner; written as the number.
  const BorderRadius.circular(Object this.radius)
    : topLeft = null,
      topRight = null,
      bottomLeft = null,
      bottomRight = null;

  /// Each corner on its own; the others are square.
  const BorderRadius.only({
    this.topLeft,
    this.topRight,
    this.bottomLeft,
    this.bottomRight,
  }) : radius = null;

  /// The radius of every corner.
  final Object? radius;

  /// The radius of the top left corner.
  final Object? topLeft;

  /// The radius of the top right corner.
  final Object? topRight;

  /// The radius of the bottom left corner.
  final Object? bottomLeft;

  /// The radius of the bottom right corner.
  final Object? bottomRight;

  @override
  Expr<Object?>? get _dynamic => null;

  @override
  Object? get _constant =>
      radius ??
      {
        'topLeft': ?topLeft,
        'topRight': ?topRight,
        'bottomLeft': ?bottomLeft,
        'bottomRight': ?bottomRight,
      };
}

/// The line of a border (`BorderSide`): its color and width.
final class BorderSide implements _Wire {
  /// A side of [color] and [width].
  const BorderSide({this.color, this.width});

  /// The color of the line.
  final Color? color;

  /// The width of the line.
  final Object? width;

  @override
  Expr<Object?>? get _dynamic => null;

  @override
  Object? get _constant => {'color': ?color, 'width': ?width};
}

/// The border of a [BoxDecoration].
final class Border implements _Wire {
  /// The same line on every side.
  const Border.all({Color this.color = const Color(0xFF000000), this.width = 1})
    : top = null,
      bottom = null,
      left = null,
      right = null;

  /// A line on each side given.
  const Border({this.top, this.bottom, this.left, this.right})
    : color = null,
      width = null;

  /// The color of every side, for [Border.all].
  final Color? color;

  /// The width of every side, for [Border.all].
  final Object? width;

  /// The top side.
  final BorderSide? top;

  /// The bottom side.
  final BorderSide? bottom;

  /// The left side.
  final BorderSide? left;

  /// The right side.
  final BorderSide? right;

  @override
  Expr<Object?>? get _dynamic => null;

  @override
  Object? get _constant => color != null
      ? {'color': color, 'width': width}
      : {'top': ?top, 'bottom': ?bottom, 'left': ?left, 'right': ?right};
}

/// The shadow of a box (`BoxShadow`).
final class BoxShadow implements _Wire {
  /// A shadow of [color], moved by [offset] (`[x, y]`) and blurred by
  /// [blurRadius].
  const BoxShadow({
    this.color,
    this.offset,
    this.blurRadius,
    this.spreadRadius,
  });

  /// The color of the shadow.
  final Color? color;

  /// How far the shadow moves, `[x, y]`.
  final List<num>? offset;

  /// How blurred the shadow is.
  final Object? blurRadius;

  /// How much the shadow grows before the blur.
  final Object? spreadRadius;

  @override
  Expr<Object?>? get _dynamic => null;

  @override
  Object? get _constant => {
    'color': ?color,
    'offset': ?offset,
    'blurRadius': ?blurRadius,
    'spreadRadius': ?spreadRadius,
  };
}

/// The decoration of a `Container` (`decoration`), written as a map with
/// the fields of Flutter's `BoxDecoration`.
final class BoxDecoration implements _Wire {
  /// Creates the decoration; every field is optional.
  const BoxDecoration({
    this.color,
    this.border,
    this.borderRadius,
    this.boxShadow,
    this.shape,
  });

  /// The background color.
  final Color? color;

  /// The border.
  final Border? border;

  /// The radius of the corners.
  final BorderRadius? borderRadius;

  /// The shadows.
  final List<BoxShadow>? boxShadow;

  /// `rectangle` (the default) or `circle`.
  final BoxShape? shape;

  @override
  Expr<Object?>? get _dynamic => null;

  @override
  Object? get _constant => {
    'color': ?color,
    'border': ?border,
    'borderRadius': ?borderRadius,
    'boxShadow': ?boxShadow,
    'shape': ?shape,
  };
}

/// The shape of a [BoxDecoration].
enum BoxShape {
  /// A rectangle, with the corners of `borderRadius`.
  rectangle,

  /// A circle.
  circle,
}

/// The decoration of a `TextField` (`decoration`): the text fields of
/// Flutter's `InputDecoration` are written in the map of the prop, each may
/// be an expression (an `errorText` computed from the state shows
/// validation as the user types); the widget fields ([prefixIcon],
/// [suffixIcon]...) go to the slots of the node with the same name.
final class InputDecoration implements _Wire {
  /// Creates the decoration; every field is optional.
  const InputDecoration({
    this.labelText,
    this.hintText,
    this.helperText,
    this.errorText,
    this.prefixText,
    this.suffixText,
    this.counterText,
    this.filled,
    this.fillColor,
    this.isDense,
    this.icon,
    this.label,
    this.prefix,
    this.prefixIcon,
    this.suffix,
    this.suffixIcon,
    this.helper,
    this.error,
    this.counter,
  });

  /// The label above the field.
  final Object? labelText;

  /// The hint shown while the field is empty.
  final Object? hintText;

  /// The help shown below the field.
  final Object? helperText;

  /// The error shown below the field.
  final Object? errorText;

  /// The text before the input.
  final Object? prefixText;

  /// The text after the input.
  final Object? suffixText;

  /// The text of the counter.
  final Object? counterText;

  /// Whether the field is filled with [fillColor].
  final Object? filled;

  /// The color that fills the field.
  final Color? fillColor;

  /// Whether the field is compact.
  final Object? isDense;

  /// The `icon` slot: before the field, outside it.
  final Widget? icon;

  /// The `label` slot, instead of [labelText].
  final Widget? label;

  /// The `prefix` slot, before the input.
  final Widget? prefix;

  /// The `prefixIcon` slot.
  final Widget? prefixIcon;

  /// The `suffix` slot, after the input.
  final Widget? suffix;

  /// The `suffixIcon` slot.
  final Widget? suffixIcon;

  /// The `helper` slot, instead of [helperText].
  final Widget? helper;

  /// The `error` slot, instead of [errorText].
  final Widget? error;

  /// The `counter` slot, instead of [counterText].
  final Widget? counter;

  /// The widget fields, by the name of the slot of the node they fill.
  Map<String, Widget?> get slots => {
    'icon': icon,
    'label': label,
    'prefix': prefix,
    'prefixIcon': prefixIcon,
    'suffix': suffix,
    'suffixIcon': suffixIcon,
    'helper': helper,
    'error': error,
    'counter': counter,
  };

  @override
  Expr<Object?>? get _dynamic => null;

  @override
  Object? get _constant => {
    'labelText': ?labelText,
    'hintText': ?hintText,
    'helperText': ?helperText,
    'errorText': ?errorText,
    'prefixText': ?prefixText,
    'suffixText': ?suffixText,
    'counterText': ?counterText,
    'filled': ?filled,
    'fillColor': ?fillColor,
    'isDense': ?isDense,
  };
}

/// An animation curve (`curve`), with the names of Flutter's `Curves`.
final class Curve implements _Wire {
  const Curve._(this._constant) : _dynamic = null;

  /// A computed value; the expression must result in a name of `Curves`.
  const Curve.dynamic(Expr<Object?> this._dynamic) : _constant = null;

  @override
  final Object? _constant;
  @override
  final Expr<Object?>? _dynamic;
}

/// The curves of Flutter's `Curves`, written by name.
abstract final class Curves {
  /// Written as `linear`.
  static const linear = Curve._('linear');

  /// Written as `decelerate`.
  static const decelerate = Curve._('decelerate');

  /// Written as `fastLinearToSlowEaseIn`.
  static const fastLinearToSlowEaseIn = Curve._('fastLinearToSlowEaseIn');

  /// Written as `fastEaseInToSlowEaseOut`.
  static const fastEaseInToSlowEaseOut = Curve._('fastEaseInToSlowEaseOut');

  /// Written as `ease`.
  static const ease = Curve._('ease');

  /// Written as `easeIn`.
  static const easeIn = Curve._('easeIn');

  /// Written as `easeInToLinear`.
  static const easeInToLinear = Curve._('easeInToLinear');

  /// Written as `easeInSine`.
  static const easeInSine = Curve._('easeInSine');

  /// Written as `easeInQuad`.
  static const easeInQuad = Curve._('easeInQuad');

  /// Written as `easeInCubic`.
  static const easeInCubic = Curve._('easeInCubic');

  /// Written as `easeInQuart`.
  static const easeInQuart = Curve._('easeInQuart');

  /// Written as `easeInQuint`.
  static const easeInQuint = Curve._('easeInQuint');

  /// Written as `easeInExpo`.
  static const easeInExpo = Curve._('easeInExpo');

  /// Written as `easeInCirc`.
  static const easeInCirc = Curve._('easeInCirc');

  /// Written as `easeInBack`.
  static const easeInBack = Curve._('easeInBack');

  /// Written as `easeOut`.
  static const easeOut = Curve._('easeOut');

  /// Written as `linearToEaseOut`.
  static const linearToEaseOut = Curve._('linearToEaseOut');

  /// Written as `easeOutSine`.
  static const easeOutSine = Curve._('easeOutSine');

  /// Written as `easeOutQuad`.
  static const easeOutQuad = Curve._('easeOutQuad');

  /// Written as `easeOutCubic`.
  static const easeOutCubic = Curve._('easeOutCubic');

  /// Written as `easeOutQuart`.
  static const easeOutQuart = Curve._('easeOutQuart');

  /// Written as `easeOutQuint`.
  static const easeOutQuint = Curve._('easeOutQuint');

  /// Written as `easeOutExpo`.
  static const easeOutExpo = Curve._('easeOutExpo');

  /// Written as `easeOutCirc`.
  static const easeOutCirc = Curve._('easeOutCirc');

  /// Written as `easeOutBack`.
  static const easeOutBack = Curve._('easeOutBack');

  /// Written as `easeInOut`.
  static const easeInOut = Curve._('easeInOut');

  /// Written as `easeInOutSine`.
  static const easeInOutSine = Curve._('easeInOutSine');

  /// Written as `easeInOutQuad`.
  static const easeInOutQuad = Curve._('easeInOutQuad');

  /// Written as `easeInOutCubic`.
  static const easeInOutCubic = Curve._('easeInOutCubic');

  /// Written as `easeInOutCubicEmphasized`.
  static const easeInOutCubicEmphasized = Curve._('easeInOutCubicEmphasized');

  /// Written as `easeInOutQuart`.
  static const easeInOutQuart = Curve._('easeInOutQuart');

  /// Written as `easeInOutQuint`.
  static const easeInOutQuint = Curve._('easeInOutQuint');

  /// Written as `easeInOutExpo`.
  static const easeInOutExpo = Curve._('easeInOutExpo');

  /// Written as `easeInOutCirc`.
  static const easeInOutCirc = Curve._('easeInOutCirc');

  /// Written as `easeInOutBack`.
  static const easeInOutBack = Curve._('easeInOutBack');

  /// Written as `fastOutSlowIn`.
  static const fastOutSlowIn = Curve._('fastOutSlowIn');

  /// Written as `slowMiddle`.
  static const slowMiddle = Curve._('slowMiddle');

  /// Written as `bounceIn`.
  static const bounceIn = Curve._('bounceIn');

  /// Written as `bounceOut`.
  static const bounceOut = Curve._('bounceOut');

  /// Written as `bounceInOut`.
  static const bounceInOut = Curve._('bounceInOut');

  /// Written as `elasticIn`.
  static const elasticIn = Curve._('elasticIn');

  /// Written as `elasticOut`.
  static const elasticOut = Curve._('elasticOut');

  /// Written as `elasticInOut`.
  static const elasticInOut = Curve._('elasticInOut');
}
