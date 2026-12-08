// Group (c) of the component split: scrolling and slivers. The builders of
// the group live here; their nodes in
// packages/trama/lib/src/nodes/scrolling.dart.

import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trama/widgets.dart' as t;
import 'package:trama_flutter/trama_flutter.dart';

import '../material/material_components.dart'
    show materialValuesOf, preferredHeightOf;
import 'support.dart';

/// The components of this group drawn without Material, with the
/// fallbacks of [tokens].
List<TramaComponent> scrollingWidgets(TokenFallbacks tokens) => const [
  TramaComponent(t.CustomScrollView.fromJson, CustomScrollViewBuilder()),
  TramaComponent(t.Dismissible.fromJson, DismissibleBuilder()),
  TramaComponent(t.GridView.fromJson, GridViewBuilder()),
  TramaComponent(t.ListView.fromJson, ListViewBuilder()),
  TramaComponent(t.PageView.fromJson, PageViewBuilder()),
  TramaComponent(
    t.SingleChildScrollView.fromJson,
    SingleChildScrollViewBuilder(),
  ),
  TramaComponent(t.SliverList.fromJson, SliverListBuilder()),
  TramaComponent(t.SliverGrid.fromJson, SliverGridBuilder()),
  TramaComponent(t.SliverPadding.fromJson, SliverPaddingBuilder()),
  TramaComponent(t.SliverToBoxAdapter.fromJson, SliverToBoxAdapterBuilder()),
  TramaComponent(
    t.SliverFillRemaining.fromJson,
    SliverFillRemainingBuilder(),
  ),
  TramaComponent(
    t.SliverFixedExtentList.fromJson,
    SliverFixedExtentListBuilder(),
  ),
  TramaComponent(
    t.SliverMainAxisGroup.fromJson,
    SliverMainAxisGroupBuilder(),
  ),
  TramaComponent(t.SliverSafeArea.fromJson, SliverSafeAreaBuilder()),
  TramaComponent(t.SliverVisibility.fromJson, SliverVisibilityBuilder()),
  TramaComponent(t.PinnedHeaderSliver.fromJson, PinnedHeaderSliverBuilder()),
];

/// The components of this group drawn with Material.
List<TramaComponent> scrollingMaterial() => const [
  TramaComponent(t.SliverAppBar.fromJson, SliverAppBarBuilder()),
  TramaComponent(t.RefreshIndicator.fromJson, RefreshIndicatorBuilder()),
];

/// The `ScrollController` of a scrollable node, kept while it is on
/// screen, with the methods `animateTo` and `jumpTo` exposed; `null` for a
/// [primary] one, which uses the `PrimaryScrollController` and exposes no
/// method.
ScrollController? _scrollController(TramaBuildScope s, bool? primary) {
  if (primary ?? false) return null;
  final controller = s.keep(
    'scrollController',
    ScrollController.new,
    dispose: (controller) => controller.dispose(),
  );
  s.expose({
    'animateTo': (args) async {
      if (!controller.hasClients) return null;
      await controller.animateTo(
        doubleOf(args['offset']) ?? 0,
        duration: TramaStyle.duration(args['duration']) ?? Duration.zero,
        curve: TramaStyle.curve(args['curve']) ?? Curves.linear,
      );
      return null;
    },
    'jumpTo': (args) {
      if (controller.hasClients) {
        controller.jumpTo(doubleOf(args['value']) ?? 0);
      }
      return null;
    },
  });
  return controller;
}

/// The `scrollDirection` of a node, or [fallback].
Axis _axis(TramaBuildScope s, t.Axis? value, Axis fallback) =>
    s.enumOfValue(value, Axis.values) ?? fallback;

/// The `dragStartBehavior` of a node; `start` when absent.
DragStartBehavior _dragStart(
  TramaBuildScope s,
  t.DragStartBehavior? value,
) => s.enumOf(value, DragStartBehavior.values) ?? DragStartBehavior.start;

/// The `clipBehavior` of a scrollable; `hardEdge` when absent.
Clip _clip(TramaBuildScope s, t.Clip? value) =>
    s.enumOf(value, Clip.values) ?? Clip.hardEdge;

