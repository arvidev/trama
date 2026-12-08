// Group (g) of the component split: bars and navigation. The builders of
// the group live here; their nodes in
// packages/trama/lib/src/nodes/navigation.dart.

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:material_ui/material_ui.dart';
import 'package:trama/widgets.dart' as t;
import 'package:trama_flutter/trama_flutter.dart';

import '../material/material_components.dart'
    show buttonStyleOf, materialValuesOf, preferredHeightOf;
import 'support.dart';

/// The components of this group drawn without Material, with the
/// fallbacks of [tokens].
List<TramaComponent> navigationWidgets(TokenFallbacks tokens) => const [];

/// The components of this group drawn with Material.
List<TramaComponent> navigationMaterial() => const [
  TramaComponent(t.AppBar.fromJson, AppBarBuilder()),
  TramaComponent(t.BackButton.fromJson, BackButtonBuilder()),
  TramaComponent(t.BottomAppBar.fromJson, BottomAppBarBuilder()),
  TramaComponent(t.BottomNavigationBar.fromJson, BottomNavigationBarBuilder()),
  TramaComponent(
    t.BottomNavigationBarItem.fromJson,
    BottomNavigationBarItemBuilder(),
  ),
  TramaComponent(t.CloseButton.fromJson, CloseButtonBuilder()),
  TramaComponent(
    t.DefaultTabController.fromJson,
    DefaultTabControllerBuilder(),
  ),
  TramaComponent(t.Drawer.fromJson, DrawerBuilder()),
  TramaComponent(t.DrawerHeader.fromJson, DrawerHeaderBuilder()),
  TramaComponent(t.NavigationBar.fromJson, NavigationBarBuilder()),
  TramaComponent(
    t.NavigationDestination.fromJson,
    NavigationDestinationBuilder(),
  ),
  TramaComponent(t.NavigationDrawer.fromJson, NavigationDrawerBuilder()),
  TramaComponent(
    t.NavigationDrawerDestination.fromJson,
    NavigationDrawerDestinationBuilder(),
  ),
  TramaComponent(t.Scaffold.fromJson, ScaffoldBuilder()),
  TramaComponent(t.Tab.fromJson, TabBuilder()),
  TramaComponent(t.TabBar.fromJson, TabBarBuilder()),
  TramaComponent(t.TabBarView.fromJson, TabBarViewBuilder()),
];

/// The widget of a `PreferredSize` slot ([child]), sized by what its node
/// asks for (`toolbarHeight` of an `appBar`, the tabs of a `tabBar`), or
/// [fallback].
PreferredSizeWidget? _preferred(
  TramaBuildScope s,
  t.Widget? child,
  double fallback,
) {
  final widget = s.child(child);
  if (widget == null) return null;
  final config = s.config(child);
  return PreferredSize(
    preferredSize: Size.fromHeight(
      config == null ? fallback : preferredHeightOf(config, fallback),
    ),
    child: widget,
  );
}

/// The builder of `appBar`: Flutter's `AppBar`; `bottom` takes the height
/// its node asks for.
final class AppBarBuilder extends TramaBuilder<t.AppBar> {
  /// The builder.
  const AppBarBuilder();

