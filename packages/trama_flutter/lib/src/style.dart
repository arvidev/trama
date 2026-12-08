import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:trama_core/trama.dart' show PropType;

import 'theme.dart';

/// Conversions from the style values of the protocol to `flutter/widgets`
/// types, shared by every component catalog (Material, Cupertino or a design
/// system of your own).
///
/// Each method returns `null` (or the default noted) for a value it does not
/// understand, so a builder can pass the result straight to a widget:
///
/// ```dart
/// @override
/// Widget build(BuildContext context, shop.Panel node, TramaBuildScope s) =>
///     Container(
///       padding: TramaStyle.insets(s.raw(node.padding)),
///       color: TramaStyle.colorOf(context, s.raw(node.color)),
///       alignment: TramaStyle.alignment(s.raw(node.alignment)),
///       child: s.child(node.child),
///     );
/// ```
///
/// Read your own props with the same `PropType`s as the classes of
/// `package:trama` (`r.alignment`, `r.duration`, `r.enumValue` with a Dart
/// enum), and these helpers convert them; [TramaValues] reads the
/// composite ones, whose colors may be theme tokens.
abstract final class TramaStyle {
  /// The JSON form of [color], `#AARRGGBB`: what [color] reads back. For
  /// code of the app that hands a Flutter color to the protocol, such as
  /// the options of a presentation.
  ///
  /// ```dart
  /// TramaStyle.hex(const Color(0x80000000)); // #80000000
  /// ```
  static String hex(Color color) =>
      '#${color.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase()}';

  /// Parses `#RRGGBB`, `#AARRGGBB`, or a semantic token `@<name>` looked up in
  /// [tokens].
  static Color? color(Object? value, {Map<String, Color>? tokens}) {
    if (value is! String) return null;
    if (value.startsWith('@')) {
      return tokens?[value.substring(1)];
    }
    if (!value.startsWith('#')) return null;
    final hex = value.substring(1);
    final parsed = int.tryParse(hex, radix: 16);
    if (parsed == null) return null;
    if (hex.length == 6) return Color(0xFF000000 | parsed);
    if (hex.length == 8) return Color(parsed);
    return null;
  }

  /// Resolves a hex color (`#RRGGBB` / `#AARRGGBB`) or semantic token
  /// (`@<name>`) using the nearest [TramaTheme] above [context], falling back
  /// to [fallback] if the token is not overridden in [TramaTheme].
  static Color? colorOf(
    BuildContext context,
    Object? value, {
    Map<String, Color>? fallback,
  }) {
    if (value is! String) return null;
    if (!value.startsWith('@')) return color(value);
    final key = value.substring(1);
    return TramaTheme.maybeOf(context)?.colors[key] ?? fallback?[key];
  }

  /// Resolves a semantic typography [token] (such as `'headlineMedium'` or
  /// `'@headlineMedium'`) using the nearest [TramaTheme] above [context],
  /// falling back to [fallback].
  static TextStyle? textStyleOf(
    BuildContext context,
    String? token, {
    Map<String, TextStyle>? fallback,
  }) {
    if (token == null || token.isEmpty) return null;
    final key = token.startsWith('@') ? token.substring(1) : token;
    return TramaTheme.maybeOf(context)?.textStyles[key] ?? fallback?[key];
  }

  /// A number (all sides), `[horizontal, vertical]` or
  /// `[left, top, right, bottom]`. The four sides are physical, as the
  /// protocol defines them: `left` stays on the left in right-to-left
  /// languages.
  static EdgeInsets? insets(Object? value) {
    if (value is num) return EdgeInsets.all(value.toDouble());
    if (value is! List) return null;
    final sides = [
      for (final side in value) side is num ? side.toDouble() : 0.0,
    ];
    if (sides.length == 2) {
      return EdgeInsets.symmetric(horizontal: sides[0], vertical: sides[1]);
    }
    if (sides.length == 4) {
      return EdgeInsets.fromLTRB(sides[0], sides[1], sides[2], sides[3]);
    }
    return null;
  }

