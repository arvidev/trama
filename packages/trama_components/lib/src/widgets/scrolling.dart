part of 'widget_components.dart';

ScrollViewKeyboardDismissBehavior? _keyboardDismiss(TramaContext c) => _enum(
  c,
  'keyboardDismissBehavior',
  ScrollViewKeyboardDismissBehavior.values,
);

/// The controller of a scrollable that is not `primary` (a primary one
/// uses the `PrimaryScrollController` and exposes no method).
ScrollController? _controller(TramaContext c) =>
    c.flag('primary') == true ? null : scrollControllerOf(c);

/// The builder of `customScrollView`; `center` names the `id` of the sliver
/// that sits at the scroll offset zero.
///
/// Bound to a `feed`, its slivers follow the status of the feed: what the
/// feed shows by status (the slots `loading`, `error`, `empty`, `end`,
/// `loadingMore` and `moreError`, plain widgets, or the placeholder of the
/// registry) goes in a `SliverList` after the slivers. The slivers are all
/// built at once, so the end is near when the end of the scroll comes into
/// the cache extent of the viewport: then `endReached` fires and the next
/// page of the feed loads (also without a feed, for `endReached` alone).
Widget buildCustomScrollView(TramaContext c) {
  final center = c.string('center');
  final children = c.lazyChildren;
  final count = children.itemCount;
  final status = children.length - count;
  final watched = c.has('feed') || c.hasHandler('endReached');
  return CustomScrollView(
    scrollDirection: _enum(c, 'scrollDirection', Axis.values) ?? Axis.vertical,
    reverse: c.flag('reverse') ?? false,
    controller: _controller(c),
    primary: c.flag('primary'),
    physics: TramaStyle.scrollPhysics(c.value('physics')),
    shrinkWrap: c.flag('shrinkWrap') ?? false,
    center: center == null ? null : ValueKey<String>(center),
    anchor: c.number('anchor') ?? 0,
    scrollCacheExtent: TramaStyle.scrollCacheExtent(
      c.value('scrollCacheExtent'),
    ),
    paintOrder:
        _enum(c, 'paintOrder', SliverPaintOrder.values) ??
        SliverPaintOrder.firstIsTop,
    dragStartBehavior:
        _enum(c, 'dragStartBehavior', DragStartBehavior.values) ??
        DragStartBehavior.start,
    keyboardDismissBehavior: _keyboardDismiss(c),
    clipBehavior: _enum(c, 'clipBehavior', Clip.values) ?? Clip.hardEdge,
    hitTestBehavior:
        _enum(c, 'hitTestBehavior', HitTestBehavior.values) ??
        HitTestBehavior.opaque,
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
Widget buildDismissible(TramaContext c) {
  final thresholds = <DismissDirection, double>{
    for (final MapEntry(:key, :value)
        in (c.map('dismissThresholds') ?? const <String, Object?>{}).entries)
      if (TramaStyle.enumValue(DismissDirection.values, key)
          case final direction?)
        if (value is num) direction: value.toDouble(),
  };
  return Dismissible(
    key: ValueKey<String>(c.id),
    background: c.slot('background'),
    secondaryBackground: c.slot('secondaryBackground'),
    confirmDismiss: c.hasHandler('confirmDismiss')
        ? (direction) async =>
              await c.dispatchForResult('confirmDismiss', direction.name) ==
              true
        : null,
    onResize: c.handler('resize'),
    onUpdate: c.hasHandler('update')
        ? (details) => unawaited(
            c.dispatch('update', {
              'direction': details.direction.name,
              'reached': details.reached,
              'previousReached': details.previousReached,
              'progress': details.progress,
            }),
          )
        : null,
    onDismissed: c.hasHandler('dismissed')
        ? (direction) => unawaited(c.dispatch('dismissed', direction.name))
        : null,
    direction:
        _enum(c, 'direction', DismissDirection.values) ??
        DismissDirection.horizontal,
    resizeDuration: c.has('resizeDuration')
        ? TramaStyle.duration(c.value('resizeDuration'))
        : const Duration(milliseconds: 300),
    dismissThresholds: thresholds,
    movementDuration:
        TramaStyle.duration(c.value('movementDuration')) ??
        const Duration(milliseconds: 200),
    crossAxisEndOffset: c.number('crossAxisEndOffset') ?? 0,
    dragStartBehavior:
        _enum(c, 'dragStartBehavior', DragStartBehavior.values) ??
        DragStartBehavior.start,
    behavior:
        _enum(c, 'behavior', HitTestBehavior.values) ?? HitTestBehavior.opaque,
    child: c.child ?? const SizedBox.shrink(),
  );
}

/// The grid delegate of `gridView` and `sliverGrid`: the props of the
/// variants `count` and `extent`, or the `gridDelegate` map. The variants
/// of `sliverGrid` have no `mainAxisExtent` ([mainAxisExtent] false).
SliverGridDelegate _gridDelegate(
  TramaContext c, {
  bool mainAxisExtent = true,
}) {
  double number(String name, double fallback) => c.number(name) ?? fallback;
  final extent = mainAxisExtent ? c.number('mainAxisExtent') : null;
  return switch (c.variant) {
    'count' => SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: c.integer('crossAxisCount') ?? 1,
      mainAxisSpacing: number('mainAxisSpacing', 0),
      crossAxisSpacing: number('crossAxisSpacing', 0),
      childAspectRatio: number('childAspectRatio', 1),
      mainAxisExtent: extent,
    ),
    'extent' => SliverGridDelegateWithMaxCrossAxisExtent(
      maxCrossAxisExtent: number('maxCrossAxisExtent', 100),
      mainAxisSpacing: number('mainAxisSpacing', 0),
      crossAxisSpacing: number('crossAxisSpacing', 0),
      childAspectRatio: number('childAspectRatio', 1),
      mainAxisExtent: extent,
    ),
    _ =>
      TramaStyle.gridDelegate(c.value('gridDelegate')) ??
          const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 1),
  };
}