  @override
  Widget build(BuildContext context, t.AppBar node, TramaBuildScope s) {
    final values = materialValuesOf(context);
    return AppBar(
      leading: s.child(node.leading),
      automaticallyImplyLeading: node.automaticallyImplyLeading ?? true,
      title: s.child(node.title),
      actions: nonEmpty(s.children(node.actions ?? const [])),
      automaticallyImplyActions: node.automaticallyImplyActions ?? true,
      flexibleSpace: s.child(node.flexibleSpace),
      bottom: _preferred(s, node.bottom, kTextTabBarHeight),
      elevation: node.elevation,
      scrolledUnderElevation: node.scrolledUnderElevation,
      shadowColor: values.color(s.raw(node.shadowColor)),
      surfaceTintColor: values.color(s.raw(node.surfaceTintColor)),
      shape: values.shape(s.raw(node.shape)),
      backgroundColor: values.color(s.raw(node.backgroundColor)),
      foregroundColor: values.color(s.raw(node.foregroundColor)),
      iconTheme: values.iconTheme(s.raw(node.iconTheme)),
      actionsIconTheme: values.iconTheme(s.raw(node.actionsIconTheme)),
      primary: node.primary ?? true,
      centerTitle: node.centerTitle,
      excludeHeaderSemantics: node.excludeHeaderSemantics ?? false,
      titleSpacing: node.titleSpacing,
      toolbarOpacity: node.toolbarOpacity ?? 1,
      bottomOpacity: node.bottomOpacity ?? 1,
      toolbarHeight: node.toolbarHeight,
      leadingWidth: node.leadingWidth,
      toolbarTextStyle: values.textStyle(s.raw(node.toolbarTextStyle)),
      titleTextStyle: values.textStyle(s.raw(node.titleTextStyle)),
      systemOverlayStyle: values.systemUiOverlayStyle(
        s.raw(node.systemOverlayStyle),
      ),
      forceMaterialTransparency: node.forceMaterialTransparency ?? false,
      useDefaultSemanticsOrder: node.useDefaultSemanticsOrder ?? true,
      clipBehavior: s.enumOf(node.clipBehavior, Clip.values),
      actionsPadding: TramaStyle.insets(s.raw(node.actionsPadding)),
      animateColor: s.watch(node.animateColor) ?? false,
    );
  }
}

/// [value] rounded to an integer; [fallback] when it is not a number.
int _int(Object? value, [int fallback = 0]) =>
    value is num && value.isFinite ? value.round() : fallback;

/// A `WidgetStateProperty` written as one value for every state, or as a
/// map by state (`default`, `pressed`, `hovered`, `focused`, `disabled`,
/// `selected`, `error`), each value read with [read].
WidgetStateProperty<T?>? _statesOf<T>(Object? raw, T? Function(Object?) read) {
  if (raw == null) return null;
  if (!StatesType.isStateMap(raw)) {
    final value = read(raw);
    return value == null ? null : WidgetStatePropertyAll<T?>(value);
  }
  final map = raw as Map;
  final fallback = read(map['default']);
  return WidgetStateProperty.resolveWith((current) {
    for (final (state, name) in const [
      (WidgetState.disabled, 'disabled'),
      (WidgetState.error, 'error'),
      (WidgetState.pressed, 'pressed'),
      (WidgetState.hovered, 'hovered'),
      (WidgetState.focused, 'focused'),
      (WidgetState.selected, 'selected'),
    ]) {
      if (current.contains(state) && map.containsKey(name)) {
        return read(map[name]);
      }
    }
    return fallback;
  });
}

/// The selected index of a bar: the value bound with [bind], or [prop].
int _selected(
  TramaBuildScope s,
  t.Ref<Object?>? bind,
  t.Value<int>? prop,
) {
  final binding = s.binding(bind);
  return binding == null ? s.watch(prop) ?? 0 : _int(binding.value);
}

/// The callback of a bar that selects an index: writes the value bound
/// with [bind] and fires [event]; `null` when there is neither.
ValueChanged<int>? _onSelect(
  TramaBuildScope s,
  t.Ref<Object?>? bind,
  t.Action? event,
) {
  final binding = s.binding(bind);
  final handler = s.handlerWith(event);
  if (binding == null && handler == null) return null;
  return (index) {
    binding?.set(index);
    handler?.call(index);
  };
}

/// The builder of `backButton`: Flutter's `BackButton`.
final class BackButtonBuilder extends TramaBuilder<t.BackButton> {
  /// The builder.
  const BackButtonBuilder();

  @override
  Widget build(BuildContext context, t.BackButton node, TramaBuildScope s) {
    final values = materialValuesOf(context);
    return BackButton(
      color: values.color(s.raw(node.color)),
      style: buttonStyleOf(values, s.raw(node.style)),
      onPressed: s.handler(node.onPressed),
    );
  }
}

/// The builder of `closeButton`: Flutter's `CloseButton`.
final class CloseButtonBuilder extends TramaBuilder<t.CloseButton> {
  /// The builder.
  const CloseButtonBuilder();

