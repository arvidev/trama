part of 'material_components.dart';

// The height of a tab with only a text or an icon, and with both, as the
// `Tab` of Material.
const double _tabHeight = 46;
const double _textAndIconTabHeight = 72;

// The toolbar height of `SliverAppBar.medium` and `SliverAppBar.large`.
const double _scrollUnderToolbarHeight = 64;

/// The slot [name] as the `PreferredSizeWidget` that `Scaffold.appBar` and
/// `AppBar.bottom` take. The height is the one the node asks for: an
/// `appBar` its `toolbarHeight` plus its `bottom`, a `tabBar` the height
/// of its tallest `tab` plus the indicator, any other node [fallback].
PreferredSizeWidget? _preferredSlot(
  TramaContext c,
  String name,
  double fallback,
) {
  final widget = c.slot(name);
  if (widget == null) return null;
  final configs = c.configs(name);
  return PreferredSize(
    preferredSize: Size.fromHeight(
      configs.isEmpty ? fallback : _preferredHeight(configs.first, fallback),
    ),
    child: widget,
  );
}

double _preferredHeight(TramaConfig config, double fallback) {
  switch (config.type) {
    case 'appBar':
      final bottom = config.configs('bottom');
      return (config.number('toolbarHeight') ?? kToolbarHeight) +
          (bottom.isEmpty
              ? 0
              : _preferredHeight(bottom.first, kTextTabBarHeight));
    case 'tabBar':
      var tallest = _tabHeight;
      for (final tab in config.configs('tabs')) {
        if (tab.type != 'tab') continue;
        final labelled = tab.has('text') || tab.children.isNotEmpty;
        final height =
            tab.number('height') ??
            (labelled && tab.configs('icon').isNotEmpty
                ? _textAndIconTabHeight
                : _tabHeight);
        if (height > tallest) tallest = height;
      }
      return tallest + (config.number('indicatorWeight') ?? 2);
    default:
      return fallback;
  }
}

FloatingActionButtonLocation? _fabLocation(Object? name) => switch (name) {
  'startTop' => FloatingActionButtonLocation.startTop,
  'miniStartTop' => FloatingActionButtonLocation.miniStartTop,
  'centerTop' => FloatingActionButtonLocation.centerTop,
  'miniCenterTop' => FloatingActionButtonLocation.miniCenterTop,
  'endTop' => FloatingActionButtonLocation.endTop,
  'miniEndTop' => FloatingActionButtonLocation.miniEndTop,
  'startFloat' => FloatingActionButtonLocation.startFloat,
  'miniStartFloat' => FloatingActionButtonLocation.miniStartFloat,
  'centerFloat' => FloatingActionButtonLocation.centerFloat,
  'miniCenterFloat' => FloatingActionButtonLocation.miniCenterFloat,
  'endFloat' => FloatingActionButtonLocation.endFloat,
  'miniEndFloat' => FloatingActionButtonLocation.miniEndFloat,
  'startDocked' => FloatingActionButtonLocation.startDocked,
  'miniStartDocked' => FloatingActionButtonLocation.miniStartDocked,
  'centerDocked' => FloatingActionButtonLocation.centerDocked,
  'miniCenterDocked' => FloatingActionButtonLocation.miniCenterDocked,
  'endDocked' => FloatingActionButtonLocation.endDocked,
  'miniEndDocked' => FloatingActionButtonLocation.miniEndDocked,
  'endContained' => FloatingActionButtonLocation.endContained,
  _ => null,
};

AlignmentDirectional? _directional(Object? value) =>
    switch (TramaStyle.alignment(value)) {
      final AlignmentDirectional alignment => alignment,
      final Alignment alignment => AlignmentDirectional(
        alignment.x,
        alignment.y,
      ),
      _ => null,
    };