/// The builder of `gridView`: lazy, with the variants `count` and `extent`
/// (the grids of `GridView.count` and `GridView.extent`, built only when
/// on screen).
Widget buildGridView(TramaContext c) {
  final items = c.lazyChildren;
  return GridView.builder(
    scrollDirection: _enum(c, 'scrollDirection', Axis.values) ?? Axis.vertical,
    reverse: c.flag('reverse') ?? false,
    controller: _controller(c),
    primary: c.flag('primary'),
    physics: TramaStyle.scrollPhysics(c.value('physics')),
    shrinkWrap: c.flag('shrinkWrap') ?? false,
    padding: TramaStyle.insets(c.value('padding')),
    gridDelegate: _gridDelegate(c),
    itemBuilder: (context, index) => items[index],
    findChildIndexCallback: items.indexOf,
    itemCount: items.length,
    addAutomaticKeepAlives: c.flag('addAutomaticKeepAlives') ?? true,
    addRepaintBoundaries: c.flag('addRepaintBoundaries') ?? true,
    addSemanticIndexes: c.flag('addSemanticIndexes') ?? true,
    scrollCacheExtent: TramaStyle.scrollCacheExtent(
      c.value('scrollCacheExtent'),
    ),
    dragStartBehavior:
        _enum(c, 'dragStartBehavior', DragStartBehavior.values) ??
        DragStartBehavior.start,
    keyboardDismissBehavior: _keyboardDismiss(c),
    clipBehavior: _enum(c, 'clipBehavior', Clip.values) ?? Clip.hardEdge,
    hitTestBehavior:
        _enum(c, 'hitTestBehavior', HitTestBehavior.values) ??
        HitTestBehavior.opaque,
  );
}