  @override
  Widget build(BuildContext context, t.CloseButton node, TramaBuildScope s) {
    final values = materialValuesOf(context);
    return CloseButton(
      color: values.color(s.raw(node.color)),
      style: buttonStyleOf(values, s.raw(node.style)),
      onPressed: s.handler(node.onPressed),
    );
  }
}

/// The builder of `bottomAppBar`: Flutter's `BottomAppBar`; `shape`
/// `circularNotchedRectangle` cuts the notch of a docked floating button.
final class BottomAppBarBuilder extends TramaBuilder<t.BottomAppBar> {
  /// The builder.
  const BottomAppBarBuilder();

  @override
  Widget build(BuildContext context, t.BottomAppBar node, TramaBuildScope s) {
    final values = materialValuesOf(context);
    return BottomAppBar(
      color: values.color(s.raw(node.color)),
      elevation: node.elevation,
      shape: node.shape == 'circularNotchedRectangle'
          ? const CircularNotchedRectangle()
          : null,
      clipBehavior: s.enumOf(node.clipBehavior, Clip.values) ?? Clip.none,
      notchMargin: node.notchMargin ?? 4,
      padding: TramaStyle.insets(s.raw(node.padding)),
      surfaceTintColor: values.color(s.raw(node.surfaceTintColor)),
      shadowColor: values.color(s.raw(node.shadowColor)),
      height: node.height,
      child: s.child(node.child),
    );
  }
}

/// The builder of `bottomNavigationBar`: Flutter's `BottomNavigationBar`,
/// with the `bottomNavigationBarItem` nodes of `items` read as data and
/// the selected index bound with `bind`.
final class BottomNavigationBarBuilder
    extends TramaBuilder<t.BottomNavigationBar> {
  /// The builder.
  const BottomNavigationBarBuilder();

  @override
  Widget build(
    BuildContext context,
    t.BottomNavigationBar node,
    TramaBuildScope s,
  ) {
    final values = materialValuesOf(context);
    final items = [
      for (final item in s.items<t.BottomNavigationBarItem>(
        node.items ?? const [],
      ))
        BottomNavigationBarItem(
          icon: item.scope.child(item.node.icon) ?? const SizedBox.shrink(),
          label: item.scope.text(item.node.label),
          activeIcon: item.scope.child(item.node.activeIcon),
          backgroundColor: values.color(
            item.scope.raw(item.node.backgroundColor),
          ),
          tooltip: item.scope.text(item.node.tooltip),
          semanticsLabel: item.scope.text(item.node.semanticsLabel),
        ),
    ];
    final selected = _selected(s, node.bind, node.currentIndex);
    return BottomNavigationBar(
      items: items,
      onTap: _onSelect(s, node.bind, node.onTap),
      currentIndex: items.isEmpty ? 0 : selected.clamp(0, items.length - 1),
      elevation: node.elevation,
      fixedColor: values.color(s.raw(node.fixedColor)),
      backgroundColor: values.color(s.raw(node.backgroundColor)),
      iconSize: node.iconSize ?? 24,
      selectedItemColor: values.color(s.raw(node.selectedItemColor)),
      unselectedItemColor: values.color(s.raw(node.unselectedItemColor)),
      selectedIconTheme: values.iconTheme(s.raw(node.selectedIconTheme)),
      unselectedIconTheme: values.iconTheme(s.raw(node.unselectedIconTheme)),
      selectedFontSize: node.selectedFontSize ?? 14,
      unselectedFontSize: node.unselectedFontSize ?? 12,
      selectedLabelStyle: values.textStyle(s.raw(node.selectedLabelStyle)),
      unselectedLabelStyle: values.textStyle(s.raw(node.unselectedLabelStyle)),
      showSelectedLabels: node.showSelectedLabels,
      showUnselectedLabels: node.showUnselectedLabels,
      enableFeedback: node.enableFeedback,
      landscapeLayout: s.enumOf(
        node.landscapeLayout,
        BottomNavigationBarLandscapeLayout.values,
      ),
      useLegacyColorScheme: node.useLegacyColorScheme ?? true,
    );
  }
}