/// The builder of `scaffold`, with the methods `openDrawer`,
/// `openEndDrawer`, `closeDrawer` and `closeEndDrawer` of its
/// `ScaffoldState`.
Widget _scaffold(TramaContext c) {
  final values = _values(c);
  final key = c.keep('scaffold', GlobalKey<ScaffoldState>.new);
  void call(void Function(ScaffoldState state) method) {
    final state = key.currentState;
    if (state != null) method(state);
  }

  c.expose({
    'openDrawer': (_) {
      call((state) => state.openDrawer());
      return null;
    },
    'openEndDrawer': (_) {
      call((state) => state.openEndDrawer());
      return null;
    },
    'closeDrawer': (_) {
      call((state) => state.closeDrawer());
      return null;
    },
    'closeEndDrawer': (_) {
      call((state) => state.closeEndDrawer());
      return null;
    },
  });
  final footer = c.slotList('persistentFooterButtons');
  return Scaffold(
    key: key,
    appBar: _preferredSlot(c, 'appBar', kToolbarHeight),
    body: c.slot('body'),
    floatingActionButton: c.slot('floatingActionButton'),
    floatingActionButtonLocation: _fabLocation(
      c.value('floatingActionButtonLocation'),
    ),
    floatingActionButtonAnimator: switch (c.value(
      'floatingActionButtonAnimator',
    )) {
      'scaling' => FloatingActionButtonAnimator.scaling,
      'noAnimation' => FloatingActionButtonAnimator.noAnimation,
      _ => null,
    },
    persistentFooterButtons: footer.isEmpty ? null : footer,
    persistentFooterAlignment:
        _directional(c.value('persistentFooterAlignment')) ??
        AlignmentDirectional.centerEnd,
    persistentFooterDecoration: values.decoration(
      c.value('persistentFooterDecoration'),
    ),
    drawer: c.slot('drawer'),
    onDrawerChanged: c.handlerWith('drawerChanged'),
    endDrawer: c.slot('endDrawer'),
    onEndDrawerChanged: c.handlerWith('endDrawerChanged'),
    bottomNavigationBar: c.slot('bottomNavigationBar'),
    bottomSheet: c.slot('bottomSheet'),
    backgroundColor: values.color(c.value('backgroundColor')),
    resizeToAvoidBottomInset: c.flag('resizeToAvoidBottomInset'),
    primary: c.flag('primary') ?? true,
    drawerDragStartBehavior:
        _enum(c, 'drawerDragStartBehavior', DragStartBehavior.values) ??
        DragStartBehavior.start,
    extendBody: c.flag('extendBody') ?? false,
    drawerBarrierDismissible: c.flag('drawerBarrierDismissible') ?? true,
    extendBodyBehindAppBar: c.flag('extendBodyBehindAppBar') ?? false,
    drawerScrimColor: values.color(c.value('drawerScrimColor')),
    drawerEdgeDragWidth: c.number('drawerEdgeDragWidth'),
    drawerEnableOpenDragGesture: c.flag('drawerEnableOpenDragGesture') ?? true,
    endDrawerEnableOpenDragGesture:
        c.flag('endDrawerEnableOpenDragGesture') ?? true,
  );
}

List<Widget>? _actions(TramaContext c) {
  final actions = c.slotList('actions');
  return actions.isEmpty ? null : actions;
}

/// The builder of `appBar`; `bottom` takes the height its node asks for.
Widget _appBar(TramaContext c) {
  final values = _values(c);
  return AppBar(
    leading: c.slot('leading'),
    automaticallyImplyLeading: c.flag('automaticallyImplyLeading') ?? true,
    title: c.slot('title'),
    actions: _actions(c),
    automaticallyImplyActions: c.flag('automaticallyImplyActions') ?? true,
    flexibleSpace: c.slot('flexibleSpace'),
    bottom: _preferredSlot(c, 'bottom', kTextTabBarHeight),
    elevation: c.number('elevation'),
    scrolledUnderElevation: c.number('scrolledUnderElevation'),
    shadowColor: values.color(c.value('shadowColor')),
    surfaceTintColor: values.color(c.value('surfaceTintColor')),
    shape: values.shape(c.value('shape')),
    backgroundColor: values.color(c.value('backgroundColor')),
    foregroundColor: values.color(c.value('foregroundColor')),
    iconTheme: values.iconTheme(c.value('iconTheme')),
    actionsIconTheme: values.iconTheme(c.value('actionsIconTheme')),
    primary: c.flag('primary') ?? true,
    centerTitle: c.flag('centerTitle'),
    excludeHeaderSemantics: c.flag('excludeHeaderSemantics') ?? false,
    titleSpacing: c.number('titleSpacing'),
    toolbarOpacity: c.number('toolbarOpacity') ?? 1,
    bottomOpacity: c.number('bottomOpacity') ?? 1,
    toolbarHeight: c.number('toolbarHeight'),
    leadingWidth: c.number('leadingWidth'),
    toolbarTextStyle: values.textStyle(c.value('toolbarTextStyle')),
    titleTextStyle: values.textStyle(c.value('titleTextStyle')),
    systemOverlayStyle: values.systemUiOverlayStyle(
      c.value('systemOverlayStyle'),
    ),
    forceMaterialTransparency: c.flag('forceMaterialTransparency') ?? false,
    useDefaultSemanticsOrder: c.flag('useDefaultSemanticsOrder') ?? true,
    clipBehavior: _enum(c, 'clipBehavior', Clip.values),
    actionsPadding: TramaStyle.insets(c.value('actionsPadding')),
    animateColor: c.flag('animateColor') ?? false,
  );
}

