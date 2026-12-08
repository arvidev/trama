/// The type of a prop, argument or screen parameter. Only constant values
/// are checked: a value that comes from an expression is only known at run
/// time and passes.
///
/// | Constant | JSON | Accepts |
/// |---|---|---|
/// | [string] | `"string"` | a `String` |
/// | [number] | `"number"` | any `num` |
/// | [integer] | `"integer"` | an `int`, or a `double` without fraction |
/// | [boolean] | `"boolean"` | `true` or `false` |
/// | [color] | `"color"` | `#RRGGBB` or `#AARRGGBB` |
/// | [insets] | `"insets"` | a number, `[h, v]` or `[l, t, r, b]` |
/// | [list] | `"list"` | a `List` |
/// | [map] | `"map"` | a `Map` |
/// | [any] | `"any"` | anything |
/// | [PropType.oneOf] | `{"oneOf": [...]}` | one of the listed constants (the values of a Dart `enum`, by name) |
/// | [alignment] | `"alignment"` | a name of `Alignment` or `AlignmentDirectional` (`center`, `topStart`) or `[x, y]` |
/// | [duration] | `"duration"` | milliseconds, an integer >= 0 |
/// | [curve] | `"curve"` | a name of `Curves` (`easeOut`) |
/// | [textStyle] | `"textStyle"` | a name of `TextTheme` (`titleMedium`) or a map of `TextStyle` fields |
/// | [boxDecoration] | `"boxDecoration"` | a map of `BoxDecoration` fields |
/// | [shape] | `"shape"` | a map with `type` (`roundedRectangle`, `stadium`, `circle`, `continuousRectangle`, `beveledRectangle`) |
/// | [borderRadius] | `"borderRadius"` | a number or a map of corners |
/// | [borderSide] | `"borderSide"` | a number (the width) or a map of `BorderSide` fields |
/// | [boxShadow] | `"boxShadow"` | a map of `BoxShadow` fields |
/// | [gradient] | `"gradient"` | a map with `type` (`linear`, `radial`, `sweep`) and `colors` |
/// | [constraints] | `"constraints"` | a map of `minWidth`, `maxWidth`, `minHeight`, `maxHeight` |
/// | [offset] | `"offset"` | `[x, y]` |
/// | [size] | `"size"` | `[width, height]` |
/// | [icon] | `"icon"` | the fields of Flutter's `IconData`: `{"codePoint": 57669, "fontFamily": "MaterialIcons"}`, plus `fontPackage` and `matchTextDirection` when set |
/// | [image] | `"image"` | a URL or an asset name |
/// | [buttonStyle] | `"buttonStyle"` | a map of `ButtonStyle` fields, each a value or a map by state |
/// | [inputDecoration] | `"inputDecoration"` | a map of the non-widget fields of `InputDecoration` |
/// | [dateTime] | `"dateTime"` | an ISO 8601 text (`2020-01-01`) |
/// | [timeOfDay] | `"timeOfDay"` | `"HH:mm"` |
/// | [locale] | `"locale"` | a BCP 47 tag (`pt-BR`) |
/// | [fontWeight] | `"fontWeight"` | a name of `FontWeight` (`w600`, `bold`) or a multiple of 100 |
/// | [matrix4] | `"matrix4"` | a list of 16 numbers, column by column |
/// | [rect] | `"rect"` | `[left, top, right, bottom]` |
/// | [relativeRect] | `"relativeRect"` | `[left, top, right, bottom]`, the distances from each edge |
/// | [scrollPhysics] | `"scrollPhysics"` | `neverScrollable`, `alwaysScrollable`, `bouncing`, `clamping`, `page` or `rangeMaintaining` |
/// | [scrollCacheExtent] | `"scrollCacheExtent"` | pixels, or `{"pixels": n}` or `{"viewport": n}` |
/// | [strutStyle] | `"strutStyle"` | a map of `StrutStyle` fields |
/// | [textHeightBehavior] | `"textHeightBehavior"` | a map of `TextHeightBehavior` fields |
/// | [shadows] | `"shadows"` | a list of maps of `Shadow` fields |
/// | [bytes] | `"bytes"` | the bytes in base64 |
/// | [gridDelegate] | `"gridDelegate"` | a map with `crossAxisCount` or `maxCrossAxisExtent`, and the spacings |
/// | [iconTheme] | `"iconTheme"` | a map of `IconThemeData` fields |
/// | [systemUiOverlayStyle] | `"systemUiOverlayStyle"` | `light`, `dark` or a map of `SystemUiOverlayStyle` fields |
/// | [animationStyle] | `"animationStyle"` | `noAnimation` or a map of `duration`, `reverseDuration`, `curve` and `reverseCurve` |
/// | [node] | `"node"` | a node of the protocol (`{"type": ...}` or `{"use": ...}`), only as an action argument |
/// | [PropType.states] | `{"states": <type>}` | a value of the type, or a map by widget state (`default`, `pressed`, `hovered`, `focused`, `disabled`, `selected`, `error`) |
///
/// Every type accepts `null`, the same as a missing value; use
/// `Prop(required: true)` to demand one.
///
/// ```dart
/// const size = PropType.oneOf(['small', 'large']);
/// size.accepts('small'); // true
/// size.accepts('huge'); // false
/// PropType.integer.accepts(2.0); // true
/// PropType.fromJson('color') == PropType.color; // true
/// ```
sealed class PropType {
  /// Base constructor for the subtypes.
  const PropType();

  /// A string.
  static const PropType string = StringType._();

  /// Any number.
  static const PropType number = NumberType._();

  /// An integral number.
  static const PropType integer = IntegerType._();

  /// `true` or `false`.
  static const PropType boolean = BooleanType._();

  /// A color string, `#RRGGBB` or `#AARRGGBB`.
  static const PropType color = ColorType._();

  /// A number, or a list of 2 or 4 numbers.
  static const PropType insets = InsetsType._();

  /// A list.
  static const PropType list = ListType._();

  /// A map.
  static const PropType map = MapType._();

