// Group (b) of the component split: text, image and icons. The builders of
// the group live here; their nodes in packages/trama/lib/src/nodes/text.dart.

import 'dart:typed_data';
import 'dart:ui' show BoxHeightStyle, BoxWidthStyle;

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trama/widgets.dart' as t;
import 'package:trama_flutter/trama_flutter.dart';

import '../material/material_components.dart' show materialValuesOf;
import '../widgets/file_image.dart';
import 'support.dart';

/// The components of this group drawn without Material, with the
/// fallbacks of [tokens].
List<TramaComponent> textWidgets(TokenFallbacks tokens) => [
  TramaComponent(t.Text.fromJson, TextBuilder(tokens)),
  TramaComponent(t.TextSpan.fromJson, TextSpanBuilder(tokens)),
  TramaComponent(t.Icon.fromJson, IconBuilder(tokens)),
  TramaComponent(t.Image.fromJson, ImageBuilder(tokens)),
];

/// The components of this group drawn with Material.
List<TramaComponent> textMaterial() => const [
  TramaComponent(t.SelectableText.fromJson, SelectableTextBuilder()),
];

/// The builder of `text`: Flutter's `Text`, or `Text.rich` with the
/// `textSpan` nodes of the variant `rich`.
final class TextBuilder extends TramaBuilder<t.Text> {
  /// The builder with the fallbacks of [tokens].
  const TextBuilder(this.tokens);

  /// The fallbacks of the color and text style tokens.
  final TokenFallbacks tokens;

  @override
  Widget build(BuildContext context, t.Text node, TramaBuildScope s) {
    final values = tokens.values(context);
    final style = values.textStyle(s.raw(node.style));
    final strutStyle = TramaStyle.strutStyle(s.raw(node.strutStyle));
    final textAlign = s.enumOfValue(node.textAlign, TextAlign.values);
    final textDirection = s.enumOf(node.textDirection, TextDirection.values);
    final locale = localeOf(node.locale);
    final softWrap = node.softWrap;
    final overflow = s.enumOf(node.overflow, TextOverflow.values);
    final textScaler = TramaStyle.textScaler(node.textScaler);
    final maxLines = node.maxLines;
    final semanticsLabel = s.text(node.semanticsLabel);
    final semanticsIdentifier = node.semanticsIdentifier;
    final textWidthBasis = s.enumOf(node.textWidthBasis, TextWidthBasis.values);
    final textHeightBehavior = TramaStyle.textHeightBehavior(
      s.raw(node.textHeightBehavior),
    );
    final hyphens = s.enumOf(node.hyphens, Hyphens.values);
    final selectionColor = values.color(s.raw(node.selectionColor));
    final span = node.textSpan;
    if (span != null) {
      final spans = s.items<t.TextSpan>([span]);
      return Text.rich(
        spans.isEmpty
            ? const TextSpan()
            : _span(spans.first, values, _recognizersOf(s), '0'),
        style: style,
        strutStyle: strutStyle,
        textAlign: textAlign,
        textDirection: textDirection,
        locale: locale,
        softWrap: softWrap,
        overflow: overflow,
        textScaler: textScaler,
        maxLines: maxLines,
        semanticsLabel: semanticsLabel,
        semanticsIdentifier: semanticsIdentifier,
        textWidthBasis: textWidthBasis,
        textHeightBehavior: textHeightBehavior,
        hyphens: hyphens,
        selectionColor: selectionColor,
      );
    }
    return Text(
      s.text(node.data) ?? '',
      style: style,
      strutStyle: strutStyle,
      textAlign: textAlign,
      textDirection: textDirection,
      locale: locale,
      softWrap: softWrap,
      overflow: overflow,
      textScaler: textScaler,
      maxLines: maxLines,
      semanticsLabel: semanticsLabel,
      semanticsIdentifier: semanticsIdentifier,
      textWidthBasis: textWidthBasis,
      textHeightBehavior: textHeightBehavior,
      hyphens: hyphens,
      selectionColor: selectionColor,
    );
  }
}

