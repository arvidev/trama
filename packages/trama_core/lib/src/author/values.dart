part of 'author.dart';

/// The value classes of the DSL: a constant ([_constant]) or an expression
/// ([_dynamic], from `.of`). Each one is the [Value] of
/// itself, so a variable prop of its type takes it as it is.
abstract class _Wire<X extends Object?> extends Value<X> {
  const _Wire() : super._();

  Object? get _constant;
  Expr<Object?>? get _dynamic;
}

/// How a `Row` or `Column` places its children along the main axis (`mainAxisAlignment`).
///
/// The constants have the names of Flutter and are written with them;
/// `.of(expr)` binds it to an expression that results in one of the
/// names, to choose the value at run time.
final class MainAxisAlignment extends _Wire<MainAxisAlignment> {
  const MainAxisAlignment._(this._constant) : _dynamic = null;

  /// A computed value; the expression must result in one of the names.
  const MainAxisAlignment._of(Expr<Object?> this._dynamic) : _constant = null;

  /// The value of [value], computed on the device: binds the prop to the
  /// state, `env` or a parameter.
  const MainAxisAlignment.of(Expr<MainAxisAlignment> value) : this._of(value);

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

  /// The names the JSON accepts, in the order of Flutter.
  static const names = [
    'start',
    'end',
    'center',
    'spaceBetween',
    'spaceAround',
    'spaceEvenly',
  ];
}

/// How a `Row` or `Column` places its children along the cross axis (`crossAxisAlignment`).
///
/// The constants have the names of Flutter and are written with them;
/// `.of(expr)` binds it to an expression that results in one of the
/// names, to choose the value at run time.
final class CrossAxisAlignment extends _Wire<CrossAxisAlignment> {
  const CrossAxisAlignment._(this._constant) : _dynamic = null;

  /// A computed value; the expression must result in one of the names.
  const CrossAxisAlignment._of(Expr<Object?> this._dynamic) : _constant = null;

  /// The value of [value], computed on the device: binds the prop to the
  /// state, `env` or a parameter.
  const CrossAxisAlignment.of(Expr<CrossAxisAlignment> value) : this._of(value);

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

  /// The names the JSON accepts, in the order of Flutter.
  static const names = ['start', 'end', 'center', 'stretch', 'baseline'];
}

/// Whether a `Row` or `Column` takes the most or the least space (`mainAxisSize`).
///
/// The constants have the names of Flutter and are written with them;
/// `.of(expr)` binds it to an expression that results in one of the
/// names, to choose the value at run time.
final class MainAxisSize extends _Wire<MainAxisSize> {
  const MainAxisSize._(this._constant) : _dynamic = null;

  /// A computed value; the expression must result in one of the names.
  const MainAxisSize._of(Expr<Object?> this._dynamic) : _constant = null;

  /// The value of [value], computed on the device: binds the prop to the
  /// state, `env` or a parameter.
  const MainAxisSize.of(Expr<MainAxisSize> value) : this._of(value);

  @override
  final Object? _constant;
  @override
  final Expr<Object?>? _dynamic;

  /// Written as `min`.
  static const min = MainAxisSize._('min');

  /// Written as `max`.
  static const max = MainAxisSize._('max');

  /// The names the JSON accepts, in the order of Flutter.
  static const names = ['min', 'max'];
}

/// The horizontal alignment of a text (`textAlign`).
///
/// The constants have the names of Flutter and are written with them;
/// `.of(expr)` binds it to an expression that results in one of the
/// names, to choose the value at run time.
final class TextAlign extends _Wire<TextAlign> {
  const TextAlign._(this._constant) : _dynamic = null;

  /// A computed value; the expression must result in one of the names.
  const TextAlign._of(Expr<Object?> this._dynamic) : _constant = null;

  /// The value of [value], computed on the device: binds the prop to the
  /// state, `env` or a parameter.
  const TextAlign.of(Expr<TextAlign> value) : this._of(value);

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

  /// The names the JSON accepts, in the order of Flutter.
  static const names = ['left', 'right', 'center', 'justify', 'start', 'end'];
}

/// Whether a text is italic (`fontStyle` of a `TextStyle`).
///
/// The constants have the names of Flutter and are written with them;
/// `.of(expr)` binds it to an expression that results in one of the
/// names, to choose the value at run time.
final class FontStyle extends _Wire<FontStyle> {
  const FontStyle._(this._constant) : _dynamic = null;