  /// Any value.
  static const PropType any = AnyType._();

  /// One of the given constant [values].
  const factory PropType.oneOf(List<Object> values) = OneOfType;

  /// A `WidgetStateProperty` of [value]: a single value of that type, or a
  /// map from widget state (`default`, `pressed`, `hovered`, `focused`,
  /// `disabled`, `selected`, `error`) to a value.
  const factory PropType.states(PropType value) = StatesType;

  /// An `AlignmentGeometry`: a name of `Alignment` (`topLeft`, `center`) or
  /// of `AlignmentDirectional` (`topStart`, `centerEnd`), or `[x, y]` with
  /// both from -1 to 1.
  static const PropType alignment = ValueType._(
    'alignment',
    _isAlignment,
    ['string', 'array'],
  );

  /// A `Duration` in milliseconds: an integer >= 0.
  static const PropType duration = ValueType._(
    'duration',
    _isDuration,
    ['integer'],
  );

  /// A `Curve`: the name of a constant of `Curves`, such as `easeOut`.
  static const PropType curve = ValueType._('curve', _isCurve, ['string']);

  /// A `TextStyle`: the name of a `TextTheme` style (`titleMedium`) or a
  /// map of `TextStyle` fields (`color`, `fontSize`, `fontWeight`...). A map
  /// may name a `TextTheme` style in `theme` to start from it.
  static const PropType textStyle = ValueType._(
    'textStyle',
    _isTextStyle,
    ['string', 'object'],
  );

  /// A `BoxDecoration`: a map of `color`, `border`, `borderRadius`,
  /// `boxShadow` (a list), `gradient` and `shape` (`rectangle`, `circle`).
  static const PropType boxDecoration = ValueType._(
    'boxDecoration',
    _isBoxDecoration,
    ['object'],
  );

  /// A `ShapeBorder` (or `OutlinedBorder`): a map with `type`
  /// (`roundedRectangle`, `stadium`, `circle`, `continuousRectangle`,
  /// `beveledRectangle`), `borderRadius` and `side`.
  static const PropType shape = ValueType._('shape', _isShape, ['object']);

  /// A `BorderRadius`: a number (every corner) or a map of corners
  /// (`topLeft`, `topRight`, `bottomLeft`, `bottomRight` or the
  /// directional `topStart`, `topEnd`, `bottomStart`, `bottomEnd`).
  static const PropType borderRadius = ValueType._(
    'borderRadius',
    _isBorderRadius,
    ['number', 'object'],
  );

  /// A `BorderSide`: a number (the width) or a map of `color`, `width`,
  /// `style` (`solid`, `none`) and `strokeAlign`.
  static const PropType borderSide = ValueType._(
    'borderSide',
    _isBorderSide,
    ['number', 'object'],
  );

  /// A `BoxShadow`: a map of `color`, `offset`, `blurRadius`,
  /// `spreadRadius` and `blurStyle`.
  static const PropType boxShadow = ValueType._(
    'boxShadow',
    _isBoxShadow,
    ['object'],
  );

  /// A `Gradient`: a map with `type` (`linear`, `radial`, `sweep`),
  /// `colors`, `stops`, `begin`, `end`, `center`, `radius`, `startAngle`,
  /// `endAngle` and `tileMode`.
  static const PropType gradient = ValueType._(
    'gradient',
    _isGradient,
    ['object'],
  );

  /// A `BoxConstraints`: a map of `minWidth`, `maxWidth`, `minHeight` and
  /// `maxHeight`.
  static const PropType constraints = ValueType._(
    'constraints',
    _isConstraints,
    ['object'],
  );

  /// An `Offset`: `[x, y]`.
  static const PropType offset = ValueType._('offset', _isPair, ['array']);

  /// A `Size`: `[width, height]`.
  static const PropType size = ValueType._('size', _isPair, ['array']);

  /// An `IconData`, by the fields of Flutter's `IconData`: a map with the
  /// integer `codePoint` and, when set, `fontFamily`, `fontPackage` (texts)
  /// and `matchTextDirection` (a boolean), such as
  /// `{"codePoint": 57669, "fontFamily": "MaterialIcons"}`.
  static const PropType icon = ValueType._('icon', _isIcon, ['object']);

  /// An `ImageProvider`: a URL or the name of an asset.
  static const PropType image = ValueType._('image', _isText, ['string']);

  /// A `ButtonStyle`: a map of its fields, each a value or a map by state.
  static const PropType buttonStyle = ValueType._(
    'buttonStyle',
    _isButtonStyle,
    ['object'],
  );

  /// An `InputDecoration`: a map of its fields that are not widgets
  /// (`labelText`, `hintText`, `errorText`, `filled`...). The widget fields
  /// (`label`, `prefixIcon`...) are slots of the node.
  static const PropType inputDecoration = ValueType._(
    'inputDecoration',
    _isInputDecoration,
    ['object'],
  );

  /// A `DateTime`: an ISO 8601 text, such as `2020-01-01` or
  /// `2020-01-01T08:30:00Z`.
  static const PropType dateTime = ValueType._(
    'dateTime',
    _isDateTime,
    ['string'],
  );

  /// A `TimeOfDay`: `"HH:mm"`, from `00:00` to `23:59`.
  static const PropType timeOfDay = ValueType._(
    'timeOfDay',
    _isTimeOfDay,
    ['string'],
  );

  /// A `Locale`: a BCP 47 tag, such as `pt-BR`.
  static const PropType locale = ValueType._('locale', _isLocale, ['string']);

  /// A `FontWeight`: a name (`w100` to `w900`, `normal`, `bold`) or a
  /// multiple of 100 from 100 to 900.
  static const PropType fontWeight = _fontWeight;

  /// A `Matrix4`: a list of 16 numbers, column by column, as
  /// `Matrix4.fromList`.
  static const PropType matrix4 = ValueType._('matrix4', _isMatrix4, [
    'array',
  ]);

  /// A `Rect`: `[left, top, right, bottom]`, as `Rect.fromLTRB`.
  static const PropType rect = ValueType._('rect', _isFour, ['array']);