/// The builder of a `textSpan` drawn on its own: a `Text.rich` of the span
/// and its children.
final class TextSpanBuilder extends TramaBuilder<t.TextSpan> {
  /// The builder with the fallbacks of [tokens].
  const TextSpanBuilder(this.tokens);

  /// The fallbacks of the color and text style tokens.
  final TokenFallbacks tokens;

  @override
  Widget build(BuildContext context, t.TextSpan node, TramaBuildScope s) =>
      Text.rich(
        _spanOf(
          node,
          s,
          tokens.values(context),
          _recognizersOf(s),
          'root',
        ),
      );
}

/// The builder of `icon`: Flutter's `Icon`, with the `IconData` built from
/// the code point of the node (an empty box without one).
final class IconBuilder extends TramaBuilder<t.Icon> {
  /// The builder with the fallbacks of [tokens].
  const IconBuilder(this.tokens);

  /// The fallbacks of the color tokens.
  final TokenFallbacks tokens;

  @override
  Widget build(BuildContext context, t.Icon node, TramaBuildScope s) {
    final values = tokens.values(context);
    return Icon(
      s.icon(node.icon),
      size: node.size,
      fill: node.fill,
      weight: node.weight,
      grade: node.grade,
      opticalSize: node.opticalSize,
      color: values.color(s.raw(node.color)),
      shadows: values.shadows(rawList(s, node.shadows)),
      semanticLabel: s.text(node.semanticLabel),
      textDirection: s.enumOf(node.textDirection, TextDirection.values),
      applyTextScaling: node.applyTextScaling,
      blendMode: s.enumOf(node.blendMode, BlendMode.values),
      fontWeight: TramaStyle.fontWeight(s.raw(node.fontWeight)),
    );
  }
}

/// The builder of `image`: `Image.network` (variant `network`),
/// `Image.file` (variant `file`, the URL on the web), `Image.asset`
/// (variant `asset`), `Image.memory` (variant `memory`, the bytes in
/// base64) or `Image` with a provider read from `image` (a URL, or the
/// name of an asset); the `frame`, `loading` and `error` templates get the
/// parameters of the builders of Flutter.
final class ImageBuilder extends TramaBuilder<t.Image> {
  /// The builder with the fallbacks of [tokens].
  const ImageBuilder(this.tokens);

  /// The fallbacks of the color tokens.
  final TokenFallbacks tokens;