  /// The value of the enum [values] named [name] (the JSON writes enums
  /// by value name, as `"clipBehavior": "hardEdge"`), or `null`.
  ///
  /// ```dart
  /// TramaStyle.enumValue(Clip.values, c.value('clipBehavior')) ?? Clip.none
  /// ```
  static T? enumValue<T extends Enum>(List<T> values, Object? name) {
    if (name is! String) return null;
    for (final value in values) {
      if (value.name == name) return value;
    }
    return null;
  }

  /// A name of `Alignment` (`topLeft`, `center`) or of
  /// `AlignmentDirectional` (`topStart`, `centerEnd`), or `[x, y]`.
  static AlignmentGeometry? alignment(Object? value) {
    if (value is List && value.length == 2 && value.every((v) => v is num)) {
      return Alignment(
        (value[0] as num).toDouble(),
        (value[1] as num).toDouble(),
      );
    }
    return switch (value) {
      'topLeft' => Alignment.topLeft,
      'topCenter' => Alignment.topCenter,
      'topRight' => Alignment.topRight,
      'centerLeft' => Alignment.centerLeft,
      'center' => Alignment.center,
      'centerRight' => Alignment.centerRight,
      'bottomLeft' => Alignment.bottomLeft,
      'bottomCenter' => Alignment.bottomCenter,
      'bottomRight' => Alignment.bottomRight,
      'topStart' => AlignmentDirectional.topStart,
      'topEnd' => AlignmentDirectional.topEnd,
      'centerStart' => AlignmentDirectional.centerStart,
      'centerEnd' => AlignmentDirectional.centerEnd,
      'bottomStart' => AlignmentDirectional.bottomStart,
      'bottomEnd' => AlignmentDirectional.bottomEnd,
      _ => null,
    };
  }

  /// Milliseconds as a [Duration].
  static Duration? duration(Object? value) =>
      value is num && value >= 0 ? Duration(milliseconds: value.round()) : null;

  /// An `AnimationStyle`: `noAnimation`, or a map of `duration`,
  /// `reverseDuration` (milliseconds), `curve` and `reverseCurve`.
  static AnimationStyle? animationStyle(Object? value) => switch (value) {
    'noAnimation' => AnimationStyle.noAnimation,
    final Map<Object?, Object?> map => AnimationStyle(
      duration: duration(map['duration']),
      reverseDuration: duration(map['reverseDuration']),
      curve: curve(map['curve']),
      reverseCurve: curve(map['reverseCurve']),
    ),
    _ => null,
  };

  /// A name of `Curves`, such as `easeOut`.
  static Curve? curve(Object? value) => switch (value) {
    'linear' => Curves.linear,
    'decelerate' => Curves.decelerate,
    'fastLinearToSlowEaseIn' => Curves.fastLinearToSlowEaseIn,
    'fastEaseInToSlowEaseOut' => Curves.fastEaseInToSlowEaseOut,
    'ease' => Curves.ease,
    'easeIn' => Curves.easeIn,
    'easeInToLinear' => Curves.easeInToLinear,
    'easeInSine' => Curves.easeInSine,
    'easeInQuad' => Curves.easeInQuad,
    'easeInCubic' => Curves.easeInCubic,
    'easeInQuart' => Curves.easeInQuart,
    'easeInQuint' => Curves.easeInQuint,
    'easeInExpo' => Curves.easeInExpo,
    'easeInCirc' => Curves.easeInCirc,
    'easeInBack' => Curves.easeInBack,
    'easeOut' => Curves.easeOut,
    'linearToEaseOut' => Curves.linearToEaseOut,
    'easeOutSine' => Curves.easeOutSine,
    'easeOutQuad' => Curves.easeOutQuad,
    'easeOutCubic' => Curves.easeOutCubic,
    'easeOutQuart' => Curves.easeOutQuart,
    'easeOutQuint' => Curves.easeOutQuint,
    'easeOutExpo' => Curves.easeOutExpo,
    'easeOutCirc' => Curves.easeOutCirc,
    'easeOutBack' => Curves.easeOutBack,
    'easeInOut' => Curves.easeInOut,
    'easeInOutSine' => Curves.easeInOutSine,
    'easeInOutQuad' => Curves.easeInOutQuad,
    'easeInOutCubic' => Curves.easeInOutCubic,
    'easeInOutCubicEmphasized' => Curves.easeInOutCubicEmphasized,
    'easeInOutQuart' => Curves.easeInOutQuart,
    'easeInOutQuint' => Curves.easeInOutQuint,
    'easeInOutExpo' => Curves.easeInOutExpo,
    'easeInOutCirc' => Curves.easeInOutCirc,
    'easeInOutBack' => Curves.easeInOutBack,
    'fastOutSlowIn' => Curves.fastOutSlowIn,
    'slowMiddle' => Curves.slowMiddle,
    'bounceIn' => Curves.bounceIn,
    'bounceOut' => Curves.bounceOut,
    'bounceInOut' => Curves.bounceInOut,
    'elasticIn' => Curves.elasticIn,
    'elasticOut' => Curves.elasticOut,
    'elasticInOut' => Curves.elasticInOut,
    _ => null,
  };