  /// A `RelativeRect`: `[left, top, right, bottom]`, the distance from each
  /// edge of the container, as `RelativeRect.fromLTRB`.
  static const PropType relativeRect = ValueType._('relativeRect', _isFour, [
    'array',
  ]);

  /// A `ScrollPhysics`: the name of the class without `ScrollPhysics`
  /// (`neverScrollable`, `alwaysScrollable`, `bouncing`, `clamping`,
  /// `page`, `rangeMaintaining`).
  static const PropType scrollPhysics = ValueType._(
    'scrollPhysics',
    _isScrollPhysics,
    ['string'],
  );

  /// A `ScrollCacheExtent`: a number of pixels, `{"pixels": n}` or
  /// `{"viewport": n}` (a fraction of the viewport).
  static const PropType scrollCacheExtent = ValueType._(
    'scrollCacheExtent',
    _isScrollCacheExtent,
    ['number', 'object'],
  );

  /// A `StrutStyle`: a map of `fontFamily`, `fontFamilyFallback`,
  /// `fontSize`, `height`, `leadingDistribution`, `leading`, `fontWeight`,
  /// `fontStyle`, `forceStrutHeight` and `package`.
  static const PropType strutStyle = ValueType._(
    'strutStyle',
    _isStrutStyle,
    ['object'],
  );

  /// A `TextHeightBehavior`: a map of `applyHeightToFirstAscent`,
  /// `applyHeightToLastDescent` and `leadingDistribution`
  /// (`proportional`, `even`).
  static const PropType textHeightBehavior = ValueType._(
    'textHeightBehavior',
    _isTextHeightBehavior,
    ['object'],
  );

  /// A `List<Shadow>`: a list of maps of `color`, `offset` and
  /// `blurRadius`.
  static const PropType shadows = ValueType._('shadows', _isShadows, [
    'array',
  ]);

  /// A `Uint8List`: the bytes in base64, such as the `bytes` of
  /// `Image.memory`.
  static const PropType bytes = ValueType._('bytes', _isBase64, ['string']);

  /// A `SliverGridDelegate`: a map with `crossAxisCount` (a fixed number of
  /// columns) or `maxCrossAxisExtent` (columns up to that width), plus
  /// `mainAxisSpacing`, `crossAxisSpacing`, `childAspectRatio` and
  /// `mainAxisExtent`.
  static const PropType gridDelegate = ValueType._(
    'gridDelegate',
    _isGridDelegate,
    ['object'],
  );

  /// An `IconThemeData`: a map of `color`, `size`, `fill`, `weight`,
  /// `grade`, `opticalSize`, `opacity`, `shadows` and `applyTextScaling`.
  static const PropType iconTheme = ValueType._('iconTheme', _isIconTheme, [
    'object',
  ]);

  /// A `SystemUiOverlayStyle`, the look of the system bars: `light`, `dark`
  /// or a map of `statusBarColor`, `statusBarBrightness`,
  /// `statusBarIconBrightness`, `systemNavigationBarColor`,
  /// `systemNavigationBarDividerColor`,
  /// `systemNavigationBarIconBrightness`,
  /// `systemStatusBarContrastEnforced` and
  /// `systemNavigationBarContrastEnforced`; a brightness is `light` or
  /// `dark`.
  static const PropType systemUiOverlayStyle = ValueType._(
    'systemUiOverlayStyle',
    _isSystemUiOverlayStyle,
    ['string', 'object'],
  );

  /// An `AnimationStyle`: `noAnimation`, or a map of `duration`,
  /// `reverseDuration` (milliseconds), `curve` and `reverseCurve` (names
  /// of `Curves`).
  static const PropType animationStyle = ValueType._(
    'animationStyle',
    _isAnimationStyle,
    ['string', 'object'],
  );

  /// A `MenuStyle`: a map of its fields (`backgroundColor`,
  /// `shadowColor`, `surfaceTintColor`, `elevation`, `padding`,
  /// `minimumSize`, `fixedSize`, `maximumSize`, `side`, `shape`,
  /// `visualDensity` and `alignment`), each a value or a map by state, as
  /// in [buttonStyle].
  static const PropType menuStyle = ValueType._('menuStyle', _isMenuStyle, [
    'object',
  ]);

  /// A `ChipAnimationStyle`: a map of `enableAnimation`,
  /// `selectAnimation`, `avatarDrawerAnimation` and
  /// `deleteDrawerAnimation`, each an [animationStyle].
  static const PropType chipAnimationStyle = ValueType._(
    'chipAnimationStyle',
    _isChipAnimationStyle,
    ['object'],
  );

  /// The `inputFormatters` of a text field: a list of the formatters of
  /// Flutter, each a map with `type`: `digitsOnly`, `singleLineFormatter`,
  /// `allow` and `deny` (with `pattern`, a regular expression, and for
  /// `deny` an optional `replacementString`) or `lengthLimit` (with
  /// `maxLength`). A `pattern` must pass [formatterPatternProblem].
  static const PropType textInputFormatters = ValueType._(
    'textInputFormatters',
    _isTextInputFormatters,
    ['array'],
  );

  /// The longest `pattern` of a formatter of [textInputFormatters].
  static const maxFormatterPattern = 256;