/// The `hitTestBehavior` of a scrollable; `opaque` when absent.
HitTestBehavior _hitTest(
  TramaBuildScope s,
  t.HitTestBehavior? value,
) => s.enumOf(value, HitTestBehavior.values) ?? HitTestBehavior.opaque;

/// The grid of `gridView` and `sliverGrid`: the props of the variants
/// `count` and `extent`, or the [gridDelegate] map.
SliverGridDelegate _gridDelegate(
  String? variant, {
  Object? gridDelegate,
  int? crossAxisCount,
  double? maxCrossAxisExtent,
  double? mainAxisSpacing,
  double? crossAxisSpacing,
  double? childAspectRatio,
  double? mainAxisExtent,
}) => switch (variant) {
  'count' => SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: crossAxisCount ?? 1,
    mainAxisSpacing: mainAxisSpacing ?? 0,
    crossAxisSpacing: crossAxisSpacing ?? 0,
    childAspectRatio: childAspectRatio ?? 1,
    mainAxisExtent: mainAxisExtent,
  ),
  'extent' => SliverGridDelegateWithMaxCrossAxisExtent(
    maxCrossAxisExtent: maxCrossAxisExtent ?? 100,
    mainAxisSpacing: mainAxisSpacing ?? 0,
    crossAxisSpacing: crossAxisSpacing ?? 0,
    childAspectRatio: childAspectRatio ?? 1,
    mainAxisExtent: mainAxisExtent,
  ),
  _ =>
    TramaStyle.gridDelegate(gridDelegate) ??
        const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 1),
};

/// The builder of `customScrollView`; `center` names the `id` of the
/// sliver that sits at the scroll offset zero.
///
/// Bound to a `feed`, its slivers follow the status of the feed: what the
/// feed shows by status (the slots `loading`, `error`, `empty`, `end`,
/// `loadingMore` and `moreError`, plain widgets, or the placeholder of the
/// registry) goes in a `SliverList` after the slivers. The slivers are all
/// built at once, so the end is near when the end of the scroll comes into
/// the cache extent of the viewport: then `endReached` fires and the next
/// page of the feed loads (also without a feed, for `endReached` alone).
final class CustomScrollViewBuilder extends TramaBuilder<t.CustomScrollView> {
  /// The builder.
  const CustomScrollViewBuilder();

  @override
  Widget build(
    BuildContext context,
    t.CustomScrollView node,
    TramaBuildScope s,
  ) {
    final center = node.center;
    final primary = node.primary;
    final children = s.lazyChildren(node.slivers);
    final count = children.itemCount;
    final status = children.length - count;
    final watched = node.feedName != null || s.hasHandler(node.onEndReached);
    return CustomScrollView(
      scrollDirection: _axis(s, node.scrollDirection, Axis.vertical),
      reverse: node.reverse ?? false,
      controller: _scrollController(s, primary),
      primary: primary,
      physics: TramaStyle.scrollPhysics(node.physics),
      shrinkWrap: node.shrinkWrap ?? false,
      center: center == null ? null : ValueKey<String>(center),
      anchor: node.anchor ?? 0,
      scrollCacheExtent: TramaStyle.scrollCacheExtent(
        s.raw(node.scrollCacheExtent),
      ),
      paintOrder:
          s.enumOf(node.paintOrder, SliverPaintOrder.values) ??
          SliverPaintOrder.firstIsTop,
      dragStartBehavior: _dragStart(s, node.dragStartBehavior),
      keyboardDismissBehavior: s.enumOf(
        node.keyboardDismissBehavior,
        ScrollViewKeyboardDismissBehavior.values,
      ),
      clipBehavior: _clip(s, node.clipBehavior),
      hitTestBehavior: _hitTest(s, node.hitTestBehavior),
      slivers: [
        for (var i = 0; i < count; i++) children.widgetAt(i),
        if (status > 0)
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) => children.widgetAt(count + index),
              childCount: status,
            ),
          ),
        // A new sentinel each time the children change, so a page that
        // arrives with the end still near asks for the next one.
        if (watched)
          _EndSentinel(
            children.reachEnd,
            key: ValueKey<(int, int)>((count, children.length)),
          ),
      ],
    );
  }
}