/// The builder of `listView`: lazy, with the `separator` template (local
/// `index`) between the items (`ListView.separated`) or else
/// `ListView.builder` with `itemExtent` and the `prototypeItem` slot.
Widget buildListView(TramaContext c) {
  final items = c.lazyChildren;
  final separator = c.template('separator');
  final axis = _enum(c, 'scrollDirection', Axis.values) ?? Axis.vertical;
  final extent = c.number('itemExtent');
  final reverse = c.flag('reverse') ?? false;
  final controller = _controller(c);
  final primary = c.flag('primary');
  final physics = TramaStyle.scrollPhysics(c.value('physics'));
  final shrinkWrap = c.flag('shrinkWrap') ?? false;
  final padding = TramaStyle.insets(c.value('padding'));
  final keepAlives = c.flag('addAutomaticKeepAlives') ?? true;
  final repaintBoundaries = c.flag('addRepaintBoundaries') ?? true;
  final semanticIndexes = c.flag('addSemanticIndexes') ?? true;
  final cacheExtent = TramaStyle.scrollCacheExtent(
    c.value('scrollCacheExtent'),
  );
  final dragStart =
      _enum(c, 'dragStartBehavior', DragStartBehavior.values) ??
      DragStartBehavior.start;
  final keyboard = _keyboardDismiss(c);
  final clip = _enum(c, 'clipBehavior', Clip.values) ?? Clip.hardEdge;
  final hitTest =
      _enum(c, 'hitTestBehavior', HitTestBehavior.values) ??
      HitTestBehavior.opaque;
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
      prototypeItem: extent == null ? c.slot('prototypeItem') : null,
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

/// The `PageController` of a `pageView` and the last page it reported.
final class _Pager {
  _Pager(int page) : controller = PageController(initialPage: page);

  final PageController controller;
  int? reported;
}

/// The builder of `pageView`: lazy, bound to the page index with `bind`
/// (a write to the state jumps to that page), with `pageChanged` and the
/// methods `animateToPage`, `jumpToPage`, `nextPage` and `previousPage`.
Widget buildPageView(TramaContext c) {
  final binding = c.binding;
  final bound = binding?.value;
  final page = bound is num ? bound.round() : null;
  final pager = c.keep(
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
  c.expose({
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
  final items = c.lazyChildren;
  final changed = c.handlerWith('pageChanged');
  return PageView.builder(
    scrollDirection:
        _enum(c, 'scrollDirection', Axis.values) ?? Axis.horizontal,
    reverse: c.flag('reverse') ?? false,
    controller: controller,
    physics: TramaStyle.scrollPhysics(c.value('physics')),
    pageSnapping: c.flag('pageSnapping') ?? true,
    onPageChanged: (index) {
      pager.reported = index;
      binding?.set(index);
      changed?.call(index);
    },
    itemBuilder: (context, index) => items[index],
    findChildIndexCallback: items.indexOf,
    itemCount: items.length,
    dragStartBehavior:
        _enum(c, 'dragStartBehavior', DragStartBehavior.values) ??
        DragStartBehavior.start,
    allowImplicitScrolling: c.flag('allowImplicitScrolling') ?? false,
    scrollCacheExtent: TramaStyle.scrollCacheExtent(
      c.value('scrollCacheExtent'),
    ),
    clipBehavior: _enum(c, 'clipBehavior', Clip.values) ?? Clip.hardEdge,
    hitTestBehavior:
        _enum(c, 'hitTestBehavior', HitTestBehavior.values) ??
        HitTestBehavior.opaque,
    padEnds: c.flag('padEnds') ?? true,
  );
}

/// The builder of `singleChildScrollView`.
Widget buildSingleChildScrollView(TramaContext c) => SingleChildScrollView(
  scrollDirection: _enum(c, 'scrollDirection', Axis.values) ?? Axis.vertical,
  reverse: c.flag('reverse') ?? false,
  padding: TramaStyle.insets(c.value('padding')),
  primary: c.flag('primary'),
  physics: TramaStyle.scrollPhysics(c.value('physics')),
  controller: _controller(c),
  dragStartBehavior:
      _enum(c, 'dragStartBehavior', DragStartBehavior.values) ??
      DragStartBehavior.start,
  clipBehavior: _enum(c, 'clipBehavior', Clip.values) ?? Clip.hardEdge,
  hitTestBehavior:
      _enum(c, 'hitTestBehavior', HitTestBehavior.values) ??
      HitTestBehavior.opaque,
  keyboardDismissBehavior: _keyboardDismiss(c),
  child: c.child,
);

/// The builder of `sliverGrid`: lazy, with the variants `count`, `extent`
/// and `list`.
Widget buildSliverGrid(TramaContext c) {
  final items = c.lazyChildren;
  return SliverGrid(
    delegate: SliverChildBuilderDelegate(
      (context, index) => items[index],
      findChildIndexCallback: items.indexOf,
      childCount: items.length,
      addAutomaticKeepAlives: c.flag('addAutomaticKeepAlives') ?? true,
      addRepaintBoundaries: c.flag('addRepaintBoundaries') ?? true,
      addSemanticIndexes: c.flag('addSemanticIndexes') ?? true,
      semanticIndexOffset: c.integer('semanticIndexOffset') ?? 0,
    ),
    gridDelegate: _gridDelegate(c, mainAxisExtent: false),
  );
}

/// The builder of `sliverList`: lazy, with the variant `list` and the
/// `separator` template (local `index`), as `SliverList.separated`.
Widget buildSliverList(TramaContext c) {
  final items = c.lazyChildren;
  final separator = c.template('separator');
  final keepAlives = c.flag('addAutomaticKeepAlives') ?? true;
  final repaintBoundaries = c.flag('addRepaintBoundaries') ?? true;
  final semanticIndexes = c.flag('addSemanticIndexes') ?? true;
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

/// The builder of `sliverPadding`.
Widget buildSliverPadding(TramaContext c) => SliverPadding(
  padding: TramaStyle.insets(c.value('padding')) ?? EdgeInsets.zero,
  sliver: c.child,
);

/// The builder of `sliverToBoxAdapter`.
Widget buildSliverToBoxAdapter(TramaContext c) =>
    SliverToBoxAdapter(child: c.child);