  /// Why [pattern] cannot be the `pattern` of a formatter of
  /// [textInputFormatters], or `null` when it can.
  ///
  /// The pattern runs over the text of the field at every key, on the UI
  /// thread, so a pattern of the document is held to what cannot backtrack
  /// without end: at most [maxFormatterPattern] characters, a valid
  /// regular expression, no backreference, and no group repeated by `*`,
  /// `+` or `{n,}` (or `{n,m}` with `m` above 1) that itself repeats
  /// something or has a `|`, as `(a+)+` or `(a|ab)*`. A character class
  /// says the same in a safe way: `[\d.]*` instead of `(\d|\.)*`.
  ///
  /// ```dart
  /// PropType.formatterPatternProblem(r'[0-9.,]'); // null
  /// PropType.formatterPatternProblem(r'^(\d+)+$'); // 'repeats a group ...'
  /// ```
  static String? formatterPatternProblem(String pattern) {
    if (pattern.length > maxFormatterPattern) {
      return 'is longer than $maxFormatterPattern characters';
    }
    try {
      RegExp(pattern);
    } on FormatException {
      return 'is not a valid regular expression';
    }
    // Each open group: whether something inside it repeats or alternates.
    final groups = <bool>[];
    var repeats = false;
    var i = 0;
    while (i < pattern.length) {
      switch (pattern[i]) {
        case '(':
          groups.add(repeats);
          repeats = false;
          i++;
          // `(?:`, `(?=`, `(?!`, `(?<=`, `(?<!`, `(?<name>`: the `?` is
          // not a quantifier.
          if (i < pattern.length && pattern[i] == '?') i++;
        case '|':
          repeats = true;
          i++;
        case ')':
          final inner = repeats;
          repeats = groups.isEmpty ? false : groups.removeLast();
          i++;
          final (many, end) = _quantifier(pattern, i);
          if (many && inner) {
            return 'repeats a group that repeats or alternates inside, '
                'which can backtrack without end; use a character class';
          }
          repeats = repeats || many || inner;
          i = end;
        case r'\':
          if (i + 1 < pattern.length && '123456789k'.contains(pattern[i + 1])) {
            return 'has a backreference';
          }
          i += 2;
          final (many, end) = _quantifier(pattern, i);
          repeats = repeats || many;
          i = end;
        case '[':
          i++;
          if (i < pattern.length && pattern[i] == '^') i++;
          if (i < pattern.length && pattern[i] == ']') i++;
          while (i < pattern.length && pattern[i] != ']') {
            i += pattern[i] == r'\' ? 2 : 1;
          }
          i++;
          final (many, end) = _quantifier(pattern, i);
          repeats = repeats || many;
          i = end;
        default:
          i++;
          final (many, end) = _quantifier(pattern, i);
          repeats = repeats || many;
          i = end;
      }
    }
    return null;
  }

  static final _counted = RegExp(r'\{(\d+)(,(\d*))?\}');

  /// The quantifier at [start] of [pattern]: whether it repeats more than
  /// once and where it ends ([start] when there is none).
  static (bool, int) _quantifier(String pattern, int start) {
    if (start >= pattern.length) return (false, start);
    var end = start;
    var many = false;
    switch (pattern[start]) {
      case '*' || '+':
        many = true;
        end = start + 1;
      case '?':
        end = start + 1;
      case '{':
        final match = _counted.matchAsPrefix(pattern, start);
        if (match == null) return (false, start);
        final max = match[2] == null
            ? int.tryParse(match[1]!)
            : (match[3]!.isEmpty ? null : int.tryParse(match[3]!));
        many = max == null || max > 1;
        end = match.end;
      default:
        return (false, start);
    }
    // A lazy (`*?`) quantifier backtracks the same way.
    if (end < pattern.length && pattern[end] == '?') end++;
    return (many, end);
  }

  /// A node of the protocol, `{"type": ...}` or `{"use": ...}`: the content
  /// of an action such as `showDialog`. Only actions take it, and their
  /// handler gets the parsed node instead of a value.
  static const PropType node = NodeType._();

  /// The types with a name, by the name [toJson] writes.
  static const Map<String, PropType> named = {
    'string': string,
    'number': number,
    'integer': integer,
    'boolean': boolean,
    'color': color,
    'insets': insets,
    'list': list,
    'map': map,
    'any': any,
    'alignment': alignment,
    'duration': duration,
    'curve': curve,
    'textStyle': textStyle,
    'boxDecoration': boxDecoration,
    'shape': shape,
    'borderRadius': borderRadius,
    'borderSide': borderSide,
    'boxShadow': boxShadow,
    'gradient': gradient,
    'constraints': constraints,
    'offset': offset,
    'size': size,
    'icon': icon,
    'image': image,
    'buttonStyle': buttonStyle,
    'inputDecoration': inputDecoration,
    'dateTime': dateTime,
    'timeOfDay': timeOfDay,
    'locale': locale,
    'fontWeight': fontWeight,
    'matrix4': matrix4,
    'rect': rect,
    'relativeRect': relativeRect,
    'scrollPhysics': scrollPhysics,
    'scrollCacheExtent': scrollCacheExtent,
    'strutStyle': strutStyle,
    'textHeightBehavior': textHeightBehavior,
    'shadows': shadows,
    'bytes': bytes,
    'gridDelegate': gridDelegate,
    'iconTheme': iconTheme,
    'systemUiOverlayStyle': systemUiOverlayStyle,
    'animationStyle': animationStyle,
    'menuStyle': menuStyle,
    'chipAnimationStyle': chipAnimationStyle,
    'textInputFormatters': textInputFormatters,
    'node': node,
  };

  /// Reads the form written by [toJson], such as `"string"` or
  /// `{"oneOf": ["a", "b"]}`; `null` when it is not a known type.
  static PropType? fromJson(Object? json) {
    if (json is Map && json.length == 1 && json['oneOf'] is List) {
      final values = json['oneOf'] as List;
      if (values.any((value) => value == null)) return null;
      return OneOfType([for (final value in values) value as Object]);
    }
    if (json is Map && json.length == 1 && json.containsKey('states')) {
      final value = fromJson(json['states']);
      return value == null ? null : StatesType(value);
    }
    return named[json];
  }

  /// Whether the constant [value] has this type. Every type accepts `null`,
  /// the same as a missing prop.
  bool accepts(Object? value);

  /// The JSON form, such as `"string"` or `{"oneOf": [...]}`.
  Object toJson();
}

/// The type [PropType.string], `"string"`: a `String`.
final class StringType extends PropType {
  const StringType._();

  @override
  bool accepts(Object? value) => value == null || value is String;

  @override
  Object toJson() => 'string';
}

/// The type [PropType.number], `"number"`: an `int` or a `double`.
final class NumberType extends PropType {
  const NumberType._();