/// An empty sliver at the end of a `customScrollView` that tells the end
/// of the scroll came near when it enters the cache extent of the
/// viewport, once each time it does.
class _EndSentinel extends StatefulWidget {
  const _EndSentinel(this.reached, {super.key});

  final VoidCallback reached;

  @override
  State<_EndSentinel> createState() => _EndSentinelState();
}

class _EndSentinelState extends State<_EndSentinel> {
  bool _near = false;

  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
    builder: (context, constraints) {
      final near = constraints.remainingCacheExtent > 0;
      if (near && !_near) widget.reached();
      _near = near;
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    },
  );
}

/// The builder of `dismissible`: `confirmDismiss` waits for the `return`
/// of its steps (`event` is the direction); `dismissed` gets the direction
/// and must remove the item from the state, as Flutter demands.
final class DismissibleBuilder extends TramaBuilder<t.Dismissible> {
  /// The builder.
  const DismissibleBuilder();

  @override
  Widget build(BuildContext context, t.Dismissible node, TramaBuildScope s) {
    final thresholds = <DismissDirection, double>{
      for (final MapEntry(:key, :value)
          in (node.dismissThresholds ?? const {}).entries)
        if (s.enumOf(key, DismissDirection.values) case final direction?)
          direction: value,
    };
    final confirm = node.confirmDismiss;
    final update = node.onUpdate;
    final dismissed = node.onDismissed;
    return Dismissible(
      key: ValueKey<String>(s.id),
      background: s.child(node.background),
      secondaryBackground: s.child(node.secondaryBackground),
      confirmDismiss: s.hasHandler(confirm)
          ? (direction) async =>
                await s.dispatchForResult(confirm, direction.name) == true
          : null,
      onResize: s.handler(node.onResize),
      onUpdate: s.hasHandler(update)
          ? (details) => unawaited(
              s.dispatch(update, {
                'direction': details.direction.name,
                'reached': details.reached,
                'previousReached': details.previousReached,
                'progress': details.progress,
              }),
            )
          : null,
      onDismissed: s.hasHandler(dismissed)
          ? (direction) => unawaited(s.dispatch(dismissed, direction.name))
          : null,
      direction:
          s.enumOf(node.direction, DismissDirection.values) ??
          DismissDirection.horizontal,
      resizeDuration: node.resizeDuration ?? const Duration(milliseconds: 300),
      dismissThresholds: thresholds,
      movementDuration:
          node.movementDuration ?? const Duration(milliseconds: 200),
      crossAxisEndOffset: node.crossAxisEndOffset ?? 0,
      dragStartBehavior: _dragStart(s, node.dragStartBehavior),
      behavior: _hitTest(s, node.behavior),
      child: s.child(node.child) ?? const SizedBox.shrink(),
    );
  }
}

/// The builder of `gridView`: lazy, with the variants `count` and `extent`
/// (the grids of `GridView.count` and `GridView.extent`, built only when
/// on screen).
final class GridViewBuilder extends TramaBuilder<t.GridView> {
  /// The builder.
  const GridViewBuilder();

  @override
  Widget build(BuildContext context, t.GridView node, TramaBuildScope s) {
    final primary = node.primary;
    final items = s.lazyChildren(node.children);
    return GridView.builder(
      scrollDirection: _axis(s, node.scrollDirection, Axis.vertical),
      reverse: node.reverse ?? false,
      controller: _scrollController(s, primary),
      primary: primary,
      physics: TramaStyle.scrollPhysics(node.physics),
      shrinkWrap: node.shrinkWrap ?? false,
      padding: TramaStyle.insets(s.raw(node.padding)),
      gridDelegate: _gridDelegate(
        node.variant,
        gridDelegate: s.raw(node.gridDelegate),
        crossAxisCount: node.crossAxisCount,
        maxCrossAxisExtent: node.maxCrossAxisExtent,
        mainAxisSpacing: node.mainAxisSpacing,
        crossAxisSpacing: node.crossAxisSpacing,
        childAspectRatio: node.childAspectRatio,
        mainAxisExtent: node.mainAxisExtent,
      ),
      itemBuilder: (context, index) => items[index],
      findChildIndexCallback: items.indexOf,
      itemCount: items.length,
      addAutomaticKeepAlives: node.addAutomaticKeepAlives ?? true,
      addRepaintBoundaries: node.addRepaintBoundaries ?? true,
      addSemanticIndexes: node.addSemanticIndexes ?? true,
      scrollCacheExtent: TramaStyle.scrollCacheExtent(
        s.raw(node.scrollCacheExtent),
      ),
      dragStartBehavior: _dragStart(s, node.dragStartBehavior),
      keyboardDismissBehavior: s.enumOf(
        node.keyboardDismissBehavior,
        ScrollViewKeyboardDismissBehavior.values,
      ),
      clipBehavior: _clip(s, node.clipBehavior),
      hitTestBehavior: _hitTest(s, node.hitTestBehavior),
    );
  }
}

