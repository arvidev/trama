/// The components of trama drawn without Material, with
/// `package:flutter/widgets.dart` only.
///
/// Register [widgetComponents] in a `TramaWidgets` registry to render the
/// 50 components of `package:trama` that need no Material (layout such
/// as `column`, `container`, `positioned` and `transform`; `text`,
/// `textSpan`, `image` and `icon`; the lazy `listView`, `gridView`,
/// `pageView`, `customScrollView` and slivers; `dismissible`; the implicit
/// animations; `hero`, `gestureDetector`, `semantics`, `popScope` and
/// `radioGroup`) and the `coreWidgets` of `trama_flutter`. `icon` builds
/// the `IconData` from the code point of the node, so the app keeps the
/// whole icon font (`flutter build --no-tree-shake-icons`); a design system
/// registers its own builders for the other components, on the same
/// classes of `package:trama`.
///
/// ```dart
/// import 'package:trama/trama.dart';
/// import 'package:trama_components/widgets.dart';
/// import 'package:trama_flutter/trama_flutter.dart';
///
/// final registry = (TramaWidgets()
///       ..use(widgetComponents)
///       ..node(t.FilledButton.fromJson, const BrandButtonBuilder()))
///     .freeze();
/// ```
///
/// `package:trama_components/material.dart` draws all of them with
/// Material.
library;

export 'src/widgets/widget_components.dart' show widgetComponents;