  @override
  bool accepts(Object? value) => value == null || value is num;

  @override
  Object toJson() => 'number';
}

/// The type [PropType.integer], `"integer"`; a double without a fractional
/// part counts, since JSON does not tell `2` from `2.0`.
final class IntegerType extends PropType {
  const IntegerType._();

  @override
  bool accepts(Object? value) =>
      value == null || value is int || (value is double && value % 1 == 0);

  @override
  Object toJson() => 'integer';
}

/// The type [PropType.boolean], `"boolean"`: `true` or `false`.
final class BooleanType extends PropType {
  const BooleanType._();

  @override
  bool accepts(Object? value) => value == null || value is bool;

  @override
  Object toJson() => 'boolean';
}

/// The type [PropType.color], `"color"`: a hex string `#RRGGBB` or
/// `#AARRGGBB` (alpha first, as `#FF5722` or `#80000000`), or a semantic
/// theme token `@<name>` (such as `@primary`, `@onSurface` or `@brand.accent`).
final class ColorType extends PropType {
  const ColorType._();

  static final _hexPattern = RegExp(r'^#([0-9a-fA-F]{6}|[0-9a-fA-F]{8})$');
  static final _tokenPattern = RegExp(
    r'^@[a-z][a-zA-Z0-9_]*(\.[a-z][a-zA-Z0-9_]*)*$',
  );

  @override
  bool accepts(Object? value) =>
      value == null ||
      (value is String &&
          (_hexPattern.hasMatch(value) || _tokenPattern.hasMatch(value)));

  @override
  Object toJson() => 'color';
}

/// The type [PropType.insets], `"insets"`: a number (every side), a list
/// of 2 numbers (`[horizontal, vertical]`) or of 4 (`[left, top, right,
/// bottom]`).
final class InsetsType extends PropType {
  const InsetsType._();

  @override
  bool accepts(Object? value) =>
      value == null ||
      value is num ||
      (value is List &&
          (value.length == 2 || value.length == 4) &&
          value.every((side) => side is num));

  @override
  Object toJson() => 'insets';
}

/// The type [PropType.list], `"list"`: any JSON list.
final class ListType extends PropType {
  const ListType._();

  @override
  bool accepts(Object? value) => value == null || value is List;

  @override
  Object toJson() => 'list';
}

/// The type [PropType.map], `"map"`: any JSON object.
final class MapType extends PropType {
  const MapType._();

  @override
  bool accepts(Object? value) => value == null || value is Map;

  @override
  Object toJson() => 'map';
}

/// The type [PropType.any], `"any"`: every value, unchecked.
final class AnyType extends PropType {
  const AnyType._();

  @override
  bool accepts(Object? value) => true;

  @override
  Object toJson() => 'any';
}

/// One of a fixed set of constant values, such as `{"oneOf": ["a", "b"]}`;
/// created with [PropType.oneOf]. Values may be strings, numbers or
/// booleans, as the `weight` of `text` (`"bold"` or `700`).
final class OneOfType extends PropType {
  /// Accepts only [values].
  const OneOfType(this.values);

  /// The accepted values.
  final List<Object> values;

  @override
  bool accepts(Object? value) => value == null || values.contains(value);

  @override
  Object toJson() => {'oneOf': values};
}

/// A value type of Flutter with a single JSON form, such as
/// [PropType.alignment] or [PropType.textStyle]; checked by the rules
/// described on each constant of [PropType].
final class ValueType extends PropType {
  const ValueType._(this.name, this._test, this.jsonTypes);

  /// The name written by [toJson], such as `alignment`.
  final String name;

  final bool Function(Object value) _test;

  /// The JSON Schema types the value may have, such as `string` and
  /// `array`.
  final List<String> jsonTypes;

  @override
  bool accepts(Object? value) => value == null || _test(value);

  @override
  Object toJson() => name;
}

/// The type of a `WidgetStateProperty` of [value], created with
/// [PropType.states]: a value of [value], or a map from widget state to a
/// value, such as `{"default": "@primary", "disabled": "#9E9E9E"}`.
final class StatesType extends PropType {
  /// Accepts a value of [value], or a map by state.
  const StatesType(this.value);

  /// The type of each value.
  final PropType value;

  /// The widget states a map may name; `default` is the value of every
  /// state not listed.
  static const states = [
    'default',
    'pressed',
    'hovered',
    'focused',
    'disabled',
    'selected',
    'error',
  ];

  /// Whether [map] is a map by state: every key is one of [states].
  static bool isStateMap(Object? map) =>
      map is Map &&
      map.isNotEmpty &&
      map.keys.every((key) => states.contains(key));

  @override
  bool accepts(Object? value) {
    if (value == null) return true;
    if (isStateMap(value)) {
      return (value as Map).values.every(this.value.accepts);
    }
    return this.value.accepts(value);
  }

  @override
  Object toJson() => {'states': value.toJson()};
}

/// The type [PropType.node], `"node"`: a node of the protocol, a map with
/// a `type` or a `use`. Its contract is checked as any other node.
final class NodeType extends PropType {
  const NodeType._();

  @override
  bool accepts(Object? value) =>
      value == null ||
      (value is Map && (value['type'] is String || value['use'] is String));

  @override
  Object toJson() => 'node';
}

/// The names of the alignments [PropType.alignment] accepts: those of
/// `Alignment` and of `AlignmentDirectional`.
const alignmentNames = [
  'topLeft',
  'topCenter',
  'topRight',
  'centerLeft',
  'center',
  'centerRight',
  'bottomLeft',
  'bottomCenter',
  'bottomRight',
  'topStart',
  'topEnd',
  'centerStart',
  'centerEnd',
  'bottomStart',
  'bottomEnd',
];

