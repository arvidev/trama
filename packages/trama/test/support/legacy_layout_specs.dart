// The specs of the layout components as the generator wrote them before
// they became classes (commit 05a5ee7), kept to check the specs derived
// from their fromJson.

import 'package:trama_core/trama.dart';

const legacyAlignSpec = ComponentSpec(
  'align',
  props: {
    'alignment': Prop(PropType.alignment),
    'widthFactor': Prop(PropType.number),
    'heightFactor': Prop(PropType.number),
  },
  children: ChildPolicy.one,
);

const legacyAspectRatioSpec = ComponentSpec(
  'aspectRatio',
  props: {'aspectRatio': Prop(PropType.number, required: true)},
  children: ChildPolicy.one,
);

const legacyCenterSpec = ComponentSpec(
  'center',
  props: {
    'widthFactor': Prop(PropType.number),
    'heightFactor': Prop(PropType.number),
  },
  children: ChildPolicy.one,
);

const legacyClipOvalSpec = ComponentSpec(
  'clipOval',
  props: {
    'clipBehavior': Prop(
      PropType.oneOf([
        'none',
        'hardEdge',
        'antiAlias',
        'antiAliasWithSaveLayer',
      ]),
    ),
  },
  children: ChildPolicy.one,
);

const legacyClipRRectSpec = ComponentSpec(
  'clipRRect',
  props: {
    'borderRadius': Prop(PropType.borderRadius),
    'clipBehavior': Prop(
      PropType.oneOf([
        'none',
        'hardEdge',
        'antiAlias',
        'antiAliasWithSaveLayer',
      ]),
    ),
  },
  children: ChildPolicy.one,
);

const legacyConstrainedBoxSpec = ComponentSpec(
  'constrainedBox',
  props: {'constraints': Prop(PropType.constraints, required: true)},
  children: ChildPolicy.one,
);

const legacyContainerSpec = ComponentSpec(
  'container',
  props: {
    'alignment': Prop(PropType.alignment),
    'padding': Prop(PropType.insets),
    'color': Prop(PropType.color),
    'isAntiAlias': Prop(PropType.boolean),
    'decoration': Prop(PropType.boxDecoration),
    'foregroundDecoration': Prop(PropType.boxDecoration),
    'width': Prop(PropType.number),
    'height': Prop(PropType.number),
    'constraints': Prop(PropType.constraints),
    'margin': Prop(PropType.insets),
    'transform': Prop(PropType.matrix4),
    'transformAlignment': Prop(PropType.alignment),
    'clipBehavior': Prop(
      PropType.oneOf([
        'none',
        'hardEdge',
        'antiAlias',
        'antiAliasWithSaveLayer',
      ]),
    ),
  },
  children: ChildPolicy.one,
);

const legacyDecoratedBoxSpec = ComponentSpec(
  'decoratedBox',
  props: {
    'decoration': Prop(PropType.boxDecoration, required: true),
    'position': Prop(PropType.oneOf(['background', 'foreground'])),
  },
  children: ChildPolicy.one,
);

const legacyExpandedSpec = ComponentSpec(
  'expanded',
  props: {'flex': Prop(PropType.integer)},
  children: ChildPolicy.one,
  parent: {'row', 'column'},
);

const legacyFittedBoxSpec = ComponentSpec(
  'fittedBox',
  props: {
    'fit': Prop(
      PropType.oneOf([
        'fill',
        'contain',
        'cover',
        'fitWidth',
        'fitHeight',
        'none',
        'scaleDown',
      ]),
    ),
    'alignment': Prop(PropType.alignment),
    'clipBehavior': Prop(
      PropType.oneOf([
        'none',
        'hardEdge',
        'antiAlias',
        'antiAliasWithSaveLayer',
      ]),
    ),
  },
  children: ChildPolicy.one,
);

const legacyFlexibleSpec = ComponentSpec(
  'flexible',
  props: {
    'flex': Prop(PropType.integer),
    'fit': Prop(PropType.oneOf(['tight', 'loose'])),
  },
  children: ChildPolicy.one,
  parent: {'row', 'column'},
);

