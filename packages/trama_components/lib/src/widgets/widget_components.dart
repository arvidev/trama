import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' show Hyphens, SemanticsHitTestBehavior, SemanticsInputType;

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:trama/trama.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'file_image.dart';

part 'animation.dart';
part 'form.dart';
part 'interaction.dart';
part 'layout.dart';
part 'scrolling.dart';
part 'text.dart';

/// The components of `package:trama` that need no Material: [coreWidgets]
/// (built-in functions, the SDK effects, `defer` and `builderChild`) plus a
/// builder from `package:flutter/widgets.dart` for each one, registered
/// with its spec from `package:trama`.
///
/// | Group | Components |
/// |---|---|
/// | layout | `align`, `aspectRatio`, `center`, `clipOval`, `clipRRect`, `column`, `constrainedBox`, `container`, `decoratedBox`, `expanded`, `fittedBox`, `flexible`, `fractionallySizedBox`, `indexedStack`, `layoutBuilder`, `opacity`, `padding`, `positioned`, `row`, `safeArea`, `sizedBox`, `spacer`, `stack`, `transform`, `visibility`, `wrap` |
/// | text and image | `text` (and `rich` with `textSpan`), `textSpan`, `icon`, `image` |
/// | scrolling | `listView`, `gridView`, `pageView`, `singleChildScrollView`, `customScrollView`, `sliverList`, `sliverGrid`, `sliverPadding`, `sliverToBoxAdapter`, `dismissible` |
/// | animation | `animatedContainer`, `animatedCrossFade`, `animatedOpacity`, `animatedSize`, `animatedSwitcher`, `hero` |
/// | interaction | `gestureDetector`, `semantics`, `popScope`, `radioGroup` |
/// | forms | `form` (with the methods `validate`, `save`, `reset` and `clearError` of `FormState`), `formField` (a template with the local `field`, bound with `bind`) |
///
/// Each builder calls the widget of Flutter with the same name, with the
/// props of the node and the defaults of Flutter for the props it does not
/// set. The scrollables expose `animateTo` and `jumpTo` (`pageView`:
/// `animateToPage`, `jumpToPage`, `nextPage` and `previousPage`), and
/// lazy lists and grids build only the items on screen.
///
/// Semantic tokens (`@primary`, `"style": "titleMedium"`) come from the
/// nearest `TramaTheme`. It does not import Material nor the icon font,
/// and registers no icon: `icon` shows the icons of the sets the app
/// registers (`registry.icons(...)`) and an empty box for other names. The
/// other components of [basicCatalog] (`filledButton`, `textField`,
/// `checkbox`...) are reserved for their specs, so a design system
/// registers its own builders for them:
///
/// ```dart
/// final registry = (TramaWidgets()
///       ..use(widgetComponents)
///       ..component(const ComponentDefinition(filledButtonSpec, brandButton)))
///     .freeze();
/// ```
///
/// `materialComponents` of `package:trama_components/material.dart`
/// already includes these components, with the Material theme as the
/// fallback of the tokens.
void widgetComponents(TramaWidgets registry) => registry
  ..use(coreWidgets)
  ..reserve(basicCatalog)
  ..use(const WidgetBuilders().register);

/// The semantic colors a builder falls back to when the nearest
/// `TramaTheme` does not define a token.
typedef ColorTokens = Map<String, Color> Function(BuildContext context);

/// The semantic text styles a builder falls back to when the nearest
/// `TramaTheme` does not define a token.
typedef TextStyleTokens = Map<String, TextStyle> Function(BuildContext context);

/// The reader of the values of [c], with [colors] and [styles] as the
/// fallback of the tokens.
TramaValues valuesOf(
  TramaContext c, {
  ColorTokens? colors,
  TextStyleTokens? styles,
}) => TramaValues(
  c.context,
  colors: colors?.call(c.context),
  textStyles: styles?.call(c.context),
);

/// The color of [prop]: `#RRGGBB`, `#AARRGGBB` or a token `@name`, read
/// from the nearest `TramaTheme` and then from [colors].
Color? resolveColor(TramaContext c, String prop, {ColorTokens? colors}) =>
    TramaStyle.colorOf(
      c.context,
      c.value(prop),
      fallback: colors?.call(c.context),
    );

/// The builders of the components without Material, with [colors] and
/// [styles] as the fallback of the tokens and [iconPlaceholder] for an
/// icon name no icon set has. Not exported: `widgetComponents` and
/// `materialComponents` register them.
final class WidgetBuilders {
  /// The builders with these fallbacks.
  const WidgetBuilders({this.colors, this.styles, this.iconPlaceholder});

  /// The colors of the tokens the `TramaTheme` does not define.
  final ColorTokens? colors;

  /// The text styles of the tokens the `TramaTheme` does not define.
  final TextStyleTokens? styles;

  /// The icon shown for a name no icon set has; an empty box when `null`.
  final IconData? iconPlaceholder;

