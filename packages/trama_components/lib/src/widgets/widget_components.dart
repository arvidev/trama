import 'package:flutter/widgets.dart';
import 'package:trama/trama.dart';
import 'package:trama_flutter/trama_flutter.dart';

import '../components/buttons.dart' show buttonWidgets;
import '../components/forms.dart' show formWidgets;
import '../components/interaction.dart' show interactionWidgets;
import '../components/layout.dart' show layoutWidgets;
import '../components/navigation.dart' show navigationWidgets;
import '../components/scrolling.dart' show scrollingWidgets;
import '../components/support.dart' show TokenFallbacks;
import '../components/surfaces.dart' show surfaceWidgets;
import '../components/text.dart' show textWidgets;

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
/// nearest `TramaTheme`. `icon` builds the `IconData` from the code point
/// of the node, so the app keeps the whole icon font (build it with
/// `flutter build --no-tree-shake-icons`). The other components of
/// [basicCatalog] (`filledButton`, `textField`, `checkbox`...) are reserved
/// for their specs, so a design system registers its own builders for
/// them:
///
/// ```dart
/// final registry = (TramaWidgets()
///       ..use(widgetComponents)
///       ..node(t.FilledButton.fromJson, const BrandButtonBuilder()))
///     .freeze();
/// ```
///
/// `materialComponents` of `package:trama_components/material.dart`
/// already includes these components, with the Material theme as the
/// fallback of the tokens.
void widgetComponents(TramaWidgets registry) {
  registry
    ..use(coreWidgets)
    ..reserve(basicCatalog);
  registerWidgets(registry, const TokenFallbacks());
}

/// The semantic colors a builder falls back to when the nearest
/// `TramaTheme` does not define a token.
typedef ColorTokens = Map<String, Color> Function(BuildContext context);

/// The semantic text styles a builder falls back to when the nearest
/// `TramaTheme` does not define a token.
typedef TextStyleTokens = Map<String, TextStyle> Function(BuildContext context);

/// Registers every component without Material with its builder, with the
/// fallbacks of [tokens]. Not exported: `widgetComponents` and
/// `materialComponents` call it.
void registerWidgets(TramaWidgets registry, TokenFallbacks tokens) =>
    registry.nodes([
      ...layoutWidgets(tokens),
      ...textWidgets(tokens),
      ...scrollingWidgets(tokens),
      ...interactionWidgets(tokens),
      ...buttonWidgets(tokens),
      ...formWidgets(tokens),
      ...navigationWidgets(tokens),
      ...surfaceWidgets(tokens),
    ]);