  @override
  Widget build(BuildContext context, t.Image node, TramaBuildScope s) {
    final frame = s.template(node.frameBuilder);
    final loading = s.template(node.loadingBuilder);
    final error = s.template(node.errorBuilder);
    final ImageFrameBuilder? frameBuilder = frame == null
        ? null
        : (context, child, index, synchronous) => frame.build({
            'frame': index,
            'wasSynchronouslyLoaded': synchronous,
          }, child);
    final ImageLoadingBuilder? loadingBuilder = loading == null
        ? null
        : (context, child, progress) => loading.build({
            'loadingProgress': progress == null
                ? null
                : {
                    'cumulativeBytesLoaded': progress.cumulativeBytesLoaded,
                    'expectedTotalBytes': progress.expectedTotalBytes,
                  },
          }, child);
    final ImageErrorWidgetBuilder? errorBuilder = error == null
        ? null
        : (context, exception, stackTrace) => error.build({
            'error': '$exception',
            'stackTrace': stackTrace?.toString(),
          });
    final semanticLabel = s.text(node.semanticLabel);
    final excludeFromSemantics = node.excludeFromSemantics ?? false;
    final width = node.width;
    final height = node.height;
    final color = tokens.values(context).color(s.raw(node.color));
    final colorBlendMode = s.enumOf(node.colorBlendMode, BlendMode.values);
    final fit = s.enumOfValue(node.fit, BoxFit.values);
    final alignment =
        TramaStyle.alignment(s.raw(node.alignment)) ?? Alignment.center;
    final repeat =
        s.enumOf(node.repeat, ImageRepeat.values) ?? ImageRepeat.noRepeat;
    final centerSlice = TramaStyle.rect(node.centerSlice);
    final matchTextDirection = node.matchTextDirection ?? false;
    final gaplessPlayback = node.gaplessPlayback ?? false;
    final isAntiAlias = node.isAntiAlias ?? false;
    final filterQuality =
        s.enumOf(node.filterQuality, FilterQuality.values) ??
        FilterQuality.medium;
    final scale = node.scale;
    final cacheWidth = node.cacheWidth;
    final cacheHeight = node.cacheHeight;
    final useLogicalCacheSize = node.useLogicalCacheSize ?? false;
    switch (node.variant) {
      case 'network':
        return Image.network(
          s.text(node.src) ?? '',
          scale: scale ?? 1,
          frameBuilder: frameBuilder,
          loadingBuilder: loadingBuilder,
          errorBuilder: errorBuilder,
          semanticLabel: semanticLabel,
          excludeFromSemantics: excludeFromSemantics,
          width: width,
          height: height,
          color: color,
          colorBlendMode: colorBlendMode,
          fit: fit,
          alignment: alignment,
          repeat: repeat,
          centerSlice: centerSlice,
          matchTextDirection: matchTextDirection,
          gaplessPlayback: gaplessPlayback,
          filterQuality: filterQuality,
          isAntiAlias: isAntiAlias,
          headers: node.headers,
          cacheWidth: cacheWidth,
          cacheHeight: cacheHeight,
          useLogicalCacheSize: useLogicalCacheSize,
          webHtmlElementStrategy:
              s.enumOf(
                node.webHtmlElementStrategy,
                WebHtmlElementStrategy.values,
              ) ??
              WebHtmlElementStrategy.never,
        );
      case 'asset':
        return Image.asset(
          node.name ?? '',
          frameBuilder: frameBuilder,
          errorBuilder: errorBuilder,
          semanticLabel: semanticLabel,
          excludeFromSemantics: excludeFromSemantics,
          scale: scale,
          width: width,
          height: height,
          color: color,
          colorBlendMode: colorBlendMode,
          fit: fit,
          alignment: alignment,
          repeat: repeat,
          centerSlice: centerSlice,
          matchTextDirection: matchTextDirection,
          gaplessPlayback: gaplessPlayback,
          isAntiAlias: isAntiAlias,
          package: node.package,
          filterQuality: filterQuality,
          cacheWidth: cacheWidth,
          cacheHeight: cacheHeight,
          useLogicalCacheSize: useLogicalCacheSize,
        );
      case 'memory':
        return Image.memory(
          TramaStyle.bytes(node.bytes) ?? Uint8List(0),
          scale: scale ?? 1,
          frameBuilder: frameBuilder,
          errorBuilder: errorBuilder,
          semanticLabel: semanticLabel,
          excludeFromSemantics: excludeFromSemantics,
          width: width,
          height: height,
          color: color,
          colorBlendMode: colorBlendMode,
          fit: fit,
          alignment: alignment,
          repeat: repeat,
          centerSlice: centerSlice,
          matchTextDirection: matchTextDirection,
          gaplessPlayback: gaplessPlayback,
          isAntiAlias: isAntiAlias,
          filterQuality: filterQuality,
          cacheWidth: cacheWidth,
          cacheHeight: cacheHeight,
          useLogicalCacheSize: useLogicalCacheSize,
        );
    }
    final ImageProvider provider = node.variant == 'file'
        ? fileImageProvider(node.file ?? '', scale ?? 1)
        : switch (node.image ?? '') {
            final String url when url.contains('://') => NetworkImage(url),
            final String name => AssetImage(name),
          };
    return Image(
      image: ResizeImage.resizeIfNeeded(cacheWidth, cacheHeight, provider),
      frameBuilder: frameBuilder,
      loadingBuilder: node.variant == 'file' ? null : loadingBuilder,
      errorBuilder: errorBuilder,
      semanticLabel: semanticLabel,
      excludeFromSemantics: excludeFromSemantics,
      width: width,
      height: height,
      color: color,
      colorBlendMode: colorBlendMode,
      fit: fit,
      alignment: alignment,
      repeat: repeat,
      centerSlice: centerSlice,
      matchTextDirection: matchTextDirection,
      gaplessPlayback: gaplessPlayback,
      isAntiAlias: isAntiAlias,
      filterQuality: filterQuality,
    );
  }
}