/// The names of the constants of `Curves` that [PropType.curve] accepts.
const curveNames = [
  'linear',
  'decelerate',
  'fastLinearToSlowEaseIn',
  'fastEaseInToSlowEaseOut',
  'ease',
  'easeIn',
  'easeInToLinear',
  'easeInSine',
  'easeInQuad',
  'easeInCubic',
  'easeInQuart',
  'easeInQuint',
  'easeInExpo',
  'easeInCirc',
  'easeInBack',
  'easeOut',
  'linearToEaseOut',
  'easeOutSine',
  'easeOutQuad',
  'easeOutCubic',
  'easeOutQuart',
  'easeOutQuint',
  'easeOutExpo',
  'easeOutCirc',
  'easeOutBack',
  'easeInOut',
  'easeInOutSine',
  'easeInOutQuad',
  'easeInOutCubic',
  'easeInOutCubicEmphasized',
  'easeInOutQuart',
  'easeInOutQuint',
  'easeInOutExpo',
  'easeInOutCirc',
  'easeInOutBack',
  'fastOutSlowIn',
  'slowMiddle',
  'bounceIn',
  'bounceOut',
  'bounceInOut',
  'elasticIn',
  'elasticOut',
  'elasticInOut',
];

/// The names of the `FontWeight` constants a [PropType.textStyle] accepts
/// in `fontWeight` (a multiple of 100 from 100 to 900 is accepted too).
const fontWeightNames = [
  'w100',
  'w200',
  'w300',
  'w400',
  'w500',
  'w600',
  'w700',
  'w800',
  'w900',
  'normal',
  'bold',
];

/// The names of the `TextTheme` styles a [PropType.textStyle] accepts as
/// text or in `theme`.
const textThemeNames = [
  'displayLarge',
  'displayMedium',
  'displaySmall',
  'headlineLarge',
  'headlineMedium',
  'headlineSmall',
  'titleLarge',
  'titleMedium',
  'titleSmall',
  'bodyLarge',
  'bodyMedium',
  'bodySmall',
  'labelLarge',
  'labelMedium',
  'labelSmall',
];

bool _isNumber(Object? value) => value is num;

bool _isText(Object value) => value is String;

bool _isIcon(Object value) =>
    value is Map &&
    value['codePoint'] is int &&
    (value['codePoint'] as int) >= 0 &&
    value.keys.every(
      (key) => switch (key) {
        'codePoint' => true,
        'fontFamily' || 'fontPackage' => value[key] is String,
        'matchTextDirection' => value[key] is bool,
        _ => false,
      },
    );

bool _isPair(Object value) =>
    value is List && value.length == 2 && value.every(_isNumber);

bool _isAlignment(Object value) =>
    (value is String && alignmentNames.contains(value)) ||
    (_isPair(value) &&
        (value as List).every((part) => (part as num).abs() <= 1));

bool _isDuration(Object value) =>
    PropType.integer.accepts(value) && (value as num) >= 0;

bool _isCurve(Object value) => value is String && curveNames.contains(value);

/// Whether [value] is a map whose keys are all in [fields] and whose values
/// are accepted by their types.
bool _fields(Object value, Map<String, PropType> fields) =>
    value is Map &&
    value.entries.every((entry) {
      final type = fields[entry.key];
      return type != null && type.accepts(entry.value);
    });

bool _isFontWeight(Object value) =>
    (value is String && fontWeightNames.contains(value)) ||
    (value is int && value >= 100 && value <= 900 && value % 100 == 0);

const _fontWeight = ValueType._('fontWeight', _isFontWeight, [
  'string',
  'integer',
]);

const _textStyleFields = <String, PropType>{
  'theme': PropType.oneOf(textThemeNames),
  'inherit': PropType.boolean,
  'color': PropType.color,
  'backgroundColor': PropType.color,
  'fontSize': PropType.number,
  'fontWeight': _fontWeight,
  'fontStyle': PropType.oneOf(['normal', 'italic']),
  'letterSpacing': PropType.number,
  'wordSpacing': PropType.number,
  'height': PropType.number,
  'decoration': PropType.oneOf([
    'none',
    'underline',
    'overline',
    'lineThrough',
  ]),
  'decorationColor': PropType.color,
  'decorationStyle': PropType.oneOf([
    'solid',
    'double',
    'dotted',
    'dashed',
    'wavy',
  ]),
  'decorationThickness': PropType.number,
  'fontFamily': PropType.string,
  'fontFamilyFallback': PropType.list,
  'package': PropType.string,
  'overflow': PropType.oneOf(['clip', 'fade', 'ellipsis', 'visible']),
};

bool _isTextStyle(Object value) =>
    (value is String && textThemeNames.contains(value)) ||
    _fields(value, _textStyleFields);

const _corners = [
  'topLeft',
  'topRight',
  'bottomLeft',
  'bottomRight',
  'topStart',
  'topEnd',
  'bottomStart',
  'bottomEnd',
];

bool _isBorderRadius(Object value) =>
    (value is num && value >= 0) ||
    (value is Map &&
        value.entries.every(
          (entry) =>
              _corners.contains(entry.key) &&
              entry.value is num &&
              (entry.value as num) >= 0,
        ));

const _borderSideFields = <String, PropType>{
  'color': PropType.color,
  'width': PropType.number,
  'style': PropType.oneOf(['solid', 'none']),
  'strokeAlign': PropType.number,
};

bool _isBorderSide(Object value) =>
    (value is num && value >= 0) || _fields(value, _borderSideFields);

const _sides = ['top', 'right', 'bottom', 'left', 'start', 'end'];

bool _isBorder(Object value) =>
    _isBorderSide(value) ||
    (value is Map &&
        value.isNotEmpty &&
        value.entries.every(
          (entry) =>
              _sides.contains(entry.key) &&
              entry.value != null &&
              _isBorderSide(entry.value as Object),
        ));

const _border = ValueType._('border', _isBorder, ['number', 'object']);

const _boxShadowFields = <String, PropType>{
  'color': PropType.color,
  'offset': PropType.offset,
  'blurRadius': PropType.number,
  'spreadRadius': PropType.number,
  'blurStyle': PropType.oneOf(['normal', 'solid', 'outer', 'inner']),
};

bool _isBoxShadow(Object value) => _fields(value, _boxShadowFields);

