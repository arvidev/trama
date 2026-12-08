// The enums of Flutter that the components take, with the same names and
// values; the JSON writes the value name. Hand-written: add an enum here
// when a component needs one (the phase-C agents of
// doc/contributing/components.md do it in the commit of their group).

/// Flutter's `AccessibilityFocusBlockType`, written by value name.
enum AccessibilityFocusBlockType {
  /// Written as `none`.
  none,

  /// Written as `blockSubtree`.
  blockSubtree,

  /// Written as `blockNode`.
  blockNode,
}

/// Flutter's `AutovalidateMode`, written by value name.
enum AutovalidateMode {
  /// Written as `disabled`.
  disabled,

  /// Written as `always`.
  always,

  /// Written as `onUserInteraction`.
  onUserInteraction,

  /// Written as `onUnfocus`.
  onUnfocus,

  /// Written as `onUserInteractionIfError`.
  onUserInteractionIfError,
}

/// Flutter's `BlendMode`, written by value name.
enum BlendMode {
  /// Written as `clear`.
  clear,

  /// Written as `src`.
  src,

  /// Written as `dst`.
  dst,

  /// Written as `srcOver`.
  srcOver,

  /// Written as `dstOver`.
  dstOver,

  /// Written as `srcIn`.
  srcIn,

  /// Written as `dstIn`.
  dstIn,

  /// Written as `srcOut`.
  srcOut,

  /// Written as `dstOut`.
  dstOut,

  /// Written as `srcATop`.
  srcATop,

  /// Written as `dstATop`.
  dstATop,

  /// Written as `xor`.
  xor,

  /// Written as `plus`.
  plus,

  /// Written as `modulate`.
  modulate,

  /// Written as `screen`.
  screen,

  /// Written as `overlay`.
  overlay,

  /// Written as `darken`.
  darken,

  /// Written as `lighten`.
  lighten,

  /// Written as `colorDodge`.
  colorDodge,

  /// Written as `colorBurn`.
  colorBurn,

  /// Written as `hardLight`.
  hardLight,

  /// Written as `softLight`.
  softLight,

  /// Written as `difference`.
  difference,

  /// Written as `exclusion`.
  exclusion,

  /// Written as `multiply`.
  multiply,

  /// Written as `hue`.
  hue,

  /// Written as `saturation`.
  saturation,

  /// Written as `color`.
  color,

  /// Written as `luminosity`.
  luminosity,
}

/// Flutter's `BottomNavigationBarLandscapeLayout`, written by value name.
enum BottomNavigationBarLandscapeLayout {
  /// Written as `spread`.
  spread,

  /// Written as `centered`.
  centered,

  /// Written as `linear`.
  linear,
}

/// Flutter's `BoxHeightStyle`, written by value name.
enum BoxHeightStyle {
  /// Written as `tight`.
  tight,

  /// Written as `max`.
  max,

  /// Written as `includeLineSpacingMiddle`.
  includeLineSpacingMiddle,

  /// Written as `includeLineSpacingTop`.
  includeLineSpacingTop,

  /// Written as `includeLineSpacingBottom`.
  includeLineSpacingBottom,

  /// Written as `strut`.
  strut,
}

/// Flutter's `BoxWidthStyle`, written by value name.
enum BoxWidthStyle {
  /// Written as `tight`.
  tight,

  /// Written as `max`.
  max,
}

/// Flutter's `Clip`, written by value name.
enum Clip {
  /// Written as `none`.
  none,

  /// Written as `hardEdge`.
  hardEdge,

  /// Written as `antiAlias`.
  antiAlias,

  /// Written as `antiAliasWithSaveLayer`.
  antiAliasWithSaveLayer,
}

/// Flutter's `CrossFadeState`, written by value name.
enum CrossFadeState {
  /// Written as `showFirst`.
  showFirst,

  /// Written as `showSecond`.
  showSecond,
}

/// Flutter's `DatePickerMode`, written by value name.
enum DatePickerMode {
  /// Written as `day`.
  day,

  /// Written as `year`.
  year,
}

/// Flutter's `DecorationPosition`, written by value name.
enum DecorationPosition {
  /// Written as `background`.
  background,

  /// Written as `foreground`.
  foreground,
}