const legacyFractionallySizedBoxSpec = ComponentSpec(
  'fractionallySizedBox',
  props: {
    'alignment': Prop(PropType.alignment),
    'widthFactor': Prop(PropType.number),
    'heightFactor': Prop(PropType.number),
  },
  children: ChildPolicy.one,
);

const legacyIndexedStackSpec = ComponentSpec(
  'indexedStack',
  props: {
    'alignment': Prop(PropType.alignment),
    'textDirection': Prop(PropType.oneOf(['rtl', 'ltr'])),
    'clipBehavior': Prop(
      PropType.oneOf([
        'none',
        'hardEdge',
        'antiAlias',
        'antiAliasWithSaveLayer',
      ]),
    ),
    'sizing': Prop(PropType.oneOf(['loose', 'expand', 'passthrough'])),
    'index': Prop(PropType.integer),
  },
  children: ChildPolicy.many,
);

const legacyLayoutBuilderSpec = ComponentSpec(
  'layoutBuilder',
  props: {},
  locals: {
    'children': {'constraints'},
  },
  children: ChildPolicy.one,
);

const legacyOpacitySpec = ComponentSpec(
  'opacity',
  props: {
    'opacity': Prop(PropType.number, required: true),
    'alwaysIncludeSemantics': Prop(PropType.boolean),
  },
  children: ChildPolicy.one,
);

const legacyPaddingSpec = ComponentSpec(
  'padding',
  props: {'padding': Prop(PropType.insets, required: true)},
  children: ChildPolicy.one,
);

const legacyPositionedSpec = ComponentSpec(
  'positioned',
  props: {
    'left': Prop(PropType.number),
    'top': Prop(PropType.number),
    'right': Prop(PropType.number),
    'bottom': Prop(PropType.number),
    'width': Prop(PropType.number),
    'height': Prop(PropType.number),
  },
  variants: {
    'fromRect': {'rect': Prop(PropType.rect, required: true)},
    'fromRelativeRect': {'rect': Prop(PropType.relativeRect, required: true)},
    'fill': {
      'left': Prop(PropType.number),
      'top': Prop(PropType.number),
      'right': Prop(PropType.number),
      'bottom': Prop(PropType.number),
    },
    'directional': {
      'textDirection': Prop(PropType.oneOf(['rtl', 'ltr']), required: true),
      'start': Prop(PropType.number),
      'top': Prop(PropType.number),
      'end': Prop(PropType.number),
      'bottom': Prop(PropType.number),
      'width': Prop(PropType.number),
      'height': Prop(PropType.number),
    },
  },
  children: ChildPolicy.one,
  parent: {'stack', 'indexedStack'},
);

const legacyRowSpec = ComponentSpec(
  'row',
  props: {
    'mainAxisAlignment': Prop(
      PropType.oneOf([
        'start',
        'end',
        'center',
        'spaceBetween',
        'spaceAround',
        'spaceEvenly',
      ]),
    ),
    'mainAxisSize': Prop(PropType.oneOf(['min', 'max'])),
    'crossAxisAlignment': Prop(
      PropType.oneOf(['start', 'end', 'center', 'stretch', 'baseline']),
    ),
    'textDirection': Prop(PropType.oneOf(['rtl', 'ltr'])),
    'verticalDirection': Prop(PropType.oneOf(['up', 'down'])),
    'textBaseline': Prop(PropType.oneOf(['alphabetic', 'ideographic'])),
    'spacing': Prop(PropType.number),
  },
  children: ChildPolicy.many,
);

const legacySafeAreaSpec = ComponentSpec(
  'safeArea',
  props: {
    'left': Prop(PropType.boolean),
    'top': Prop(PropType.boolean),
    'right': Prop(PropType.boolean),
    'bottom': Prop(PropType.boolean),
    'minimum': Prop(PropType.insets),
    'maintainBottomViewPadding': Prop(PropType.boolean),
  },
  children: ChildPolicy.one,
);

const legacySizedBoxSpec = ComponentSpec(
  'sizedBox',
  props: {'width': Prop(PropType.number), 'height': Prop(PropType.number)},
  variants: {
    'expand': {},
    'shrink': {},
    'fromSize': {'size': Prop(PropType.size)},
    'square': {'dimension': Prop(PropType.number)},
  },
  children: ChildPolicy.one,
);

