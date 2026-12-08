// Group (g) of the component split: bars and navigation. The nodes of the
// group live here; their builders in
// packages/trama_components/lib/src/components/navigation.dart.

import 'package:trama_core/widgets.dart';

import '../enums.dart';

/// The components of this group, by their `fromJson`, for `basicCatalog`.
const navigationNodes = <NodeDecoder>[
  AppBar.fromJson,
  BackButton.fromJson,
  BottomAppBar.fromJson,
  BottomNavigationBar.fromJson,
  BottomNavigationBarItem.fromJson,
  CloseButton.fromJson,
  DefaultTabController.fromJson,
  Drawer.fromJson,
  DrawerHeader.fromJson,
  NavigationBar.fromJson,
  NavigationDestination.fromJson,
  NavigationDrawer.fromJson,
  NavigationDrawerDestination.fromJson,
  Scaffold.fromJson,
  Tab.fromJson,
  TabBar.fromJson,
  TabBarView.fromJson,
];

/// The `animateTo` method of the tab nodes: selects the tab `value`.
const _tabMethods = {
  'animateTo': MethodSpec(
    args: {
      'value': Prop(PropType.integer, required: true),
      'duration': Prop(PropType.duration),
      'curve': Prop(PropType.curve),
    },
  ),
};

/// The values of `floatingActionButtonLocation`, the static fields of
/// Flutter's `FloatingActionButtonLocation`.
const _fabLocations = PropType.oneOf([
  'startTop',
  'miniStartTop',
  'centerTop',
  'miniCenterTop',
  'endTop',
  'miniEndTop',
  'startFloat',
  'miniStartFloat',
  'centerFloat',
  'miniCenterFloat',
  'endFloat',
  'miniEndFloat',
  'startDocked',
  'miniStartDocked',
  'centerDocked',
  'miniCenterDocked',
  'endDocked',
  'miniEndDocked',
  'endContained',
]);

/// Flutter's `AppBar`: the `appBar` component, the top bar of Material 3,
/// with the slots [leading], [title], [flexibleSpace] and [bottom] and the
/// list slot [actions].
///
/// ```dart
/// AppBar(
///   title: const Text('Orders'),
///   actions: [IconButton(onPressed: Do.run(reload), icon: const Icon(Icons.refresh))],
/// )
/// ```
final class AppBar extends TramaWidget {
  /// Flutter's `AppBar(...)`.
  const AppBar({
    super.key,
    this.leading,
    this.automaticallyImplyLeading,
    this.title,
    this.actions,
    this.automaticallyImplyActions,
    this.flexibleSpace,
    this.bottom,
    this.elevation,
    this.scrolledUnderElevation,
    this.shadowColor,
    this.surfaceTintColor,
    this.shape,
    this.backgroundColor,
    this.foregroundColor,
    this.iconTheme,
    this.actionsIconTheme,
    this.primary,
    this.centerTitle,
    this.excludeHeaderSemantics,
    this.titleSpacing,
    this.toolbarOpacity,
    this.bottomOpacity,
    this.toolbarHeight,
    this.leadingWidth,
    this.toolbarTextStyle,
    this.titleTextStyle,
    this.systemOverlayStyle,
    this.forceMaterialTransparency,
    this.useDefaultSemanticsOrder,
    this.clipBehavior,
    this.actionsPadding,
    this.animateColor,
  });

  /// Reads an `appBar` node.
  factory AppBar.fromJson(NodeReader r) => AppBar(
    leading: r.slot('leading'),
    automaticallyImplyLeading: r.config.boolean('automaticallyImplyLeading'),
    title: r.slot('title'),
    actions: r.listSlot('actions'),
    automaticallyImplyActions: r.config.boolean('automaticallyImplyActions'),
    flexibleSpace: r.slot('flexibleSpace'),
    bottom: r.slot('bottom'),
    elevation: r.config.number('elevation'),
    scrolledUnderElevation: r.config.number('scrolledUnderElevation'),
    shadowColor: r.color('shadowColor'),
    surfaceTintColor: r.color('surfaceTintColor'),
    shape: r.shape('shape'),
    backgroundColor: r.color('backgroundColor'),
    foregroundColor: r.color('foregroundColor'),
    iconTheme: r.iconTheme('iconTheme'),
    actionsIconTheme: r.iconTheme('actionsIconTheme'),
    primary: r.config.boolean('primary'),
    centerTitle: r.config.boolean('centerTitle'),
    excludeHeaderSemantics: r.config.boolean('excludeHeaderSemantics'),
    titleSpacing: r.config.number('titleSpacing'),
    toolbarOpacity: r.config.number('toolbarOpacity'),
    bottomOpacity: r.config.number('bottomOpacity'),
    toolbarHeight: r.config.number('toolbarHeight'),
    leadingWidth: r.config.number('leadingWidth'),
    toolbarTextStyle: r.textStyle('toolbarTextStyle'),
    titleTextStyle: r.textStyle('titleTextStyle'),
    systemOverlayStyle: r.wire(
      'systemOverlayStyle',
      PropType.systemUiOverlayStyle,
      SystemUiOverlayStyle.of,
    ),
    forceMaterialTransparency: r.config.boolean('forceMaterialTransparency'),
    useDefaultSemanticsOrder: r.config.boolean('useDefaultSemanticsOrder'),
    clipBehavior: r.config.enumValue('clipBehavior', Clip.values),
    actionsPadding: r.insets('actionsPadding'),
    animateColor: r.boolean('animateColor'),
  );

  /// The widget before the [title].
  final Widget? leading;

  /// Whether to show the back or drawer button when [leading] is absent.
  final bool? automaticallyImplyLeading;

  /// The primary widget of the bar.
  final Widget? title;

  /// The widgets after the [title], usually `IconButton`s.
  final List<Widget>? actions;

  /// Whether to show the end drawer button when [actions] is absent.
  final bool? automaticallyImplyActions;

  /// The widget stacked behind the toolbar.
  final Widget? flexibleSpace;

  /// The widget below the toolbar, usually a `TabBar`; the bar takes the
  /// height its node asks for.
  final Widget? bottom;

  /// The elevation of the bar.
  final double? elevation;

  /// The elevation when content scrolls under the bar.
  final double? scrolledUnderElevation;

  /// The color of the shadow.
  final Color? shadowColor;

  /// The color of the surface tint overlay.
  final Color? surfaceTintColor;

  /// The shape of the bar.
  final ShapeBorder? shape;

  /// The fill color of the bar.
  final Color? backgroundColor;

  /// The default color of the text and icons.
  final Color? foregroundColor;

  /// The theme of the icons of the toolbar.
  final IconThemeData? iconTheme;

  /// The theme of the icons of the [actions].
  final IconThemeData? actionsIconTheme;

  /// Whether the bar is at the top of the screen.
  final bool? primary;

  /// Whether the [title] is centered.
  final bool? centerTitle;

  /// Whether the [title] is excluded from the header semantics.
  final bool? excludeHeaderSemantics;

  /// The space around the [title].
  final double? titleSpacing;

  /// The opacity of the toolbar.
  final double? toolbarOpacity;

  /// The opacity of the [bottom].
  final double? bottomOpacity;

  /// The height of the toolbar.
  final double? toolbarHeight;

  /// The width of the [leading].
  final double? leadingWidth;

  /// The style of the text of the toolbar.
  final TextStyle? toolbarTextStyle;

  /// The style of the [title].
  final TextStyle? titleTextStyle;