/// The builder of `sliverAppBar`, with the variants `medium` and `large`
/// (pinned by default, with the collapsing title of Material 3).
/// `stretchTrigger` holds the stretch until its steps end.
Widget _sliverAppBar(TramaContext c) {
  final values = _values(c);
  final scrollUnder = c.variant == 'medium' || c.variant == 'large';
  final create = switch (c.variant) {
    'medium' => SliverAppBar.medium,
    'large' => SliverAppBar.large,
    _ => SliverAppBar.new,
  };
  return create(
    leading: c.slot('leading'),
    automaticallyImplyLeading: c.flag('automaticallyImplyLeading') ?? true,
    title: c.slot('title'),
    actions: _actions(c),
    automaticallyImplyActions: c.flag('automaticallyImplyActions') ?? true,
    flexibleSpace: c.slot('flexibleSpace'),
    bottom: _preferredSlot(c, 'bottom', kTextTabBarHeight),
    elevation: c.number('elevation'),
    scrolledUnderElevation: c.number('scrolledUnderElevation'),
    shadowColor: values.color(c.value('shadowColor')),
    surfaceTintColor: values.color(c.value('surfaceTintColor')),
    forceElevated: c.flag('forceElevated') ?? false,
    backgroundColor: values.color(c.value('backgroundColor')),
    foregroundColor: values.color(c.value('foregroundColor')),
    iconTheme: values.iconTheme(c.value('iconTheme')),
    actionsIconTheme: values.iconTheme(c.value('actionsIconTheme')),
    primary: c.flag('primary') ?? true,
    centerTitle: c.flag('centerTitle'),
    excludeHeaderSemantics: c.flag('excludeHeaderSemantics') ?? false,
    titleSpacing: c.number('titleSpacing'),
    collapsedHeight: c.number('collapsedHeight'),
    expandedHeight: c.number('expandedHeight'),
    floating: c.flag('floating') ?? false,
    pinned: c.flag('pinned') ?? scrollUnder,
    snap: c.flag('snap') ?? false,
    stretch: c.flag('stretch') ?? false,
    stretchTriggerOffset: c.number('stretchTriggerOffset') ?? 100,
    onStretchTrigger: c.hasHandler('stretchTrigger')
        ? () => c.dispatch('stretchTrigger')
        : null,
    shape: values.shape(c.value('shape')),
    toolbarHeight:
        c.number('toolbarHeight') ??
        (scrollUnder ? _scrollUnderToolbarHeight : kToolbarHeight),
    leadingWidth: c.number('leadingWidth'),
    toolbarTextStyle: values.textStyle(c.value('toolbarTextStyle')),
    titleTextStyle: values.textStyle(c.value('titleTextStyle')),
    systemOverlayStyle: values.systemUiOverlayStyle(
      c.value('systemOverlayStyle'),
    ),
    forceMaterialTransparency: c.flag('forceMaterialTransparency') ?? false,
    useDefaultSemanticsOrder: c.flag('useDefaultSemanticsOrder') ?? true,
    clipBehavior: _enum(c, 'clipBehavior', Clip.values),
    actionsPadding: TramaStyle.insets(c.value('actionsPadding')),
  );
}

/// The builder of `bottomAppBar`; `shape` `circularNotchedRectangle` cuts
/// the notch of a docked floating button.
Widget _bottomAppBar(TramaContext c) {
  final values = _values(c);
  return BottomAppBar(
    color: values.color(c.value('color')),
    elevation: c.number('elevation'),
    shape: c.value('shape') == 'circularNotchedRectangle'
        ? const CircularNotchedRectangle()
        : null,
    clipBehavior: _enum(c, 'clipBehavior', Clip.values) ?? Clip.none,
    notchMargin: c.number('notchMargin') ?? 4,
    padding: TramaStyle.insets(c.value('padding')),
    surfaceTintColor: values.color(c.value('surfaceTintColor')),
    shadowColor: values.color(c.value('shadowColor')),
    height: c.number('height'),
    child: c.child,
  );
}

