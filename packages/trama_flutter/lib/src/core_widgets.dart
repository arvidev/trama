import 'package:flutter/widgets.dart';
import 'package:trama_core/trama.dart';

import 'component.dart';
import 'defer.dart';
import 'feed.dart';
import 'hybrid.dart';
import 'presentation.dart';

/// The part of the protocol that does not depend on a design: the built-in
/// functions ([coreFunctions]), the SDK effects `fetch` and the navigation
/// actions ([sdkActions]) with the presenter of `showGeneralDialog`
/// ([presentGeneralDialog]), the actions of the feeds (`loadMore`,
/// `refresh`) with [basicFeedPlaceholder] as the feed placeholder, the
/// `defer` component ([deferWidgets]), the `hostSlot` component
/// ([hostSlotWidgets]) and `builderChild`, the `child` of a builder inside
/// its template.
///
/// A component catalog builds on it: `widgetComponents` and
/// `materialComponents` of `trama_components` already use it. A registry
/// with components of its own only adds `registry.use(coreWidgets)` (and
/// `registry.reserve(basicCatalog)` to take the names of `package:trama`):
///
/// ```dart
/// final registry = (TramaWidgets()
///       ..use(coreWidgets)
///       ..reserve(basicCatalog)
///       ..component(const ComponentDefinition(textSpec, buildText))
///       ..component(const ComponentDefinition(columnSpec, buildColumn)))
///     .freeze();
/// ```
///
/// Without it, screens cannot call `upper`, `len` and the other built-in
/// functions, `fetch` a service, `push` or `pop` screens, or `defer`
/// parts. Apply it once: a second `use` throws, as for any name registered
/// twice.
void coreWidgets(TramaWidgets registry) => registry
  ..use(coreFunctions)
  ..use(sdkActions)
  ..use(deferWidgets)
  ..use(hostSlotWidgets)
  ..presenter('generalDialog', presentGeneralDialog)
  ..feedPlaceholder(basicFeedPlaceholder)
  ..component(const ComponentDefinition(builderChildSpec, _builderChild));

Widget _builderChild(TramaContext c) =>
    c.builderChild ?? const SizedBox.shrink();