  /// A computed value; the expression must result in one of the names.
  const FontStyle._of(Expr<Object?> this._dynamic) : _constant = null;

  /// The value of [value], computed on the device: binds the prop to the
  /// state, `env` or a parameter.
  const FontStyle.of(Expr<FontStyle> value) : this._of(value);

  @override
  final Object? _constant;
  @override
  final Expr<Object?>? _dynamic;

  /// Written as `normal`.
  static const normal = FontStyle._('normal');

  /// Written as `italic`.
  static const italic = FontStyle._('italic');

  /// The names the JSON accepts, in the order of Flutter.
  static const names = ['normal', 'italic'];
}

/// A direction, such as the `scrollDirection` of a list.
///
/// The constants have the names of Flutter and are written with them;
/// `.of(expr)` binds it to an expression that results in one of the
/// names, to choose the value at run time.
final class Axis extends _Wire<Axis> {
  const Axis._(this._constant) : _dynamic = null;

  /// A computed value; the expression must result in one of the names.
  const Axis._of(Expr<Object?> this._dynamic) : _constant = null;

  /// The value of [value], computed on the device: binds the prop to the
  /// state, `env` or a parameter.
  const Axis.of(Expr<Axis> value) : this._of(value);

  @override
  final Object? _constant;
  @override
  final Expr<Object?>? _dynamic;

  /// Written as `horizontal`.
  static const horizontal = Axis._('horizontal');

  /// Written as `vertical`.
  static const vertical = Axis._('vertical');

  /// The names the JSON accepts, in the order of Flutter.
  static const names = ['horizontal', 'vertical'];
}

/// How an image fills its box (`fit`).
///
/// The constants have the names of Flutter and are written with them;
/// `.of(expr)` binds it to an expression that results in one of the
/// names, to choose the value at run time.
final class BoxFit extends _Wire<BoxFit> {
  const BoxFit._(this._constant) : _dynamic = null;

  /// A computed value; the expression must result in one of the names.
  const BoxFit._of(Expr<Object?> this._dynamic) : _constant = null;

  /// The value of [value], computed on the device: binds the prop to the
  /// state, `env` or a parameter.
  const BoxFit.of(Expr<BoxFit> value) : this._of(value);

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

  /// The names the JSON accepts, in the order of Flutter.
  static const names = [
    'fill',
    'contain',
    'cover',
    'fitWidth',
    'fitHeight',
    'none',
    'scaleDown',
  ];
}

/// The kind of keyboard of a text field (`keyboardType`).
///
/// The constants have the names of Flutter and are written with them;
/// `.of(expr)` binds it to an expression that results in one of the
/// names, to choose the value at run time.
final class TextInputType extends _Wire<TextInputType> {
  const TextInputType._(this._constant) : _dynamic = null;

  /// A computed value; the expression must result in one of the names.
  const TextInputType._of(Expr<Object?> this._dynamic) : _constant = null;

  /// The value of [value], computed on the device: binds the prop to the
  /// state, `env` or a parameter.
  const TextInputType.of(Expr<TextInputType> value) : this._of(value);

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

  /// The names the JSON accepts, in the order of Flutter.
  static const names = [
    'text',
    'multiline',
    'number',
    'phone',
    'datetime',
    'emailAddress',
    'url',
    'visiblePassword',
    'name',
    'streetAddress',
    'none',
    'webSearch',
    'twitter',
  ];
}

/// The weight of a text (`fontWeight` of a `TextStyle`).
///
/// The constants have the names of Flutter and are written with them;
/// `.of(expr)` binds it to an expression that results in one of the
/// names, to choose the value at run time.
final class FontWeight extends _Wire<FontWeight> {
  const FontWeight._(this._constant) : _dynamic = null;

  /// A computed value; the expression must result in one of the names.
  const FontWeight._of(Expr<Object?> this._dynamic) : _constant = null;

  /// The value of [value], computed on the device: binds the prop to the
  /// state, `env` or a parameter.
  const FontWeight.of(Expr<FontWeight> value) : this._of(value);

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
/// `.of(expr)` binds it to an expression with a name or a pair.
class Alignment extends _Wire<Alignment> {
  /// The point [x], [y] of the box, from `-1` (left, top) to `1` (right,
  /// bottom); written as `[x, y]`.
  const Alignment(double x, double y)
    : _name = null,
      _x = x,
      _y = y,
      _dynamic = null;

  const Alignment._(String this._name) : _x = 0, _y = 0, _dynamic = null;

