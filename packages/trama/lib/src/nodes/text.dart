// Group (b) of the component split: text, image and icons. The nodes of
// the group live here; their builders in
// packages/trama_components/lib/src/components/text.dart.

import 'package:trama_core/widgets.dart';

import '../enums.dart';

/// The components of this group, by their `fromJson`, for `basicCatalog`.
const textNodes = <NodeDecoder>[
  Text.fromJson,
  TextSpan.fromJson,
  Icon.fromJson,
  Image.fromJson,
  SelectableText.fromJson,
];

/// The methods of the controls that take the focus.
const _focusMethods = {'requestFocus': MethodSpec(), 'unfocus': MethodSpec()};

const _frameLocals = ['frame', 'wasSynchronouslyLoaded'];
const _loadingLocals = ['loadingProgress'];
const _errorLocals = ['error', 'stackTrace'];

/// Flutter's `Text`: the `text` component, a text with a single style, or
/// spans of text with [Text.rich].
///
/// ```dart
/// Text('Total: $total', style: const TextStyle.token('titleMedium'))
/// ```
final class Text extends TramaWidget {
  /// Flutter's `Text(...)`: [data] is a constant text, a text that
  /// interpolates expressions (`'Total $count'`) or an expression as the
  /// whole text (`name.asText`).
  const Text(
    String this.data, {
    super.key,
    this.style,
    this.strutStyle,
    this.textAlign,
    this.textDirection,
    this.locale,
    this.softWrap,
    this.overflow,
    this.textScaler,
    this.maxLines,
    this.semanticsLabel,
    this.semanticsIdentifier,
    this.textWidthBasis,
    this.textHeightBehavior,
    this.hyphens,
    this.selectionColor,
  }) : textSpan = null,
       variant = null;

  /// Flutter's `Text.rich(...)`, written as `"variant": "rich"`: the
  /// [textSpan] (a [TextSpan]) instead of a text.
  const Text.rich(
    Widget this.textSpan, {
    super.key,
    this.style,
    this.strutStyle,
    this.textAlign,
    this.textDirection,
    this.locale,
    this.softWrap,
    this.overflow,
    this.textScaler,
    this.maxLines,
    this.semanticsLabel,
    this.semanticsIdentifier,
    this.textWidthBasis,
    this.textHeightBehavior,
    this.hyphens,
    this.selectionColor,
  }) : data = null,
       variant = 'rich';

