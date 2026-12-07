// The components of the first catalog, before the names of Flutter
// (block 1 of the catalog spec). The tests of the validator, the session
// and the export of trama_core keep using them as plain test data: they
// check the rules of the protocol, not the catalog of `package:trama`.

import 'package:trama_core/trama.dart';

const _alignment = PropType.oneOf([
  'topStart',
  'top',
  'topEnd',
  'start',
  'center',
  'end',
  'bottomStart',
  'bottom',
  'bottomEnd',
]);

const _axis = PropType.oneOf(['vertical', 'horizontal']);

const _flex = {
  'main': Prop(
    PropType.oneOf(['start', 'center', 'end', 'between', 'around', 'evenly']),
  ),
  'cross': Prop(PropType.oneOf(['start', 'center', 'end', 'stretch'])),
  'size': Prop(PropType.oneOf(['min', 'max'])),
  'gap': Prop(PropType.number),
};

/// `text`: a text, with props `text`, `style` (a semantic typography token
/// such as `headlineMedium` or `bodyLarge`), `size`, `weight` (`normal`,
/// `medium`, `semibold`, `bold` or 300–800), `color`, `italic`, `align`
/// (`start`, `center`, `end`, `justify`) and `maxLines`.
///
/// ```json
/// {"type": "text", "text": {"$": "'${count} items'"}, "weight": "bold"}
/// ```
const basicText = ComponentSpec(
  'text',
  props: {
    'text': Prop(PropType.string),
    'style': Prop(PropType.string),
    'size': Prop(PropType.number),
    'weight': Prop(
      PropType.oneOf([
        'normal',
        'medium',
        'semibold',
        'bold',
        300,
        400,
        500,
        600,
        700,
        800,
      ]),
    ),
    'color': Prop(PropType.color),
    'italic': Prop(PropType.boolean),
    'align': Prop(PropType.oneOf(['start', 'center', 'end', 'justify'])),
    'maxLines': Prop(PropType.integer),
  },
);

/// `column`: a vertical flex with many children; props `main` (`start`,
/// `center`, `end`, `between`, `around`, `evenly`), `cross` (`start`,
/// `center`, `end`, `stretch`), `size` (`min`, `max`) and `gap`.
const basicColumn = ComponentSpec(
  'column',
  props: _flex,
  children: ChildPolicy.many,
);

/// `row`: a horizontal flex with many children; the same props as
/// [basicColumn].
const basicRow = ComponentSpec('row', props: _flex, children: ChildPolicy.many);

/// `stack`: children painted on top of each other, the last on top;
/// prop `align` (`topStart` … `bottomEnd`).
const basicStack = ComponentSpec(
  'stack',
  props: {'align': Prop(_alignment)},
  children: ChildPolicy.many,
);

/// `box`: one child in a box with `width`, `height`, `padding`, `margin`
/// (insets), `align`, `color`, `radius`, `borderColor` and `borderWidth`.
const basicBox = ComponentSpec(
  'box',
  props: {
    'width': Prop(PropType.number),
    'height': Prop(PropType.number),
    'padding': Prop(PropType.insets),
    'margin': Prop(PropType.insets),
    'align': Prop(_alignment),
    'color': Prop(PropType.color),
    'radius': Prop(PropType.number),
    'borderColor': Prop(PropType.color),
    'borderWidth': Prop(PropType.number),
  },
  children: ChildPolicy.one,
);

/// `gap`: empty space of a fixed `size` (along the parent axis), or of
/// `width` and `height`.
const basicGap = ComponentSpec(
  'gap',
  props: {
    'size': Prop(PropType.number),
    'width': Prop(PropType.number),
    'height': Prop(PropType.number),
  },
);

/// `expanded`: one child that fills the free space of a `row` or `column`,
/// sharing it by `flex`.
const basicExpanded = ComponentSpec(
  'expanded',
  props: {'flex': Prop(PropType.integer)},
  children: ChildPolicy.one,
);

/// `center`: centers its only child.
const basicCenter = ComponentSpec('center', children: ChildPolicy.one);

/// `scroll`: one scrollable child; props `direction` (`vertical`,
/// `horizontal`) and `padding`.
const basicScroll = ComponentSpec(
  'scroll',
  props: {'direction': Prop(_axis), 'padding': Prop(PropType.insets)},
  children: ChildPolicy.one,
);

/// `list`: a lazy list of children, usually one child with `for`; props
/// `direction`, `padding`, `gap` and `shrink`.
const basicList = ComponentSpec(
  'list',
  props: {
    'direction': Prop(_axis),
    'padding': Prop(PropType.insets),
    'gap': Prop(PropType.number),
    'shrink': Prop(PropType.boolean),
  },
  children: ChildPolicy.many,
);

/// `button`: a button with a `label` or one child, `variant` (`filled`,
/// `outlined`, `text`) and `enabled`; fires `tap`.
const _buttonProps = {
  'label': Prop(PropType.string),
  'enabled': Prop(PropType.boolean),
};

const basicButton = ComponentSpec(
  'button',
  props: _buttonProps,
  variants: {
    'filled': _buttonProps,
    'outlined': _buttonProps,
    'text': _buttonProps,
  },
  events: {'tap'},
  children: ChildPolicy.one,
);