/// The builder of `listView`: lazy, with the `separator` template (local
/// `index`) between the items (`ListView.separated`) or else
/// `ListView.builder` with `itemExtent` and the `prototypeItem` slot.
final class ListViewBuilder extends TramaBuilder<t.ListView> {
  /// The builder.
  const ListViewBuilder();

  @override
  Widget build(BuildContext context, t.ListView node, TramaBuildScope s) {
    final items = s.lazyChildren(node.children);
    final separator = s.template(node.separatorBuilder);
    final axis = _axis(s, node.scrollDirection, Axis.vertical);
    final extent = node.itemExtent;
    final reverse = node.reverse ?? false;
    final primary = node.primary;
    final controller = _scrollController(s, primary);
    final physics = TramaStyle.scrollPhysics(node.physics);
    final shrinkWrap = node.shrinkWrap ?? false;
    final padding = TramaStyle.insets(s.raw(node.padding));
    final keepAlives = node.addAutomaticKeepAlives ?? true;
    final repaintBoundaries = node.addRepaintBoundaries ?? true;
    final semanticIndexes = node.addSemanticIndexes ?? true;
    final cacheExtent = TramaStyle.scrollCacheExtent(
      s.raw(node.scrollCacheExtent),
    );
    final dragStart = _dragStart(s, node.dragStartBehavior);
    final keyboard = s.enumOf(
      node.keyboardDismissBehavior,
      ScrollViewKeyboardDismissBehavior.values,
    );
    final clip = _clip(s, node.clipBehavior);
    final hitTest = _hitTest(s, node.hitTestBehavior);
    if (separator == null) {
      return ListView.builder(
        scrollDirection: axis,
        reverse: reverse,
        controller: controller,
        primary: primary,
        physics: physics,
        shrinkWrap: shrinkWrap,
        padding: padding,
        itemExtent: extent,
        prototypeItem: extent == null ? s.child(node.prototypeItem) : null,
        itemBuilder: (context, index) => items[index],
        findChildIndexCallback: items.indexOf,
        itemCount: items.length,
        addAutomaticKeepAlives: keepAlives,
        addRepaintBoundaries: repaintBoundaries,
        addSemanticIndexes: semanticIndexes,
        scrollCacheExtent: cacheExtent,
        dragStartBehavior: dragStart,
        keyboardDismissBehavior: keyboard,
        clipBehavior: clip,
        hitTestBehavior: hitTest,
      );
    }
    return ListView.separated(
      scrollDirection: axis,
      reverse: reverse,
      controller: controller,
      primary: primary,
      physics: physics,
      shrinkWrap: shrinkWrap,
      padding: padding,
      itemBuilder: (context, index) => extent == null
          ? items[index]
          : SizedBox(
              height: axis == Axis.vertical ? extent : null,
              width: axis == Axis.horizontal ? extent : null,
              child: items[index],
            ),
      findItemIndexCallback: items.indexOf,
      separatorBuilder: (context, index) => separator.build({'index': index}),
      itemCount: items.length,
      addAutomaticKeepAlives: keepAlives,
      addRepaintBoundaries: repaintBoundaries,
      addSemanticIndexes: semanticIndexes,
      scrollCacheExtent: cacheExtent,
      dragStartBehavior: dragStart,
      keyboardDismissBehavior: keyboard,
      clipBehavior: clip,
      hitTestBehavior: hitTest,
    );
  }
}

/// The `PageController` of a `pageView` and the last page it reported.
final class _Pager {
  _Pager(int page) : controller = PageController(initialPage: page);

  final PageController controller;
  int? reported;
}