/// Flutter's `DismissDirection`, written by value name.
enum DismissDirection {
  /// Written as `vertical`.
  vertical,

  /// Written as `horizontal`.
  horizontal,

  /// Written as `endToStart`.
  endToStart,

  /// Written as `startToEnd`.
  startToEnd,

  /// Written as `up`.
  up,

  /// Written as `down`.
  down,

  /// Written as `none`.
  none,
}

/// Flutter's `DragStartBehavior`, written by value name.
enum DragStartBehavior {
  /// Written as `down`.
  down,

  /// Written as `start`.
  start,
}

/// Flutter's `DropdownMenuCloseBehavior`, written by value name.
enum DropdownMenuCloseBehavior {
  /// Written as `all`.
  all,

  /// Written as `self`.
  self,

  /// Written as `none`.
  none,
}

/// Flutter's `FilterQuality`, written by value name.
enum FilterQuality {
  /// Written as `none`.
  none,

  /// Written as `low`.
  low,

  /// Written as `medium`.
  medium,

  /// Written as `high`.
  high,
}

/// Flutter's `FlexFit`, written by value name.
enum FlexFit {
  /// Written as `tight`.
  tight,

  /// Written as `loose`.
  loose,
}

/// Flutter's `HitTestBehavior`, written by value name.
enum HitTestBehavior {
  /// Written as `deferToChild`.
  deferToChild,

  /// Written as `opaque`.
  opaque,

  /// Written as `translucent`.
  translucent,
}

/// Flutter's `Hyphens`, written by value name.
enum Hyphens {
  /// Written as `manual`.
  manual,

  /// Written as `hidden`.
  hidden,
}

/// Flutter's `ImageRepeat`, written by value name.
enum ImageRepeat {
  /// Written as `repeat`.
  repeat,

  /// Written as `repeatX`.
  repeatX,

  /// Written as `repeatY`.
  repeatY,

  /// Written as `noRepeat`.
  noRepeat,
}

/// Flutter's `ListTileControlAffinity`, written by value name.
enum ListTileControlAffinity {
  /// Written as `leading`.
  leading,

  /// Written as `trailing`.
  trailing,

  /// Written as `platform`.
  platform,
}

/// Flutter's `ListTileStyle`, written by value name.
enum ListTileStyle {
  /// Written as `list`.
  list,

  /// Written as `drawer`.
  drawer,
}

/// Flutter's `ListTileTitleAlignment`, written by value name.
enum ListTileTitleAlignment {
  /// Written as `threeLine`.
  threeLine,

  /// Written as `titleHeight`.
  titleHeight,

  /// Written as `top`.
  top,

  /// Written as `center`.
  center,

  /// Written as `bottom`.
  bottom,
}

/// Flutter's `MaxLengthEnforcement`, written by value name.
enum MaxLengthEnforcement {
  /// Written as `none`.
  none,

  /// Written as `enforced`.
  enforced,

  /// Written as `truncateAfterCompositionEnds`.
  truncateAfterCompositionEnds,
}

/// Flutter's `NavigationDestinationLabelBehavior`, written by value name.
enum NavigationDestinationLabelBehavior {
  /// Written as `alwaysShow`.
  alwaysShow,

  /// Written as `alwaysHide`.
  alwaysHide,

  /// Written as `onlyShowSelected`.
  onlyShowSelected,
}

/// Flutter's `OverflowBarAlignment`, written by value name.
enum OverflowBarAlignment {
  /// Written as `start`.
  start,

  /// Written as `end`.
  end,

  /// Written as `center`.
  center,
}

/// Flutter's `PointerDeviceKind`, written by value name.
enum PointerDeviceKind {
  /// Written as `touch`.
  touch,

  /// Written as `mouse`.
  mouse,

  /// Written as `stylus`.
  stylus,

  /// Written as `invertedStylus`.
  invertedStylus,

  /// Written as `trackpad`.
  trackpad,

  /// Written as `unknown`.
  unknown,
}

/// Flutter's `PopupMenuPosition`, written by value name.
enum PopupMenuPosition {
  /// Written as `over`.
  over,

  /// Written as `under`.
  under,
}

/// Flutter's `RefreshIndicatorTriggerMode`, written by value name.
enum RefreshIndicatorTriggerMode {
  /// Written as `anywhere`.
  anywhere,