Widget _backButton(TramaContext c) => BackButton(
  color: _color(c, 'color'),
  style: buttonStyleOf(_values(c), c.value('style')),
  onPressed: c.handler('pressed'),
);

Widget _closeButton(TramaContext c) => CloseButton(
  color: _color(c, 'color'),
  style: buttonStyleOf(_values(c), c.value('style')),
  onPressed: c.handler('pressed'),
);

/// The selected index of a bar: the `bind`, or the prop [prop].
int _selected(TramaContext c, String prop) {
  final binding = c.binding;
  return binding == null ? c.integer(prop) ?? 0 : _int(binding.value);
}

/// The callback of a bar that selects an index: writes the `bind` and
/// fires [event]; `null` when there is neither.
ValueChanged<int>? _onSelect(TramaContext c, String event) {
  final binding = c.binding;
  final handler = c.handlerWith(event);
  if (binding == null && handler == null) return null;
  return (index) {
    binding?.set(index);
    handler?.call(index);
  };
}

/// The builder of `bottomNavigationBar`: the `bottomNavigationBarItem`
/// nodes of `items` are read as data.
Widget _bottomNavigationBar(TramaContext c) {
  final values = _values(c);
  final items = [
    for (final item in c.configs('items'))
      BottomNavigationBarItem(
        icon: item.slot('icon') ?? const SizedBox.shrink(),
        label: item.string('label'),
        activeIcon: item.slot('activeIcon'),
        backgroundColor: values.color(item.value('backgroundColor')),
        tooltip: item.string('tooltip'),
        semanticsLabel: item.string('semanticsLabel'),
      ),
  ];
  final selected = _selected(c, 'currentIndex');
  return BottomNavigationBar(
    items: items,
    onTap: _onSelect(c, 'tap'),
    currentIndex: items.isEmpty ? 0 : selected.clamp(0, items.length - 1),
    elevation: c.number('elevation'),
    fixedColor: values.color(c.value('fixedColor')),
    backgroundColor: values.color(c.value('backgroundColor')),
    iconSize: c.number('iconSize') ?? 24,
    selectedItemColor: values.color(c.value('selectedItemColor')),
    unselectedItemColor: values.color(c.value('unselectedItemColor')),
    selectedIconTheme: values.iconTheme(c.value('selectedIconTheme')),
    unselectedIconTheme: values.iconTheme(c.value('unselectedIconTheme')),
    selectedFontSize: c.number('selectedFontSize') ?? 14,
    unselectedFontSize: c.number('unselectedFontSize') ?? 12,
    selectedLabelStyle: values.textStyle(c.value('selectedLabelStyle')),
    unselectedLabelStyle: values.textStyle(c.value('unselectedLabelStyle')),
    showSelectedLabels: c.flag('showSelectedLabels'),
    showUnselectedLabels: c.flag('showUnselectedLabels'),
    enableFeedback: c.flag('enableFeedback'),
    landscapeLayout: _enum(
      c,
      'landscapeLayout',
      BottomNavigationBarLandscapeLayout.values,
    ),
    useLegacyColorScheme: c.flag('useLegacyColorScheme') ?? true,
  );
}

/// A `bottomNavigationBarItem` drawn on its own shows its icon; inside a
/// `bottomNavigationBar` the bar reads it as data.
Widget _bottomNavigationBarItem(TramaContext c) =>
    c.slot('icon') ?? const SizedBox.shrink();

/// The builder of `navigationBar`.
Widget _navigationBar(TramaContext c) {
  final values = _values(c);
  final destinations = c.slotList('destinations');
  final selected = _selected(c, 'selectedIndex');
  return NavigationBar(
    animationDuration: TramaStyle.duration(c.value('animationDuration')),
    selectedIndex: destinations.isEmpty
        ? 0
        : selected.clamp(0, destinations.length - 1),
    destinations: destinations,
    onDestinationSelected: _onSelect(c, 'destinationSelected'),
    backgroundColor: values.color(c.value('backgroundColor')),
    elevation: c.number('elevation'),
    shadowColor: values.color(c.value('shadowColor')),
    surfaceTintColor: values.color(c.value('surfaceTintColor')),
    indicatorColor: values.color(c.value('indicatorColor')),
    indicatorShape: values.shape(c.value('indicatorShape')),
    height: c.number('height'),
    labelBehavior: _enum(
      c,
      'labelBehavior',
      NavigationDestinationLabelBehavior.values,
    ),
    overlayColor: _colorStates(c, 'overlayColor'),
    labelTextStyle: _statesOf(c.value('labelTextStyle'), values.textStyle),
    labelPadding: TramaStyle.insets(c.value('labelPadding')),
    maintainBottomViewPadding: c.flag('maintainBottomViewPadding') ?? false,
  );
}