  /// The style of the system overlays (status bar).
  final SystemUiOverlayStyle? systemOverlayStyle;

  /// Whether the bar is transparent and lets taps through.
  final bool? forceMaterialTransparency;

  /// Whether the semantics follow the default order.
  final bool? useDefaultSemanticsOrder;

  /// How the content is clipped.
  final Clip? clipBehavior;

  /// The padding around the [actions].
  final EdgeInsets? actionsPadding;

  /// Whether the color change is animated.
  final Value<bool>? animateColor;

  @override
  String get type => 'appBar';

  @override
  void encode(NodeWriter w) => w
    ..config('automaticallyImplyLeading', automaticallyImplyLeading)
    ..config('automaticallyImplyActions', automaticallyImplyActions)
    ..config('elevation', elevation)
    ..config('scrolledUnderElevation', scrolledUnderElevation)
    ..value('shadowColor', shadowColor)
    ..value('surfaceTintColor', surfaceTintColor)
    ..value('shape', shape)
    ..value('backgroundColor', backgroundColor)
    ..value('foregroundColor', foregroundColor)
    ..value('iconTheme', iconTheme)
    ..value('actionsIconTheme', actionsIconTheme)
    ..config('primary', primary)
    ..config('centerTitle', centerTitle)
    ..config('excludeHeaderSemantics', excludeHeaderSemantics)
    ..config('titleSpacing', titleSpacing)
    ..config('toolbarOpacity', toolbarOpacity)
    ..config('bottomOpacity', bottomOpacity)
    ..config('toolbarHeight', toolbarHeight)
    ..config('leadingWidth', leadingWidth)
    ..value('toolbarTextStyle', toolbarTextStyle)
    ..value('titleTextStyle', titleTextStyle)
    ..value('systemOverlayStyle', systemOverlayStyle)
    ..config('forceMaterialTransparency', forceMaterialTransparency)
    ..config('useDefaultSemanticsOrder', useDefaultSemanticsOrder)
    ..config('clipBehavior', clipBehavior)
    ..value('actionsPadding', actionsPadding)
    ..value('animateColor', animateColor)
    ..slot('leading', leading)
    ..slot('title', title)
    ..slot('flexibleSpace', flexibleSpace)
    ..slot('bottom', bottom)
    ..listSlot('actions', actions);
}

/// Flutter's `BackButton`: the `backButton` component, the back arrow
/// button; without [onPressed] it pops the page.
///
/// ```dart
/// BackButton(onPressed: Do.pop())
/// ```
final class BackButton extends TramaWidget {
  /// Flutter's `BackButton(...)`.
  const BackButton({super.key, this.color, this.style, this.onPressed});

  /// Reads a `backButton` node.
  factory BackButton.fromJson(NodeReader r) => BackButton(
    color: r.color('color'),
    style: r.buttonStyle('style'),
    onPressed: r.event('pressed'),
  );

  /// The color of the icon.
  final Color? color;

  /// Customizes the appearance of the button: the fields of `ButtonStyle`,
  /// each a value or a map by state.
  final ButtonStyle? style;

  /// Called when the button is tapped; without it the page pops.
  final Action? onPressed;

  @override
  String get type => 'backButton';

  @override
  void encode(NodeWriter w) => w
    ..value('color', color)
    ..value('style', style)
    ..event('pressed', onPressed);
}

/// Flutter's `CloseButton`: the `closeButton` component, the close
/// button; without [onPressed] it pops the page.
///
/// ```dart
/// const CloseButton()
/// ```
final class CloseButton extends TramaWidget {
  /// Flutter's `CloseButton(...)`.
  const CloseButton({super.key, this.color, this.onPressed, this.style});

  /// Reads a `closeButton` node.
  factory CloseButton.fromJson(NodeReader r) => CloseButton(
    color: r.color('color'),
    style: r.buttonStyle('style'),
    onPressed: r.event('pressed'),
  );

  /// The color of the icon.
  final Color? color;

  /// Called when the button is tapped; without it the page pops.
  final Action? onPressed;

  /// Customizes the appearance of the button: the fields of `ButtonStyle`,
  /// each a value or a map by state.
  final ButtonStyle? style;

  @override
  String get type => 'closeButton';

  @override
  void encode(NodeWriter w) => w
    ..value('color', color)
    ..value('style', style)
    ..event('pressed', onPressed);
}

/// Flutter's `BottomAppBar`: the `bottomAppBar` component, a bar at the
/// bottom of a `scaffold`, around its [child].
///
/// ```dart
/// BottomAppBar(
///   shape: 'circularNotchedRectangle',
///   child: Row(children: [BackButton(onPressed: Do.pop())]),
/// )
/// ```
final class BottomAppBar extends TramaWidget {
  /// Flutter's `BottomAppBar(...)`.
  const BottomAppBar({
    super.key,
    this.color,
    this.elevation,
    this.shape,
    this.clipBehavior,
    this.notchMargin,
    this.child,
    this.padding,
    this.surfaceTintColor,
    this.shadowColor,
    this.height,
  });

  /// Reads a `bottomAppBar` node.
  factory BottomAppBar.fromJson(NodeReader r) => BottomAppBar(
    color: r.color('color'),
    elevation: r.config.number('elevation'),
    shape: r.config.value<String>(
      'shape',
      const PropType.oneOf(['circularNotchedRectangle']),
    ),
    clipBehavior: r.config.enumValue('clipBehavior', Clip.values),
    notchMargin: r.config.number('notchMargin'),
    child: r.child(),
    padding: r.insets('padding'),
    surfaceTintColor: r.color('surfaceTintColor'),
    shadowColor: r.color('shadowColor'),
    height: r.config.number('height'),
  );

  /// The fill color of the bar.
  final Color? color;

  /// The elevation of the bar.
  final double? elevation;

  /// The notch made for a docked floating button:
  /// `circularNotchedRectangle`, or none.
  final String? shape;

  /// How the content is clipped; `none` by default.
  final Clip? clipBehavior;

  /// The margin between the floating button and the notch.
  final double? notchMargin;

  /// The content of the bar, usually a `Row`.
  final Widget? child;

  /// The padding around the [child].
  final EdgeInsets? padding;

  /// The color of the surface tint overlay.
  final Color? surfaceTintColor;

  /// The color of the shadow.
  final Color? shadowColor;

  /// The height of the bar.
  final double? height;

  @override
  String get type => 'bottomAppBar';

  @override
  void encode(NodeWriter w) => w
    ..value('color', color)
    ..config('elevation', elevation)
    ..config('shape', shape)
    ..config('clipBehavior', clipBehavior)
    ..config('notchMargin', notchMargin)
    ..value('padding', padding)
    ..value('surfaceTintColor', surfaceTintColor)
    ..value('shadowColor', shadowColor)
    ..config('height', height)
    ..child(child);
}

/// Flutter's `BottomNavigationBar`: the `bottomNavigationBar` component,
/// the classic bar of destinations at the bottom, bound to the selected
/// index with [bind]. Its [items] are `BottomNavigationBarItem`s, read by
/// the bar as data.
///
/// ```dart
/// BottomNavigationBar(
///   bind: tab,
///   items: const [
///     BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
///     BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
///   ],
/// )
/// ```
final class BottomNavigationBar extends TramaWidget {
  /// Flutter's `BottomNavigationBar(...)`.
  const BottomNavigationBar({
    super.key,
    this.items,
    this.onTap,
    this.currentIndex,
    this.elevation,
    this.fixedColor,
    this.backgroundColor,
    this.iconSize,
    this.selectedItemColor,
    this.unselectedItemColor,
    this.selectedIconTheme,
    this.unselectedIconTheme,
    this.selectedFontSize,
    this.unselectedFontSize,
    this.selectedLabelStyle,
    this.unselectedLabelStyle,
    this.showSelectedLabels,
    this.showUnselectedLabels,
    this.enableFeedback,
    this.landscapeLayout,
    this.useLegacyColorScheme,
    this.bind,
  });