  /// A name of `FontWeight` (`w100` to `w900`, `normal`, `bold`) or a
  /// multiple of 100.
  static FontWeight? fontWeight(Object? value) {
    final index = switch (value) {
      'normal' => 3,
      'bold' => 6,
      final String name when name.length == 4 && name.startsWith('w') =>
        (int.tryParse(name.substring(1)) ?? 0) ~/ 100 - 1,
      final int weight => weight ~/ 100 - 1,
      _ => -1,
    };
    return index >= 0 && index < FontWeight.values.length
        ? FontWeight.values[index]
        : null;
  }

  /// A number (every corner) or a map of corners.
  static BorderRadiusGeometry? borderRadius(Object? value) {
    if (value is num) return BorderRadius.circular(value.toDouble());
    if (value is! Map) return null;
    Radius corner(String name) => switch (value[name]) {
      final num radius => Radius.circular(radius.toDouble()),
      _ => Radius.zero,
    };
    if (value.keys.any(
      (key) => '$key'.contains('Start') || '$key'.contains('End'),
    )) {
      return BorderRadiusDirectional.only(
        topStart: corner('topStart'),
        topEnd: corner('topEnd'),
        bottomStart: corner('bottomStart'),
        bottomEnd: corner('bottomEnd'),
      );
    }
    return BorderRadius.only(
      topLeft: corner('topLeft'),
      topRight: corner('topRight'),
      bottomLeft: corner('bottomLeft'),
      bottomRight: corner('bottomRight'),
    );
  }

  /// A map of `minWidth`, `maxWidth`, `minHeight` and `maxHeight`.
  static BoxConstraints? constraints(Object? value) {
    if (value is! Map) return null;
    double? side(String name) => switch (value[name]) {
      final num size => size.toDouble(),
      _ => null,
    };
    return BoxConstraints(
      minWidth: side('minWidth') ?? 0,
      maxWidth: side('maxWidth') ?? double.infinity,
      minHeight: side('minHeight') ?? 0,
      maxHeight: side('maxHeight') ?? double.infinity,
    );
  }

  /// `[width, height]`.
  static Size? size(Object? value) => switch (value) {
    [final num width, final num height] => Size(
      width.toDouble(),
      height.toDouble(),
    ),
    _ => null,
  };

