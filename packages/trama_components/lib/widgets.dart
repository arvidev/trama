/// The components of trama drawn without Material, with
/// `package:flutter/widgets.dart` only.
///
/// Register [widgetComponents] in a `TramaWidgets` registry to render the
/// 50 components of `package:trama` that need no Material (layout such
/// as `column`, `container`, `positioned` and `transform`; `text`,
/// `textSpan`, `image` and `icon`; the lazy `listView`, `gridView`,
/// `pageView`, `customScrollView` and slivers; `dismissible`; the implicit
/// animations; `hero`, `gestureDetector`, `semantics`, `popScope` and
/// `radioGroup`) and the `coreWidgets` of `trama_flutter`. Importing only this library brings neither Material
/// nor the icon font: `icon` shows the icon sets the app registers, and a
/// design system registers its own builders for the other components, on
/// the same specs of `package:trama`.
///
/// ```dart
/// import 'package:trama/trama.dart';
/// import 'package:trama_components/widgets.dart';
/// import 'package:trama_flutter/trama_flutter.dart';
///
/// final registry = (TramaWidgets()
///       ..use(widgetComponents)
///       ..component(const ComponentDefinition(filledButtonSpec, brandButton)))
///     .freeze();
/// ```
///
/// `package:trama_components/material.dart` draws all of them with
/// Material.
library;

export 'src/widgets/widget_components.dart' show widgetComponents;