Widget _navigationDestination(TramaContext c) => NavigationDestination(
  icon: c.slot('icon') ?? const SizedBox.shrink(),
  selectedIcon: c.slot('selectedIcon'),
  label: c.string('label') ?? '',
  tooltip: c.string('tooltip'),
  enabled: c.flag('enabled') ?? true,
);

/// The builder of `navigationDrawer`: its `navigationDrawerDestination`
/// children become the destinations of Flutter (the drawer counts them to
/// find the selected one); the other children are drawn as they are.
Widget _navigationDrawer(TramaContext c) {
  final values = _values(c);
  final widgets = c.children;
  final configs = c.configs('children');
  final children = configs.length == widgets.length
      ? [
          for (var i = 0; i < widgets.length; i++)
            configs[i].type == 'navigationDrawerDestination'
                ? _drawerDestination(configs[i], values)
                : widgets[i],
        ]
      : widgets;
  return NavigationDrawer(
    header: c.slot('header'),
    footer: c.slot('footer'),
    backgroundColor: values.color(c.value('backgroundColor')),
    shadowColor: values.color(c.value('shadowColor')),
    surfaceTintColor: values.color(c.value('surfaceTintColor')),
    elevation: c.number('elevation'),
    indicatorColor: values.color(c.value('indicatorColor')),
    indicatorShape: values.shape(c.value('indicatorShape')),
    onDestinationSelected: _onSelect(c, 'destinationSelected'),
    selectedIndex: _selected(c, 'selectedIndex'),
    tilePadding:
        TramaStyle.insets(c.value('tilePadding')) ??
        const EdgeInsets.symmetric(horizontal: 12),
    children: children,
  );
}

NavigationDrawerDestination _drawerDestination(
  TramaConfig config,
  TramaValues values,
) => NavigationDrawerDestination(
  backgroundColor: values.color(config.value('backgroundColor')),
  icon: config.slot('icon') ?? const SizedBox.shrink(),
  selectedIcon: config.slot('selectedIcon'),
  label: config.slot('label') ?? const SizedBox.shrink(),
  enabled: config.flag('enabled') ?? true,
);

/// A `navigationDrawerDestination` is drawn by its `navigationDrawer`; on
/// its own it draws the same destination, which Flutter only accepts
/// inside a `NavigationDrawer`.
Widget _navigationDrawerDestination(TramaContext c) {
  final values = _values(c);
  return NavigationDrawerDestination(
    backgroundColor: values.color(c.value('backgroundColor')),
    icon: c.slot('icon') ?? const SizedBox.shrink(),
    selectedIcon: c.slot('selectedIcon'),
    label: c.slot('label') ?? const SizedBox.shrink(),
    enabled: c.flag('enabled') ?? true,
  );
}

Widget _drawer(TramaContext c) {
  final values = _values(c);
  return Drawer(
    backgroundColor: values.color(c.value('backgroundColor')),
    elevation: c.number('elevation'),
    shadowColor: values.color(c.value('shadowColor')),
    surfaceTintColor: values.color(c.value('surfaceTintColor')),
    shape: values.shape(c.value('shape')),
    width: c.number('width'),
    semanticLabel: c.string('semanticLabel'),
    clipBehavior: _enum(c, 'clipBehavior', Clip.values),
    child: c.child,
  );
}

Widget _drawerHeader(TramaContext c) {
  final values = _values(c);
  return DrawerHeader(
    decoration: values.decoration(c.value('decoration')),
    margin: c.has('margin')
        ? TramaStyle.insets(c.value('margin'))
        : const EdgeInsets.only(bottom: 8),
    padding:
        TramaStyle.insets(c.value('padding')) ??
        const EdgeInsets.fromLTRB(16, 16, 16, 8),
    duration:
        TramaStyle.duration(c.value('duration')) ??
        const Duration(milliseconds: 250),
    curve: TramaStyle.curve(c.value('curve')) ?? Curves.fastOutSlowIn,
    child: c.child,
  );
}