  /// Flutter's `IconData` of an icon of the protocol:
  /// `{"codePoint": 58727, "fontFamily": "MaterialIcons"}`, with
  /// `fontPackage` and `matchTextDirection` when set.
  ///
  /// The icon is built from its code point, not taken from a constant, so
  /// the app ships the whole icon font: `flutter build` needs
  /// `--no-tree-shake-icons` in an app that uses trama.
  static IconData? icon(Object? value) {
    if (value is! Map || value['codePoint'] is! int) return null;
    final codePoint = value['codePoint'] as int;
    if (codePoint < 0) return null;
    final family = value['fontFamily'];
    final package = value['fontPackage'];
    // The icon comes from the screen, so it cannot be a constant: the app
    // keeps the whole font (`--no-tree-shake-icons`).
    return IconData(
      // ignore: non_const_argument_for_const_parameter
      codePoint,
      // ignore: non_const_argument_for_const_parameter
      fontFamily: family is String ? family : null,
      // ignore: non_const_argument_for_const_parameter
      fontPackage: package is String ? package : null,
      matchTextDirection: value['matchTextDirection'] == true,
    );
  }

  /// `[x, y]`.
  static Offset? offset(Object? value) => switch (value) {
    [final num x, final num y] => Offset(x.toDouble(), y.toDouble()),
    _ => null,
  };

  static List<double>? _numbers(Object? value, int length) {
    if (value is! List || value.length != length) return null;
    if (!value.every((item) => item is num)) return null;
    return [for (final item in value) (item as num).toDouble()];
  }

  /// A list of 16 numbers, column by column, as `Matrix4.fromList`.
  static Matrix4? matrix4(Object? value) => switch (_numbers(value, 16)) {
    final values? => Matrix4.fromList(values),
    _ => null,
  };

  /// `[left, top, right, bottom]`, as `Rect.fromLTRB`.
  static Rect? rect(Object? value) => switch (_numbers(value, 4)) {
    [final left, final top, final right, final bottom] => Rect.fromLTRB(
      left,
      top,
      right,
      bottom,
    ),
    _ => null,
  };

  /// `[left, top, right, bottom]`, as `RelativeRect.fromLTRB`.
  static RelativeRect? relativeRect(Object? value) =>
      switch (_numbers(value, 4)) {
        [final left, final top, final right, final bottom] =>
          RelativeRect.fromLTRB(left, top, right, bottom),
        _ => null,
      };

  /// The name of a `ScrollPhysics` without the suffix: `neverScrollable`,
  /// `alwaysScrollable`, `bouncing`, `clamping`, `page` or
  /// `rangeMaintaining`.
  static ScrollPhysics? scrollPhysics(Object? value) => switch (value) {
    'neverScrollable' => const NeverScrollableScrollPhysics(),
    'alwaysScrollable' => const AlwaysScrollableScrollPhysics(),
    'bouncing' => const BouncingScrollPhysics(),
    'clamping' => const ClampingScrollPhysics(),
    'page' => const PageScrollPhysics(),
    'rangeMaintaining' => const RangeMaintainingScrollPhysics(),
    _ => null,
  };

  /// A number of pixels, `{"pixels": n}` or `{"viewport": n}`.
  static ScrollCacheExtent? scrollCacheExtent(Object? value) => switch (value) {
    final num pixels => ScrollCacheExtent.pixels(pixels.toDouble()),
    {'pixels': final num pixels} => ScrollCacheExtent.pixels(
      pixels.toDouble(),
    ),
    {'viewport': final num fraction} => ScrollCacheExtent.viewport(
      fraction.toDouble(),
    ),
    _ => null,
  };

  /// A number, the factor of `TextScaler.linear`.
  static TextScaler? textScaler(Object? value) =>
      value is num ? TextScaler.linear(value.toDouble()) : null;