/// The builder of `pageView`: lazy, bound to the page index with `bind`
/// (a write to the state jumps to that page), with `pageChanged` and the
/// methods `animateToPage`, `jumpToPage`, `nextPage` and `previousPage`.
final class PageViewBuilder extends TramaBuilder<t.PageView> {
  /// The builder.
  const PageViewBuilder();

  @override
  Widget build(BuildContext context, t.PageView node, TramaBuildScope s) {
    final binding = s.binding(node.bind);
    final bound = binding?.value;
    final page = bound is num ? bound.round() : null;
    final pager = s.keep(
      'pager',
      () => _Pager(page ?? 0)..reported = page,
      dispose: (pager) => pager.controller.dispose(),
    );
    final controller = pager.controller;
    if (page != null && page != pager.reported) {
      pager.reported = page;
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (controller.hasClients && controller.page?.round() != page) {
          controller.jumpToPage(page);
        }
      });
    }
    int? pageOf(Object? value) => value is num ? value.round() : null;
    s.expose({
      'animateToPage': (args) async {
        if (!controller.hasClients) return null;
        await controller.animateToPage(
          pageOf(args['page']) ?? 0,
          duration: TramaStyle.duration(args['duration']) ?? Duration.zero,
          curve: TramaStyle.curve(args['curve']) ?? Curves.linear,
        );
        return null;
      },
      'jumpToPage': (args) {
        if (controller.hasClients) {
          controller.jumpToPage(pageOf(args['page']) ?? 0);
        }
        return null;
      },
      'nextPage': (args) async {
        if (!controller.hasClients) return null;
        await controller.nextPage(
          duration: TramaStyle.duration(args['duration']) ?? Duration.zero,
          curve: TramaStyle.curve(args['curve']) ?? Curves.linear,
        );
        return null;
      },
      'previousPage': (args) async {
        if (!controller.hasClients) return null;
        await controller.previousPage(
          duration: TramaStyle.duration(args['duration']) ?? Duration.zero,
          curve: TramaStyle.curve(args['curve']) ?? Curves.linear,
        );
        return null;
      },
    });
    final items = s.lazyChildren(node.children);
    final changed = s.handlerWith(node.onPageChanged);
    return PageView.builder(
      scrollDirection: _axis(s, node.scrollDirection, Axis.horizontal),
      reverse: node.reverse ?? false,
      controller: controller,
      physics: TramaStyle.scrollPhysics(node.physics),
      pageSnapping: node.pageSnapping ?? true,
      onPageChanged: (index) {
        pager.reported = index;
        binding?.set(index);
        changed?.call(index);
      },
      itemBuilder: (context, index) => items[index],
      findChildIndexCallback: items.indexOf,
      itemCount: items.length,
      dragStartBehavior: _dragStart(s, node.dragStartBehavior),
      allowImplicitScrolling: node.allowImplicitScrolling ?? false,
      scrollCacheExtent: TramaStyle.scrollCacheExtent(
        s.raw(node.scrollCacheExtent),
      ),
      clipBehavior: _clip(s, node.clipBehavior),
      hitTestBehavior: _hitTest(s, node.hitTestBehavior),
      padEnds: node.padEnds ?? true,
    );
  }
}

/// The builder of `singleChildScrollView`.
final class SingleChildScrollViewBuilder
    extends TramaBuilder<t.SingleChildScrollView> {
  /// The builder.
  const SingleChildScrollViewBuilder();

  @override
  Widget build(
    BuildContext context,
    t.SingleChildScrollView node,
    TramaBuildScope s,
  ) {
    final primary = node.primary;
    return SingleChildScrollView(
      scrollDirection: _axis(s, node.scrollDirection, Axis.vertical),
      reverse: node.reverse ?? false,
      padding: TramaStyle.insets(s.raw(node.padding)),
      primary: primary,
      physics: TramaStyle.scrollPhysics(node.physics),
      controller: _scrollController(s, primary),
      dragStartBehavior: _dragStart(s, node.dragStartBehavior),
      clipBehavior: _clip(s, node.clipBehavior),
      hitTestBehavior: _hitTest(s, node.hitTestBehavior),
      keyboardDismissBehavior: s.enumOf(
        node.keyboardDismissBehavior,
        ScrollViewKeyboardDismissBehavior.values,
      ),
      child: s.child(node.child),
    );
  }
}