  /// Reads a `bottomNavigationBar` node.
  factory BottomNavigationBar.fromJson(NodeReader r) => BottomNavigationBar(
    items: r.listSlot('items'),
    onTap: r.event('tap'),
    currentIndex: r.integer('currentIndex'),
    elevation: r.config.number('elevation'),
    fixedColor: r.color('fixedColor'),
    backgroundColor: r.color('backgroundColor'),
    iconSize: r.config.number('iconSize'),
    selectedItemColor: r.color('selectedItemColor'),
    unselectedItemColor: r.color('unselectedItemColor'),
    selectedIconTheme: r.iconTheme('selectedIconTheme'),
    unselectedIconTheme: r.iconTheme('unselectedIconTheme'),
    selectedFontSize: r.config.number('selectedFontSize'),
    unselectedFontSize: r.config.number('unselectedFontSize'),
    selectedLabelStyle: r.textStyle('selectedLabelStyle'),
    unselectedLabelStyle: r.textStyle('unselectedLabelStyle'),
    showSelectedLabels: r.config.boolean('showSelectedLabels'),
    showUnselectedLabels: r.config.boolean('showUnselectedLabels'),
    enableFeedback: r.config.boolean('enableFeedback'),
    landscapeLayout: r.config.enumValue(
      'landscapeLayout',
      BottomNavigationBarLandscapeLayout.values,
    ),
    useLegacyColorScheme: r.config.boolean('useLegacyColorScheme'),
    bind: r.bind<int?>(PropType.integer),
  );

  /// The destinations, `BottomNavigationBarItem`s.
  final List<Widget>? items;

  /// Called with the index of the item tapped.
  final Action? onTap;

  /// The index of the selected item, when there is no [bind].
  final Value<int>? currentIndex;

  /// The elevation of the bar.
  final double? elevation;

  /// The color of the selected item (the `fixedColor` of Flutter).
  final Color? fixedColor;

  /// The fill color of the bar.
  final Color? backgroundColor;

  /// The size of the icons.
  final double? iconSize;

  /// The color of the icon and label of the selected item.
  final Color? selectedItemColor;

  /// The color of the icons and labels of the other items.
  final Color? unselectedItemColor;

  /// The theme of the icon of the selected item.
  final IconThemeData? selectedIconTheme;

  /// The theme of the icons of the other items.
  final IconThemeData? unselectedIconTheme;

  /// The font size of the label of the selected item.
  final double? selectedFontSize;

  /// The font size of the labels of the other items.
  final double? unselectedFontSize;

  /// The style of the label of the selected item.
  final TextStyle? selectedLabelStyle;

  /// The style of the labels of the other items.
  final TextStyle? unselectedLabelStyle;

  /// Whether the label of the selected item is shown.
  final bool? showSelectedLabels;

  /// Whether the labels of the other items are shown.
  final bool? showUnselectedLabels;

  /// Whether taps give acoustic or haptic feedback.
  final bool? enableFeedback;

  /// How the items are laid out in landscape.
  final BottomNavigationBarLandscapeLayout? landscapeLayout;

  /// Whether the colors follow the legacy color scheme.
  final bool? useLegacyColorScheme;

  /// The state the bar reads and writes: the selected index.
  final Ref<int?>? bind;

  @override
  String get type => 'bottomNavigationBar';

  @override
  void encode(NodeWriter w) => w
    ..value('currentIndex', currentIndex)
    ..config('elevation', elevation)
    ..value('fixedColor', fixedColor)
    ..value('backgroundColor', backgroundColor)
    ..config('iconSize', iconSize)
    ..value('selectedItemColor', selectedItemColor)
    ..value('unselectedItemColor', unselectedItemColor)
    ..value('selectedIconTheme', selectedIconTheme)
    ..value('unselectedIconTheme', unselectedIconTheme)
    ..config('selectedFontSize', selectedFontSize)
    ..config('unselectedFontSize', unselectedFontSize)
    ..value('selectedLabelStyle', selectedLabelStyle)
    ..value('unselectedLabelStyle', unselectedLabelStyle)
    ..config('showSelectedLabels', showSelectedLabels)
    ..config('showUnselectedLabels', showUnselectedLabels)
    ..config('enableFeedback', enableFeedback)
    ..config('landscapeLayout', landscapeLayout)
    ..config('useLegacyColorScheme', useLegacyColorScheme)
    ..event('tap', onTap)
    ..listSlot('items', items)
    ..bind(bind);
}

/// Flutter's `BottomNavigationBarItem`: the `bottomNavigationBarItem`
/// component, a destination of `bottomNavigationBar`, read by the bar as
/// data. Drawn on its own, it shows its [icon].
final class BottomNavigationBarItem extends TramaWidget {
  /// Flutter's `BottomNavigationBarItem(...)`.
  const BottomNavigationBarItem({
    super.key,
    required this.icon,
    this.label,
    this.activeIcon,
    this.backgroundColor,
    this.tooltip,
    this.semanticsLabel,
  });

  /// Reads a `bottomNavigationBarItem` node.
  factory BottomNavigationBarItem.fromJson(NodeReader r) =>
      BottomNavigationBarItem(
        icon: r.slot('icon') ?? const NoWidget(),
        label: r.text('label'),
        activeIcon: r.slot('activeIcon'),
        backgroundColor: r.color('backgroundColor'),
        tooltip: r.text('tooltip'),
        semanticsLabel: r.text('semanticsLabel'),
      );

  /// The icon of the item.
  final Widget icon;

  /// The label of the item.
  final String? label;

  /// The icon shown when the item is selected.
  final Widget? activeIcon;

  /// The color behind the bar when the item is selected (shifting bars).
  final Color? backgroundColor;

  /// The text of the tooltip of the item.
  final String? tooltip;

  /// The semantic label of the item.
  final String? semanticsLabel;

  @override
  String get type => 'bottomNavigationBarItem';

  @override
  void encode(NodeWriter w) => w
    ..text('label', label)
    ..value('backgroundColor', backgroundColor)
    ..text('tooltip', tooltip)
    ..text('semanticsLabel', semanticsLabel)
    ..slot('icon', icon)
    ..slot('activeIcon', activeIcon);
}

/// Flutter's `DefaultTabController`: the `defaultTabController`
/// component, shares the selected tab with the `TabBar` and `TabBarView`
/// below it. Steps call `animateTo` on it by its key.
///
/// ```dart
/// DefaultTabController(
///   key: const Key('tabs'),
///   length: 2,
///   child: Column(children: [TabBar(tabs: ...), TabBarView(children: ...)]),
/// )
/// ```
final class DefaultTabController extends TramaWidget {
  /// Flutter's `DefaultTabController(...)`.
  const DefaultTabController({
    super.key,
    required this.length,
    this.initialIndex,
    required this.child,
    this.animationDuration,
  });

  /// Reads a `defaultTabController` node.
  factory DefaultTabController.fromJson(NodeReader r) => DefaultTabController(
    length: r.config.integer('length', required: true) ?? 0,
    initialIndex: r.config.integer('initialIndex'),
    child: r.child() ?? const NoWidget(),
    animationDuration: r.config.duration('animationDuration'),
  );