  /// A map of the fields of `StrutStyle`.
  static StrutStyle? strutStyle(Object? value) {
    if (value is! Map) return null;
    double? number(String name) => switch (value[name]) {
      final num n => n.toDouble(),
      _ => null,
    };
    return StrutStyle(
      fontFamily: value['fontFamily'] is String
          ? value['fontFamily'] as String
          : null,
      fontFamilyFallback: value['fontFamilyFallback'] is List
          ? [
              for (final family in value['fontFamilyFallback'] as List)
                '$family',
            ]
          : null,
      fontSize: number('fontSize'),
      height: number('height'),
      leadingDistribution: enumValue(
        TextLeadingDistribution.values,
        value['leadingDistribution'],
      ),
      leading: number('leading'),
      fontWeight: fontWeight(value['fontWeight']),
      fontStyle: enumValue(FontStyle.values, value['fontStyle']),
      forceStrutHeight: value['forceStrutHeight'] is bool
          ? value['forceStrutHeight'] as bool
          : null,
      package: value['package'] is String ? value['package'] as String : null,
    );
  }

  /// A map of the fields of `TextHeightBehavior`.
  static TextHeightBehavior? textHeightBehavior(Object? value) {
    if (value is! Map) return null;
    return TextHeightBehavior(
      applyHeightToFirstAscent: value['applyHeightToFirstAscent'] != false,
      applyHeightToLastDescent: value['applyHeightToLastDescent'] != false,
      leadingDistribution:
          enumValue(
            TextLeadingDistribution.values,
            value['leadingDistribution'],
          ) ??
          TextLeadingDistribution.proportional,
    );
  }

  /// The bytes of a base64 text, or `null` when it is not one.
  static Uint8List? bytes(Object? value) {
    if (value is! String) return null;
    try {
      return base64Decode(value);
    } on FormatException {
      return null;
    }
  }

  /// A `SliverGridDelegate`: with `crossAxisCount`, a
  /// `SliverGridDelegateWithFixedCrossAxisCount`; with `maxCrossAxisExtent`,
  /// a `SliverGridDelegateWithMaxCrossAxisExtent`.
  static SliverGridDelegate? gridDelegate(Object? value) {
    if (value is! Map) return null;
    double number(String name, double fallback) => switch (value[name]) {
      final num n => n.toDouble(),
      _ => fallback,
    };
    final extent = switch (value['mainAxisExtent']) {
      final num n => n.toDouble(),
      _ => null,
    };
    return switch (value) {
      {'crossAxisCount': final num count} =>
        SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: count.round(),
          mainAxisSpacing: number('mainAxisSpacing', 0),
          crossAxisSpacing: number('crossAxisSpacing', 0),
          childAspectRatio: number('childAspectRatio', 1),
          mainAxisExtent: extent,
        ),
      {'maxCrossAxisExtent': final num max} =>
        SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: max.toDouble(),
          mainAxisSpacing: number('mainAxisSpacing', 0),
          crossAxisSpacing: number('crossAxisSpacing', 0),
          childAspectRatio: number('childAspectRatio', 1),
          mainAxisExtent: extent,
        ),
      _ => null,
    };
  }

  /// A `DateTime` written as ISO 8601 text (`2026-12-04` or
  /// `2026-12-04T14:30:00-03:00`); `null` for anything else.
  static DateTime? dateTime(Object? value) =>
      value is String ? DateTime.tryParse(value) : null;

  /// The day of [date] as the ISO 8601 text of a date, `2026-12-04`: the
  /// form of the protocol for the value of a date picker.
  static String isoDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  /// The `inputFormatters` of a text field: a list of maps with `type`
  /// `digitsOnly`, `singleLineFormatter`, `allow` or `deny` (with
  /// `pattern`, and for `deny` an optional `replacementString`) or
  /// `lengthLimit` (with `maxLength`). The items it does not know are
  /// skipped, and so are the patterns that could backtrack without end
  /// on the UI thread (see `PropType.formatterPatternProblem`).
  static List<TextInputFormatter>? textInputFormatters(Object? value) {
    if (value is! List) return null;
    RegExp? pattern(Map<Object?, Object?> map) {
      final source = map['pattern'];
      if (source is! String) return null;
      if (PropType.formatterPatternProblem(source) != null) return null;
      return RegExp(source);
    }

    return [
      for (final item in value)
        if (item is Map)
          ?switch (item['type']) {
            'digitsOnly' => FilteringTextInputFormatter.digitsOnly,
            'singleLineFormatter' =>
              FilteringTextInputFormatter.singleLineFormatter,
            'allow' => switch (pattern(item)) {
              final RegExp regex => FilteringTextInputFormatter.allow(regex),
              null => null,
            },
            'deny' => switch (pattern(item)) {
              final RegExp regex => FilteringTextInputFormatter.deny(
                regex,
                replacementString: switch (item['replacementString']) {
                  final String text => text,
                  _ => '',
                },
              ),
              null => null,
            },
            'lengthLimit' => switch (item['maxLength']) {
              final int max => LengthLimitingTextInputFormatter(max),
              _ => null,
            },
            _ => null,
          },
    ];
  }
}