/// The builder of `selectableText`, with the variant `rich` (the
/// `textSpan` node of the slot `textSpan`) and the methods `requestFocus`
/// and `unfocus`; `selectionChanged` gets `{"selection": {"baseOffset",
/// "extentOffset"}, "cause"}`.
final class SelectableTextBuilder extends TramaBuilder<t.SelectableText> {
  /// The builder.
  const SelectableTextBuilder();

  @override
  Widget build(BuildContext context, t.SelectableText node, TramaBuildScope s) {
    final values = materialValuesOf(context);
    final selectionChanged = s.handlerWith(node.onSelectionChanged);
    final cursorRadius = node.cursorRadius;
    final style = values.textStyle(s.raw(node.style));
    final strutStyle = TramaStyle.strutStyle(s.raw(node.strutStyle));
    final textAlign = s.enumOfValue(node.textAlign, TextAlign.values);
    final textDirection = s.enumOf(node.textDirection, TextDirection.values);
    final textScaler = TramaStyle.textScaler(node.textScaler);
    final showCursor = node.showCursor ?? false;
    final autofocus = node.autofocus ?? false;
    final minLines = node.minLines;
    final maxLines = node.maxLines;
    final cursorWidth = node.cursorWidth ?? 2;
    final cursorHeight = node.cursorHeight;
    final cursorColor = values.color(s.raw(node.cursorColor));
    final selectionColor = values.color(s.raw(node.selectionColor));
    final selectionHeightStyle = s.enumOf(
      node.selectionHeightStyle,
      BoxHeightStyle.values,
    );
    final selectionWidthStyle = s.enumOf(
      node.selectionWidthStyle,
      BoxWidthStyle.values,
    );
    final dragStartBehavior =
        s.enumOf(node.dragStartBehavior, DragStartBehavior.values) ??
        DragStartBehavior.start;
    final enableInteractiveSelection = node.enableInteractiveSelection ?? true;
    final onTap = s.handler(node.onTap);
    final scrollPhysics = TramaStyle.scrollPhysics(node.scrollPhysics);
    final semanticsLabel = s.text(node.semanticsLabel);
    final textHeightBehavior = TramaStyle.textHeightBehavior(
      s.raw(node.textHeightBehavior),
    );
    final textWidthBasis = s.enumOf(node.textWidthBasis, TextWidthBasis.values);
    final onSelectionChanged = selectionChanged == null
        ? null
        : (TextSelection selection, SelectionChangedCause? cause) =>
              selectionChanged({
                'selection': {
                  'baseOffset': selection.baseOffset,
                  'extentOffset': selection.extentOffset,
                },
                'cause': cause?.name,
              });
    final focusNode = focusNodeOf(s);
    final span = node.textSpan;
    if (node.variant == 'rich') {
      final spans = span == null
          ? const <TramaItem<t.TextSpan>>[]
          : s.items<t.TextSpan>([span]);
      return SelectableText.rich(
        spans.isEmpty
            ? const TextSpan()
            : _span(spans.first, values, _recognizersOf(s), '0'),
        focusNode: focusNode,
        style: style,
        strutStyle: strutStyle,
        textAlign: textAlign,
        textDirection: textDirection,
        textScaler: textScaler,
        showCursor: showCursor,
        autofocus: autofocus,
        minLines: minLines,
        maxLines: maxLines,
        cursorWidth: cursorWidth,
        cursorHeight: cursorHeight,
        cursorRadius: cursorRadius == null
            ? null
            : Radius.circular(cursorRadius),
        cursorColor: cursorColor,
        selectionColor: selectionColor,
        selectionHeightStyle: selectionHeightStyle,
        selectionWidthStyle: selectionWidthStyle,
        dragStartBehavior: dragStartBehavior,
        enableInteractiveSelection: enableInteractiveSelection,
        onTap: onTap,
        scrollPhysics: scrollPhysics,
        semanticsLabel: semanticsLabel,
        textHeightBehavior: textHeightBehavior,
        textWidthBasis: textWidthBasis,
        onSelectionChanged: onSelectionChanged,
      );
    }
    return SelectableText(
      s.text(node.data) ?? '',
      focusNode: focusNode,
      style: style,
      strutStyle: strutStyle,
      textAlign: textAlign,
      textDirection: textDirection,
      textScaler: textScaler,
      showCursor: showCursor,
      autofocus: autofocus,
      minLines: minLines,
      maxLines: maxLines,
      cursorWidth: cursorWidth,
      cursorHeight: cursorHeight,
      cursorRadius: cursorRadius == null ? null : Radius.circular(cursorRadius),
      cursorColor: cursorColor,
      selectionColor: selectionColor,
      selectionHeightStyle: selectionHeightStyle,
      selectionWidthStyle: selectionWidthStyle,
      dragStartBehavior: dragStartBehavior,
      enableInteractiveSelection: enableInteractiveSelection,
      onTap: onTap,
      scrollPhysics: scrollPhysics,
      semanticsLabel: semanticsLabel,
      textHeightBehavior: textHeightBehavior,
      textWidthBasis: textWidthBasis,
      onSelectionChanged: onSelectionChanged,
    );
  }
}