  /// The number of tabs.
  final int length;

  /// The index of the tab selected first.
  final int? initialIndex;

  /// The content, with the `TabBar` and `TabBarView` that share the tab.
  final Widget child;

  /// The duration of the animations between tabs.
  final Duration? animationDuration;

  @override
  String get type => 'defaultTabController';

  @override
  Map<String, MethodSpec> get methods => _tabMethods;

  @override
  void encode(NodeWriter w) => w
    ..config('length', length)
    ..config('initialIndex', initialIndex)
    ..config('animationDuration', animationDuration)
    ..child(child);
}

/// Flutter's `Drawer`: the `drawer` component, the panel that slides from
/// the side of a `scaffold`.
///
/// ```dart
/// Drawer(child: ListView(children: [...]))
/// ```
final class Drawer extends TramaWidget {
  /// Flutter's `Drawer(...)`.
  const Drawer({
    super.key,
    this.backgroundColor,
    this.elevation,
    this.shadowColor,
    this.surfaceTintColor,
    this.shape,
    this.width,
    this.child,
    this.semanticLabel,
    this.clipBehavior,
  });

  /// Reads a `drawer` node.
  factory Drawer.fromJson(NodeReader r) => Drawer(
    backgroundColor: r.color('backgroundColor'),
    elevation: r.config.number('elevation'),
    shadowColor: r.color('shadowColor'),
    surfaceTintColor: r.color('surfaceTintColor'),
    shape: r.shape('shape'),
    width: r.config.number('width'),
    child: r.child(),
    semanticLabel: r.text('semanticLabel'),
    clipBehavior: r.config.enumValue('clipBehavior', Clip.values),
  );

  /// The fill color of the drawer.
  final Color? backgroundColor;

  /// The elevation of the drawer.
  final double? elevation;

  /// The color of the shadow.
  final Color? shadowColor;

  /// The color of the surface tint overlay.
  final Color? surfaceTintColor;

  /// The shape of the drawer.
  final ShapeBorder? shape;

  /// The width of the drawer.
  final double? width;

  /// The content of the drawer.
  final Widget? child;

  /// The label announced when the drawer opens and closes.
  final String? semanticLabel;

  /// How the [shape] clips the content.
  final Clip? clipBehavior;

  @override
  String get type => 'drawer';

  @override
  void encode(NodeWriter w) => w
    ..value('backgroundColor', backgroundColor)
    ..config('elevation', elevation)
    ..value('shadowColor', shadowColor)
    ..value('surfaceTintColor', surfaceTintColor)
    ..value('shape', shape)
    ..config('width', width)
    ..text('semanticLabel', semanticLabel)
    ..config('clipBehavior', clipBehavior)
    ..child(child);
}

/// Flutter's `DrawerHeader`: the `drawerHeader` component, the header at
/// the top of a `drawer`.
///
/// ```dart
/// DrawerHeader(
///   decoration: const BoxDecoration(color: .token('primary')),
///   child: const Text('Menu'),
/// )
/// ```
final class DrawerHeader extends TramaWidget {
  /// Flutter's `DrawerHeader(...)`.
  const DrawerHeader({
    super.key,
    this.decoration,
    this.margin,
    this.padding,
    this.duration,
    this.curve,
    required this.child,
  });

  /// Reads a `drawerHeader` node.
  factory DrawerHeader.fromJson(NodeReader r) => DrawerHeader(
    decoration: r.boxDecoration('decoration'),
    margin: r.insets('margin'),
    padding: r.insets('padding'),
    duration: r.config.duration('duration'),
    curve: r.curve('curve'),
    child: r.child(),
  );

  /// The decoration of the header, such as its background.
  final BoxDecoration? decoration;

  /// The margin around the header.
  final EdgeInsets? margin;

  /// The padding around the [child].
  final EdgeInsets? padding;

  /// The duration of the animations of the [decoration].
  final Duration? duration;

  /// The curve of the animations of the [decoration].
  final Curve? curve;

  /// The content of the header.
  final Widget? child;

  @override
  String get type => 'drawerHeader';

  @override
  void encode(NodeWriter w) => w
    ..value('decoration', decoration)
    ..value('margin', margin)
    ..value('padding', padding)
    ..config('duration', duration)
    ..value('curve', curve)
    ..child(child);
}

/// Flutter's `NavigationBar`: the `navigationBar` component, the bar of
/// destinations at the bottom of Material 3, bound to the selected index
/// with [bind].
///
/// ```dart
/// NavigationBar(
///   bind: tab,
///   destinations: const [
///     NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
///     NavigationDestination(icon: Icon(Icons.person), label: 'Profile'),
///   ],
/// )
/// ```
final class NavigationBar extends TramaWidget {
  /// Flutter's `NavigationBar(...)`.
  const NavigationBar({
    super.key,
    this.animationDuration,
    this.selectedIndex,
    this.destinations,
    this.onDestinationSelected,
    this.backgroundColor,
    this.elevation,
    this.shadowColor,
    this.surfaceTintColor,
    this.indicatorColor,
    this.indicatorShape,
    this.height,
    this.labelBehavior,
    this.overlayColor,
    this.labelTextStyle,
    this.labelPadding,
    this.maintainBottomViewPadding,
    this.bind,
  });

  /// Reads a `navigationBar` node.
  factory NavigationBar.fromJson(NodeReader r) => NavigationBar(
    animationDuration: r.config.duration('animationDuration'),
    selectedIndex: r.integer('selectedIndex'),
    destinations: r.listSlot('destinations'),
    onDestinationSelected: r.event('destinationSelected'),
    backgroundColor: r.color('backgroundColor'),
    elevation: r.config.number('elevation'),
    shadowColor: r.color('shadowColor'),
    surfaceTintColor: r.color('surfaceTintColor'),
    indicatorColor: r.color('indicatorColor'),
    indicatorShape: r.shape('indicatorShape'),
    height: r.config.number('height'),
    labelBehavior: r.config.enumValue(
      'labelBehavior',
      NavigationDestinationLabelBehavior.values,
    ),
    overlayColor: r.value<Color>(
      'overlayColor',
      const PropType.states(PropType.color),
    ),
    labelTextStyle: r.value<TextStyle>(
      'labelTextStyle',
      const PropType.states(PropType.textStyle),
    ),
    labelPadding: r.insets('labelPadding'),
    maintainBottomViewPadding: r.config.boolean('maintainBottomViewPadding'),
    bind: r.bind<int?>(PropType.integer),
  );

  /// The duration of the change between selected and unselected.
  final Duration? animationDuration;

  /// The index of the selected destination, when there is no [bind].
  final Value<int>? selectedIndex;

  /// The destinations, usually `NavigationDestination`s.
  final List<Widget>? destinations;

  /// Called with the index of the destination selected.
  final Action? onDestinationSelected;

  /// The fill color of the bar.
  final Color? backgroundColor;

  /// The elevation of the bar.
  final double? elevation;

  /// The color of the shadow.
  final Color? shadowColor;

  /// The color of the surface tint overlay.
  final Color? surfaceTintColor;

  /// The color of the indicator of the selected destination.
  final Color? indicatorColor;

  /// The shape of the indicator of the selected destination.
  final ShapeBorder? indicatorShape;

  /// The height of the bar.
  final double? height;

  /// When the labels are shown.
  final NavigationDestinationLabelBehavior? labelBehavior;