/// The builder of `sliverList`: a `SliverList` that builds each item when
/// it shows up (`SliverList.separated` with `separatorBuilder`), following
/// the `feed` of the node and firing `endReached` near the end.
final class SliverListBuilder extends TramaBuilder<t.SliverList> {
  /// The builder.
  const SliverListBuilder();

  @override
  Widget build(BuildContext context, t.SliverList node, TramaBuildScope s) {
    final items = s.lazyChildren(node.children);
    final separator = s.template(node.separatorBuilder);
    final keepAlives = node.addAutomaticKeepAlives ?? true;
    final repaintBoundaries = node.addRepaintBoundaries ?? true;
    final semanticIndexes = node.addSemanticIndexes ?? true;
    if (separator != null) {
      return SliverList.separated(
        itemBuilder: (context, index) => items[index],
        findItemIndexCallback: items.indexOf,
        separatorBuilder: (context, index) => separator.build({'index': index}),
        itemCount: items.length,
        addAutomaticKeepAlives: keepAlives,
        addRepaintBoundaries: repaintBoundaries,
        addSemanticIndexes: semanticIndexes,
      );
    }
    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) => items[index],
        findChildIndexCallback: items.indexOf,
        childCount: items.length,
        addAutomaticKeepAlives: keepAlives,
        addRepaintBoundaries: repaintBoundaries,
        addSemanticIndexes: semanticIndexes,
      ),
    );
  }
}

/// The builder of `sliverGrid`: lazy, with the variants `count`, `extent`
/// and `list`.
final class SliverGridBuilder extends TramaBuilder<t.SliverGrid> {
  /// The builder.
  const SliverGridBuilder();

  @override
  Widget build(BuildContext context, t.SliverGrid node, TramaBuildScope s) {
    final items = s.lazyChildren(node.children);
    return SliverGrid(
      delegate: SliverChildBuilderDelegate(
        (context, index) => items[index],
        findChildIndexCallback: items.indexOf,
        childCount: items.length,
        addAutomaticKeepAlives: node.addAutomaticKeepAlives ?? true,
        addRepaintBoundaries: node.addRepaintBoundaries ?? true,
        addSemanticIndexes: node.addSemanticIndexes ?? true,
        semanticIndexOffset: node.semanticIndexOffset ?? 0,
      ),
      gridDelegate: _gridDelegate(
        node.variant,
        gridDelegate: s.raw(node.gridDelegate),
        crossAxisCount: node.crossAxisCount,
        maxCrossAxisExtent: node.maxCrossAxisExtent,
        mainAxisSpacing: node.mainAxisSpacing,
        crossAxisSpacing: node.crossAxisSpacing,
        childAspectRatio: node.childAspectRatio,
      ),
    );
  }
}

/// The builder of `sliverPadding`.
final class SliverPaddingBuilder extends TramaBuilder<t.SliverPadding> {
  /// The builder.
  const SliverPaddingBuilder();

  @override
  Widget build(BuildContext context, t.SliverPadding node, TramaBuildScope s) =>
      SliverPadding(
        padding: TramaStyle.insets(s.raw(node.padding)) ?? EdgeInsets.zero,
        sliver: s.child(node.sliver),
      );
}

/// The builder of `sliverToBoxAdapter`.
final class SliverToBoxAdapterBuilder
    extends TramaBuilder<t.SliverToBoxAdapter> {
  /// The builder.
  const SliverToBoxAdapterBuilder();

  @override
  Widget build(
    BuildContext context,
    t.SliverToBoxAdapter node,
    TramaBuildScope s,
  ) => SliverToBoxAdapter(child: s.child(node.child));
}

/// The builder of `sliverFillRemaining`.
final class SliverFillRemainingBuilder
    extends TramaBuilder<t.SliverFillRemaining> {
  /// The builder.
  const SliverFillRemainingBuilder();

  @override
  Widget build(
    BuildContext context,
    t.SliverFillRemaining node,
    TramaBuildScope s,
  ) => SliverFillRemaining(
    hasScrollBody: node.hasScrollBody ?? true,
    fillOverscroll: node.fillOverscroll ?? false,
    child: s.child(node.child),
  );
}

