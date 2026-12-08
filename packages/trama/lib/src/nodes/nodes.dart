// The basic components written as classes, by group. Each group owns its
// file (see doc/contributing/components.md); this one only joins them.

import 'package:trama_core/widgets.dart';

import 'buttons.dart';
import 'forms.dart';
import 'interaction.dart';
import 'layout.dart';
import 'navigation.dart';
import 'scrolling.dart';
import 'surfaces.dart';
import 'text.dart';

export 'buttons.dart';
export 'forms.dart';
export 'interaction.dart';
export 'layout.dart';
export 'navigation.dart';
export 'scrolling.dart';
export 'surfaces.dart';
export 'text.dart';

/// Every basic component written as a class, by its `fromJson`:
/// `basicCatalog` derives their specs from it.
const basicNodes = <NodeDecoder>[
  ...layoutNodes,
  ...textNodes,
  ...scrollingNodes,
  ...interactionNodes,
  ...buttonNodes,
  ...formNodes,
  ...navigationNodes,
  ...surfaceNodes,
];