/// The builder of `bottomNavigationBarItem` drawn on its own: its icon.
/// Inside a `bottomNavigationBar` the bar reads it as data.
final class BottomNavigationBarItemBuilder
    extends TramaBuilder<t.BottomNavigationBarItem> {
  /// The builder.
  const BottomNavigationBarItemBuilder();

  @override
  Widget build(
    BuildContext context,
    t.BottomNavigationBarItem node,
    TramaBuildScope s,
  ) => s.child(node.icon) ?? const SizedBox.shrink();
}

/// The builder of `navigationBar`: Flutter's `NavigationBar`, with the
/// selected index bound with `bind`.
final class NavigationBarBuilder extends TramaBuilder<t.NavigationBar> {
  /// The builder.
  const NavigationBarBuilder();

  @override
  Widget build(BuildContext context, t.NavigationBar node, TramaBuildScope s) {
    final values = materialValuesOf(context);
    final destinations = s.children(node.destinations ?? const []);
    final selected = _selected(s, node.bind, node.selectedIndex);
    return NavigationBar(
      animationDuration: node.animationDuration,
      selectedIndex: destinations.isEmpty
          ? 0
          : selected.clamp(0, destinations.length - 1),
      destinations: destinations,
      onDestinationSelected: _onSelect(
        s,
        node.bind,
        node.onDestinationSelected,
      ),
      backgroundColor: values.color(s.raw(node.backgroundColor)),
      elevation: node.elevation,
      shadowColor: values.color(s.raw(node.shadowColor)),
      surfaceTintColor: values.color(s.raw(node.surfaceTintColor)),
      indicatorColor: values.color(s.raw(node.indicatorColor)),
      indicatorShape: values.shape(s.raw(node.indicatorShape)),
      height: node.height,
      labelBehavior: s.enumOf(
        node.labelBehavior,
        NavigationDestinationLabelBehavior.values,
      ),
      overlayColor: _statesOf(s.raw(node.overlayColor), values.color),
      labelTextStyle: _statesOf(s.raw(node.labelTextStyle), values.textStyle),
      labelPadding: TramaStyle.insets(s.raw(node.labelPadding)),
      maintainBottomViewPadding: node.maintainBottomViewPadding ?? false,
    );
  }
}

/// The builder of `navigationDestination`: Flutter's
/// `NavigationDestination`.
final class NavigationDestinationBuilder
    extends TramaBuilder<t.NavigationDestination> {
  /// The builder.
  const NavigationDestinationBuilder();

  @override
  Widget build(
    BuildContext context,
    t.NavigationDestination node,
    TramaBuildScope s,
  ) => NavigationDestination(
    icon: s.child(node.icon) ?? const SizedBox.shrink(),
    selectedIcon: s.child(node.selectedIcon),
    label: s.text(node.label) ?? '',
    tooltip: s.text(node.tooltip),
    enabled: s.watch(node.enabled) ?? true,
  );
}

/// The builder of `navigationDrawer`: Flutter's `NavigationDrawer`. Its
/// `navigationDrawerDestination` children become the destinations of
/// Flutter (the drawer counts them to find the selected one); the other
/// children are drawn as they are.
final class NavigationDrawerBuilder extends TramaBuilder<t.NavigationDrawer> {
  /// The builder.
  const NavigationDrawerBuilder();

  @override
  Widget build(
    BuildContext context,
    t.NavigationDrawer node,
    TramaBuildScope s,
  ) {
    final values = materialValuesOf(context);
    final widgets = s.lazyChildren(node.children);
    final destinations = {
      for (final item in s.items<t.NavigationDrawerDestination>(node.children))
        item.key: item,
    };
    final children = [
      for (var i = 0; i < widgets.length; i++)
        if (destinations[widgets.keyAt(i)] case final item?)
          _drawerDestination(item.node, item.scope, values)
        else
          widgets[i],
    ];
    return NavigationDrawer(
      header: s.child(node.header),
      footer: s.child(node.footer),
      backgroundColor: values.color(s.raw(node.backgroundColor)),
      shadowColor: values.color(s.raw(node.shadowColor)),
      surfaceTintColor: values.color(s.raw(node.surfaceTintColor)),
      elevation: node.elevation,
      indicatorColor: values.color(s.raw(node.indicatorColor)),
      indicatorShape: values.shape(s.raw(node.indicatorShape)),
      onDestinationSelected: _onSelect(
        s,
        node.bind,
        node.onDestinationSelected,
      ),
      selectedIndex: _selected(s, node.bind, node.selectedIndex),
      tilePadding:
          TramaStyle.insets(s.raw(node.tilePadding)) ??
          const EdgeInsets.symmetric(horizontal: 12),
      children: children,
    );
  }
}