  /// Written as `onEdge`.
  onEdge,
}

/// Flutter's `ScrollViewKeyboardDismissBehavior`, written by value name.
enum ScrollViewKeyboardDismissBehavior {
  /// Written as `manual`.
  manual,

  /// Written as `onDrag`.
  onDrag,
}

/// Flutter's `SemanticsHitTestBehavior`, written by value name.
enum SemanticsHitTestBehavior {
  /// Written as `defer`.
  defer,

  /// Written as `opaque`.
  opaque,

  /// Written as `transparent`.
  transparent,
}

/// Flutter's `SemanticsInputType`, written by value name.
enum SemanticsInputType {
  /// Written as `none`.
  none,

  /// Written as `text`.
  text,

  /// Written as `url`.
  url,

  /// Written as `phone`.
  phone,

  /// Written as `search`.
  search,

  /// Written as `email`.
  email,
}

/// Flutter's `SemanticsRole`, written by value name.
enum SemanticsRole {
  /// Written as `none`.
  none,

  /// Written as `tab`.
  tab,

  /// Written as `tabBar`.
  tabBar,

  /// Written as `tabPanel`.
  tabPanel,

  /// Written as `dialog`.
  dialog,

  /// Written as `alertDialog`.
  alertDialog,

  /// Written as `table`.
  table,

  /// Written as `cell`.
  cell,

  /// Written as `row`.
  row,

  /// Written as `columnHeader`.
  columnHeader,

  /// Written as `dragHandle`.
  dragHandle,

  /// Written as `spinButton`.
  spinButton,

  /// Written as `comboBox`.
  comboBox,

  /// Written as `menuBar`.
  menuBar,

  /// Written as `menu`.
  menu,

  /// Written as `menuItem`.
  menuItem,

  /// Written as `menuItemCheckbox`.
  menuItemCheckbox,

  /// Written as `menuItemRadio`.
  menuItemRadio,

  /// Written as `list`.
  list,

  /// Written as `listItem`.
  listItem,

  /// Written as `form`.
  form,

  /// Written as `tooltip`.
  tooltip,

  /// Written as `loadingSpinner`.
  loadingSpinner,

  /// Written as `progressBar`.
  progressBar,

  /// Written as `hotKey`.
  hotKey,

  /// Written as `radioGroup`.
  radioGroup,

  /// Written as `status`.
  status,

  /// Written as `alert`.
  alert,

  /// Written as `complementary`.
  complementary,

  /// Written as `contentInfo`.
  contentInfo,

  /// Written as `main`.
  main,

  /// Written as `navigation`.
  navigation,

  /// Written as `region`.
  region,

  /// Written as `slider`.
  slider,
}

/// Flutter's `SemanticsValidationResult`, written by value name.
enum SemanticsValidationResult {
  /// Written as `none`.
  none,

  /// Written as `valid`.
  valid,

  /// Written as `invalid`.
  invalid,
}

/// Flutter's `ShowValueIndicator`, written by value name.
enum ShowValueIndicator {
  /// Written as `onlyForDiscrete`.
  onlyForDiscrete,

  /// Written as `onlyForContinuous`.
  onlyForContinuous,

  /// Written as `always`.
  always,

  /// Written as `onDrag`.
  onDrag,

  /// Written as `alwaysVisible`.
  alwaysVisible,

  /// Written as `never`.
  never,
}

/// Flutter's `SliderInteraction`, written by value name.
enum SliderInteraction {
  /// Written as `tapAndSlide`.
  tapAndSlide,

  /// Written as `tapOnly`.
  tapOnly,

  /// Written as `slideOnly`.
  slideOnly,

  /// Written as `slideThumb`.
  slideThumb,
}

/// Flutter's `SliverPaintOrder`, written by value name.
enum SliverPaintOrder {
  /// Written as `firstIsTop`.
  firstIsTop,

  /// Written as `lastIsTop`.
  lastIsTop,
}

/// Flutter's `SmartDashesType`, written by value name.
enum SmartDashesType {
  /// Written as `disabled`.
  disabled,

  /// Written as `enabled`.
  enabled,
}

/// Flutter's `SmartQuotesType`, written by value name.
enum SmartQuotesType {
  /// Written as `disabled`.
  disabled,

  /// Written as `enabled`.
  enabled,
}