  /// Reads a `text` node.
  factory Text.fromJson(NodeReader r) {
    final rich = r.variant(const {'rich'}) == 'rich';
    final style = r.textStyle('style');
    final strutStyle = r.strutStyle('strutStyle');
    final textAlign = r.textAlign('textAlign');
    final textDirection = r.config.enumValue(
      'textDirection',
      TextDirection.values,
    );
    final locale = r.config.value<String>('locale', PropType.locale);
    final softWrap = r.config.boolean('softWrap');
    final overflow = r.config.enumValue('overflow', TextOverflow.values);
    final textScaler = r.config.number('textScaler');
    final maxLines = r.config.integer('maxLines');
    final semanticsLabel = r.text('semanticsLabel');
    final semanticsIdentifier = r.config.string('semanticsIdentifier');
    final textWidthBasis = r.config.enumValue(
      'textWidthBasis',
      TextWidthBasis.values,
    );
    final textHeightBehavior = r.textHeightBehavior('textHeightBehavior');
    final hyphens = r.config.enumValue('hyphens', Hyphens.values);
    final selectionColor = r.color('selectionColor');
    if (rich) {
      return Text.rich(
        r.slot('textSpan') ?? const TextSpan(),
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
      r.requireText('data'),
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

  /// The named constructor the widget was built with, as written in
  /// `"variant"` (`rich`); `null` for the unnamed one.
  final String? variant;

  /// The text to display; `null` in [Text.rich].
  final String? data;

  /// The text to display as a [TextSpan], in [Text.rich].
  final Widget? textSpan;

  /// If non-null, the style to use for this text.
  final TextStyle? style;

  /// The strut of the lines (`StrutStyle`).
  final StrutStyle? strutStyle;

  /// How the text should be aligned horizontally.
  final TextAlign? textAlign;

  /// The directionality of the text.
  final TextDirection? textDirection;

  /// The locale, as a BCP 47 tag (`pt-BR`).
  final String? locale;

  /// Whether the text should break at soft line breaks.
  final bool? softWrap;

  /// How visual overflow should be handled.
  final TextOverflow? overflow;

  /// The scale of the font, as a number.
  final double? textScaler;

  /// An optional maximum number of lines for the text to span.
  final int? maxLines;

  /// An alternative semantics label for this text.
  final String? semanticsLabel;

  /// A unique identifier for the semantics node for this widget.
  final String? semanticsIdentifier;

  /// How the width of the text is measured.
  final TextWidthBasis? textWidthBasis;

  /// How the first and last lines apply the height of the style.
  final TextHeightBehavior? textHeightBehavior;

  /// How words are hyphenated.
  final Hyphens? hyphens;

  /// The color to use when painting the selection.
  final Color? selectionColor;

  @override
  String get type => 'text';

  @override
  void encode(NodeWriter w) => w
    ..variant(variant)
    ..text('data', data)
    ..value('style', style)
    ..value('strutStyle', strutStyle)
    ..value('textAlign', textAlign)
    ..config('textDirection', textDirection)
    ..config('locale', locale)
    ..config('softWrap', softWrap)
    ..config('overflow', overflow)
    ..config('textScaler', textScaler)
    ..config('maxLines', maxLines)
    ..text('semanticsLabel', semanticsLabel)
    ..config('semanticsIdentifier', semanticsIdentifier)
    ..config('textWidthBasis', textWidthBasis)
    ..value('textHeightBehavior', textHeightBehavior)
    ..config('hyphens', hyphens)
    ..value('selectionColor', selectionColor)
    ..slot('textSpan', textSpan);
}

/// Flutter's `TextSpan`: the `textSpan` component, a span of text with its
/// own style, inside [Text.rich]; its [children] are spans too.
///
/// ```dart
/// Text.rich(TextSpan(text: 'Hello, ', children: [
///   TextSpan(text: name.asText, style: const TextStyle(fontWeight: .bold)),
/// ]))
/// ```
final class TextSpan extends TramaWidget {
  /// Flutter's `TextSpan(...)`.
  const TextSpan({
    super.key,
    this.text,
    this.children = const [],
    this.style,
    this.onEnter,
    this.onExit,
    this.semanticsLabel,
    this.semanticsIdentifier,
    this.locale,
    this.spellOut,
    this.onTap,
  });

  /// Reads a `textSpan` node.
  factory TextSpan.fromJson(NodeReader r) => TextSpan(
    text: r.text('text'),
    children: r.children(),
    style: r.textStyle('style'),
    onEnter: r.event('enter'),
    onExit: r.event('exit'),
    semanticsLabel: r.text('semanticsLabel'),
    semanticsIdentifier: r.config.string('semanticsIdentifier'),
    locale: r.config.value<String>('locale', PropType.locale),
    spellOut: r.config.boolean('spellOut'),
    onTap: r.event('tap'),
  );

  /// The text contained in this span.
  final String? text;

  /// Additional spans to include as children.
  final List<Widget> children;

  /// The `TextStyle` to apply to this span.
  final TextStyle? style;

  /// Runs when the pointer enters the span; `event` has `position`,
  /// `localPosition` and `kind`.
  final Action? onEnter;

  /// Runs when the pointer leaves the span.
  final Action? onExit;

  /// An alternative semantics label for this span.
  final String? semanticsLabel;

  /// A unique identifier for the semantics node of this span.
  final String? semanticsIdentifier;

  /// The locale, as a BCP 47 tag.
  final String? locale;

  /// Whether assistive technologies spell the text out.
  final bool? spellOut;

  /// Runs when the span is tapped.
  final Action? onTap;

  @override
  String get type => 'textSpan';

  @override
  Set<String> get childTypes => const {'textSpan'};

  @override
  void encode(NodeWriter w) => w
    ..text('text', text)
    ..value('style', style)
    ..text('semanticsLabel', semanticsLabel)
    ..config('semanticsIdentifier', semanticsIdentifier)
    ..config('locale', locale)
    ..config('spellOut', spellOut)
    ..event('enter', onEnter)
    ..event('exit', onExit)
    ..event('tap', onTap)
    ..children(children);
}

/// Flutter's `Icon`: the `icon` component, a glyph of an icon font, by its
/// code point ([IconData]).
///
/// ```dart
/// Icon(Icons.search, size: 20, color: const Color.token('primary'))
/// Icon(IconData(0xe5d5, fontFamily: 'MaterialIcons'))
/// ```
final class Icon extends TramaWidget {
  /// Flutter's `Icon(...)`.
  const Icon(
    this.icon, {
    super.key,
    this.size,
    this.fill,
    this.weight,
    this.grade,
    this.opticalSize,
    this.color,
    this.shadows,
    this.semanticLabel,
    this.textDirection,
    this.applyTextScaling,
    this.blendMode,
    this.fontWeight,
  });

  /// Reads an `icon` node.
  factory Icon.fromJson(NodeReader r) => Icon(
    r.icon('icon'),
    size: r.config.number('size'),
    fill: r.config.number('fill'),
    weight: r.config.number('weight'),
    grade: r.config.number('grade'),
    opticalSize: r.config.number('opticalSize'),
    color: r.color('color'),
    shadows: r.wires('shadows', PropType.shadows, Shadow.of),
    semanticLabel: r.text('semanticLabel'),
    textDirection: r.config.enumValue('textDirection', TextDirection.values),
    applyTextScaling: r.config.boolean('applyTextScaling'),
    blendMode: r.config.enumValue('blendMode', BlendMode.values),
    fontWeight: r.fontWeight('fontWeight'),
  );

  /// The icon to display.
  final IconData? icon;

  /// The size of the icon in logical pixels.
  final double? size;

  /// The fill for drawing the icon.
  final double? fill;

  /// The stroke weight for drawing the icon.
  final double? weight;

  /// The grade (granular stroke weight) for drawing the icon.
  final double? grade;

  /// The optical size for drawing the icon.
  final double? opticalSize;

  /// The color to use when drawing the icon.
  final Color? color;

  /// A list of `Shadow`s that will be painted underneath the icon.
  final List<Shadow>? shadows;

  /// Semantic label for the icon.
  final String? semanticLabel;

  /// The text direction to use for rendering the icon.
  final TextDirection? textDirection;

  /// Whether to scale the size of this widget using the ambient
  /// `MediaQuery`'s `TextScaler`.
  final bool? applyTextScaling;

  /// The `BlendMode` to apply to the foreground of the icon.
  final BlendMode? blendMode;

  /// The typeface thickness to use when painting the text (e.g., bold).
  final FontWeight? fontWeight;

  @override
  String get type => 'icon';

  @override
  void encode(NodeWriter w) => w
    ..value('icon', icon)
    ..config('size', size)
    ..config('fill', fill)
    ..config('weight', weight)
    ..config('grade', grade)
    ..config('opticalSize', opticalSize)
    ..value('color', color)
    ..config('shadows', shadows)
    ..text('semanticLabel', semanticLabel)
    ..config('textDirection', textDirection)
    ..config('applyTextScaling', applyTextScaling)
    ..config('blendMode', blendMode)
    ..value('fontWeight', fontWeight);
}

/// The builder of `frameBuilder` of an [Image]: the image is [child] (a
/// `BuilderChild`), [frame] and [wasSynchronouslyLoaded] are the values
/// Flutter passes.
typedef ImageFrameBuilder = Widget Function(
  BuildContext context,
  Widget child,
  Expr<Object?> frame,
  Expr<Object?> wasSynchronouslyLoaded,
);

/// The builder of `loadingBuilder` of an [Image]: the image is [child] (a
/// `BuilderChild`), [loadingProgress] is `null` once it loaded, or a map
/// with `cumulativeBytesLoaded` and `expectedTotalBytes`.
typedef ImageLoadingBuilder = Widget Function(
  BuildContext context,
  Widget child,
  Expr<Object?> loadingProgress,
);

/// The builder of `errorBuilder` of an [Image]: [error] and [stackTrace]
/// as text.
typedef ImageErrorWidgetBuilder = Widget Function(
  BuildContext context,
  Expr<Object?> error,
  Expr<Object?> stackTrace,
);

/// Flutter's `Image`: the `image` component, an image from the network
/// ([Image.network]), an asset ([Image.asset]), a file ([Image.file]) or
/// bytes ([Image.memory]).
///
/// ```dart
/// Image.network(
///   product['photo'].asText,
///   fit: .cover,
///   loadingBuilder: (context, child, progress) => Visibility(
///     visible: progress.isNull,
///     child: child,
///     replacement: const CircularProgressIndicator(),
///   ),
/// )
/// ```
final class Image extends TramaWidget {
  /// Flutter's `Image(...)`: [image] is a URL (with `://`) or the name of
  /// an asset.
  const Image({
    super.key,
    required this.image,
    this.frameBuilder,
    this.loadingBuilder,
    this.errorBuilder,
    this.semanticLabel,
    this.excludeFromSemantics,
    this.width,
    this.height,
    this.color,
    this.colorBlendMode,
    this.fit,
    this.alignment,
    this.repeat,
    this.centerSlice,
    this.matchTextDirection,
    this.gaplessPlayback,
    this.isAntiAlias,
    this.filterQuality,
  }) : variant = null,
       src = null,
       scale = null,
       headers = null,
       cacheWidth = null,
       cacheHeight = null,
       useLogicalCacheSize = null,
       webHtmlElementStrategy = null,
       file = null,
       name = null,
       package = null,
       bytes = null;

  /// Flutter's `Image.network(...)`, written as `"variant": "network"`.
  const Image.network(
    String this.src, {
    super.key,
    this.scale,
    this.frameBuilder,
    this.loadingBuilder,
    this.errorBuilder,
    this.semanticLabel,
    this.excludeFromSemantics,
    this.width,
    this.height,
    this.color,
    this.colorBlendMode,
    this.fit,
    this.alignment,
    this.repeat,
    this.centerSlice,
    this.matchTextDirection,
    this.gaplessPlayback,
    this.filterQuality,
    this.isAntiAlias,
    this.headers,
    this.cacheWidth,
    this.cacheHeight,
    this.useLogicalCacheSize,
    this.webHtmlElementStrategy,
  }) : variant = 'network',
       image = null,
       file = null,
       name = null,
       package = null,
       bytes = null;

  /// Flutter's `Image.file(...)`, written as `"variant": "file"`: [file] is
  /// the path of the file on the device (the URL of the image on the web).
  const Image.file(
    String this.file, {
    super.key,
    this.scale,
    this.frameBuilder,
    this.errorBuilder,
    this.semanticLabel,
    this.excludeFromSemantics,
    this.width,
    this.height,
    this.color,
    this.colorBlendMode,
    this.fit,
    this.alignment,
    this.repeat,
    this.centerSlice,
    this.matchTextDirection,
    this.gaplessPlayback,
    this.isAntiAlias,
    this.filterQuality,
    this.cacheWidth,
    this.cacheHeight,
    this.useLogicalCacheSize,
  }) : variant = 'file',
       image = null,
       loadingBuilder = null,
       src = null,
       headers = null,
       webHtmlElementStrategy = null,
       name = null,
       package = null,
       bytes = null;

  /// Flutter's `Image.asset(...)`, written as `"variant": "asset"`.
  const Image.asset(
    String this.name, {
    super.key,
    this.frameBuilder,
    this.errorBuilder,
    this.semanticLabel,
    this.excludeFromSemantics,
    this.scale,
    this.width,
    this.height,
    this.color,
    this.colorBlendMode,
    this.fit,
    this.alignment,
    this.repeat,
    this.centerSlice,
    this.matchTextDirection,
    this.gaplessPlayback,
    this.isAntiAlias,
    this.package,
    this.filterQuality,
    this.cacheWidth,
    this.cacheHeight,
    this.useLogicalCacheSize,
  }) : variant = 'asset',
       image = null,
       loadingBuilder = null,
       src = null,
       headers = null,
       webHtmlElementStrategy = null,
       file = null,
       bytes = null;

  /// Flutter's `Image.memory(...)`, written as `"variant": "memory"`:
  /// [bytes] are the bytes of the image in base64.
  const Image.memory(
    String this.bytes, {
    super.key,
    this.scale,
    this.frameBuilder,
    this.errorBuilder,
    this.semanticLabel,
    this.excludeFromSemantics,
    this.width,
    this.height,
    this.color,
    this.colorBlendMode,
    this.fit,
    this.alignment,
    this.repeat,
    this.centerSlice,
    this.matchTextDirection,
    this.gaplessPlayback,
    this.isAntiAlias,
    this.filterQuality,
    this.cacheWidth,
    this.cacheHeight,
    this.useLogicalCacheSize,
  }) : variant = 'memory',
       image = null,
       loadingBuilder = null,
       src = null,
       headers = null,
       webHtmlElementStrategy = null,
       file = null,
       name = null,
       package = null;

  /// Reads an `image` node.
  factory Image.fromJson(NodeReader r) {
    final variant = r.variant(const {'network', 'file', 'asset', 'memory'});
    final image = variant == null
        ? r.config.value<String>('image', PropType.image, required: true) ?? ''
        : null;
    final semanticLabel = r.text('semanticLabel');
    final excludeFromSemantics = r.config.boolean('excludeFromSemantics');
    final width = r.config.number('width');
    final height = r.config.number('height');
    final color = r.color('color');
    final colorBlendMode = r.config.enumValue(
      'colorBlendMode',
      BlendMode.values,
    );
    final fit = r.boxFit('fit');
    final alignment = r.alignment('alignment');
    final repeat = r.config.enumValue('repeat', ImageRepeat.values);
    final centerSlice = r.config.numbers('centerSlice', PropType.rect);
    final matchTextDirection = r.config.boolean('matchTextDirection');
    final gaplessPlayback = r.config.boolean('gaplessPlayback');
    final isAntiAlias = r.config.boolean('isAntiAlias');
    final filterQuality = r.config.enumValue(
      'filterQuality',
      FilterQuality.values,
    );
    final frameBuilder = r.template<ImageFrameBuilder>(
      'frame',
      _frameLocals,
      child: true,
    );
    final errorBuilder = r.template<ImageErrorWidgetBuilder>(
      'error',
      _errorLocals,
    );
    switch (variant) {
      case 'network':
        final src = r.requireText('src');
        final scale = r.config.number('scale');
        final headers = r.config.texts('headers');
        final cacheWidth = r.config.integer('cacheWidth');
        final cacheHeight = r.config.integer('cacheHeight');
        final useLogicalCacheSize = r.config.boolean('useLogicalCacheSize');
        final webHtmlElementStrategy = r.config.enumValue(
          'webHtmlElementStrategy',
          WebHtmlElementStrategy.values,
        );
        return Image.network(
          src,
          scale: scale,
          frameBuilder: frameBuilder,
          loadingBuilder: r.template<ImageLoadingBuilder>(
            'loading',
            _loadingLocals,
            child: true,
          ),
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
          headers: headers,
          cacheWidth: cacheWidth,
          cacheHeight: cacheHeight,
          useLogicalCacheSize: useLogicalCacheSize,
          webHtmlElementStrategy: webHtmlElementStrategy,
        );
      case 'file':
        final file = r.config.string('file', required: true) ?? '';
        final scale = r.config.number('scale');
        final cacheWidth = r.config.integer('cacheWidth');
        final cacheHeight = r.config.integer('cacheHeight');
        final useLogicalCacheSize = r.config.boolean('useLogicalCacheSize');
        return Image.file(
          file,
          scale: scale,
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
      case 'asset':
        final name = r.config.string('name', required: true) ?? '';
        final scale = r.config.number('scale');
        final package = r.config.string('package');
        final cacheWidth = r.config.integer('cacheWidth');
        final cacheHeight = r.config.integer('cacheHeight');
        final useLogicalCacheSize = r.config.boolean('useLogicalCacheSize');
        return Image.asset(
          name,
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
          package: package,
          filterQuality: filterQuality,
          cacheWidth: cacheWidth,
          cacheHeight: cacheHeight,
          useLogicalCacheSize: useLogicalCacheSize,
        );
      case 'memory':
        final bytes =
            r.config.value<String>('bytes', PropType.bytes, required: true) ??
            '';
        final scale = r.config.number('scale');
        final cacheWidth = r.config.integer('cacheWidth');
        final cacheHeight = r.config.integer('cacheHeight');
        final useLogicalCacheSize = r.config.boolean('useLogicalCacheSize');
        return Image.memory(
          bytes,
          scale: scale,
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
    return Image(
      image: image,
      frameBuilder: frameBuilder,
      loadingBuilder: r.template<ImageLoadingBuilder>(
        'loading',
        _loadingLocals,
        child: true,
      ),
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

  /// The named constructor the widget was built with, as written in
  /// `"variant"` (`network`, `file`, `asset`, `memory`); `null` for the
  /// unnamed one.
  final String? variant;

  /// The image of the unnamed constructor: a URL (with `://`) or the name
  /// of an asset.
  final String? image;

  /// A builder function responsible for creating the widget that
  /// represents this image.
  final ImageFrameBuilder? frameBuilder;

  /// A builder that specifies the widget to display to the user while an
  /// image is still loading.
  final ImageLoadingBuilder? loadingBuilder;

  /// A builder function that is called if an error occurs during image
  /// loading.
  final ImageErrorWidgetBuilder? errorBuilder;

  /// A Semantic description of the image.
  final String? semanticLabel;

  /// Whether to exclude this image from semantics.
  final bool? excludeFromSemantics;

  /// If non-null, require the image to have this width (in logical pixels).
  final double? width;

  /// If non-null, require the image to have this height (in logical
  /// pixels).
  final double? height;

  /// If non-null, this color is blended with each image pixel using
  /// [colorBlendMode].
  final Color? color;

  /// Used to combine [color] with this image.
  final BlendMode? colorBlendMode;

  /// How to inscribe the image into the space allocated during layout.
  final BoxFit? fit;

  /// How to align the image within its bounds.
  final Alignment? alignment;

  /// How to paint any portions of the layout bounds not covered by the
  /// image.
  final ImageRepeat? repeat;

  /// The center slice for a nine-patch image (`[left, top, right,
  /// bottom]`).
  final List<double>? centerSlice;

  /// Whether to paint the image in the direction of the `TextDirection`.
  final bool? matchTextDirection;

  /// Whether to continue showing the old image (true), or briefly show
  /// nothing (false), when the image provider changes.
  final bool? gaplessPlayback;

  /// Whether to paint the image with anti-aliasing.
  final bool? isAntiAlias;

  /// The rendering quality of the image.
  final FilterQuality? filterQuality;

  /// The URL of the image, in [Image.network]: a text, so it takes a
  /// constant, an interpolation (`'$cdn/$id.png'`) or an expression as the
  /// whole text (`product['photo'].asText`).
  final String? src;

  /// The scale of the image (pixels per logical pixel).
  final double? scale;

  /// The HTTP headers of the request, in [Image.network].
  final Map<String, String>? headers;

  /// The width the image is decoded at, in pixels.
  final int? cacheWidth;

  /// The height the image is decoded at, in pixels.
  final int? cacheHeight;

  /// Whether [cacheWidth] and [cacheHeight] are in logical pixels.
  final bool? useLogicalCacheSize;

  /// Whether a web app draws the image with an HTML element, in
  /// [Image.network].
  final WebHtmlElementStrategy? webHtmlElementStrategy;

  /// The path of the file, in [Image.file].
  final String? file;

  /// The name of the asset, in [Image.asset].
  final String? name;

  /// The package of the asset, in [Image.asset].
  final String? package;

  /// The bytes of the image in base64, in [Image.memory].
  final String? bytes;

  @override
  String get type => 'image';

  @override
  void encode(NodeWriter w) => w
    ..variant(variant)
    ..config('image', image)
    ..text('semanticLabel', semanticLabel)
    ..config('excludeFromSemantics', excludeFromSemantics)
    ..config('width', width)
    ..config('height', height)
    ..value('color', color)
    ..config('colorBlendMode', colorBlendMode)
    ..value('fit', fit)
    ..value('alignment', alignment)
    ..config('repeat', repeat)
    ..config('centerSlice', centerSlice)
    ..config('matchTextDirection', matchTextDirection)
    ..config('gaplessPlayback', gaplessPlayback)
    ..config('isAntiAlias', isAntiAlias)
    ..config('filterQuality', filterQuality)
    ..text('src', src)
    ..config('scale', scale)
    ..config('headers', headers)
    ..config('cacheWidth', cacheWidth)
    ..config('cacheHeight', cacheHeight)
    ..config('useLogicalCacheSize', useLogicalCacheSize)
    ..config('webHtmlElementStrategy', webHtmlElementStrategy)
    ..config('file', file)
    ..config('name', name)
    ..config('package', package)
    ..config('bytes', bytes)
    ..template('frame', frameBuilder, _frameLocals, child: true)
    ..template('loading', loadingBuilder, _loadingLocals, child: true)
    ..template('error', errorBuilder, _errorLocals);
}

/// Flutter's `SelectableText`: the `selectableText` component, a text the
/// user can select and copy, or spans of text with [SelectableText.rich].
///
/// ```dart
/// SelectableText('PIX-1234-5678', style: const TextStyle.token('titleMedium'))
/// ```
final class SelectableText extends TramaWidget {
  /// Flutter's `SelectableText(...)`: [data] is a constant text, a text
  /// that interpolates expressions (`'PIX $code'`) or an expression as the
  /// whole text (`code.asText`).
  const SelectableText(
    String this.data, {
    super.key,
    this.style,
    this.strutStyle,
    this.textAlign,
    this.textDirection,
    this.textScaler,
    this.showCursor,
    this.autofocus,
    this.minLines,
    this.maxLines,
    this.cursorWidth,
    this.cursorHeight,
    this.cursorRadius,
    this.cursorColor,
    this.selectionColor,
    this.selectionHeightStyle,
    this.selectionWidthStyle,
    this.dragStartBehavior,
    this.enableInteractiveSelection,
    this.onTap,
    this.scrollPhysics,
    this.semanticsLabel,
    this.textHeightBehavior,
    this.textWidthBasis,
    this.onSelectionChanged,
  }) : variant = null,
       textSpan = null;

  /// Flutter's `SelectableText.rich(...)`, written as `"variant": "rich"`:
  /// the [textSpan] (a [TextSpan]) instead of a text.
  const SelectableText.rich(
    this.textSpan, {
    super.key,
    this.style,
    this.strutStyle,
    this.textAlign,
    this.textDirection,
    this.textScaler,
    this.showCursor,
    this.autofocus,
    this.minLines,
    this.maxLines,
    this.cursorWidth,
    this.cursorHeight,
    this.cursorRadius,
    this.cursorColor,
    this.selectionColor,
    this.selectionHeightStyle,
    this.selectionWidthStyle,
    this.dragStartBehavior,
    this.enableInteractiveSelection,
    this.onTap,
    this.scrollPhysics,
    this.semanticsLabel,
    this.textHeightBehavior,
    this.textWidthBasis,
    this.onSelectionChanged,
  }) : variant = 'rich',
       data = null;

  /// Reads a `selectableText` node.
  factory SelectableText.fromJson(NodeReader r) {
    final rich = r.variant(const {'rich'}) == 'rich';
    final style = r.textStyle('style');
    final strutStyle = r.strutStyle('strutStyle');
    final textAlign = r.textAlign('textAlign');
    final textDirection = r.config.enumValue(
      'textDirection',
      TextDirection.values,
    );
    final textScaler = r.config.number('textScaler');
    final showCursor = r.config.boolean('showCursor');
    final autofocus = r.config.boolean('autofocus');
    final minLines = r.config.integer('minLines');
    final maxLines = r.config.integer('maxLines');
    final cursorWidth = r.config.number('cursorWidth');
    final cursorHeight = r.config.number('cursorHeight');
    final cursorRadius = r.config.number('cursorRadius');
    final cursorColor = r.color('cursorColor');
    final selectionColor = r.color('selectionColor');
    final selectionHeightStyle = r.config.enumValue(
      'selectionHeightStyle',
      BoxHeightStyle.values,
    );
    final selectionWidthStyle = r.config.enumValue(
      'selectionWidthStyle',
      BoxWidthStyle.values,
    );
    final dragStartBehavior = r.config.enumValue(
      'dragStartBehavior',
      DragStartBehavior.values,
    );
    final enableInteractiveSelection = r.config.boolean(
      'enableInteractiveSelection',
    );
    final onTap = r.event('tap');
    final scrollPhysics = r.config.value<String>(
      'scrollPhysics',
      PropType.scrollPhysics,
    );
    final semanticsLabel = r.text('semanticsLabel');
    final textHeightBehavior = r.textHeightBehavior('textHeightBehavior');
    final textWidthBasis = r.config.enumValue(
      'textWidthBasis',
      TextWidthBasis.values,
    );
    final onSelectionChanged = r.event('selectionChanged');
    final textSpan = r.slot('textSpan');
    if (rich) {
      return SelectableText.rich(
        textSpan,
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
        cursorRadius: cursorRadius,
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
      r.requireText('data'),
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
      cursorRadius: cursorRadius,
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

  /// The named constructor the widget was built with, as written in
  /// `"variant"` (`rich`); `null` for the unnamed one.
  final String? variant;

  /// The text to display; `null` in [SelectableText.rich].
  final String? data;

  /// The text to display as a [TextSpan], in [SelectableText.rich].
  final Widget? textSpan;

  /// The style to use for the text.
  final TextStyle? style;

  /// The strut of the lines (`StrutStyle`).
  final StrutStyle? strutStyle;

  /// How the text should be aligned horizontally.
  final TextAlign? textAlign;

  /// The directionality of the text.
  final TextDirection? textDirection;

  /// The scale of the font, as a number.
  final double? textScaler;

  /// Whether to show the cursor.
  final bool? showCursor;

  /// Whether the text takes the focus when it appears.
  final bool? autofocus;

  /// The least number of lines the text takes.
  final int? minLines;

  /// The most lines the text spans.
  final int? maxLines;

  /// The width of the cursor.
  final double? cursorWidth;

  /// The height of the cursor.
  final double? cursorHeight;

  /// The radius of the corners of the cursor.
  final double? cursorRadius;

  /// The color of the cursor.
  final Color? cursorColor;

  /// The color to use when painting the selection.
  final Color? selectionColor;

  /// Controls how tall the selection highlight boxes are computed to be.
  final BoxHeightStyle? selectionHeightStyle;

  /// Controls how wide the selection highlight boxes are computed to be.
  final BoxWidthStyle? selectionWidthStyle;

  /// When a drag starts: at the first touch or after the drag gesture
  /// wins.
  final DragStartBehavior? dragStartBehavior;

  /// Whether the user may select the text.
  final bool? enableInteractiveSelection;

  /// Called when the user taps on this selectable text.
  final Action? onTap;

  /// How the text scrolls (`ScrollPhysics`).
  final String? scrollPhysics;

  /// An alternative semantics label for this text.
  final String? semanticsLabel;

  /// How the first and last lines apply the height of the style.
  final TextHeightBehavior? textHeightBehavior;

  /// How the width of the text is measured.
  final TextWidthBasis? textWidthBasis;

  /// Runs when the selection changes; `event` has `selection`
  /// (`baseOffset`, `extentOffset`) and `cause`.
  final Action? onSelectionChanged;

  @override
  String get type => 'selectableText';

  @override
  Map<String, MethodSpec> get methods => _focusMethods;

  @override
  void encode(NodeWriter w) => w
    ..variant(variant)
    ..text('data', data)
    ..value('style', style)
    ..value('strutStyle', strutStyle)
    ..value('textAlign', textAlign)
    ..config('textDirection', textDirection)
    ..config('textScaler', textScaler)
    ..config('showCursor', showCursor)
    ..config('autofocus', autofocus)
    ..config('minLines', minLines)
    ..config('maxLines', maxLines)
    ..config('cursorWidth', cursorWidth)
    ..config('cursorHeight', cursorHeight)
    ..config('cursorRadius', cursorRadius)
    ..value('cursorColor', cursorColor)
    ..value('selectionColor', selectionColor)
    ..config('selectionHeightStyle', selectionHeightStyle)
    ..config('selectionWidthStyle', selectionWidthStyle)
    ..config('dragStartBehavior', dragStartBehavior)
    ..config('enableInteractiveSelection', enableInteractiveSelection)
    ..config('scrollPhysics', scrollPhysics)
    ..text('semanticsLabel', semanticsLabel)
    ..value('textHeightBehavior', textHeightBehavior)
    ..config('textWidthBasis', textWidthBasis)
    ..event('tap', onTap)
    ..event('selectionChanged', onSelectionChanged)
    ..slot('textSpan', textSpan);
}