bool _isColors(Object value) =>
    value is List && value.every((color) => PropType.color.accepts(color));

bool _isNumbers(Object value) => value is List && value.every(_isNumber);

const _colors = ValueType._('colors', _isColors, ['array']);

const _numbers = ValueType._('numbers', _isNumbers, ['array']);

const _gradientFields = <String, PropType>{
  'type': PropType.oneOf(['linear', 'radial', 'sweep']),
  'colors': _colors,
  'stops': _numbers,
  'begin': PropType.alignment,
  'end': PropType.alignment,
  'center': PropType.alignment,
  'radius': PropType.number,
  'focal': PropType.alignment,
  'focalRadius': PropType.number,
  'startAngle': PropType.number,
  'endAngle': PropType.number,
  'tileMode': PropType.oneOf(['clamp', 'repeated', 'mirror', 'decal']),
};

bool _isGradient(Object value) =>
    _fields(value, _gradientFields) &&
    (value as Map)['type'] != null &&
    value['colors'] != null;

bool _isBoxShadows(Object value) =>
    value is List &&
    value.every((shadow) => shadow != null && _isBoxShadow(shadow as Object));

const _boxShadows = ValueType._('boxShadows', _isBoxShadows, ['array']);

const _boxDecorationFields = <String, PropType>{
  'color': PropType.color,
  'border': _border,
  'borderRadius': PropType.borderRadius,
  'boxShadow': _boxShadows,
  'gradient': PropType.gradient,
  'shape': PropType.oneOf(['rectangle', 'circle']),
};

bool _isBoxDecoration(Object value) => _fields(value, _boxDecorationFields);

const _shapeFields = <String, PropType>{
  'type': PropType.oneOf([
    'roundedRectangle',
    'stadium',
    'circle',
    'continuousRectangle',
    'beveledRectangle',
  ]),
  'borderRadius': PropType.borderRadius,
  'side': PropType.borderSide,
};

bool _isShape(Object value) =>
    _fields(value, _shapeFields) && (value as Map)['type'] != null;

const _constraintFields = <String, PropType>{
  'minWidth': PropType.number,
  'maxWidth': PropType.number,
  'minHeight': PropType.number,
  'maxHeight': PropType.number,
};

bool _isConstraints(Object value) => _fields(value, _constraintFields);

const _buttonStyleFields = <String, PropType>{
  'textStyle': PropType.states(PropType.textStyle),
  'backgroundColor': PropType.states(PropType.color),
  'foregroundColor': PropType.states(PropType.color),
  'overlayColor': PropType.states(PropType.color),
  'shadowColor': PropType.states(PropType.color),
  'surfaceTintColor': PropType.states(PropType.color),
  'iconColor': PropType.states(PropType.color),
  'elevation': PropType.states(PropType.number),
  'padding': PropType.states(PropType.insets),
  'minimumSize': PropType.states(PropType.size),
  'fixedSize': PropType.states(PropType.size),
  'maximumSize': PropType.states(PropType.size),
  'iconSize': PropType.states(PropType.number),
  'side': PropType.states(PropType.borderSide),
  'shape': PropType.states(PropType.shape),
  'tapTargetSize': PropType.oneOf(['padded', 'shrinkWrap']),
  'animationDuration': PropType.duration,
  'enableFeedback': PropType.boolean,
  'alignment': PropType.alignment,
  'iconAlignment': PropType.oneOf(['start', 'end']),
};

bool _isButtonStyle(Object value) => _fields(value, _buttonStyleFields);

const _inputBorder = ValueType._('inputBorder', _isInputBorder, ['object']);

bool _isInputBorder(Object value) => _fields(value, const {
  'type': PropType.oneOf(['outline', 'underline', 'none']),
  'borderRadius': PropType.borderRadius,
  'borderSide': PropType.borderSide,
  'gapPadding': PropType.number,
});

const _inputDecorationFields = <String, PropType>{
  'labelText': PropType.string,
  'labelStyle': PropType.textStyle,
  'floatingLabelStyle': PropType.textStyle,
  'helperText': PropType.string,
  'helperStyle': PropType.textStyle,
  'helperMaxLines': PropType.integer,
  'hintText': PropType.string,
  'hintStyle': PropType.textStyle,
  'hintMaxLines': PropType.integer,
  'errorText': PropType.string,
  'errorStyle': PropType.textStyle,
  'errorMaxLines': PropType.integer,
  'floatingLabelBehavior': PropType.oneOf(['never', 'auto', 'always']),
  'isCollapsed': PropType.boolean,
  'isDense': PropType.boolean,
  'contentPadding': PropType.insets,
  'prefixText': PropType.string,
  'prefixStyle': PropType.textStyle,
  'prefixIconColor': PropType.color,
  'suffixText': PropType.string,
  'suffixStyle': PropType.textStyle,
  'suffixIconColor': PropType.color,
  'counterText': PropType.string,
  'counterStyle': PropType.textStyle,
  'filled': PropType.boolean,
  'fillColor': PropType.color,
  'focusColor': PropType.color,
  'hoverColor': PropType.color,
  'iconColor': PropType.color,
  'border': _inputBorder,
  'enabledBorder': _inputBorder,
  'focusedBorder': _inputBorder,
  'errorBorder': _inputBorder,
  'focusedErrorBorder': _inputBorder,
  'disabledBorder': _inputBorder,
  'enabled': PropType.boolean,
  'semanticCounterText': PropType.string,
  'alignLabelWithHint': PropType.boolean,
  'constraints': PropType.constraints,
};

bool _isInputDecoration(Object value) => _fields(value, _inputDecorationFields);

final _date = RegExp(r'^\d{4}-\d{2}-\d{2}');

bool _isDateTime(Object value) =>
    value is String &&
    _date.hasMatch(value) &&
    DateTime.tryParse(value) != null;

final _time = RegExp(r'^([01]\d|2[0-3]):[0-5]\d$');

bool _isTimeOfDay(Object value) => value is String && _time.hasMatch(value);