/// The builder of `sliverFixedExtentList`: a `SliverFixedExtentList` that
/// builds each item when it shows up, following the `feed` of the node and
/// firing `endReached` near the end.
final class SliverFixedExtentListBuilder
    extends TramaBuilder<t.SliverFixedExtentList> {
  /// The builder.
  const SliverFixedExtentListBuilder();

  @override
  Widget build(
    BuildContext context,
    t.SliverFixedExtentList node,
    TramaBuildScope s,
  ) {
    final items = s.lazyChildren(node.children);
    return SliverFixedExtentList(
      itemExtent: node.itemExtent,
      delegate: SliverChildBuilderDelegate(
        (context, index) => items[index],
        findChildIndexCallback: items.indexOf,
        childCount: items.length,
        addAutomaticKeepAlives: node.addAutomaticKeepAlives ?? true,
        addRepaintBoundaries: node.addRepaintBoundaries ?? true,
        addSemanticIndexes: node.addSemanticIndexes ?? true,
      ),
    );
  }
}

/// The builder of `sliverMainAxisGroup`.
final class SliverMainAxisGroupBuilder
    extends TramaBuilder<t.SliverMainAxisGroup> {
  /// The builder.
  const SliverMainAxisGroupBuilder();

  @override
  Widget build(
    BuildContext context,
    t.SliverMainAxisGroup node,
    TramaBuildScope s,
  ) => SliverMainAxisGroup(slivers: s.children(node.slivers));
}

/// The builder of `sliverSafeArea`.
final class SliverSafeAreaBuilder extends TramaBuilder<t.SliverSafeArea> {
  /// The builder.
  const SliverSafeAreaBuilder();

  @override
  Widget build(
    BuildContext context,
    t.SliverSafeArea node,
    TramaBuildScope s,
  ) => SliverSafeArea(
    left: node.left ?? true,
    top: node.top ?? true,
    right: node.right ?? true,
    bottom: node.bottom ?? true,
    minimum: TramaStyle.insets(s.raw(node.minimum)) ?? EdgeInsets.zero,
    sliver: s.child(node.sliver) ?? const SliverToBoxAdapter(),
  );
}

/// The builder of `sliverVisibility`, with the variant `maintain`.
final class SliverVisibilityBuilder extends TramaBuilder<t.SliverVisibility> {
  /// The builder.
  const SliverVisibilityBuilder();

  @override
  Widget build(
    BuildContext context,
    t.SliverVisibility node,
    TramaBuildScope s,
  ) {
    final sliver = s.child(node.sliver) ?? const SliverToBoxAdapter();
    final replacement =
        s.child(node.replacementSliver) ?? const SliverToBoxAdapter();
    final visible = s.watch(node.visible) ?? true;
    if (node.variant == 'maintain') {
      return SliverVisibility.maintain(
        sliver: sliver,
        replacementSliver: replacement,
        visible: visible,
      );
    }
    return SliverVisibility(
      sliver: sliver,
      replacementSliver: replacement,
      visible: visible,
      maintainState: node.maintainState ?? false,
      maintainAnimation: node.maintainAnimation ?? false,
      maintainSize: node.maintainSize ?? false,
      maintainSemantics: node.maintainSemantics ?? false,
      maintainInteractivity: node.maintainInteractivity ?? false,
    );
  }
}

/// The builder of `pinnedHeaderSliver`.
final class PinnedHeaderSliverBuilder
    extends TramaBuilder<t.PinnedHeaderSliver> {
  /// The builder.
  const PinnedHeaderSliverBuilder();

  @override
  Widget build(
    BuildContext context,
    t.PinnedHeaderSliver node,
    TramaBuildScope s,
  ) => PinnedHeaderSliver(child: s.child(node.child));
}

// The toolbar height of `SliverAppBar.medium` and `SliverAppBar.large`.
const double _scrollUnderToolbarHeight = 64;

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

/// The builder of `sliverAppBar`, with the variants `medium` and `large`
/// (pinned by default, with the collapsing title of Material 3).
/// `stretchTrigger` holds the stretch until its steps end.
final class SliverAppBarBuilder extends TramaBuilder<t.SliverAppBar> {
  /// The builder.
  const SliverAppBarBuilder();