Widget _tab(TramaContext c) => Tab(
  text: c.string('text'),
  icon: c.slot('icon'),
  iconMargin: TramaStyle.insets(c.value('iconMargin')),
  height: c.number('height'),
  child: c.child,
);

/// The `TabController` a tab node uses, kept so its `animateTo` method
/// reaches it.
final class _TabHolder {
  TabController? controller;

  Object? animateTo(Map<String, Object?> args) {
    final controller = this.controller;
    if (controller == null || controller.length == 0) return null;
    final index = _int(args['value']).clamp(0, controller.length - 1);
    controller.animateTo(
      index,
      duration: TramaStyle.duration(args['duration']),
      curve: TramaStyle.curve(args['curve']) ?? Curves.ease,
    );
    return null;
  }
}

/// The builder of `defaultTabController`; its `animateTo` method selects
/// a tab of the `tabBar` and `tabBarView` below it.
Widget _defaultTabController(TramaContext c) {
  final holder = c.keep('tabs', _TabHolder.new);
  c.expose({'animateTo': holder.animateTo});
  final length = c.integer('length') ?? 0;
  final initial = c.integer('initialIndex') ?? 0;
  final child = c.child ?? const SizedBox.shrink();
  return DefaultTabController(
    length: length,
    initialIndex: length == 0 ? 0 : initial.clamp(0, length - 1),
    animationDuration: TramaStyle.duration(c.value('animationDuration')),
    child: Builder(
      builder: (context) {
        holder.controller = DefaultTabController.maybeOf(context);
        return child;
      },
    ),
  );
}

/// The builder of `tabBar`, with the variant `secondary`. It uses the
/// `defaultTabController` above it, or a controller of its own; with
/// `bind`, the selected tab follows the state and the state the tab the
/// user picks.
Widget _tabBar(TramaContext c) {
  final values = _values(c);
  final holder = c.keep('tabs', _TabHolder.new);
  c.expose({'animateTo': holder.animateTo});
  final binding = c.binding;
  final tabs = c.slotList('tabs');
  final create = c.variant == 'secondary' ? TabBar.secondary : TabBar.new;
  ValueChanged<Object?>? pair(String event) => c.handlerWith(event);
  final hover = pair('hover');
  final focus = pair('focusChange');
  final isScrollable = c.flag('isScrollable') ?? false;
  final padding = TramaStyle.insets(c.value('padding'));
  final indicatorColor = values.color(c.value('indicatorColor'));
  final automaticIndicatorColorAdjustment =
      c.flag('automaticIndicatorColorAdjustment') ?? true;
  final indicatorWeight = c.number('indicatorWeight') ?? 2;
  final indicatorPadding =
      TramaStyle.insets(c.value('indicatorPadding')) ?? EdgeInsets.zero;
  final indicator = values.decoration(c.value('indicator'));
  final indicatorSize = _enum(c, 'indicatorSize', TabBarIndicatorSize.values);
  final dividerColor = values.color(c.value('dividerColor'));
  final dividerHeight = c.number('dividerHeight');
  final labelColor = values.color(c.value('labelColor'));
  final labelStyle = values.textStyle(c.value('labelStyle'));
  final labelPadding = TramaStyle.insets(c.value('labelPadding'));
  final unselectedLabelColor = values.color(c.value('unselectedLabelColor'));
  final unselectedLabelStyle = values.textStyle(
    c.value('unselectedLabelStyle'),
  );
  final dragStartBehavior =
      _enum(c, 'dragStartBehavior', DragStartBehavior.values) ??
      DragStartBehavior.start;
  final overlayColor = _colorStates(c, 'overlayColor');
  final enableFeedback = c.flag('enableFeedback');
  final tap = c.handlerWith('tap');
  final physics = TramaStyle.scrollPhysics(c.value('physics'));
  final splashBorderRadius = switch (TramaStyle.borderRadius(
    c.value('splashBorderRadius'),
  )) {
    final BorderRadius radius => radius,
    _ => null,
  };
  final tabAlignment = _enum(c, 'tabAlignment', TabAlignment.values);
  final textScaler = TramaStyle.textScaler(c.value('textScaler'));
  final indicatorAnimation = _enum(
    c,
    'indicatorAnimation',
    TabIndicatorAnimation.values,
  );
  return _Tabs(
    length: tabs.length,
    index: binding == null ? null : _int(binding.value),
    onIndex: binding == null ? null : binding.set,
    holder: holder,
    builder: (controller) => create(
      tabs: tabs,
      controller: controller,
      isScrollable: isScrollable,
      padding: padding,
      indicatorColor: indicatorColor,
      automaticIndicatorColorAdjustment: automaticIndicatorColorAdjustment,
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
      onTap: tap,
      onHover: hover == null
          ? null
          : (value, index) => hover({'value': value, 'index': index}),
      onFocusChange: focus == null
          ? null
          : (value, index) => focus({'value': value, 'index': index}),
      physics: physics,
      splashBorderRadius: splashBorderRadius,
      tabAlignment: tabAlignment,
      textScaler: textScaler,
      indicatorAnimation: indicatorAnimation,
    ),
  );
}