  /// Registers every component without Material with its builder.
  void register(TramaWidgets registry) {
    final builders = <ComponentSpec, ComponentBuilder>{
      alignSpec: buildAlign,
      aspectRatioSpec: buildAspectRatio,
      centerSpec: buildCenter,
      clipOvalSpec: buildClipOval,
      clipRRectSpec: buildClipRRect,
      columnSpec: buildColumn,
      constrainedBoxSpec: buildConstrainedBox,
      containerSpec: container,
      decoratedBoxSpec: decoratedBox,
      expandedSpec: buildExpanded,
      fittedBoxSpec: buildFittedBox,
      flexibleSpec: buildFlexible,
      fractionallySizedBoxSpec: buildFractionallySizedBox,
      indexedStackSpec: buildIndexedStack,
      layoutBuilderSpec: buildLayoutBuilder,
      opacitySpec: buildOpacity,
      paddingSpec: buildPadding,
      positionedSpec: buildPositioned,
      rowSpec: buildRow,
      safeAreaSpec: buildSafeArea,
      sizedBoxSpec: buildSizedBox,
      spacerSpec: buildSpacer,
      stackSpec: buildStack,
      transformSpec: buildTransform,
      visibilitySpec: buildVisibility,
      wrapSpec: buildWrap,
      iconSpec: icon,
      imageSpec: image,
      textSpec: text,
      textSpanSpec: textSpan,
      customScrollViewSpec: buildCustomScrollView,
      dismissibleSpec: buildDismissible,
      gridViewSpec: buildGridView,
      listViewSpec: buildListView,
      pageViewSpec: buildPageView,
      singleChildScrollViewSpec: buildSingleChildScrollView,
      sliverGridSpec: buildSliverGrid,
      sliverListSpec: buildSliverList,
      sliverPaddingSpec: buildSliverPadding,
      sliverToBoxAdapterSpec: buildSliverToBoxAdapter,
      animatedContainerSpec: animatedContainer,
      animatedCrossFadeSpec: buildAnimatedCrossFade,
      animatedOpacitySpec: buildAnimatedOpacity,
      animatedSizeSpec: buildAnimatedSize,
      animatedSwitcherSpec: buildAnimatedSwitcher,
      heroSpec: buildHero,
      gestureDetectorSpec: buildGestureDetector,
      popScopeSpec: buildPopScope,
      semanticsSpec: buildSemantics,
      radioGroupSpec: buildRadioGroup,
      formSpec: buildForm,
      formFieldSpec: buildFormField,
    };
    builders.forEach(
      (spec, build) => registry.component(ComponentDefinition(spec, build)),
    );
  }

  TramaValues _values(TramaContext c) =>
      valuesOf(c, colors: colors, styles: styles);

  /// The builder of `text`.
  Widget text(TramaContext c) => buildText(c, colors: colors, styles: styles);

  /// The builder of `textSpan` drawn on its own, as a `Text.rich`.
  Widget textSpan(TramaContext c) =>
      buildTextSpan(c, colors: colors, styles: styles);

  /// The builder of `container`.
  Widget container(TramaContext c) => buildContainer(c, colors: colors);

  /// The builder of `animatedContainer`.
  Widget animatedContainer(TramaContext c) =>
      buildAnimatedContainer(c, colors: colors);

  /// The builder of `decoratedBox`.
  Widget decoratedBox(TramaContext c) => DecoratedBox(
    decoration:
        _values(c).decoration(c.value('decoration')) ?? const BoxDecoration(),
    position:
        _enum(c, 'position', DecorationPosition.values) ??
        DecorationPosition.background,
    child: c.child,
  );

  /// The builder of `image`.
  Widget image(TramaContext c) => buildImage(c, colors: colors);

  /// The builder of `icon`.
  Widget icon(TramaContext c) =>
      buildIcon(c, colors: colors, placeholder: iconPlaceholder);
}

double? _double(Object? value) => value is num ? value.toDouble() : null;

T? _enum<T extends Enum>(TramaContext c, String prop, List<T> values) =>
    TramaStyle.enumValue(values, c.value(prop));

/// `[x, y]` of an offset, for the payload of an event.
List<double> _point(Offset offset) => [offset.dx, offset.dy];

/// A locale from a BCP 47 tag, such as `pt-BR` or `zh-Hans-CN`.
Locale? _locale(Object? value) {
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

/// The `ScrollController` of a scrollable node, kept while it is on
/// screen, with the methods `animateTo` and `jumpTo` exposed.
ScrollController scrollControllerOf(TramaContext c) {
  final controller = c.keep(
    'scrollController',
    ScrollController.new,
    dispose: (controller) => controller.dispose(),
  );
  c.expose({
    'animateTo': (args) async {
      if (!controller.hasClients) return null;
      await controller.animateTo(
        _double(args['offset']) ?? 0,
        duration: TramaStyle.duration(args['duration']) ?? Duration.zero,
        curve: TramaStyle.curve(args['curve']) ?? Curves.linear,
      );
      return null;
    },
    'jumpTo': (args) {
      if (controller.hasClients) controller.jumpTo(_double(args['value']) ?? 0);
      return null;
    },
  });
  return controller;
}
