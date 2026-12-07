part of 'widget_components.dart';

/// The builder of `text`, with the variant `rich` (the `textSpan` node of
/// the slot `textSpan`); tokens fall back to [colors] and [styles].
Widget buildText(
  TramaContext c, {
  ColorTokens? colors,
  TextStyleTokens? styles,
}) {
  final values = valuesOf(c, colors: colors, styles: styles);
  final style = values.textStyle(c.value('style'));
  final strutStyle = TramaStyle.strutStyle(c.value('strutStyle'));
  final textAlign = _enum(c, 'textAlign', TextAlign.values);
  final textDirection = _enum(c, 'textDirection', TextDirection.values);
  final locale = _locale(c.value('locale'));
  final softWrap = c.flag('softWrap');
  final overflow = _enum(c, 'overflow', TextOverflow.values);
  final textScaler = TramaStyle.textScaler(c.value('textScaler'));
  final maxLines = c.integer('maxLines');
  final semanticsLabel = c.string('semanticsLabel');
  final semanticsIdentifier = c.string('semanticsIdentifier');
  final textWidthBasis = _enum(c, 'textWidthBasis', TextWidthBasis.values);
  final textHeightBehavior = TramaStyle.textHeightBehavior(
    c.value('textHeightBehavior'),
  );
  final hyphens = _enum(c, 'hyphens', Hyphens.values);
  final selectionColor = values.color(c.value('selectionColor'));
  if (c.variant == 'rich') {
    final spans = c.configs('textSpan');
    final recognizers = _recognizersOf(c);
    return Text.rich(
      spans.isEmpty
          ? const TextSpan()
          : _span(spans.first, values, recognizers, '0'),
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
    c.string('data') ?? '',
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

/// The builder of a `textSpan` drawn on its own: a `Text.rich` of the
/// span and its children.
Widget buildTextSpan(
  TramaContext c, {
  ColorTokens? colors,
  TextStyleTokens? styles,
}) {
  final values = valuesOf(c, colors: colors, styles: styles);
  final recognizers = _recognizersOf(c);
  final children = c.configs('children');
  return Text.rich(
    TextSpan(
      text: c.string('text'),
      style: values.textStyle(c.value('style')),
      semanticsLabel: c.string('semanticsLabel'),
      semanticsIdentifier: c.string('semanticsIdentifier'),
      locale: _locale(c.value('locale')),
      spellOut: c.flag('spellOut'),
      recognizer: c.hasHandler('tap')
          ? recognizers.tap('root', c.handler('tap')!)
          : null,
      onEnter: c.hasHandler('enter')
          ? (event) => unawaited(c.dispatch('enter', _pointer(event)))
          : null,
      onExit: c.hasHandler('exit')
          ? (event) => unawaited(c.dispatch('exit', _pointer(event)))
          : null,
      children: [
        for (var i = 0; i < children.length; i++)
          _span(children[i], values, recognizers, '$i'),
      ],
    ),
  );
}

Map<String, Object?> _pointer(PointerEvent event) => {
  'position': _point(event.position),
  'localPosition': _point(event.localPosition),
  'kind': event.kind.name,
};

/// The `TextSpan` of the `textSpan` node [config], read by the node of
/// [c] (the `richMessage` of `tooltip`, the `textSpan` of
/// `selectableText`), with its children and their taps.
TextSpan textSpanOf(TramaContext c, TramaConfig config, TramaValues values) =>
    _span(config, values, _recognizersOf(c), '0');

/// The `TextSpan` of the `textSpan` node [config], with its children.
TextSpan _span(
  TramaConfig config,
  TramaValues values,
  _Recognizers recognizers,
  String path,
) {
  final children = config.children;
  final tap = config.handler('tap');
  final enter = config.handlerWith('enter');
  final exit = config.handlerWith('exit');
  return TextSpan(
    text: config.string('text'),
    style: values.textStyle(config.value('style')),
    semanticsLabel: config.string('semanticsLabel'),
    semanticsIdentifier: config.string('semanticsIdentifier'),
    locale: _locale(config.value('locale')),
    spellOut: config.flag('spellOut'),
    recognizer: tap == null ? null : recognizers.tap(path, tap),
    onEnter: enter == null ? null : (event) => enter(_pointer(event)),
    onExit: exit == null ? null : (event) => exit(_pointer(event)),
    children: [
      for (var i = 0; i < children.length; i++)
        _span(children[i], values, recognizers, '$path/$i'),
    ],
  );
}

_Recognizers _recognizersOf(TramaContext c) {
  final recognizers = c.keep(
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

/// The builder of `image`: `Image.network` (variant `network`),
/// `Image.file` (variant `file`, the URL on the web), `Image.asset`
/// (variant `asset`), `Image.memory` (variant `memory`, the bytes in
/// base64) or `Image` with a provider read from `image` (a URL, or the
/// name of an asset); the `frame`, `loading` and `error` templates get the
/// parameters of the builders of Flutter.
Widget buildImage(TramaContext c, {ColorTokens? colors}) {
  final frame = c.template('frame');
  final loading = c.template('loading');
  final error = c.template('error');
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
  final semanticLabel = c.string('semanticLabel');
  final excludeFromSemantics = c.flag('excludeFromSemantics') ?? false;
  final width = c.number('width');
  final height = c.number('height');
  final color = resolveColor(c, 'color', colors: colors);
  final colorBlendMode = _enum(c, 'colorBlendMode', BlendMode.values);
  final fit = _enum(c, 'fit', BoxFit.values);
  final alignment =
      TramaStyle.alignment(c.value('alignment')) ?? Alignment.center;
  final repeat = _enum(c, 'repeat', ImageRepeat.values) ?? ImageRepeat.noRepeat;
  final centerSlice = TramaStyle.rect(c.value('centerSlice'));
  final matchTextDirection = c.flag('matchTextDirection') ?? false;
  final gaplessPlayback = c.flag('gaplessPlayback') ?? false;
  final isAntiAlias = c.flag('isAntiAlias') ?? false;
  final filterQuality =
      _enum(c, 'filterQuality', FilterQuality.values) ?? FilterQuality.medium;
  final cacheWidth = c.integer('cacheWidth');
  final cacheHeight = c.integer('cacheHeight');
  final useLogicalCacheSize = c.flag('useLogicalCacheSize') ?? false;
  switch (c.variant) {
    case 'network':
      return Image.network(
        c.string('src') ?? '',
        scale: c.number('scale') ?? 1,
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
        headers: c.map('headers')?.map((key, value) => MapEntry(key, '$value')),
        cacheWidth: cacheWidth,
        cacheHeight: cacheHeight,
        useLogicalCacheSize: useLogicalCacheSize,
        webHtmlElementStrategy:
            _enum(
              c,
              'webHtmlElementStrategy',
              WebHtmlElementStrategy.values,
            ) ??
            WebHtmlElementStrategy.never,
      );
    case 'asset':
      return Image.asset(
        c.string('name') ?? '',
        frameBuilder: frameBuilder,
        errorBuilder: errorBuilder,
        semanticLabel: semanticLabel,
        excludeFromSemantics: excludeFromSemantics,
        scale: c.number('scale'),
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
        package: c.string('package'),
        filterQuality: filterQuality,
        cacheWidth: cacheWidth,
        cacheHeight: cacheHeight,
        useLogicalCacheSize: useLogicalCacheSize,
      );
    case 'memory':
      return Image.memory(
        TramaStyle.bytes(c.value('bytes')) ?? Uint8List(0),
        scale: c.number('scale') ?? 1,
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
    default:
      final ImageProvider provider = switch (c.variant) {
        'file' => fileImageProvider(
          c.string('file') ?? '',
          c.number('scale') ?? 1,
        ),
        _ => switch (c.string('image') ?? '') {
          final String url when url.contains('://') => NetworkImage(url),
          final String name => AssetImage(name),
        },
      };
      return Image(
        image: ResizeImage.resizeIfNeeded(cacheWidth, cacheHeight, provider),
        frameBuilder: frameBuilder,
        loadingBuilder: c.variant == 'file' ? null : loadingBuilder,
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

/// The builder of `icon`: the icon of the registered icon sets named in
/// `icon`, or [placeholder] (an empty box when `null`) for another name.
Widget buildIcon(TramaContext c, {ColorTokens? colors, IconData? placeholder}) {
  final values = valuesOf(c, colors: colors);
  return Icon(
    c.icon('icon') ?? placeholder,
    size: c.number('size'),
    fill: c.number('fill'),
    weight: c.number('weight'),
    grade: c.number('grade'),
    opticalSize: c.number('opticalSize'),
    color: values.color(c.value('color')),
    shadows: values.shadows(c.value('shadows')),
    semanticLabel: c.string('semanticLabel'),
    textDirection: _enum(c, 'textDirection', TextDirection.values),
    applyTextScaling: c.flag('applyTextScaling'),
    blendMode: _enum(c, 'blendMode', BlendMode.values),
    fontWeight: TramaStyle.fontWeight(c.value('fontWeight')),
  );
}