/// Reads the composite values of the protocol (`textStyle`,
/// `boxDecoration`, `shape`...) inside a [context], so the colors and the
/// text styles they name by token come from the nearest [TramaTheme] and
/// then from the fallback maps.
///
/// ```dart
/// final values = TramaValues(context);
/// return Container(
///   decoration: values.decoration(s.raw(node.decoration)),
///   child: s.child(node.child),
/// );
/// ```
final class TramaValues {
  /// A reader in [context], with [colors] and [textStyles] as the fallback
  /// of the tokens.
  const TramaValues(this.context, {this.colors, this.textStyles});

  /// Where the tokens are looked up.
  final BuildContext context;

  /// The colors of the tokens the [TramaTheme] does not define.
  final Map<String, Color>? colors;

  /// The text styles of the tokens the [TramaTheme] does not define.
  final Map<String, TextStyle>? textStyles;

  /// A color: `#RRGGBB`, `#AARRGGBB` or a token `@name`.
  Color? color(Object? value) =>
      TramaStyle.colorOf(context, value, fallback: colors);

  /// A `TextStyle`: the name of a `TextTheme` style, or a map of its
  /// fields, starting from the style named in `theme` when given.
  TextStyle? textStyle(Object? value) {
    if (value is String) {
      return TramaStyle.textStyleOf(context, value, fallback: textStyles);
    }
    if (value is! Map) return null;
    final theme = value['theme'];
    final base = theme is String
        ? TramaStyle.textStyleOf(context, theme, fallback: textStyles)
        : null;
    double? number(String name) => switch (value[name]) {
      final num n => n.toDouble(),
      _ => null,
    };
    final style = TextStyle(
      inherit: value['inherit'] is bool ? value['inherit'] as bool : true,
      color: color(value['color']),
      backgroundColor: color(value['backgroundColor']),
      fontSize: number('fontSize'),
      fontWeight: TramaStyle.fontWeight(value['fontWeight']),
      fontStyle: TramaStyle.enumValue(FontStyle.values, value['fontStyle']),
      letterSpacing: number('letterSpacing'),
      wordSpacing: number('wordSpacing'),
      height: number('height'),
      decoration: switch (value['decoration']) {
        'underline' => TextDecoration.underline,
        'overline' => TextDecoration.overline,
        'lineThrough' => TextDecoration.lineThrough,
        'none' => TextDecoration.none,
        _ => null,
      },
      decorationColor: color(value['decorationColor']),
      decorationStyle: TramaStyle.enumValue(
        TextDecorationStyle.values,
        value['decorationStyle'],
      ),
      decorationThickness: number('decorationThickness'),
      fontFamily: value['fontFamily'] is String
          ? value['fontFamily'] as String
          : null,
      fontFamilyFallback: value['fontFamilyFallback'] is List
          ? [
              for (final family in value['fontFamilyFallback'] as List)
                '$family',
            ]
          : null,
      package: value['package'] is String ? value['package'] as String : null,
      overflow: TramaStyle.enumValue(TextOverflow.values, value['overflow']),
    );
    return base == null ? style : base.merge(style);
  }

