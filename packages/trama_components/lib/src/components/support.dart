// What the builders of the components written as classes share. Frozen
// during phase C: a group that needs another helper keeps it private in
// its own file (see doc/contributing/components.md).

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:trama_flutter/trama_flutter.dart';

import '../widgets/widget_components.dart' show ColorTokens, TextStyleTokens;

/// The fallbacks of the tokens of the builders without Material: none for
/// `widgetComponents`, the Material theme for `materialComponents`.
final class TokenFallbacks {
  /// The fallbacks; `null` falls back to nothing.
  const TokenFallbacks({this.colors, this.styles});

  /// The colors of the tokens the `TramaTheme` does not define.
  final ColorTokens? colors;

  /// The text styles of the tokens the `TramaTheme` does not define.
  final TextStyleTokens? styles;

  /// The reader of composite values (`TextStyle`, `BoxDecoration`...) in
  /// [context], with these fallbacks.
  TramaValues values(BuildContext context) => TramaValues(
    context,
    colors: colors?.call(context),
    textStyles: styles?.call(context),
  );
}

/// The `FocusNode` of the node of [s], kept while it is on screen, with the
/// methods `requestFocus` and `unfocus` exposed, plus the [more] methods.
FocusNode focusNodeOf(
  TramaBuildScope s, [
  Map<String, NodeMethod> more = const {},
]) {
  final node = s.keep(
    'focusNode',
    FocusNode.new,
    dispose: (node) => node.dispose(),
  );
  s.expose({
    'requestFocus': (_) {
      node.requestFocus();
      return null;
    },
    'unfocus': (_) {
      node.unfocus();
      return null;
    },
    ...more,
  });
  return node;
}

/// A locale from a BCP 47 tag, such as `pt-BR` or `zh-Hans-CN`.
Locale? localeOf(Object? value) {
  if (value is! String || value.isEmpty) return null;
  final parts = value.split(RegExp('[-_]'));
  String? script;
  String? country;
  for (final part in parts.skip(1)) {
    if (part.length == 4) {
      script = part;
    } else {
      country ??= part;
    }
  }
  return Locale.fromSubtags(
    languageCode: parts.first,
    scriptCode: script,
    countryCode: country,
  );
}

/// [value] as a `double`, or `null`.
double? doubleOf(Object? value) => value is num ? value.toDouble() : null;

/// The JSON of each value class of the DSL of [values] (the `shadows` of
/// an icon, the `inputFormatters` of a field), for `TramaStyle` and
/// `TramaValues`; `null` when the node does not set the list.
List<Object?>? rawList(TramaBuildScope s, List<Value<Object?>>? values) =>
    values == null ? null : [for (final value in values) s.raw(value)];

/// [widgets], or `null` when empty: Flutter draws some lists (the
/// `actions` of a bar) differently when they are absent.
List<Widget>? nonEmpty(List<Widget> widgets) =>
    widgets.isEmpty ? null : widgets;

/// The details of a gesture of Flutter as the `event` of its handler:
/// positions and deltas as `[x, y]`, velocities in pixels per second.
Map<String, Object?> gestureDetails(Object details) => switch (details) {
  TapDownDetails() => {
    'globalPosition': _offset(details.globalPosition),
    'localPosition': _offset(details.localPosition),
    'kind': details.kind?.name,
  },
  TapUpDetails() => {
    'globalPosition': _offset(details.globalPosition),
    'localPosition': _offset(details.localPosition),
    'kind': details.kind.name,
  },
  TapMoveDetails() => {
    'globalPosition': _offset(details.globalPosition),
    'localPosition': _offset(details.localPosition),
    'delta': _offset(details.delta),
    'kind': details.kind.name,
  },
  LongPressDownDetails() => {
    'globalPosition': _offset(details.globalPosition),
    'localPosition': _offset(details.localPosition),
    'kind': details.kind?.name,
  },
  LongPressStartDetails() => {
    'globalPosition': _offset(details.globalPosition),
    'localPosition': _offset(details.localPosition),
  },
  LongPressMoveUpdateDetails() => {
    'globalPosition': _offset(details.globalPosition),
    'localPosition': _offset(details.localPosition),
    'offsetFromOrigin': _offset(details.offsetFromOrigin),
    'localOffsetFromOrigin': _offset(details.localOffsetFromOrigin),
  },
  LongPressEndDetails() => {
    'globalPosition': _offset(details.globalPosition),
    'localPosition': _offset(details.localPosition),
    'velocity': _offset(details.velocity.pixelsPerSecond),
  },
  DragDownDetails() => {
    'globalPosition': _offset(details.globalPosition),
    'localPosition': _offset(details.localPosition),
  },
  DragStartDetails() => {
    'globalPosition': _offset(details.globalPosition),
    'localPosition': _offset(details.localPosition),
    'kind': details.kind?.name,
  },
  DragUpdateDetails() => {
    'globalPosition': _offset(details.globalPosition),
    'localPosition': _offset(details.localPosition),
    'delta': _offset(details.delta),
    'primaryDelta': details.primaryDelta,
  },
  DragEndDetails() => {
    'globalPosition': _offset(details.globalPosition),
    'localPosition': _offset(details.localPosition),
    'velocity': _offset(details.velocity.pixelsPerSecond),
    'primaryVelocity': details.primaryVelocity,
  },
  ForcePressDetails() => {
    'globalPosition': _offset(details.globalPosition),
    'localPosition': _offset(details.localPosition),
    'pressure': details.pressure,
  },
  ScaleStartDetails() => {
    'focalPoint': _offset(details.focalPoint),
    'localFocalPoint': _offset(details.localFocalPoint),
    'pointerCount': details.pointerCount,
  },
  ScaleUpdateDetails() => {
    'focalPoint': _offset(details.focalPoint),
    'localFocalPoint': _offset(details.localFocalPoint),
    'focalPointDelta': _offset(details.focalPointDelta),
    'scale': details.scale,
    'horizontalScale': details.horizontalScale,
    'verticalScale': details.verticalScale,
    'rotation': details.rotation,
    'pointerCount': details.pointerCount,
  },
  ScaleEndDetails() => {
    'velocity': _offset(details.velocity.pixelsPerSecond),
    'scaleVelocity': details.scaleVelocity,
    'pointerCount': details.pointerCount,
  },
  PointerEvent() => {
    'globalPosition': _offset(details.position),
    'localPosition': _offset(details.localPosition),
    'kind': details.kind.name,
  },
  _ => const {},
};

List<double> _offset(Offset offset) => [offset.dx, offset.dy];