const legacySpacerSpec = ComponentSpec(
  'spacer',
  props: {'flex': Prop(PropType.integer)},
  parent: {'row', 'column'},
);

const legacyStackSpec = ComponentSpec(
  'stack',
  props: {
    'alignment': Prop(PropType.alignment),
    'textDirection': Prop(PropType.oneOf(['rtl', 'ltr'])),
    'fit': Prop(PropType.oneOf(['loose', 'expand', 'passthrough'])),
    'clipBehavior': Prop(
      PropType.oneOf([
        'none',
        'hardEdge',
        'antiAlias',
        'antiAliasWithSaveLayer',
      ]),
    ),
  },
  children: ChildPolicy.many,
);

const legacyTransformSpec = ComponentSpec(
  'transform',
  props: {
    'transform': Prop(PropType.matrix4, required: true),
    'origin': Prop(PropType.offset),
    'alignment': Prop(PropType.alignment),
    'transformHitTests': Prop(PropType.boolean),
    'filterQuality': Prop(PropType.oneOf(['none', 'low', 'medium', 'high'])),
  },
  variants: {
    'rotate': {
      'angle': Prop(PropType.number, required: true),
      'origin': Prop(PropType.offset),
      'alignment': Prop(PropType.alignment),
      'transformHitTests': Prop(PropType.boolean),
      'filterQuality': Prop(PropType.oneOf(['none', 'low', 'medium', 'high'])),
    },
    'translate': {
      'offset': Prop(PropType.offset, required: true),
      'transformHitTests': Prop(PropType.boolean),
      'filterQuality': Prop(PropType.oneOf(['none', 'low', 'medium', 'high'])),
    },
    'scale': {
      'scale': Prop(PropType.number),
      'scaleX': Prop(PropType.number),
      'scaleY': Prop(PropType.number),
      'origin': Prop(PropType.offset),
      'alignment': Prop(PropType.alignment),
      'transformHitTests': Prop(PropType.boolean),
      'filterQuality': Prop(PropType.oneOf(['none', 'low', 'medium', 'high'])),
    },
    'flip': {
      'flipX': Prop(PropType.boolean),
      'flipY': Prop(PropType.boolean),
      'origin': Prop(PropType.offset),
      'transformHitTests': Prop(PropType.boolean),
      'filterQuality': Prop(PropType.oneOf(['none', 'low', 'medium', 'high'])),
    },
  },
  children: ChildPolicy.one,
);

const legacyVisibilitySpec = ComponentSpec(
  'visibility',
  props: {
    'visible': Prop(PropType.boolean),
    'maintainState': Prop(PropType.boolean),
    'maintainAnimation': Prop(PropType.boolean),
    'maintainSize': Prop(PropType.boolean),
    'maintainSemantics': Prop(PropType.boolean),
    'maintainInteractivity': Prop(PropType.boolean),
    'maintainFocusability': Prop(PropType.boolean),
  },
  variants: {
    'maintain': {'visible': Prop(PropType.boolean)},
  },
  slots: {'replacement'},
  children: ChildPolicy.one,
);

const legacyWrapSpec = ComponentSpec(
  'wrap',
  props: {
    'direction': Prop(PropType.oneOf(['horizontal', 'vertical'])),
    'alignment': Prop(
      PropType.oneOf([
        'start',
        'end',
        'center',
        'spaceBetween',
        'spaceAround',
        'spaceEvenly',
      ]),
    ),
    'spacing': Prop(PropType.number),
    'runAlignment': Prop(
      PropType.oneOf([
        'start',
        'end',
        'center',
        'spaceBetween',
        'spaceAround',
        'spaceEvenly',
      ]),
    ),
    'runSpacing': Prop(PropType.number),
    'crossAxisAlignment': Prop(PropType.oneOf(['start', 'end', 'center'])),
    'textDirection': Prop(PropType.oneOf(['rtl', 'ltr'])),
    'verticalDirection': Prop(PropType.oneOf(['up', 'down'])),
    'clipBehavior': Prop(
      PropType.oneOf([
        'none',
        'hardEdge',
        'antiAlias',
        'antiAliasWithSaveLayer',
      ]),
    ),
  },
  children: ChildPolicy.many,
);