  /// A `BorderSide`: a number (the width) or a map of its fields.
  BorderSide? borderSide(Object? value) {
    if (value is num) return BorderSide(width: value.toDouble());
    if (value is! Map) return null;
    return BorderSide(
      color: color(value['color']) ?? const Color(0xFF000000),
      width: switch (value['width']) {
        final num width => width.toDouble(),
        _ => 1,
      },
      style: value['style'] == 'none' ? BorderStyle.none : BorderStyle.solid,
      strokeAlign: switch (value['strokeAlign']) {
        final num align => align.toDouble(),
        _ => BorderSide.strokeAlignInside,
      },
    );
  }

  /// The `border` of a `BoxDecoration`: one side for all, or a map of
  /// sides.
  BoxBorder? border(Object? value) {
    if (value is Map &&
        value.keys.every(
          (key) => const [
            'top',
            'right',
            'bottom',
            'left',
            'start',
            'end',
          ].contains(key),
        )) {
      BorderSide side(String name) =>
          borderSide(value[name]) ?? BorderSide.none;
      if (value.containsKey('start') || value.containsKey('end')) {
        return BorderDirectional(
          top: side('top'),
          bottom: side('bottom'),
          start: side('start'),
          end: side('end'),
        );
      }
      return Border(
        top: side('top'),
        right: side('right'),
        bottom: side('bottom'),
        left: side('left'),
      );
    }
    final side = borderSide(value);
    return side == null ? null : Border.fromBorderSide(side);
  }

  /// A `BoxShadow`.
  BoxShadow? boxShadow(Object? value) {
    if (value is! Map) return null;
    return BoxShadow(
      color: color(value['color']) ?? const Color(0xFF000000),
      offset: TramaStyle.offset(value['offset']) ?? Offset.zero,
      blurRadius: switch (value['blurRadius']) {
        final num blur => blur.toDouble(),
        _ => 0,
      },
      spreadRadius: switch (value['spreadRadius']) {
        final num spread => spread.toDouble(),
        _ => 0,
      },
      blurStyle:
          TramaStyle.enumValue(BlurStyle.values, value['blurStyle']) ??
          BlurStyle.normal,
    );
  }

  /// A `List<Shadow>`: maps of `color`, `offset` and `blurRadius`.
  List<Shadow>? shadows(Object? value) {
    if (value is! List) return null;
    return [
      for (final shadow in value)
        if (shadow is Map)
          Shadow(
            color: color(shadow['color']) ?? const Color(0xFF000000),
            offset: TramaStyle.offset(shadow['offset']) ?? Offset.zero,
            blurRadius: switch (shadow['blurRadius']) {
              final num blur => blur.toDouble(),
              _ => 0,
            },
          ),
    ];
  }

  /// An `IconThemeData`: a map of `color`, `size`, `fill`, `weight`,
  /// `grade`, `opticalSize`, `opacity`, `shadows` and `applyTextScaling`.
  IconThemeData? iconTheme(Object? value) {
    if (value is! Map) return null;
    double? number(String name) => switch (value[name]) {
      final num number => number.toDouble(),
      _ => null,
    };
    return IconThemeData(
      color: color(value['color']),
      size: number('size'),
      fill: number('fill'),
      weight: number('weight'),
      grade: number('grade'),
      opticalSize: number('opticalSize'),
      opacity: number('opacity'),
      shadows: shadows(value['shadows']),
      applyTextScaling: switch (value['applyTextScaling']) {
        final bool flag => flag,
        _ => null,
      },
    );
  }