  /// The highlight color, a map by state (`default`, `pressed`, `hovered`,
  /// `focused`, `disabled`, `selected`, `error`) of colors:
  /// `.literal({'pressed': '#6750A4', 'default': '#00000000'})`.
  final Value<Color>? overlayColor;

  /// The style of the labels, a map by state (as [overlayColor]) of maps of
  /// `TextStyle` fields: `.literal({'selected': {'fontSize': 13}})`.
  final Value<TextStyle>? labelTextStyle;

  /// The padding around the labels.
  final EdgeInsets? labelPadding;

  /// Whether the bar keeps the bottom view padding.
  final bool? maintainBottomViewPadding;

  /// The state the bar reads and writes: the selected index.
  final Ref<int?>? bind;

  @override
  String get type => 'navigationBar';

  @override
  void encode(NodeWriter w) => w
    ..config('animationDuration', animationDuration)
    ..value('selectedIndex', selectedIndex)
    ..value('backgroundColor', backgroundColor)
    ..config('elevation', elevation)
    ..value('shadowColor', shadowColor)
    ..value('surfaceTintColor', surfaceTintColor)
    ..value('indicatorColor', indicatorColor)
    ..value('indicatorShape', indicatorShape)
    ..config('height', height)
    ..config('labelBehavior', labelBehavior)
    ..value('overlayColor', overlayColor)
    ..value('labelTextStyle', labelTextStyle)
    ..value('labelPadding', labelPadding)
    ..config('maintainBottomViewPadding', maintainBottomViewPadding)
    ..event('destinationSelected', onDestinationSelected)
    ..listSlot('destinations', destinations)
    ..bind(bind);
}

/// Flutter's `NavigationDestination`: the `navigationDestination`
/// component, a destination of `navigationBar`.
final class NavigationDestination extends TramaWidget {
  /// Flutter's `NavigationDestination(...)`.
  const NavigationDestination({
    super.key,
    required this.icon,
    this.selectedIcon,
    required this.label,
    this.tooltip,
    this.enabled,
  });

  /// Reads a `navigationDestination` node.
  factory NavigationDestination.fromJson(NodeReader r) => NavigationDestination(
    icon: r.slot('icon') ?? const NoWidget(),
    selectedIcon: r.slot('selectedIcon'),
    label: r.requireText('label'),
    tooltip: r.text('tooltip'),
    enabled: r.boolean('enabled'),
  );

  /// The icon of the destination.
  final Widget icon;

  /// The icon shown when the destination is selected.
  final Widget? selectedIcon;

  /// The label below the icon.
  final String label;

  /// The text of the tooltip of the destination.
  final String? tooltip;

  /// Whether the destination can be selected.
  final Value<bool>? enabled;

  @override
  String get type => 'navigationDestination';

  @override
  Set<String> get ancestor => const {'navigationBar'};

  @override
  void encode(NodeWriter w) => w
    ..text('label', label)
    ..text('tooltip', tooltip)
    ..value('enabled', enabled)
    ..slot('icon', icon)
    ..slot('selectedIcon', selectedIcon);
}

/// Flutter's `NavigationDrawer`: the `navigationDrawer` component, a
/// drawer of destinations of Material 3, bound to the selected index with
/// [bind]. Its `NavigationDrawerDestination` children are the
/// destinations; the other children are drawn as they are.
///
/// ```dart
/// NavigationDrawer(
///   bind: section,
///   children: const [
///     NavigationDrawerDestination(
///       icon: Icon(Icons.inbox),
///       label: Text('Inbox'),
///     ),
///   ],
/// )
/// ```
final class NavigationDrawer extends TramaWidget {
  /// Flutter's `NavigationDrawer(...)`.
  const NavigationDrawer({
    super.key,
    this.children = const [],
    this.header,
    this.footer,
    this.backgroundColor,
    this.shadowColor,
    this.surfaceTintColor,
    this.elevation,
    this.indicatorColor,
    this.indicatorShape,
    this.onDestinationSelected,
    this.selectedIndex,
    this.tilePadding,
    this.bind,
  });

  /// Reads a `navigationDrawer` node.
  factory NavigationDrawer.fromJson(NodeReader r) => NavigationDrawer(
    children: r.children(),
    header: r.slot('header'),
    footer: r.slot('footer'),
    backgroundColor: r.color('backgroundColor'),
    shadowColor: r.color('shadowColor'),
    surfaceTintColor: r.color('surfaceTintColor'),
    elevation: r.config.number('elevation'),
    indicatorColor: r.color('indicatorColor'),
    indicatorShape: r.shape('indicatorShape'),
    onDestinationSelected: r.event('destinationSelected'),
    selectedIndex: r.integer('selectedIndex'),
    tilePadding: r.insets('tilePadding'),
    bind: r.bind<int?>(PropType.integer),
  );

  /// The items of the drawer: `NavigationDrawerDestination`s and any
  /// other widget (headings, dividers).
  final List<Widget> children;

  /// The widget at the top of the drawer.
  final Widget? header;

  /// The widget at the bottom of the drawer.
  final Widget? footer;

  /// The fill color of the drawer.
  final Color? backgroundColor;

  /// The color of the shadow.
  final Color? shadowColor;

  /// The color of the surface tint overlay.
  final Color? surfaceTintColor;

  /// The elevation of the drawer.
  final double? elevation;

  /// The color of the indicator of the selected destination.
  final Color? indicatorColor;

  /// The shape of the indicator of the selected destination.
  final ShapeBorder? indicatorShape;

  /// Called with the index of the destination selected.
  final Action? onDestinationSelected;

  /// The index of the selected destination, when there is no [bind].
  final Value<int>? selectedIndex;

  /// The padding around each destination.
  final EdgeInsets? tilePadding;

  /// The state the drawer reads and writes: the selected index.
  final Ref<int?>? bind;

  @override
  String get type => 'navigationDrawer';

  @override
  void encode(NodeWriter w) => w
    ..value('backgroundColor', backgroundColor)
    ..value('shadowColor', shadowColor)
    ..value('surfaceTintColor', surfaceTintColor)
    ..config('elevation', elevation)
    ..value('indicatorColor', indicatorColor)
    ..value('indicatorShape', indicatorShape)
    ..value('selectedIndex', selectedIndex)
    ..value('tilePadding', tilePadding)
    ..event('destinationSelected', onDestinationSelected)
    ..slot('header', header)
    ..slot('footer', footer)
    ..children(children)
    ..bind(bind);
}

/// Flutter's `NavigationDrawerDestination`: the
/// `navigationDrawerDestination` component, a destination of
/// `navigationDrawer`.
final class NavigationDrawerDestination extends TramaWidget {
  /// Flutter's `NavigationDrawerDestination(...)`.
  const NavigationDrawerDestination({
    super.key,
    this.backgroundColor,
    required this.icon,
    this.selectedIcon,
    required this.label,
    this.enabled,
  });

  /// Reads a `navigationDrawerDestination` node.
  factory NavigationDrawerDestination.fromJson(NodeReader r) =>
      NavigationDrawerDestination(
        backgroundColor: r.color('backgroundColor'),
        icon: r.slot('icon') ?? const NoWidget(),
        selectedIcon: r.slot('selectedIcon'),
        label: r.slot('label') ?? const NoWidget(),
        enabled: r.boolean('enabled'),
      );

  /// The fill color of the destination.
  final Color? backgroundColor;

  /// The icon of the destination.
  final Widget icon;

  /// The icon shown when the destination is selected.
  final Widget? selectedIcon;