/// Flutter's `SnackBarBehavior`, written by value name.
enum SnackBarBehavior {
  /// Written as `fixed`.
  fixed,

  /// Written as `floating`.
  floating,
}

/// Flutter's `StackFit`, written by value name.
enum StackFit {
  /// Written as `loose`.
  loose,

  /// Written as `expand`.
  expand,

  /// Written as `passthrough`.
  passthrough,
}

/// Flutter's `StrokeCap`, written by value name.
enum StrokeCap {
  /// Written as `butt`.
  butt,

  /// Written as `round`.
  round,

  /// Written as `square`.
  square,
}

/// Flutter's `TabAlignment`, written by value name.
enum TabAlignment {
  /// Written as `start`.
  start,

  /// Written as `startOffset`.
  startOffset,

  /// Written as `fill`.
  fill,

  /// Written as `center`.
  center,
}

/// Flutter's `TabBarIndicatorSize`, written by value name.
enum TabBarIndicatorSize {
  /// Written as `tab`.
  tab,

  /// Written as `label`.
  label,
}

/// Flutter's `TabIndicatorAnimation`, written by value name.
enum TabIndicatorAnimation {
  /// Written as `linear`.
  linear,

  /// Written as `elastic`.
  elastic,
}

/// Flutter's `TextBaseline`, written by value name.
enum TextBaseline {
  /// Written as `alphabetic`.
  alphabetic,

  /// Written as `ideographic`.
  ideographic,
}

/// Flutter's `TextCapitalization`, written by value name.
enum TextCapitalization {
  /// Written as `words`.
  words,

  /// Written as `sentences`.
  sentences,

  /// Written as `characters`.
  characters,

  /// Written as `none`.
  none,
}

/// Flutter's `TextDirection`, written by value name.
enum TextDirection {
  /// Written as `rtl`.
  rtl,

  /// Written as `ltr`.
  ltr,
}

/// Flutter's `TextInputAction`, written by value name.
enum TextInputAction {
  /// Written as `none`.
  none,

  /// Written as `unspecified`.
  unspecified,

  /// Written as `done`.
  done,

  /// Written as `go`.
  go,

  /// Written as `search`.
  search,

  /// Written as `send`.
  send,

  /// Written as `next`.
  next,

  /// Written as `previous`.
  previous,

  /// Written as `continueAction`.
  continueAction,

  /// Written as `join`.
  join,

  /// Written as `route`.
  route,

  /// Written as `emergencyCall`.
  emergencyCall,

  /// Written as `newline`.
  newline,
}

/// Flutter's `TextOverflow`, written by value name.
enum TextOverflow {
  /// Written as `clip`.
  clip,

  /// Written as `fade`.
  fade,

  /// Written as `ellipsis`.
  ellipsis,

  /// Written as `visible`.
  visible,
}

/// Flutter's `TextWidthBasis`, written by value name.
enum TextWidthBasis {
  /// Written as `parent`.
  parent,

  /// Written as `longestLine`.
  longestLine,
}

/// Flutter's `TooltipTriggerMode`, written by value name.
enum TooltipTriggerMode {
  /// Written as `manual`.
  manual,

  /// Written as `longPress`.
  longPress,

  /// Written as `tap`.
  tap,
}

/// Flutter's `VerticalDirection`, written by value name.
enum VerticalDirection {
  /// Written as `up`.
  up,

  /// Written as `down`.
  down,
}

/// Flutter's `WebHtmlElementStrategy`, written by value name.
enum WebHtmlElementStrategy {
  /// Written as `never`.
  never,

  /// Written as `fallback`.
  fallback,

  /// Written as `prefer`.
  prefer,
}

/// Flutter's `WrapAlignment`, written by value name.
enum WrapAlignment {
  /// Written as `start`.
  start,

  /// Written as `end`.
  end,

  /// Written as `center`.
  center,

  /// Written as `spaceBetween`.
  spaceBetween,

  /// Written as `spaceAround`.
  spaceAround,

  /// Written as `spaceEvenly`.
  spaceEvenly,
}

/// Flutter's `WrapCrossAlignment`, written by value name.
enum WrapCrossAlignment {
  /// Written as `start`.
  start,

  /// Written as `end`.
  end,

  /// Written as `center`.
  center,
}