/// `tap`: makes its only child tappable; fires `tap` and `longPress`.
/// Screen readers announce it as a button named by the text of the child
/// or by `label`, which a child without text (an image, an icon) needs.
const basicTap = ComponentSpec(
  'tap',
  props: {'label': Prop(PropType.string)},
  events: {'tap', 'longPress'},
  children: ChildPolicy.one,
);

/// `input`: a text field bound to a state string with `bind`; props
/// `value`, `label`, `hint`, `error`, `obscure`, `enabled`, `maxLines` and
/// `keyboard` (`text`, `number`, `email`, `phone`, `multiline`); fires
/// `change` and `submit` with the text in `event`.
///
/// ```json
/// {"type": "input", "bind": "query", "label": "Search",
///  "on": {"submit": [{"do": "run", "name": "search"}]}}
/// ```
const basicInput = ComponentSpec(
  'input',
  props: {
    'value': Prop(PropType.string),
    'label': Prop(PropType.string),
    'hint': Prop(PropType.string),
    'error': Prop(PropType.string),
    'obscure': Prop(PropType.boolean),
    'enabled': Prop(PropType.boolean),
    'maxLines': Prop(PropType.integer),
    'keyboard': Prop(
      PropType.oneOf(['text', 'number', 'email', 'phone', 'multiline']),
    ),
  },
  events: {'change', 'submit'},
  bind: PropType.string,
);

/// `checkbox`: bound to a state boolean with `bind` (or showing `value`),
/// with `enabled` and `label` (the name screen readers announce; it is not
/// drawn); fires `change` with the new value in `event`.
const basicCheckbox = ComponentSpec(
  'checkbox',
  props: {
    'value': Prop(PropType.boolean),
    'enabled': Prop(PropType.boolean),
    'label': Prop(PropType.string),
  },
  events: {'change'},
  bind: PropType.boolean,
);

/// `switch`: bound to a state boolean with `bind` (or showing `value`),
/// with `enabled` and `label` (the name screen readers announce; it is not
/// drawn); fires `change` with the new value in `event`.
const basicSwitch = ComponentSpec(
  'switch',
  props: {
    'value': Prop(PropType.boolean),
    'enabled': Prop(PropType.boolean),
    'label': Prop(PropType.string),
  },
  events: {'change'},
  bind: PropType.boolean,
);

/// `image`: an image from the network (`src` is a URL) or an app asset
/// (`asset:<name>`), with `width`, `height`, `fit` (`cover`, `contain`,
/// `fill`, `fitWidth`, `fitHeight`), `radius` and `alt` (the description
/// screen readers announce; without it the image is decorative and
/// skipped); slots `placeholder` and `error`.
const basicImage = ComponentSpec(
  'image',
  props: {
    'src': Prop(PropType.string),
    'alt': Prop(PropType.string),
    'width': Prop(PropType.number),
    'height': Prop(PropType.number),
    'fit': Prop(
      PropType.oneOf(['cover', 'contain', 'fill', 'fitWidth', 'fitHeight']),
    ),
    'radius': Prop(PropType.number),
  },
  slots: {'placeholder', 'error'},
);

/// The icon names the `icon` component accepts in `name`; catalogs map
/// each one to an icon of their design.
const basicIconNames = [
  'add',
  'remove',
  'close',
  'check',
  'arrow_back',
  'arrow_forward',
  'chevron_left',
  'chevron_right',
  'search',
  'home',
  'person',
  'settings',
  'favorite',
  'star',
  'delete',
  'edit',
  'info',
  'warning',
  'error',
  'menu',
  'more',
  'refresh',
  'share',
  'cart',
  'visibility',
  'visibility_off',
  'lock',
  'notifications',
  'calendar',
  'card',
  'help',
];

/// `icon`: an icon from [basicIconNames], with `size` and `color`.
const basicIcon = ComponentSpec(
  'icon',
  props: {
    'name': Prop(PropType.oneOf(basicIconNames)),
    'size': Prop(PropType.number),
    'color': Prop(PropType.color),
  },
);

/// `divider`: a horizontal line, with `height` (the space it takes),
/// `thickness` and `color`.
const basicDivider = ComponentSpec(
  'divider',
  props: {
    'height': Prop(PropType.number),
    'thickness': Prop(PropType.number),
    'color': Prop(PropType.color),
  },
);

/// `progress`: a progress indicator, `variant` `circular` or `linear`;
/// `value` from 0 to 1, or absent for an indeterminate one; `label` is
/// what screen readers announce (such as "Loading products").
const _progressProps = {
  'value': Prop(PropType.number),
  'label': Prop(PropType.string),
};

const basicProgress = ComponentSpec(
  'progress',
  props: _progressProps,
  variants: {'circular': _progressProps, 'linear': _progressProps},
);

/// The first catalog: the 19 components above, `defer`, `builderChild`,
/// the built-in functions and the SDK effects.
final TramaCatalog legacyCatalog = TramaCatalog(
  components: const [
    basicText,
    basicColumn,
    basicRow,
    basicStack,
    basicBox,
    basicGap,
    basicExpanded,
    basicCenter,
    basicScroll,
    basicList,
    basicButton,
    basicTap,
    basicInput,
    basicCheckbox,
    basicSwitch,
    basicImage,
    basicIcon,
    basicDivider,
    basicProgress,
    deferSpec,
    builderChildSpec,
  ],
  actions: sdkActionSpecs,
  functions: coreFunctionSpecs,
);