  /// The label after the icon.
  final Widget label;

  /// Whether the destination can be selected.
  final Value<bool>? enabled;

  @override
  String get type => 'navigationDrawerDestination';

  @override
  Set<String> get parent => const {'navigationDrawer'};

  @override
  void encode(NodeWriter w) => w
    ..value('backgroundColor', backgroundColor)
    ..value('enabled', enabled)
    ..slot('icon', icon)
    ..slot('selectedIcon', selectedIcon)
    ..slot('label', label);
}

/// Flutter's `Scaffold`: the `scaffold` component, the structure of a
/// Material page: app bar, body, floating button, drawers and bottom bars.
/// Steps call `openDrawer`, `openEndDrawer`, `closeDrawer` and
/// `closeEndDrawer` on it by its key.
///
/// ```dart
/// Scaffold(
///   key: const Key('page'),
///   appBar: AppBar(title: const Text('Orders')),
///   body: const Text('A'),
/// )
/// ```
final class Scaffold extends TramaWidget {
  /// Flutter's `Scaffold(...)`.
  const Scaffold({
    super.key,
    this.appBar,
    this.body,
    this.floatingActionButton,
    this.floatingActionButtonLocation,
    this.floatingActionButtonAnimator,
    this.persistentFooterButtons,
    this.persistentFooterAlignment,
    this.persistentFooterDecoration,
    this.drawer,
    this.onDrawerChanged,
    this.endDrawer,
    this.onEndDrawerChanged,
    this.bottomNavigationBar,
    this.bottomSheet,
    this.backgroundColor,
    this.resizeToAvoidBottomInset,
    this.primary,
    this.drawerDragStartBehavior,
    this.extendBody,
    this.drawerBarrierDismissible,
    this.extendBodyBehindAppBar,
    this.drawerScrimColor,
    this.drawerEdgeDragWidth,
    this.drawerEnableOpenDragGesture,
    this.endDrawerEnableOpenDragGesture,
  });

  /// Reads a `scaffold` node.
  factory Scaffold.fromJson(NodeReader r) => Scaffold(
    appBar: r.slot('appBar'),
    body: r.slot('body'),
    floatingActionButton: r.slot('floatingActionButton'),
    floatingActionButtonLocation: r.config.value<String>(
      'floatingActionButtonLocation',
      _fabLocations,
    ),
    floatingActionButtonAnimator: r.config.value<String>(
      'floatingActionButtonAnimator',
      const PropType.oneOf(['scaling', 'noAnimation']),
    ),
    persistentFooterButtons: r.listSlot('persistentFooterButtons'),
    persistentFooterAlignment: r.alignment('persistentFooterAlignment'),
    persistentFooterDecoration: r.boxDecoration('persistentFooterDecoration'),
    drawer: r.slot('drawer'),
    onDrawerChanged: r.event('drawerChanged'),
    endDrawer: r.slot('endDrawer'),
    onEndDrawerChanged: r.event('endDrawerChanged'),
    bottomNavigationBar: r.slot('bottomNavigationBar'),
    bottomSheet: r.slot('bottomSheet'),
    backgroundColor: r.color('backgroundColor'),
    resizeToAvoidBottomInset: r.config.boolean('resizeToAvoidBottomInset'),
    primary: r.config.boolean('primary'),
    drawerDragStartBehavior: r.config.enumValue(
      'drawerDragStartBehavior',
      DragStartBehavior.values,
    ),
    extendBody: r.config.boolean('extendBody'),
    drawerBarrierDismissible: r.config.boolean('drawerBarrierDismissible'),
    extendBodyBehindAppBar: r.config.boolean('extendBodyBehindAppBar'),
    drawerScrimColor: r.color('drawerScrimColor'),
    drawerEdgeDragWidth: r.config.number('drawerEdgeDragWidth'),
    drawerEnableOpenDragGesture: r.config.boolean(
      'drawerEnableOpenDragGesture',
    ),
    endDrawerEnableOpenDragGesture: r.config.boolean(
      'endDrawerEnableOpenDragGesture',
    ),
  );

  /// The bar at the top, usually an `AppBar`; it takes the height its node
  /// asks for.
  final Widget? appBar;

  /// The content of the page.
  final Widget? body;

  /// The button floating above the [body].
  final Widget? floatingActionButton;

  /// Where the [floatingActionButton] goes, by the name of a static field
  /// of Flutter's `FloatingActionButtonLocation` (`centerDocked`...).
  final String? floatingActionButtonLocation;

  /// How the [floatingActionButton] moves: `scaling` or `noAnimation`.
  final String? floatingActionButtonAnimator;

  /// The buttons shown at the bottom of the page.
  final List<Widget>? persistentFooterButtons;

  /// The alignment of the [persistentFooterButtons].
  final Alignment? persistentFooterAlignment;

  /// The decoration around the [persistentFooterButtons].
  final BoxDecoration? persistentFooterDecoration;

  /// The panel at the start side of the page.
  final Widget? drawer;

  /// Called when the [drawer] opens or closes; `event` is a bool.
  final Action? onDrawerChanged;

  /// The panel at the end side of the page.
  final Widget? endDrawer;

  /// Called when the [endDrawer] opens or closes; `event` is a bool.
  final Action? onEndDrawerChanged;

  /// The bar at the bottom, such as a `NavigationBar`.
  final Widget? bottomNavigationBar;

  /// The persistent bottom sheet.
  final Widget? bottomSheet;

  /// The fill color of the page.
  final Color? backgroundColor;

  /// Whether the [body] resizes to avoid the keyboard.
  final bool? resizeToAvoidBottomInset;

  /// Whether the page is at the top of the screen.
  final bool? primary;

  /// When the drag of a drawer starts.
  final DragStartBehavior? drawerDragStartBehavior;

  /// Whether the [body] extends behind the bottom bars.
  final bool? extendBody;

  /// Whether a tap on the barrier closes the drawer.
  final bool? drawerBarrierDismissible;

  /// Whether the [body] extends behind the [appBar].
  final bool? extendBodyBehindAppBar;

  /// The color of the scrim while a drawer is open.
  final Color? drawerScrimColor;

  /// The width of the area where a swipe opens the drawer.
  final double? drawerEdgeDragWidth;

  /// Whether a swipe opens the [drawer].
  final bool? drawerEnableOpenDragGesture;

  /// Whether a swipe opens the [endDrawer].
  final bool? endDrawerEnableOpenDragGesture;

  @override
  String get type => 'scaffold';

  @override
  Map<String, MethodSpec> get methods => const {
    'openDrawer': MethodSpec(),
    'openEndDrawer': MethodSpec(),
    'closeDrawer': MethodSpec(),
    'closeEndDrawer': MethodSpec(),
  };