  /// A `SystemUiOverlayStyle`, the look of the system bars: `light`,
  /// `dark`, or a map of its fields, starting from `dark`.
  SystemUiOverlayStyle? systemUiOverlayStyle(Object? value) {
    if (value == 'light') return SystemUiOverlayStyle.light;
    if (value == 'dark') return SystemUiOverlayStyle.dark;
    if (value is! Map) return null;
    Brightness? brightness(String name) =>
        TramaStyle.enumValue(Brightness.values, value[name]);
    bool? flag(String name) => switch (value[name]) {
      final bool flag => flag,
      _ => null,
    };
    return SystemUiOverlayStyle.dark.copyWith(
      statusBarColor: color(value['statusBarColor']),
      statusBarBrightness: brightness('statusBarBrightness'),
      statusBarIconBrightness: brightness('statusBarIconBrightness'),
      systemNavigationBarColor: color(value['systemNavigationBarColor']),
      systemNavigationBarDividerColor: color(
        value['systemNavigationBarDividerColor'],
      ),
      systemNavigationBarIconBrightness: brightness(
        'systemNavigationBarIconBrightness',
      ),
      systemStatusBarContrastEnforced: flag('systemStatusBarContrastEnforced'),
      systemNavigationBarContrastEnforced: flag(
        'systemNavigationBarContrastEnforced',
      ),
    );
  }

  /// A `Gradient`: `linear`, `radial` or `sweep`.
  Gradient? gradient(Object? value) {
    if (value is! Map) return null;
    final colors = [
      for (final item in value['colors'] is List ? value['colors'] as List : [])
        color(item) ?? const Color(0x00000000),
    ];
    if (colors.length < 2) return null;
    final stops = value['stops'] is List
        ? [for (final stop in value['stops'] as List) (stop as num).toDouble()]
        : null;
    double number(String name, double fallback) => switch (value[name]) {
      final num n => n.toDouble(),
      _ => fallback,
    };
    final tileMode =
        TramaStyle.enumValue(TileMode.values, value['tileMode']) ??
        TileMode.clamp;
    return switch (value['type']) {
      'radial' => RadialGradient(
        colors: colors,
        stops: stops,
        center: TramaStyle.alignment(value['center']) ?? Alignment.center,
        radius: number('radius', 0.5),
        focal: TramaStyle.alignment(value['focal']),
        focalRadius: number('focalRadius', 0),
        tileMode: tileMode,
      ),
      'sweep' => SweepGradient(
        colors: colors,
        stops: stops,
        center: TramaStyle.alignment(value['center']) ?? Alignment.center,
        startAngle: number('startAngle', 0),
        endAngle: number('endAngle', 6.283185307179586),
        tileMode: tileMode,
      ),
      _ => LinearGradient(
        colors: colors,
        stops: stops,
        begin: TramaStyle.alignment(value['begin']) ?? Alignment.centerLeft,
        end: TramaStyle.alignment(value['end']) ?? Alignment.centerRight,
        tileMode: tileMode,
      ),
    };
  }

  /// A `BoxDecoration`.
  BoxDecoration? decoration(Object? value) {
    if (value is! Map) return null;
    return BoxDecoration(
      color: color(value['color']),
      border: border(value['border']),
      borderRadius: TramaStyle.borderRadius(value['borderRadius']),
      boxShadow: value['boxShadow'] is List
          ? [
              for (final shadow in value['boxShadow'] as List)
                ?boxShadow(shadow),
            ]
          : null,
      gradient: gradient(value['gradient']),
      shape: value['shape'] == 'circle' ? BoxShape.circle : BoxShape.rectangle,
    );
  }

  /// An `OutlinedBorder` by `type`: `roundedRectangle`, `stadium`,
  /// `circle`, `continuousRectangle` or `beveledRectangle`.
  OutlinedBorder? shape(Object? value) {
    if (value is! Map) return null;
    final side = borderSide(value['side']) ?? BorderSide.none;
    final radius =
        TramaStyle.borderRadius(value['borderRadius']) ?? BorderRadius.zero;
    return switch (value['type']) {
      'roundedRectangle' => RoundedRectangleBorder(
        side: side,
        borderRadius: radius,
      ),
      'stadium' => StadiumBorder(side: side),
      'circle' => CircleBorder(side: side),
      'continuousRectangle' => ContinuousRectangleBorder(
        side: side,
        borderRadius: radius,
      ),
      'beveledRectangle' => BeveledRectangleBorder(
        side: side,
        borderRadius: radius,
      ),
      _ => null,
    };
  }
}