  /// A computed value; the expression must result in a name or `[x, y]`.
  const Alignment._of(Expr<Object?> this._dynamic)
    : _name = null,
      _x = 0,
      _y = 0;

  /// The value of [value], computed on the device: binds the prop to the
  /// state, `env` or a parameter.
  const Alignment.of(Expr<Alignment> value) : this._of(value);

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
/// `EdgeInsets.fromLTRB(...)` → `[l, t, r, b]`. `EdgeInsets.of(expr)`
/// computes it at runtime, as from `env`:
///
/// ```dart
/// Padding(padding: const .symmetric(horizontal: 16), child: ...)
/// Container(padding: .of(env['spacing'].cast()), child: ...)
/// ```
final class EdgeInsets extends _Wire<EdgeInsets> {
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
  const EdgeInsets._of(Expr<Object?> this._dynamic)
    : _sides = 0,
      _a = 0,
      _b = 0,
      _c = 0,
      _d = 0;

  /// The value of [value], computed on the device: binds the prop to the
  /// state, `env` or a parameter.
  const EdgeInsets.of(Expr<EdgeInsets> value) : this._of(value);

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
/// `Color.token('primary')` → `@primary`. `Color.of(expr)` takes an
/// expression that results in such a text, for colors that come from the
/// state or from `env` (themes, brands).
final class Color extends _Wire<Color> {
  /// A color from an ARGB [value], as `Color(0xFF2196F3)`.
  const Color(int value) : _value = value, _token = null, _dynamic = null;

  /// A semantic theme color token, written as `@<name>` (such as
  /// `Color.token('primary')` → `@primary` or `Color.token('brand.accent')`).
  const Color.token(String name) : _value = 0, _token = name, _dynamic = null;

  /// The expression must result in `#RRGGBB`, `#AARRGGBB` or `@<token>`.
  const Color._of(Expr<Object?> this._dynamic) : _value = 0, _token = null;

  /// The value of [value], computed on the device: binds the prop to the
  /// state, `env` or a parameter.
  const Color.of(Expr<Color> value) : this._of(value);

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

/// An icon, by the fields of Flutter's `IconData`: the [codePoint] of the
/// glyph in the font [fontFamily] (of the package [fontPackage]). Use the
/// constants of `Icons` (`package:trama/widgets.dart`) for the common
/// Material icons, the constructor of Flutter for any other glyph of a
/// font the app ships, or `IconData.of(expr)` for an icon computed at
/// run time:
///
/// ```dart
/// Icon(Icons.search)
/// Icon(IconData(0xe5d5, fontFamily: 'MaterialIcons'))
/// ```
///
/// It is written as `{"codePoint": 58837, "fontFamily": "MaterialIcons"}`
/// (`fontPackage` and `matchTextDirection` when set), and the app builds
/// Flutter's `IconData` from it, with no table of names: an app that draws
/// icons this way ships the whole font, so it builds with
/// `flutter build --no-tree-shake-icons`.
final class IconData extends _Wire<IconData> {
  /// The glyph [codePoint] of [fontFamily], as Flutter's `IconData`.
  const IconData(
    int this.codePoint, {
    this.fontFamily,
    this.fontPackage,
    this.matchTextDirection = false,
  }) : _dynamic = null;

  /// The expression must result in the map of an icon
  /// (`{"codePoint": ..., "fontFamily": ...}`).
  const IconData._of(Expr<Object?> this._dynamic)
    : codePoint = null,
      fontFamily = null,
      fontPackage = null,
      matchTextDirection = false;

  /// The value of [value], computed on the device: binds the prop to the
  /// state, `env` or a parameter.
  const IconData.of(Expr<IconData> value) : this._of(value);

  /// The Unicode code point of the glyph in its font; `null` for
  /// [IconData.of].
  final int? codePoint;

  /// The font of the glyph, such as `MaterialIcons`.
  final String? fontFamily;

  /// The package the font comes from, for a font of another package.
  final String? fontPackage;

  /// Whether the icon is mirrored in a right-to-left context.
  final bool matchTextDirection;

  @override
  Object? get _constant {
    final codePoint = this.codePoint;
    if (codePoint == null) return null;
    return {
      'codePoint': codePoint,
      'fontFamily': ?fontFamily,
      'fontPackage': ?fontPackage,
      if (matchTextDirection) 'matchTextDirection': true,
    };
  }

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
final class TextStyle extends _Wire<TextStyle> {
  /// A computed value; the expression must result in the JSON of the
  /// prop.
  const TextStyle._of(Expr<Object?> this._value)
    : token = null,
      color = null,
      backgroundColor = null,
      fontSize = null,
      fontWeight = null,
      fontStyle = null,
      letterSpacing = null,
      height = null,
      fontFamily = null;