  @override
  void encode(NodeWriter w) => w
    ..config('floatingActionButtonLocation', floatingActionButtonLocation)
    ..config('floatingActionButtonAnimator', floatingActionButtonAnimator)
    ..value('persistentFooterAlignment', persistentFooterAlignment)
    ..value('persistentFooterDecoration', persistentFooterDecoration)
    ..value('backgroundColor', backgroundColor)
    ..config('resizeToAvoidBottomInset', resizeToAvoidBottomInset)
    ..config('primary', primary)
    ..config('drawerDragStartBehavior', drawerDragStartBehavior)
    ..config('extendBody', extendBody)
    ..config('drawerBarrierDismissible', drawerBarrierDismissible)
    ..config('extendBodyBehindAppBar', extendBodyBehindAppBar)
    ..value('drawerScrimColor', drawerScrimColor)
    ..config('drawerEdgeDragWidth', drawerEdgeDragWidth)
    ..config('drawerEnableOpenDragGesture', drawerEnableOpenDragGesture)
    ..config('endDrawerEnableOpenDragGesture', endDrawerEnableOpenDragGesture)
    ..event('drawerChanged', onDrawerChanged)
    ..event('endDrawerChanged', onEndDrawerChanged)
    ..slot('appBar', appBar)
    ..slot('body', body)
    ..slot('floatingActionButton', floatingActionButton)
    ..slot('drawer', drawer)
    ..slot('endDrawer', endDrawer)
    ..slot('bottomNavigationBar', bottomNavigationBar)
    ..slot('bottomSheet', bottomSheet)
    ..listSlot('persistentFooterButtons', persistentFooterButtons);
}

/// Flutter's `Tab`: the `tab` component, a tab of `tabBar`, with a
/// [text], an [icon] or both.
///
/// ```dart
/// const Tab(text: 'Open', icon: Icon(Icons.inbox))
/// ```
final class Tab extends TramaWidget {
  /// Flutter's `Tab(...)`.
  const Tab({
    super.key,
    this.text,
    this.icon,
    this.iconMargin,
    this.height,
    this.child,
  });

  /// Reads a `tab` node.
  factory Tab.fromJson(NodeReader r) => Tab(
    text: r.text('text'),
    icon: r.slot('icon'),
    iconMargin: r.insets('iconMargin'),
    height: r.config.number('height'),
    child: r.child(),
  );

  /// The label of the tab.
  final String? text;

  /// The icon of the tab.
  final Widget? icon;

  /// The margin around the [icon].
  final EdgeInsets? iconMargin;

  /// The height of the tab.
  final double? height;

  /// A widget used as the label, instead of [text].
  final Widget? child;

  @override
  String get type => 'tab';

  @override
  void encode(NodeWriter w) => w
    ..text('text', text)
    ..value('iconMargin', iconMargin)
    ..config('height', height)
    ..slot('icon', icon)
    ..child(child);
}

/// Flutter's `TabBar`: the `tabBar` component, the row of tabs, with the
/// named constructor [TabBar.secondary]. It uses the
/// `DefaultTabController` above it, or a controller of its own; with
/// [bind], the selected tab follows the state and the state follows the
/// tab the user picks. Steps call `animateTo` on it by its key.
///
/// ```dart
/// TabBar(
///   bind: tab,
///   tabs: const [Tab(text: 'Open'), Tab(text: 'Done')],
/// )
/// ```
final class TabBar extends TramaWidget {
  /// Flutter's `TabBar(...)`.
  const TabBar({
    super.key,
    this.tabs,
    this.isScrollable,
    this.padding,
    this.indicatorColor,
    this.automaticIndicatorColorAdjustment,
    this.indicatorWeight,
    this.indicatorPadding,
    this.indicator,
    this.indicatorSize,
    this.dividerColor,
    this.dividerHeight,
    this.labelColor,
    this.labelStyle,
    this.labelPadding,
    this.unselectedLabelColor,
    this.unselectedLabelStyle,
    this.dragStartBehavior,
    this.overlayColor,
    this.enableFeedback,
    this.onTap,
    this.onHover,
    this.onFocusChange,
    this.physics,
    this.splashBorderRadius,
    this.tabAlignment,
    this.textScaler,
    this.indicatorAnimation,
    this.bind,
  }) : variant = null;

  /// Flutter's `TabBar.secondary(...)`, written as `"variant": "secondary"`.
  const TabBar.secondary({
    super.key,
    this.tabs,
    this.isScrollable,
    this.padding,
    this.indicatorColor,
    this.automaticIndicatorColorAdjustment,
    this.indicatorWeight,
    this.indicatorPadding,
    this.indicator,
    this.indicatorSize,
    this.dividerColor,
    this.dividerHeight,
    this.labelColor,
    this.labelStyle,
    this.labelPadding,
    this.unselectedLabelColor,
    this.unselectedLabelStyle,
    this.dragStartBehavior,
    this.overlayColor,
    this.enableFeedback,
    this.onTap,
    this.onHover,
    this.onFocusChange,
    this.physics,
    this.splashBorderRadius,
    this.tabAlignment,
    this.textScaler,
    this.indicatorAnimation,
    this.bind,
  }) : variant = 'secondary';

  /// Reads a `tabBar` node.
  factory TabBar.fromJson(NodeReader r) {
    final variant = r.variant(const {'secondary'});
    final tabs = r.listSlot('tabs');
    final isScrollable = r.config.boolean('isScrollable');
    final padding = r.insets('padding');
    final indicatorColor = r.color('indicatorColor');
    final automaticIndicatorColorAdjustment = r.config.boolean(
      'automaticIndicatorColorAdjustment',
    );
    final indicatorWeight = r.config.number('indicatorWeight');
    final indicatorPadding = r.insets('indicatorPadding');
    final indicator = r.boxDecoration('indicator');
    final indicatorSize = r.config.enumValue(
      'indicatorSize',
      TabBarIndicatorSize.values,
    );
    final dividerColor = r.color('dividerColor');
    final dividerHeight = r.config.number('dividerHeight');
    final labelColor = r.color('labelColor');
    final labelStyle = r.textStyle('labelStyle');
    final labelPadding = r.insets('labelPadding');
    final unselectedLabelColor = r.color('unselectedLabelColor');
    final unselectedLabelStyle = r.textStyle('unselectedLabelStyle');
    final dragStartBehavior = r.config.enumValue(
      'dragStartBehavior',
      DragStartBehavior.values,
    );
    final overlayColor = r.value<Color>(
      'overlayColor',
      const PropType.states(PropType.color),
    );
    final enableFeedback = r.config.boolean('enableFeedback');
    final onTap = r.event('tap');
    final onHover = r.event('hover');
    final onFocusChange = r.event('focusChange');
    final physics = r.config.value<String>('physics', PropType.scrollPhysics);
    final splashBorderRadius = r.borderRadius('splashBorderRadius');
    final tabAlignment = r.config.enumValue(
      'tabAlignment',
      TabAlignment.values,
    );
    final textScaler = r.config.number('textScaler');
    final indicatorAnimation = r.config.enumValue(
      'indicatorAnimation',
      TabIndicatorAnimation.values,
    );
    final bind = r.bind<int?>(PropType.integer);
    return variant == 'secondary'
        ? TabBar.secondary(
            tabs: tabs,
            isScrollable: isScrollable,
            padding: padding,
            indicatorColor: indicatorColor,
            automaticIndicatorColorAdjustment:
                automaticIndicatorColorAdjustment,
            indicatorWeight: indicatorWeight,
            indicatorPadding: indicatorPadding,
            indicator: indicator,
            indicatorSize: indicatorSize,
            dividerColor: dividerColor,
            dividerHeight: dividerHeight,
            labelColor: labelColor,
            labelStyle: labelStyle,
            labelPadding: labelPadding,
            unselectedLabelColor: unselectedLabelColor,
            unselectedLabelStyle: unselectedLabelStyle,
            dragStartBehavior: dragStartBehavior,
            overlayColor: overlayColor,
            enableFeedback: enableFeedback,
            onTap: onTap,
            onHover: onHover,
            onFocusChange: onFocusChange,
            physics: physics,
            splashBorderRadius: splashBorderRadius,
            tabAlignment: tabAlignment,
            textScaler: textScaler,
            indicatorAnimation: indicatorAnimation,
            bind: bind,
          )
        : TabBar(
            tabs: tabs,
            isScrollable: isScrollable,
            padding: padding,
            indicatorColor: indicatorColor,
            automaticIndicatorColorAdjustment:
                automaticIndicatorColorAdjustment,
            indicatorWeight: indicatorWeight,
            indicatorPadding: indicatorPadding,
            indicator: indicator,
            indicatorSize: indicatorSize,
            dividerColor: dividerColor,
            dividerHeight: dividerHeight,
            labelColor: labelColor,
            labelStyle: labelStyle,
            labelPadding: labelPadding,
            unselectedLabelColor: unselectedLabelColor,
            unselectedLabelStyle: unselectedLabelStyle,
            dragStartBehavior: dragStartBehavior,
            overlayColor: overlayColor,
            enableFeedback: enableFeedback,
            onTap: onTap,
            onHover: onHover,
            onFocusChange: onFocusChange,
            physics: physics,
            splashBorderRadius: splashBorderRadius,
            tabAlignment: tabAlignment,
            textScaler: textScaler,
            indicatorAnimation: indicatorAnimation,
            bind: bind,
          );
  }