  @override
  Widget build(BuildContext context, t.SliverAppBar node, TramaBuildScope s) {
    final values = materialValuesOf(context);
    final scrollUnder = node.variant == 'medium' || node.variant == 'large';
    final create = switch (node.variant) {
      'medium' => SliverAppBar.medium,
      'large' => SliverAppBar.large,
      _ => SliverAppBar.new,
    };
    final stretchTrigger = node.onStretchTrigger;
    return create(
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
      forceElevated: node.forceElevated ?? false,
      backgroundColor: values.color(s.raw(node.backgroundColor)),
      foregroundColor: values.color(s.raw(node.foregroundColor)),
      iconTheme: values.iconTheme(s.raw(node.iconTheme)),
      actionsIconTheme: values.iconTheme(s.raw(node.actionsIconTheme)),
      primary: node.primary ?? true,
      centerTitle: node.centerTitle,
      excludeHeaderSemantics: node.excludeHeaderSemantics ?? false,
      titleSpacing: node.titleSpacing,
      collapsedHeight: node.collapsedHeight,
      expandedHeight: node.expandedHeight,
      floating: node.floating ?? false,
      pinned: node.pinned ?? scrollUnder,
      snap: node.snap ?? false,
      stretch: node.stretch ?? false,
      stretchTriggerOffset: node.stretchTriggerOffset ?? 100,
      onStretchTrigger: s.hasHandler(stretchTrigger)
          ? () => s.dispatch(stretchTrigger)
          : null,
      shape: values.shape(s.raw(node.shape)),
      toolbarHeight:
          node.toolbarHeight ??
          (scrollUnder ? _scrollUnderToolbarHeight : kToolbarHeight),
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
    );
  }
}

/// The builder of `refreshIndicator`, with the variants `noSpinner` and
/// `adaptive` (`RefreshIndicator.adaptive`: the Cupertino spinner on iOS
/// and macOS): the spinner stays until the steps of `refresh` end, as the
/// `Future` of `onRefresh` in Flutter; its method `show` pulls it by code.
final class RefreshIndicatorBuilder extends TramaBuilder<t.RefreshIndicator> {
  /// The builder.
  const RefreshIndicatorBuilder();

  @override
  Widget build(
    BuildContext context,
    t.RefreshIndicator node,
    TramaBuildScope s,
  ) {
    final key = s.keep('refresh', GlobalKey<RefreshIndicatorState>.new);
    s.expose({
      'show': (args) async {
        await key.currentState?.show(atTop: args['atTop'] != false);
        return null;
      },
    });
    final onRefresh = node.onRefresh;
    Future<void> refresh() => s.dispatch(onRefresh);
    final triggerMode =
        s.enumOf(node.triggerMode, RefreshIndicatorTriggerMode.values) ??
        RefreshIndicatorTriggerMode.onEdge;
    final elevation = node.elevation ?? 2;
    final semanticsLabel = s.text(node.semanticsLabel);
    final semanticsValue = s.text(node.semanticsValue);
    final child = s.child(node.child) ?? const SizedBox.shrink();
    if (node.variant == 'noSpinner') {
      final status = s.handlerWith(node.onStatusChange);
      return RefreshIndicator.noSpinner(
        key: key,
        onRefresh: refresh,
        onStatusChange: status == null ? null : (value) => status(value?.name),
        semanticsLabel: semanticsLabel,
        semanticsValue: semanticsValue,
        triggerMode: triggerMode,
        elevation: elevation,
        child: child,
      );
    }
    final values = materialValuesOf(context);
    final create = node.variant == 'adaptive'
        ? RefreshIndicator.adaptive
        : RefreshIndicator.new;
    return create(
      key: key,
      displacement: node.displacement ?? 40,
      edgeOffset: node.edgeOffset ?? 0,
      onRefresh: refresh,
      color: values.color(s.raw(node.color)),
      backgroundColor: values.color(s.raw(node.backgroundColor)),
      semanticsLabel: semanticsLabel,
      semanticsValue: semanticsValue,
      strokeWidth:
          node.strokeWidth ?? RefreshProgressIndicator.defaultStrokeWidth,
      triggerMode: triggerMode,
      elevation: elevation,
      child: child,
    );
  }
}