  /// The value of [value], computed on the device: binds the prop to the
  /// state, `env` or a parameter.
  const TextStyle.of(Expr<TextStyle> value) : this._of(value);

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
  }) : token = null,
       _value = null;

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
  }) : _value = null;

  /// The name of the `TextTheme` style it starts from.
  final String? token;

  /// The color of the text.
  final Color? color;

  /// The color behind the text.
  final Color? backgroundColor;

  /// The size of the text.
  final double? fontSize;

  /// The weight of the text.
  final FontWeight? fontWeight;

  /// Whether the text is italic.
  final FontStyle? fontStyle;

  /// The space between letters.
  final double? letterSpacing;

  /// The height of a line, as a multiple of the font size.
  final double? height;

  /// The font family.
  final String? fontFamily;

  final Expr<Object?>? _value;

  @override
  Expr<Object?>? get _dynamic => _value;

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
final class BorderRadius extends _Wire<BorderRadius> {
  /// A computed value; the expression must result in the JSON of the
  /// prop.
  const BorderRadius._of(Expr<Object?> this._value)
    : radius = null,
      topLeft = null,
      topRight = null,
      bottomLeft = null,
      bottomRight = null;

  /// The value of [value], computed on the device: binds the prop to the
  /// state, `env` or a parameter.
  const BorderRadius.of(Expr<BorderRadius> value) : this._of(value);

  /// The same [radius] on every corner; written as the number.
  const BorderRadius.circular(double this.radius)
    : topLeft = null,
      topRight = null,
      bottomLeft = null,
      bottomRight = null,
      _value = null;

  /// Each corner on its own; the others are square.
  const BorderRadius.only({
    this.topLeft,
    this.topRight,
    this.bottomLeft,
    this.bottomRight,
  }) : radius = null,
       _value = null;

  /// The radius of every corner.
  final double? radius;

  /// The radius of the top left corner.
  final double? topLeft;

  /// The radius of the top right corner.
  final double? topRight;

  /// The radius of the bottom left corner.
  final double? bottomLeft;

  /// The radius of the bottom right corner.
  final double? bottomRight;

  final Expr<Object?>? _value;

  @override
  Expr<Object?>? get _dynamic => _value;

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
final class BorderSide extends _Wire<BorderSide> {
  /// A computed value; the expression must result in the JSON of the
  /// prop.
  const BorderSide._of(Expr<Object?> this._value) : color = null, width = null;

  /// The value of [value], computed on the device: binds the prop to the
  /// state, `env` or a parameter.
  const BorderSide.of(Expr<BorderSide> value) : this._of(value);

  /// A side of [color] and [width].
  const BorderSide({this.color, this.width}) : _value = null;

  /// The color of the line.
  final Color? color;

  /// The width of the line.
  final double? width;

  final Expr<Object?>? _value;

  @override
  Expr<Object?>? get _dynamic => _value;

  @override
  Object? get _constant => {'color': ?color, 'width': ?width};
}

/// The border of a [BoxDecoration].
final class Border extends _Wire<Border> {
  /// A computed value; the expression must result in the JSON of the
  /// prop.
  const Border._of(Expr<Object?> this._value)
    : color = null,
      width = null,
      top = null,
      bottom = null,
      left = null,
      right = null;

  /// The value of [value], computed on the device: binds the prop to the
  /// state, `env` or a parameter.
  const Border.of(Expr<Border> value) : this._of(value);

  /// The same line on every side.
  const Border.all({Color this.color = const Color(0xFF000000), this.width = 1})
    : top = null,
      bottom = null,
      left = null,
      right = null,
      _value = null;

  /// A line on each side given.
  const Border({this.top, this.bottom, this.left, this.right})
    : color = null,
      width = null,
      _value = null;

  /// The color of every side, for [Border.all].
  final Color? color;

  /// The width of every side, for [Border.all].
  final double? width;

  /// The top side.
  final BorderSide? top;

  /// The bottom side.
  final BorderSide? bottom;

  /// The left side.
  final BorderSide? left;

  /// The right side.
  final BorderSide? right;

  final Expr<Object?>? _value;

  @override
  Expr<Object?>? get _dynamic => _value;