  /// The named constructor the widget was built with, as written in
  /// `"variant"` (`secondary`); `null` for the unnamed one.
  final String? variant;

  /// The tabs, usually `Tab`s.
  final List<Widget>? tabs;

  /// Whether the bar scrolls horizontally.
  final bool? isScrollable;

  /// The padding around the bar.
  final EdgeInsets? padding;

  /// The color of the line below the selected tab.
  final Color? indicatorColor;

  /// Whether the [indicatorColor] adjusts to the color of the bar.
  final bool? automaticIndicatorColorAdjustment;

  /// The thickness of the line below the selected tab.
  final double? indicatorWeight;

  /// The padding of the indicator.
  final EdgeInsets? indicatorPadding;

  /// The decoration of the indicator.
  final BoxDecoration? indicator;

  /// Whether the indicator is as wide as the tab or as the label.
  final TabBarIndicatorSize? indicatorSize;

  /// The color of the divider below the bar.
  final Color? dividerColor;

  /// The height of the divider below the bar.
  final double? dividerHeight;

  /// The color of the label of the selected tab.
  final Color? labelColor;

  /// The style of the label of the selected tab.
  final TextStyle? labelStyle;

  /// The padding around each label.
  final EdgeInsets? labelPadding;

  /// The color of the labels of the other tabs.
  final Color? unselectedLabelColor;

  /// The style of the labels of the other tabs.
  final TextStyle? unselectedLabelStyle;

  /// When a drag starts.
  final DragStartBehavior? dragStartBehavior;

  /// The highlight color, a map by state (`default`, `pressed`, `hovered`,
  /// `focused`, `disabled`, `selected`, `error`) of colors:
  /// `.literal({'pressed': '#6750A4', 'default': '#00000000'})`.
  final Value<Color>? overlayColor;

  /// Whether taps give acoustic or haptic feedback.
  final bool? enableFeedback;

  /// Called with the index of the tab tapped.
  final Action? onTap;

  /// Called when a pointer enters or leaves a tab; `event` is a map with
  /// `value` (a bool) and `index`.
  final Action? onHover;

  /// Called when a tab takes or loses the focus; `event` is a map with
  /// `value` (a bool) and `index`.
  final Action? onFocusChange;

  /// How the bar scrolls (`neverScrollable`, `bouncing`...).
  final String? physics;

  /// The radius of the splashes.
  final BorderRadius? splashBorderRadius;

  /// The horizontal alignment of the tabs.
  final TabAlignment? tabAlignment;

  /// The text scale of the labels.
  final double? textScaler;

  /// How the indicator moves between tabs.
  final TabIndicatorAnimation? indicatorAnimation;

  /// The state the bar reads and writes: the selected index.
  final Ref<int?>? bind;

  @override
  String get type => 'tabBar';

  @override
  Map<String, MethodSpec> get methods => _tabMethods;

  @override
  void encode(NodeWriter w) => w
    ..variant(variant)
    ..config('isScrollable', isScrollable)
    ..value('padding', padding)
    ..value('indicatorColor', indicatorColor)
    ..config(
      'automaticIndicatorColorAdjustment',
      automaticIndicatorColorAdjustment,
    )
    ..config('indicatorWeight', indicatorWeight)
    ..value('indicatorPadding', indicatorPadding)
    ..value('indicator', indicator)
    ..config('indicatorSize', indicatorSize)
    ..value('dividerColor', dividerColor)
    ..config('dividerHeight', dividerHeight)
    ..value('labelColor', labelColor)
    ..value('labelStyle', labelStyle)
    ..value('labelPadding', labelPadding)
    ..value('unselectedLabelColor', unselectedLabelColor)
    ..value('unselectedLabelStyle', unselectedLabelStyle)
    ..config('dragStartBehavior', dragStartBehavior)
    ..value('overlayColor', overlayColor)
    ..config('enableFeedback', enableFeedback)
    ..config('physics', physics)
    ..value('splashBorderRadius', splashBorderRadius)
    ..config('tabAlignment', tabAlignment)
    ..config('textScaler', textScaler)
    ..config('indicatorAnimation', indicatorAnimation)
    ..event('tap', onTap)
    ..event('hover', onHover)
    ..event('focusChange', onFocusChange)
    ..listSlot('tabs', tabs)
    ..bind(bind);
}

/// Flutter's `TabBarView`: the `tabBarView` component, the pages of the
/// tabs, one child per tab. It uses the `DefaultTabController` above it,
/// or a controller of its own, and follows [bind] as `TabBar` does. Steps
/// call `animateTo` on it by its key.
///
/// ```dart
/// TabBarView(bind: tab, children: const [Text('A'), Text('B')])
/// ```
final class TabBarView extends TramaWidget {
  /// Flutter's `TabBarView(...)`.
  const TabBarView({
    super.key,
    this.children = const [],
    this.physics,
    this.dragStartBehavior,
    this.viewportFraction,
    this.clipBehavior,
    this.bind,
  });

  /// Reads a `tabBarView` node.
  factory TabBarView.fromJson(NodeReader r) => TabBarView(
    children: r.children(),
    physics: r.config.value<String>('physics', PropType.scrollPhysics),
    dragStartBehavior: r.config.enumValue(
      'dragStartBehavior',
      DragStartBehavior.values,
    ),
    viewportFraction: r.config.number('viewportFraction'),
    clipBehavior: r.config.enumValue('clipBehavior', Clip.values),
    bind: r.bind<int?>(PropType.integer),
  );

  /// The pages, one per tab.
  final List<Widget> children;

  /// How the pages scroll (`neverScrollable`, `bouncing`...).
  final String? physics;

  /// When a drag starts.
  final DragStartBehavior? dragStartBehavior;

  /// The fraction of the viewport each page takes.
  final double? viewportFraction;

  /// How the content is clipped; `hardEdge` by default.
  final Clip? clipBehavior;

  /// The state the view reads and writes: the selected index.
  final Ref<int?>? bind;

  @override
  String get type => 'tabBarView';

  @override
  Map<String, MethodSpec> get methods => _tabMethods;

  @override
  void encode(NodeWriter w) => w
    ..config('physics', physics)
    ..config('dragStartBehavior', dragStartBehavior)
    ..config('viewportFraction', viewportFraction)
    ..config('clipBehavior', clipBehavior)
    ..children(children)
    ..bind(bind);
}