TextSpan _span(
  TramaItem<t.TextSpan> item,
  TramaValues values,
  _Recognizers recognizers,
  String path,
) => _spanOf(item.node, item.scope, values, recognizers, path);

/// The `TextSpan` of [node] read in [s], with its children.
TextSpan _spanOf(
  t.TextSpan node,
  TramaBuildScope s,
  TramaValues values,
  _Recognizers recognizers,
  String path,
) {
  final children = s.items<t.TextSpan>(node.children);
  final tap = s.handler(node.onTap);
  final enter = s.handlerWith(node.onEnter);
  final exit = s.handlerWith(node.onExit);
  return TextSpan(
    text: s.text(node.text),
    style: values.textStyle(s.raw(node.style)),
    semanticsLabel: s.text(node.semanticsLabel),
    semanticsIdentifier: node.semanticsIdentifier,
    locale: localeOf(node.locale),
    spellOut: node.spellOut,
    recognizer: tap == null ? null : recognizers.tap(path, tap),
    onEnter: enter == null ? null : (event) => enter(_pointer(event)),
    onExit: exit == null ? null : (event) => exit(_pointer(event)),
    children: [
      for (var i = 0; i < children.length; i++)
        _span(children[i], values, recognizers, '$path/$i'),
    ],
  );
}

Map<String, Object?> _pointer(PointerEvent event) => {
  'position': [event.position.dx, event.position.dy],
  'localPosition': [event.localPosition.dx, event.localPosition.dy],
  'kind': event.kind.name,
};

_Recognizers _recognizersOf(TramaBuildScope s) {
  final recognizers = s.keep(
    'recognizers',
    _Recognizers.new,
    dispose: (recognizers) => recognizers.dispose(),
  );
  recognizers.start();
  return recognizers;
}

/// The `TapGestureRecognizer`s of the spans of a text, kept by the path of
/// each span; those no span uses anymore are disposed after the frame.
final class _Recognizers {
  Map<String, TapGestureRecognizer> _current = {};
  Map<String, TapGestureRecognizer> _previous = {};
  bool _scheduled = false;

  void start() {
    _previous = {..._previous, ..._current};
    _current = {};
    if (_scheduled) return;
    _scheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      for (final recognizer in _previous.values) {
        recognizer.dispose();
      }
      _previous = {};
    });
  }

  TapGestureRecognizer tap(String path, VoidCallback onTap) {
    final recognizer =
        _current[path] ?? _previous.remove(path) ?? TapGestureRecognizer();
    _current[path] = recognizer..onTap = onTap;
    return recognizer;
  }

  void dispose() {
    for (final recognizer in [..._current.values, ..._previous.values]) {
      recognizer.dispose();
    }
    _current = {};
    _previous = {};
  }
}