/// The builder of `tabBarView`: the controller as in `tabBar`.
Widget _tabBarView(TramaContext c) {
  final holder = c.keep('tabs', _TabHolder.new);
  c.expose({'animateTo': holder.animateTo});
  final binding = c.binding;
  final children = c.children;
  final physics = TramaStyle.scrollPhysics(c.value('physics'));
  final dragStartBehavior =
      _enum(c, 'dragStartBehavior', DragStartBehavior.values) ??
      DragStartBehavior.start;
  final viewportFraction = c.number('viewportFraction') ?? 1;
  final clipBehavior = _enum(c, 'clipBehavior', Clip.values) ?? Clip.hardEdge;
  return _Tabs(
    length: children.length,
    index: binding == null ? null : _int(binding.value),
    onIndex: binding == null ? null : binding.set,
    holder: holder,
    builder: (controller) => TabBarView(
      controller: controller,
      physics: physics,
      dragStartBehavior: dragStartBehavior,
      viewportFraction: viewportFraction,
      clipBehavior: clipBehavior,
      children: children,
    ),
  );
}

/// The `TabController` of a `tabBar` or `tabBarView`: the one of the
/// `DefaultTabController` above, or one of its own with [length] tabs. With
/// [index] (the bound value), the controller follows it and reports the
/// tab the user picks to [onIndex].
class _Tabs extends StatefulWidget {
  const _Tabs({
    required this.length,
    required this.index,
    required this.onIndex,
    required this.holder,
    required this.builder,
  });

  final int length;
  final int? index;
  final Object? Function(Object? value)? onIndex;
  final _TabHolder holder;
  final Widget Function(TabController controller) builder;

  @override
  State<_Tabs> createState() => _TabsState();
}

class _TabsState extends State<_Tabs> with TickerProviderStateMixin {
  TabController? _own;
  TabController? _listened;
  int? _reported;

  void _dropOwn() {
    final own = _own;
    if (own == null) return;
    if (identical(own, _listened)) {
      own.removeListener(_changed);
      _listened = null;
    }
    own.dispose();
    _own = null;
  }

  TabController _controller() {
    final inherited = DefaultTabController.maybeOf(context);
    if (inherited != null) {
      _dropOwn();
      return inherited;
    }
    final own = _own;
    if (own != null && own.length == widget.length) return own;
    _dropOwn();
    final length = widget.length;
    return _own = TabController(
      length: length,
      initialIndex: length == 0 ? 0 : (widget.index ?? 0).clamp(0, length - 1),
      vsync: this,
    );
  }

  void _listen(TabController controller) {
    if (identical(controller, _listened)) return;
    _listened?.removeListener(_changed);
    _listened = controller..addListener(_changed);
    _reported = controller.index;
  }

  void _changed() {
    final controller = _listened;
    if (controller == null || controller.index == _reported) return;
    _reported = controller.index;
    widget.onIndex?.call(controller.index);
  }

  void _follow(TabController controller) {
    final index = widget.index;
    if (index == null || controller.length == 0) return;
    final target = index.clamp(0, controller.length - 1);
    if (target == controller.index) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || controller.index == target) return;
      if (identical(controller, _listened)) _reported = target;
      controller.animateTo(target);
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller();
    _listen(controller);
    _follow(controller);
    widget.holder.controller = controller;
    return widget.builder(controller);
  }

  @override
  void dispose() {
    _listened?.removeListener(_changed);
    _listened = null;
    _dropOwn();
    super.dispose();
  }
}