final _localeTag = RegExp(r'^[a-zA-Z]{2,3}(-[a-zA-Z0-9]{2,8})*$');

bool _isLocale(Object value) => value is String && _localeTag.hasMatch(value);

bool _isMatrix4(Object value) =>
    value is List && value.length == 16 && value.every(_isNumber);

bool _isFour(Object value) =>
    value is List && value.length == 4 && value.every(_isNumber);

/// The names [PropType.scrollPhysics] accepts.
const scrollPhysicsNames = [
  'neverScrollable',
  'alwaysScrollable',
  'bouncing',
  'clamping',
  'page',
  'rangeMaintaining',
];

bool _isScrollPhysics(Object value) =>
    value is String && scrollPhysicsNames.contains(value);

bool _isScrollCacheExtent(Object value) =>
    (value is num && value >= 0) ||
    (value is Map &&
        value.length == 1 &&
        (value.keys.single == 'pixels' || value.keys.single == 'viewport') &&
        value.values.single is num &&
        (value.values.single as num) >= 0);

const _leadingDistribution = PropType.oneOf(['proportional', 'even']);

bool _isStrutStyle(Object value) => _fields(value, const {
  'fontFamily': PropType.string,
  'fontFamilyFallback': PropType.list,
  'fontSize': PropType.number,
  'height': PropType.number,
  'leadingDistribution': _leadingDistribution,
  'leading': PropType.number,
  'fontWeight': _fontWeight,
  'fontStyle': PropType.oneOf(['normal', 'italic']),
  'forceStrutHeight': PropType.boolean,
  'package': PropType.string,
});

bool _isTextHeightBehavior(Object value) => _fields(value, const {
  'applyHeightToFirstAscent': PropType.boolean,
  'applyHeightToLastDescent': PropType.boolean,
  'leadingDistribution': _leadingDistribution,
});

bool _isShadows(Object value) =>
    value is List &&
    value.every(
      (shadow) =>
          shadow != null &&
          _fields(shadow as Object, const {
            'color': PropType.color,
            'offset': PropType.offset,
            'blurRadius': PropType.number,
          }),
    );

final _base64 = RegExp(r'^[A-Za-z0-9+/]*={0,2}$');

bool _isBase64(Object value) =>
    value is String && value.length % 4 == 0 && _base64.hasMatch(value);

bool _isGridDelegate(Object value) {
  if (!_fields(value, const {
    'crossAxisCount': PropType.integer,
    'maxCrossAxisExtent': PropType.number,
    'mainAxisSpacing': PropType.number,
    'crossAxisSpacing': PropType.number,
    'childAspectRatio': PropType.number,
    'mainAxisExtent': PropType.number,
  })) {
    return false;
  }
  final map = value as Map;
  return (map['crossAxisCount'] == null) != (map['maxCrossAxisExtent'] == null);
}

bool _isIconTheme(Object value) => _fields(value, const {
  'color': PropType.color,
  'size': PropType.number,
  'fill': PropType.number,
  'weight': PropType.number,
  'grade': PropType.number,
  'opticalSize': PropType.number,
  'opacity': PropType.number,
  'shadows': PropType.shadows,
  'applyTextScaling': PropType.boolean,
});

const _brightness = PropType.oneOf(['light', 'dark']);

bool _isSystemUiOverlayStyle(Object value) =>
    value == 'light' ||
    value == 'dark' ||
    _fields(value, const {
      'statusBarColor': PropType.color,
      'statusBarBrightness': _brightness,
      'statusBarIconBrightness': _brightness,
      'systemNavigationBarColor': PropType.color,
      'systemNavigationBarDividerColor': PropType.color,
      'systemNavigationBarIconBrightness': _brightness,
      'systemStatusBarContrastEnforced': PropType.boolean,
      'systemNavigationBarContrastEnforced': PropType.boolean,
    });

bool _isAnimationStyle(Object value) =>
    value == 'noAnimation' ||
    _fields(value, const {
      'duration': PropType.duration,
      'reverseDuration': PropType.duration,
      'curve': PropType.curve,
      'reverseCurve': PropType.curve,
    });

bool _isMenuStyle(Object value) => _fields(value, const {
  'backgroundColor': PropType.states(PropType.color),
  'shadowColor': PropType.states(PropType.color),
  'surfaceTintColor': PropType.states(PropType.color),
  'elevation': PropType.states(PropType.number),
  'padding': PropType.states(PropType.insets),
  'minimumSize': PropType.states(PropType.size),
  'fixedSize': PropType.states(PropType.size),
  'maximumSize': PropType.states(PropType.size),
  'side': PropType.states(PropType.borderSide),
  'shape': PropType.states(PropType.shape),
  'visualDensity': PropType.oneOf([
    'standard',
    'comfortable',
    'compact',
    'adaptivePlatformDensity',
  ]),
  'alignment': PropType.alignment,
});

bool _isChipAnimationStyle(Object value) => _fields(value, const {
  'enableAnimation': PropType.animationStyle,
  'selectAnimation': PropType.animationStyle,
  'avatarDrawerAnimation': PropType.animationStyle,
  'deleteDrawerAnimation': PropType.animationStyle,
});

bool _isTextInputFormatters(Object value) =>
    value is List && value.every(_isTextInputFormatter);

bool _isTextInputFormatter(Object? value) {
  if (value is! Map) return false;
  final pattern = value['pattern'];
  bool regex() =>
      pattern is String && PropType.formatterPatternProblem(pattern) == null;

  return switch (value['type']) {
    'digitsOnly' || 'singleLineFormatter' => value.length == 1,
    'allow' => value.length == 2 && regex(),
    'deny' =>
      regex() &&
          value.keys.every(
            (key) =>
                key == 'type' || key == 'pattern' || key == 'replacementString',
          ) &&
          (value['replacementString'] == null ||
              value['replacementString'] is String),
    'lengthLimit' =>
      value.length == 2 &&
          value['maxLength'] is int &&
          (value['maxLength'] as int) >= -1,
    _ => false,
  };
}