/// The `NavigationDrawerDestination` of Flutter for [node], read in [s].
NavigationDrawerDestination _drawerDestination(
  t.NavigationDrawerDestination node,
  TramaBuildScope s,
  TramaValues values,
) => NavigationDrawerDestination(
  backgroundColor: values.color(s.raw(node.backgroundColor)),
  icon: s.child(node.icon) ?? const SizedBox.shrink(),
  selectedIcon: s.child(node.selectedIcon),
  label: s.child(node.label) ?? const SizedBox.shrink(),
  enabled: s.watch(node.enabled) ?? true,
);

/// The builder of `navigationDrawerDestination` drawn on its own. Its
/// `navigationDrawer` draws it in place; on its own it draws the same
/// destination, which Flutter only accepts inside a `NavigationDrawer`.
final class NavigationDrawerDestinationBuilder
    extends TramaBuilder<t.NavigationDrawerDestination> {
  /// The builder.
  const NavigationDrawerDestinationBuilder();

  @override
  Widget build(
    BuildContext context,
    t.NavigationDrawerDestination node,
    TramaBuildScope s,
  ) => _drawerDestination(node, s, materialValuesOf(context));
}

/// The builder of `drawer`: Flutter's `Drawer`.
final class DrawerBuilder extends TramaBuilder<t.Drawer> {
  /// The builder.
  const DrawerBuilder();

  @override
  Widget build(BuildContext context, t.Drawer node, TramaBuildScope s) {
    final values = materialValuesOf(context);
    return Drawer(
      backgroundColor: values.color(s.raw(node.backgroundColor)),
      elevation: node.elevation,
      shadowColor: values.color(s.raw(node.shadowColor)),
      surfaceTintColor: values.color(s.raw(node.surfaceTintColor)),
      shape: values.shape(s.raw(node.shape)),
      width: node.width,
      semanticLabel: s.text(node.semanticLabel),
      clipBehavior: s.enumOf(node.clipBehavior, Clip.values),
      child: s.child(node.child),
    );
  }
}

/// The builder of `drawerHeader`: Flutter's `DrawerHeader`, with its
/// defaults when a prop is absent.
final class DrawerHeaderBuilder extends TramaBuilder<t.DrawerHeader> {
  /// The builder.
  const DrawerHeaderBuilder();

  @override
  Widget build(BuildContext context, t.DrawerHeader node, TramaBuildScope s) {
    final values = materialValuesOf(context);
    return DrawerHeader(
      decoration: values.decoration(s.raw(node.decoration)),
      margin: node.margin != null
          ? TramaStyle.insets(s.raw(node.margin))
          : const EdgeInsets.only(bottom: 8),
      padding:
          TramaStyle.insets(s.raw(node.padding)) ??
          const EdgeInsets.fromLTRB(16, 16, 16, 8),
      duration: node.duration ?? const Duration(milliseconds: 250),
      curve: TramaStyle.curve(s.raw(node.curve)) ?? Curves.fastOutSlowIn,
      child: s.child(node.child),
    );
  }
}

/// The location of the floating button named by [name], a static field
/// of Flutter's `FloatingActionButtonLocation`.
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

/// [value] as an `AlignmentDirectional`: a directional alignment as it
/// is, an `Alignment` with the same coordinates.
AlignmentDirectional? _directional(Object? value) =>
    switch (TramaStyle.alignment(value)) {
      final AlignmentDirectional alignment => alignment,
      final Alignment alignment => AlignmentDirectional(
        alignment.x,
        alignment.y,
      ),
      _ => null,
    };

/// The builder of `scaffold`: Flutter's `Scaffold`, with the methods
/// `openDrawer`, `openEndDrawer`, `closeDrawer` and `closeEndDrawer` of
/// its `ScaffoldState`; `appBar` takes the height its node asks for.
final class ScaffoldBuilder extends TramaBuilder<t.Scaffold> {
  /// The builder.
  const ScaffoldBuilder();