  @override
  Object? get _constant => color != null
      ? {'color': color, 'width': width}
      : {'top': ?top, 'bottom': ?bottom, 'left': ?left, 'right': ?right};
}

/// The shadow of a box (`BoxShadow`).
final class BoxShadow extends _Wire<BoxShadow> {
  /// A computed value; the expression must result in the JSON of the
  /// prop.
  const BoxShadow._of(Expr<Object?> this._value)
    : color = null,
      offset = null,
      blurRadius = null,
      spreadRadius = null;

  /// The value of [value], computed on the device: binds the prop to the
  /// state, `env` or a parameter.
  const BoxShadow.of(Expr<BoxShadow> value) : this._of(value);

  /// A shadow of [color], moved by [offset] (`[x, y]`) and blurred by
  /// [blurRadius].
  const BoxShadow({
    this.color,
    this.offset,
    this.blurRadius,
    this.spreadRadius,
  }) : _value = null;

  /// The color of the shadow.
  final Color? color;

  /// How far the shadow moves, `[x, y]`.
  final List<num>? offset;

  /// How blurred the shadow is.
  final double? blurRadius;

  /// How much the shadow grows before the blur.
  final double? spreadRadius;

  final Expr<Object?>? _value;

  @override
  Expr<Object?>? get _dynamic => _value;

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
final class BoxDecoration extends _Wire<BoxDecoration> {
  /// A computed value; the expression must result in the JSON of the
  /// prop.
  const BoxDecoration._of(Expr<Object?> this._value)
    : color = null,
      border = null,
      borderRadius = null,
      boxShadow = null,
      shape = null;

  /// The value of [value], computed on the device: binds the prop to the
  /// state, `env` or a parameter.
  const BoxDecoration.of(Expr<BoxDecoration> value) : this._of(value);

  /// Creates the decoration; every field is optional.
  const BoxDecoration({
    this.color,
    this.border,
    this.borderRadius,
    this.boxShadow,
    this.shape,
  }) : _value = null;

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

  final Expr<Object?>? _value;

  @override
  Expr<Object?>? get _dynamic => _value;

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
final class InputDecoration extends _Wire<InputDecoration> {
  /// A computed value; the expression must result in the JSON of the
  /// prop.
  const InputDecoration._of(Expr<Object?> this._value)
    : labelText = null,
      hintText = null,
      helperText = null,
      errorText = null,
      prefixText = null,
      suffixText = null,
      counterText = null,
      filled = null,
      fillColor = null,
      isDense = null,
      icon = null,
      label = null,
      prefix = null,
      prefixIcon = null,
      suffix = null,
      suffixIcon = null,
      helper = null,
      error = null,
      counter = null;

  /// The value of [value], computed on the device: binds the prop to the
  /// state, `env` or a parameter.
  const InputDecoration.of(Expr<InputDecoration> value) : this._of(value);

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
  }) : _value = null;

  /// The decoration of a decoded node: its map and its widget slots.
  const InputDecoration._decoded(
    this._value, {
    this.icon,
    this.label,
    this.prefix,
    this.prefixIcon,
    this.suffix,
    this.suffixIcon,
    this.helper,
    this.error,
    this.counter,
  }) : labelText = null,
       hintText = null,
       helperText = null,
       errorText = null,
       prefixText = null,
       suffixText = null,
       counterText = null,
       filled = null,
       fillColor = null,
       isDense = null;

  /// The label above the field.
  final String? labelText;

  /// The hint shown while the field is empty.
  final String? hintText;

  /// The help shown below the field.
  final String? helperText;

  /// The error shown below the field.
  final String? errorText;

  /// The text before the input.
  final String? prefixText;

  /// The text after the input.
  final String? suffixText;

  /// The text of the counter.
  final String? counterText;

  /// Whether the field is filled with [fillColor].
  final bool? filled;

  /// The color that fills the field.
  final Color? fillColor;

  /// Whether the field is compact.
  final bool? isDense;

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

  final Expr<Object?>? _value;

  @override
  Expr<Object?>? get _dynamic => _value;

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
final class Curve extends _Wire<Curve> {
  const Curve._(this._constant) : _dynamic = null;

  /// A computed value; the expression must result in a name of `Curves`.
  const Curve._of(Expr<Object?> this._dynamic) : _constant = null;

  /// The value of [value], computed on the device: binds the prop to the
  /// state, `env` or a parameter.
  const Curve.of(Expr<Curve> value) : this._of(value);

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