  @override
  Widget build(BuildContext context, t.Scaffold node, TramaBuildScope s) {
    final values = materialValuesOf(context);
    final key = s.keep('scaffold', GlobalKey<ScaffoldState>.new);
    void call(void Function(ScaffoldState state) method) {
      final state = key.currentState;
      if (state != null) method(state);
    }

    s.expose({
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
    return Scaffold(
      key: key,
      appBar: _preferred(s, node.appBar, kToolbarHeight),
      body: s.child(node.body),
      floatingActionButton: s.child(node.floatingActionButton),
      floatingActionButtonLocation: _fabLocation(
        node.floatingActionButtonLocation,
      ),
      floatingActionButtonAnimator: switch (node.floatingActionButtonAnimator) {
        'scaling' => FloatingActionButtonAnimator.scaling,
        'noAnimation' => FloatingActionButtonAnimator.noAnimation,
        _ => null,
      },
      persistentFooterButtons: nonEmpty(
        s.children(node.persistentFooterButtons ?? const []),
      ),
      persistentFooterAlignment:
          _directional(s.raw(node.persistentFooterAlignment)) ??
          AlignmentDirectional.centerEnd,
      persistentFooterDecoration: values.decoration(
        s.raw(node.persistentFooterDecoration),
      ),
      drawer: s.child(node.drawer),
      onDrawerChanged: s.handlerWith(node.onDrawerChanged),
      endDrawer: s.child(node.endDrawer),
      onEndDrawerChanged: s.handlerWith(node.onEndDrawerChanged),
      bottomNavigationBar: s.child(node.bottomNavigationBar),
      bottomSheet: s.child(node.bottomSheet),
      backgroundColor: values.color(s.raw(node.backgroundColor)),
      resizeToAvoidBottomInset: node.resizeToAvoidBottomInset,
      primary: node.primary ?? true,
      drawerDragStartBehavior:
          s.enumOf(node.drawerDragStartBehavior, DragStartBehavior.values) ??
          DragStartBehavior.start,
      extendBody: node.extendBody ?? false,
      drawerBarrierDismissible: node.drawerBarrierDismissible ?? true,
      extendBodyBehindAppBar: node.extendBodyBehindAppBar ?? false,
      drawerScrimColor: values.color(s.raw(node.drawerScrimColor)),
      drawerEdgeDragWidth: node.drawerEdgeDragWidth,
      drawerEnableOpenDragGesture: node.drawerEnableOpenDragGesture ?? true,
      endDrawerEnableOpenDragGesture:
          node.endDrawerEnableOpenDragGesture ?? true,
    );
  }
}

/// The builder of `tab`: Flutter's `Tab`.
final class TabBuilder extends TramaBuilder<t.Tab> {
  /// The builder.
  const TabBuilder();

  @override
  Widget build(BuildContext context, t.Tab node, TramaBuildScope s) => Tab(
    text: s.text(node.text),
    icon: s.child(node.icon),
    iconMargin: TramaStyle.insets(s.raw(node.iconMargin)),
    height: node.height,
    child: s.child(node.child),
  );
}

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

/// The `_TabHolder` of the node of [s], with its `animateTo` method
/// exposed.
_TabHolder _tabHolder(TramaBuildScope s) {
  final holder = s.keep('tabs', _TabHolder.new);
  s.expose({'animateTo': holder.animateTo});
  return holder;
}

/// The builder of `defaultTabController`: Flutter's
/// `DefaultTabController`; its `animateTo` method selects a tab of the
/// `tabBar` and `tabBarView` below it.
final class DefaultTabControllerBuilder
    extends TramaBuilder<t.DefaultTabController> {
  /// The builder.
  const DefaultTabControllerBuilder();

  @override
  Widget build(
    BuildContext context,
    t.DefaultTabController node,
    TramaBuildScope s,
  ) {
    final holder = _tabHolder(s);
    final length = node.length;
    final initial = node.initialIndex ?? 0;
    final child = s.child(node.child) ?? const SizedBox.shrink();
    return DefaultTabController(
      length: length,
      initialIndex: length == 0 ? 0 : initial.clamp(0, length - 1),
      animationDuration: node.animationDuration,
      child: Builder(
        builder: (context) {
          holder.controller = DefaultTabController.maybeOf(context);
          return child;
        },
      ),
    );
  }
}

/// The builder of `tabBar`: Flutter's `TabBar`, with the variant
/// `secondary`. It uses the `defaultTabController` above it, or a
/// controller of its own; with `bind`, the selected tab follows the state
/// and the state the tab the user picks.
final class TabBarBuilder extends TramaBuilder<t.TabBar> {
  /// The builder.
  const TabBarBuilder();

  @override
  Widget build(BuildContext context, t.TabBar node, TramaBuildScope s) {
    final values = materialValuesOf(context);
    final holder = _tabHolder(s);
    final binding = s.binding(node.bind);
    final tabs = s.children(node.tabs ?? const []);
    final create = node.variant == 'secondary' ? TabBar.secondary : TabBar.new;
    final hover = s.handlerWith(node.onHover);
    final focus = s.handlerWith(node.onFocusChange);
    final isScrollable = node.isScrollable ?? false;
    final padding = TramaStyle.insets(s.raw(node.padding));
    final indicatorColor = values.color(s.raw(node.indicatorColor));
    final automaticIndicatorColorAdjustment =
        node.automaticIndicatorColorAdjustment ?? true;
    final indicatorWeight = node.indicatorWeight ?? 2;
    final indicatorPadding =
        TramaStyle.insets(s.raw(node.indicatorPadding)) ?? EdgeInsets.zero;
    final indicator = values.decoration(s.raw(node.indicator));
    final indicatorSize = s.enumOf(
      node.indicatorSize,
      TabBarIndicatorSize.values,
    );
    final dividerColor = values.color(s.raw(node.dividerColor));
    final dividerHeight = node.dividerHeight;
    final labelColor = values.color(s.raw(node.labelColor));
    final labelStyle = values.textStyle(s.raw(node.labelStyle));
    final labelPadding = TramaStyle.insets(s.raw(node.labelPadding));
    final unselectedLabelColor = values.color(
      s.raw(node.unselectedLabelColor),
    );
    final unselectedLabelStyle = values.textStyle(
      s.raw(node.unselectedLabelStyle),
    );
    final dragStartBehavior =
        s.enumOf(node.dragStartBehavior, DragStartBehavior.values) ??
        DragStartBehavior.start;
    final overlayColor = _statesOf(s.raw(node.overlayColor), values.color);
    final enableFeedback = node.enableFeedback;
    final tap = s.handlerWith(node.onTap);
    final physics = TramaStyle.scrollPhysics(node.physics);
    final splashBorderRadius = switch (TramaStyle.borderRadius(
      s.raw(node.splashBorderRadius),
    )) {
      final BorderRadius radius => radius,
      _ => null,
    };
    final tabAlignment = s.enumOf(node.tabAlignment, TabAlignment.values);
    final textScaler = TramaStyle.textScaler(node.textScaler);
    final indicatorAnimation = s.enumOf(
      node.indicatorAnimation,
      TabIndicatorAnimation.values,
    );
    return _Tabs(
      length: tabs.length,
      index: binding == null ? null : _int(binding.value),
      onIndex: binding?.set,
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
}

/// The builder of `tabBarView`: Flutter's `TabBarView`, with the
/// controller as in `tabBar`.
final class TabBarViewBuilder extends TramaBuilder<t.TabBarView> {
  /// The builder.
  const TabBarViewBuilder();

  @override
  Widget build(BuildContext context, t.TabBarView node, TramaBuildScope s) {
    final holder = _tabHolder(s);
    final binding = s.binding(node.bind);
    final children = s.children(node.children);
    final physics = TramaStyle.scrollPhysics(node.physics);
    final dragStartBehavior =
        s.enumOf(node.dragStartBehavior, DragStartBehavior.values) ??
        DragStartBehavior.start;
    final viewportFraction = node.viewportFraction ?? 1;
    final clipBehavior =
        s.enumOf(node.clipBehavior, Clip.values) ?? Clip.hardEdge;
    return _Tabs(
      length: children.length,
      index: binding == null ? null : _int(binding.value),
      onIndex: binding?.set,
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
