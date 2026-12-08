// Group (c) of the component split: scrolling and slivers. The nodes of
// the group live here; their builders in
// packages/trama_components/lib/src/components/scrolling.dart.

import 'package:trama_core/widgets.dart';

import '../enums.dart';

/// The components of this group, by their `fromJson`, for `basicCatalog`.
const scrollingNodes = <NodeDecoder>[
  CustomScrollView.fromJson,
  Dismissible.fromJson,
  GridView.fromJson,
  ListView.fromJson,
  PageView.fromJson,
  SingleChildScrollView.fromJson,
  SliverList.fromJson,
  SliverGrid.fromJson,
  SliverPadding.fromJson,
  SliverToBoxAdapter.fromJson,
  SliverFillRemaining.fromJson,
  SliverFixedExtentList.fromJson,
  SliverMainAxisGroup.fromJson,
  SliverSafeArea.fromJson,
  SliverVisibility.fromJson,
  PinnedHeaderSliver.fromJson,
  SliverAppBar.fromJson,
  RefreshIndicator.fromJson,
];

/// The methods of a scrollable with a `ScrollController`.
const _scrollMethods = <String, MethodSpec>{
  'animateTo': MethodSpec(
    args: {
      'offset': Prop(PropType.number, required: true),
      'duration': Prop(PropType.duration, required: true),
      'curve': Prop(PropType.curve, required: true),
    },
  ),
  'jumpTo': MethodSpec(args: {'value': Prop(PropType.number, required: true)}),
};

/// The methods of a `pageView`, those of its `PageController`.
const _pageMethods = <String, MethodSpec>{
  'animateToPage': MethodSpec(
    args: {
      'page': Prop(PropType.integer, required: true),
      'duration': Prop(PropType.duration, required: true),
      'curve': Prop(PropType.curve, required: true),
    },
  ),
  'jumpToPage': MethodSpec(
    args: {'page': Prop(PropType.integer, required: true)},
  ),
  'nextPage': MethodSpec(
    args: {
      'duration': Prop(PropType.duration, required: true),
      'curve': Prop(PropType.curve, required: true),
    },
  ),
  'previousPage': MethodSpec(
    args: {
      'duration': Prop(PropType.duration, required: true),
      'curve': Prop(PropType.curve, required: true),
    },
  ),
};

/// The locals of the `separator` template of the lists.
const _separatorLocals = ['index'];

/// The names of the feeds of decoded nodes: a node read from a document
/// holds the name of its feed, not the [Feed] the screen declared.
final _feedNames = Expando<String>('feed names');

/// Reads the `feed` prop in `fromJson`: [read] declares it (a name) and
/// keeps it, [attach] gives it to the node, where `feedName` and `encode`
/// find it.
final class _DecodedFeed {
  String? _name;

  Feed<Object?>? read(NodeReader r) {
    _name = r.config.string('feed');
    return null;
  }

  N attach<N extends TramaWidget>(N node) {
    final name = _name;
    if (name != null) _feedNames[node] = name;
    return node;
  }
}

/// The `dismissThresholds` of a decoded `dismissible`: the fraction of each
/// direction, written by its name.
Map<DismissDirection, double>? _thresholds(Map<String, Object?>? json) =>
    json == null
    ? null
    : {
        for (final MapEntry(:key, :value) in json.entries)
          for (final direction in DismissDirection.values)
            if (direction.name == key && value is num)
              direction: value.toDouble(),
      };

/// The JSON of [thresholds]: the fraction of each direction by its name.
Map<String, double>? _thresholdsJson(
  Map<DismissDirection, double>? thresholds,
) => thresholds == null
    ? null
    : {
        for (final MapEntry(:key, :value) in thresholds.entries)
          key.name: value,
      };

/// Flutter's `CustomScrollView`: the `customScrollView` component, a
/// scrollable made of slivers.
///
/// With [feed], the slots [loading], [error], [empty], [end],
/// [loadingMore] and [moreError] show after the slivers by status, and the
/// next page loads when the end of the scroll comes near; `endReached`
/// fires then, also without a feed.
///
/// ```dart
/// CustomScrollView(
///   slivers: [
///     const SliverAppBar(pinned: true, title: Text('Orders')),
///     SliverList(children: [ForEach(orders, OrderTile.new)]),
///   ],
/// )
/// ```
final class CustomScrollView extends TramaWidget {
  /// Flutter's `CustomScrollView(...)`.
  const CustomScrollView({
    super.key,
    this.scrollDirection,
    this.reverse,
    this.primary,
    this.physics,
    this.shrinkWrap,
    this.center,
    this.anchor,
    this.scrollCacheExtent,
    this.paintOrder,
    this.slivers = const [],
    this.dragStartBehavior,
    this.keyboardDismissBehavior,
    this.clipBehavior,
    this.hitTestBehavior,
    this.feed,
    this.onEndReached,
    this.loading,
    this.error,
    this.empty,
    this.end,
    this.loadingMore,
    this.moreError,
  });

  /// Reads a `customScrollView` node.
  factory CustomScrollView.fromJson(NodeReader r) {
    final decoded = _DecodedFeed();
    return decoded.attach(
      CustomScrollView(
        scrollDirection: r.axis('scrollDirection'),
        reverse: r.config.boolean('reverse'),
        primary: r.config.boolean('primary'),
        physics: r.config.value<String>('physics', PropType.scrollPhysics),
        shrinkWrap: r.config.boolean('shrinkWrap'),
        center: r.config.string('center'),
        anchor: r.config.number('anchor'),
        scrollCacheExtent: r.scrollCacheExtent('scrollCacheExtent'),
        paintOrder: r.config.enumValue('paintOrder', SliverPaintOrder.values),
        dragStartBehavior: r.config.enumValue(
          'dragStartBehavior',
          DragStartBehavior.values,
        ),
        keyboardDismissBehavior: r.config.enumValue(
          'keyboardDismissBehavior',
          ScrollViewKeyboardDismissBehavior.values,
        ),
        clipBehavior: r.config.enumValue('clipBehavior', Clip.values),
        hitTestBehavior: r.config.enumValue(
          'hitTestBehavior',
          HitTestBehavior.values,
        ),
        feed: decoded.read(r),
        onEndReached: r.event('endReached'),
        loading: r.slot('loading'),
        error: r.slot('error'),
        empty: r.slot('empty'),
        end: r.slot('end'),
        loadingMore: r.slot('loadingMore'),
        moreError: r.slot('moreError'),
        slivers: r.children(),
      ),
    );
  }

  /// The axis along which the view scrolls.
  final Axis? scrollDirection;

  /// Whether the view scrolls against the reading direction.
  final bool? reverse;

  /// Whether this is the primary scroll view of the screen.
  final bool? primary;

  /// How the view responds to the user (`bouncing`, `clamping`,
  /// `neverScrollable`...).
  final String? physics;

  /// Whether the extent of the view follows its content.
  final bool? shrinkWrap;

  /// The `id` of the sliver that sits at the scroll offset zero.
  final String? center;

  /// The relative position of the scroll offset zero.
  final double? anchor;

  /// How much the view builds beyond what it shows:
  /// `{'pixels': 500}` or `{'viewport': 0.5}` (Flutter's `ScrollCacheExtent`).
  final ScrollCacheExtent? scrollCacheExtent;

  /// Which sliver paints on top when they overlap.
  final SliverPaintOrder? paintOrder;

  /// The slivers of the view.
  final List<Widget> slivers;

  /// When a drag starts.
  final DragStartBehavior? dragStartBehavior;

  /// How the view dismisses the keyboard.
  final ScrollViewKeyboardDismissBehavior? keyboardDismissBehavior;

  /// How the content is clipped.
  final Clip? clipBehavior;

  /// How the view behaves in hit tests.
  final HitTestBehavior? hitTestBehavior;

  /// A trama extra: the `Feed` whose items the slivers show (the name of
  /// the feed in the JSON).
  final Feed<Object?>? feed;

  /// The name of the [feed]; in a node read from a document, which has no
  /// [Feed], the name in the JSON.
  String? get feedName => feed?.name ?? _feedNames[this];

  /// Runs when the end of the scroll comes near.
  final Action? onEndReached;

  /// Shown while the first page of the [feed] loads.
  final Widget? loading;

  /// Shown when the first page failed.
  final Widget? error;

  /// Shown when the feed ended without items.
  final Widget? empty;

  /// Shown after the last item, when the feed ended.
  final Widget? end;

  /// Shown after the items while the next page loads.
  final Widget? loadingMore;

  /// Shown after the items when the next page failed.
  final Widget? moreError;

  @override
  String get type => 'customScrollView';

  @override
  Map<String, MethodSpec> get methods => _scrollMethods;

  @override
  void encode(NodeWriter w) => w
    ..value('scrollDirection', scrollDirection)
    ..config('reverse', reverse)
    ..config('primary', primary)
    ..config('physics', physics)
    ..config('shrinkWrap', shrinkWrap)
    ..config('center', center)
    ..config('anchor', anchor)
    ..value('scrollCacheExtent', scrollCacheExtent)
    ..config('paintOrder', paintOrder)
    ..config('dragStartBehavior', dragStartBehavior)
    ..config('keyboardDismissBehavior', keyboardDismissBehavior)
    ..config('clipBehavior', clipBehavior)
    ..config('hitTestBehavior', hitTestBehavior)
    ..config('feed', feed ?? _feedNames[this])
    ..event('endReached', onEndReached)
    ..slot('loading', loading)
    ..slot('error', error)
    ..slot('empty', empty)
    ..slot('end', end)
    ..slot('loadingMore', loadingMore)
    ..slot('moreError', moreError)
    ..children(slivers);
}

/// Flutter's `Dismissible`: the `dismissible` component, a child the user
/// drags away.
///
/// [confirmDismiss] answers with `return true` or `return false` (its
/// `event` is the direction); [onDismissed] gets the direction and must
/// remove the item from the state, as Flutter demands.
///
/// ```dart
/// Dismissible(
///   key: Key('order-$id'),
///   direction: DismissDirection.endToStart,
///   onDismissed: Do.run(remove),
///   child: OrderTile(order),
/// )
/// ```
final class Dismissible extends TramaWidget {
  /// Flutter's `Dismissible(...)`.
  const Dismissible({
    super.key,
    required this.child,
    this.background,
    this.secondaryBackground,
    this.confirmDismiss,
    this.onResize,
    this.onUpdate,
    this.onDismissed,
    this.direction,
    this.resizeDuration,
    this.dismissThresholds,
    this.movementDuration,
    this.crossAxisEndOffset,
    this.dragStartBehavior,
    this.behavior,
  });

  /// Reads a `dismissible` node.
  factory Dismissible.fromJson(NodeReader r) => Dismissible(
    direction: r.config.enumValue('direction', DismissDirection.values),
    resizeDuration: r.config.duration('resizeDuration'),
    dismissThresholds: _thresholds(r.config.map('dismissThresholds')),
    movementDuration: r.config.duration('movementDuration'),
    crossAxisEndOffset: r.config.number('crossAxisEndOffset'),
    dragStartBehavior: r.config.enumValue(
      'dragStartBehavior',
      DragStartBehavior.values,
    ),
    behavior: r.config.enumValue('behavior', HitTestBehavior.values),
    confirmDismiss: r.event('confirmDismiss'),
    onResize: r.event('resize'),
    onUpdate: r.event('update'),
    onDismissed: r.event('dismissed'),
    background: r.slot('background'),
    secondaryBackground: r.slot('secondaryBackground'),
    child: r.child() ?? const NoWidget(),
  );

  /// The widget the user drags.
  final Widget child;

  /// Shown behind the [child] while it is dragged.
  final Widget? background;

  /// Shown behind the [child] when it is dragged up or to the start.
  final Widget? secondaryBackground;

  /// Confirms or vetoes a dismissal: its steps `return true` or
  /// `return false`; `event` is the direction.
  final Action? confirmDismiss;

  /// Runs when the widget changes size, while it contracts.
  final Action? onResize;

  /// Runs while the widget is dragged; `event` has `direction`, `reached`,
  /// `previousReached` and `progress`.
  final Action? onUpdate;

  /// Runs when the widget was dismissed; `event` is the direction.
  final Action? onDismissed;

  /// The directions the widget can be dismissed in.
  final DismissDirection? direction;

  /// How long the widget contracts before [onDismissed]; 300 ms when
  /// absent.
  final Duration? resizeDuration;

  /// The fraction to drag, by direction, to dismiss the widget.
  final Map<DismissDirection, double>? dismissThresholds;

  /// How long the widget moves away or back.
  final Duration? movementDuration;

  /// The offset across the main axis at the end of the dismissal.
  final double? crossAxisEndOffset;

  /// When a drag starts.
  final DragStartBehavior? dragStartBehavior;

  /// How the widget behaves in hit tests.
  final HitTestBehavior? behavior;

  @override
  String get type => 'dismissible';

  @override
  Set<String> get answers => const {'confirmDismiss'};

  @override
  void encode(NodeWriter w) => w
    ..config('direction', direction)
    ..config('resizeDuration', resizeDuration)
    ..config('dismissThresholds', _thresholdsJson(dismissThresholds))
    ..config('movementDuration', movementDuration)
    ..config('crossAxisEndOffset', crossAxisEndOffset)
    ..config('dragStartBehavior', dragStartBehavior)
    ..config('behavior', behavior)
    ..event('confirmDismiss', confirmDismiss)
    ..event('resize', onResize)
    ..event('update', onUpdate)
    ..event('dismissed', onDismissed)
    ..slot('background', background)
    ..slot('secondaryBackground', secondaryBackground)
    ..child(child);
}

/// Flutter's `GridView`: the `gridView` component, a lazy scrollable grid;
/// a child with `ForEach` repeats an item for each element.
///
/// The grid comes from [gridDelegate], or from the props of the variants
/// `count` ([GridView.count]) and `extent` ([GridView.extent]). With
/// [feed], the next page loads near the end.
///
/// ```dart
/// GridView.extent(
///   maxCrossAxisExtent: 180,
///   children: [ForEach(products, ProductCard.new, key: (p) => p['id'])],
/// )
/// ```
final class GridView extends TramaWidget {
  /// Flutter's `GridView(...)`, with the [gridDelegate]
  /// (`SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2)` or
  /// `SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 180)`).
  const GridView({
    super.key,
    this.scrollDirection,
    this.reverse,
    this.primary,
    this.physics,
    this.shrinkWrap,
    this.padding,
    required SliverGridDelegate this.gridDelegate,
    this.addAutomaticKeepAlives,
    this.addRepaintBoundaries,
    this.addSemanticIndexes,
    this.scrollCacheExtent,
    this.children = const [],
    this.dragStartBehavior,
    this.clipBehavior,
    this.keyboardDismissBehavior,
    this.hitTestBehavior,
    this.feed,
    this.endReachedThreshold,
    this.onEndReached,
    this.loading,
    this.error,
    this.empty,
    this.end,
    this.loadingMore,
    this.moreError,
  }) : variant = null,
       crossAxisCount = null,
       mainAxisSpacing = null,
       crossAxisSpacing = null,
       childAspectRatio = null,
       mainAxisExtent = null,
       maxCrossAxisExtent = null;

  /// Flutter's `GridView.count(...)`, written as `"variant": "count"`: a
  /// fixed number of columns.
  const GridView.count({
    super.key,
    this.scrollDirection,
    this.reverse,
    this.primary,
    this.physics,
    this.shrinkWrap,
    this.padding,
    required int this.crossAxisCount,
    this.mainAxisSpacing,
    this.crossAxisSpacing,
    this.childAspectRatio,
    this.mainAxisExtent,
    this.addAutomaticKeepAlives,
    this.addRepaintBoundaries,
    this.addSemanticIndexes,
    this.scrollCacheExtent,
    this.children = const [],
    this.dragStartBehavior,
    this.keyboardDismissBehavior,
    this.clipBehavior,
    this.hitTestBehavior,
    this.feed,
    this.endReachedThreshold,
    this.onEndReached,
    this.loading,
    this.error,
    this.empty,
    this.end,
    this.loadingMore,
    this.moreError,
  }) : variant = 'count',
       gridDelegate = null,
       maxCrossAxisExtent = null;

  /// Flutter's `GridView.extent(...)`, written as `"variant": "extent"`:
  /// as many columns as fit, each at most [maxCrossAxisExtent] wide.
  const GridView.extent({
    super.key,
    this.scrollDirection,
    this.reverse,
    this.primary,
    this.physics,
    this.shrinkWrap,
    this.padding,
    required double this.maxCrossAxisExtent,
    this.mainAxisSpacing,
    this.crossAxisSpacing,
    this.childAspectRatio,
    this.mainAxisExtent,
    this.addAutomaticKeepAlives,
    this.addRepaintBoundaries,
    this.addSemanticIndexes,
    this.scrollCacheExtent,
    this.children = const [],
    this.dragStartBehavior,
    this.keyboardDismissBehavior,
    this.clipBehavior,
    this.hitTestBehavior,
    this.feed,
    this.endReachedThreshold,
    this.onEndReached,
    this.loading,
    this.error,
    this.empty,
    this.end,
    this.loadingMore,
    this.moreError,
  }) : variant = 'extent',
       gridDelegate = null,
       crossAxisCount = null;

  /// Reads a `gridView` node.
  factory GridView.fromJson(NodeReader r) {
    final decoded = _DecodedFeed();
    final variant = r.variant(const {'count', 'extent'});
    final scrollDirection = r.axis('scrollDirection');
    final reverse = r.config.boolean('reverse');
    final primary = r.config.boolean('primary');
    final physics = r.config.value<String>('physics', PropType.scrollPhysics);
    final shrinkWrap = r.config.boolean('shrinkWrap');
    final padding = r.insets('padding');
    final onEndReached = r.event('endReached');
    final loading = r.slot('loading');
    final error = r.slot('error');
    final empty = r.slot('empty');
    final end = r.slot('end');
    final loadingMore = r.slot('loadingMore');
    final moreError = r.slot('moreError');
    final children = r.children();
    if (variant == null) {
      return decoded.attach(
        GridView(
          scrollDirection: scrollDirection,
          reverse: reverse,
          primary: primary,
          physics: physics,
          shrinkWrap: shrinkWrap,
          padding: padding,
          gridDelegate:
              r.wire(
                'gridDelegate',
                PropType.gridDelegate,
                SliverGridDelegate.of,
                required: true,
              ) ??
              const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 1,
              ),
          addAutomaticKeepAlives: r.config.boolean('addAutomaticKeepAlives'),
          addRepaintBoundaries: r.config.boolean('addRepaintBoundaries'),
          addSemanticIndexes: r.config.boolean('addSemanticIndexes'),
          scrollCacheExtent: r.scrollCacheExtent('scrollCacheExtent'),
          dragStartBehavior: r.config.enumValue(
            'dragStartBehavior',
            DragStartBehavior.values,
          ),
          clipBehavior: r.config.enumValue('clipBehavior', Clip.values),
          keyboardDismissBehavior: r.config.enumValue(
            'keyboardDismissBehavior',
            ScrollViewKeyboardDismissBehavior.values,
          ),
          hitTestBehavior: r.config.enumValue(
            'hitTestBehavior',
            HitTestBehavior.values,
          ),
          feed: decoded.read(r),
          endReachedThreshold: r.config.integer('endReachedThreshold'),
          onEndReached: onEndReached,
          loading: loading,
          error: error,
          empty: empty,
          end: end,
          loadingMore: loadingMore,
          moreError: moreError,
          children: children,
        ),
      );
    }
    final count = variant == 'count';
    final crossAxisCount = count
        ? r.config.integer('crossAxisCount', required: true)
        : null;
    final maxCrossAxisExtent = count
        ? null
        : r.config.number('maxCrossAxisExtent', required: true);
    final mainAxisSpacing = r.config.number('mainAxisSpacing');
    final crossAxisSpacing = r.config.number('crossAxisSpacing');
    final childAspectRatio = r.config.number('childAspectRatio');
    final mainAxisExtent = r.config.number('mainAxisExtent');
    final addAutomaticKeepAlives = r.config.boolean('addAutomaticKeepAlives');
    final addRepaintBoundaries = r.config.boolean('addRepaintBoundaries');
    final addSemanticIndexes = r.config.boolean('addSemanticIndexes');
    final scrollCacheExtent = r.scrollCacheExtent('scrollCacheExtent');
    final dragStartBehavior = r.config.enumValue(
      'dragStartBehavior',
      DragStartBehavior.values,
    );
    final keyboardDismissBehavior = r.config.enumValue(
      'keyboardDismissBehavior',
      ScrollViewKeyboardDismissBehavior.values,
    );
    final clipBehavior = r.config.enumValue('clipBehavior', Clip.values);
    final hitTestBehavior = r.config.enumValue(
      'hitTestBehavior',
      HitTestBehavior.values,
    );
    final feed = decoded.read(r);
    final endReachedThreshold = r.config.integer('endReachedThreshold');
    if (count) {
      return decoded.attach(
        GridView.count(
          scrollDirection: scrollDirection,
          reverse: reverse,
          primary: primary,
          physics: physics,
          shrinkWrap: shrinkWrap,
          padding: padding,
          crossAxisCount: crossAxisCount ?? 1,
          mainAxisSpacing: mainAxisSpacing,
          crossAxisSpacing: crossAxisSpacing,
          childAspectRatio: childAspectRatio,
          mainAxisExtent: mainAxisExtent,
          addAutomaticKeepAlives: addAutomaticKeepAlives,
          addRepaintBoundaries: addRepaintBoundaries,
          addSemanticIndexes: addSemanticIndexes,
          scrollCacheExtent: scrollCacheExtent,
          dragStartBehavior: dragStartBehavior,
          keyboardDismissBehavior: keyboardDismissBehavior,
          clipBehavior: clipBehavior,
          hitTestBehavior: hitTestBehavior,
          feed: feed,
          endReachedThreshold: endReachedThreshold,
          onEndReached: onEndReached,
          loading: loading,
          error: error,
          empty: empty,
          end: end,
          loadingMore: loadingMore,
          moreError: moreError,
          children: children,
        ),
      );
    }
    return decoded.attach(
      GridView.extent(
        scrollDirection: scrollDirection,
        reverse: reverse,
        primary: primary,
        physics: physics,
        shrinkWrap: shrinkWrap,
        padding: padding,
        maxCrossAxisExtent: maxCrossAxisExtent ?? 100,
        mainAxisSpacing: mainAxisSpacing,
        crossAxisSpacing: crossAxisSpacing,
        childAspectRatio: childAspectRatio,
        mainAxisExtent: mainAxisExtent,
        addAutomaticKeepAlives: addAutomaticKeepAlives,
        addRepaintBoundaries: addRepaintBoundaries,
        addSemanticIndexes: addSemanticIndexes,
        scrollCacheExtent: scrollCacheExtent,
        dragStartBehavior: dragStartBehavior,
        keyboardDismissBehavior: keyboardDismissBehavior,
        clipBehavior: clipBehavior,
        hitTestBehavior: hitTestBehavior,
        feed: feed,
        endReachedThreshold: endReachedThreshold,
        onEndReached: onEndReached,
        loading: loading,
        error: error,
        empty: empty,
        end: end,
        loadingMore: loadingMore,
        moreError: moreError,
        children: children,
      ),
    );
  }

  /// The named constructor the widget was built with, as written in
  /// `"variant"` (`count`, `extent`); `null` for the unnamed one.
  final String? variant;

  /// The axis along which the grid scrolls.
  final Axis? scrollDirection;

  /// Whether the grid scrolls against the reading direction.
  final bool? reverse;

  /// Whether this is the primary scroll view of the screen.
  final bool? primary;

  /// How the grid responds to the user.
  final String? physics;

  /// Whether the extent of the grid follows its content.
  final bool? shrinkWrap;

  /// The space around the items.
  final EdgeInsets? padding;

  /// The layout of the items, as a map (`crossAxisCount` or
  /// `maxCrossAxisExtent`, the spacings, `childAspectRatio`,
  /// `mainAxisExtent`).
  final SliverGridDelegate? gridDelegate;

  /// Whether to wrap each item in an `AutomaticKeepAlive`.
  final bool? addAutomaticKeepAlives;

  /// Whether to wrap each item in a `RepaintBoundary`.
  final bool? addRepaintBoundaries;

  /// Whether to wrap each item in an `IndexedSemantics`.
  final bool? addSemanticIndexes;

  /// How much the grid builds beyond what it shows:
  /// `{'pixels': 500}` or `{'viewport': 0.5}` (Flutter's `ScrollCacheExtent`).
  final ScrollCacheExtent? scrollCacheExtent;

  /// The items of the grid.
  final List<Widget> children;

  /// When a drag starts.
  final DragStartBehavior? dragStartBehavior;

  /// How the content is clipped.
  final Clip? clipBehavior;

  /// How the grid dismisses the keyboard.
  final ScrollViewKeyboardDismissBehavior? keyboardDismissBehavior;

  /// How the grid behaves in hit tests.
  final HitTestBehavior? hitTestBehavior;

  /// The number of columns of [GridView.count].
  final int? crossAxisCount;

  /// The space between the items along the main axis.
  final double? mainAxisSpacing;

  /// The space between the items across the main axis.
  final double? crossAxisSpacing;

  /// The ratio between the cross and the main extent of each item.
  final double? childAspectRatio;

  /// The fixed main extent of each item.
  final double? mainAxisExtent;

  /// The largest cross extent of an item of [GridView.extent].
  final double? maxCrossAxisExtent;

  /// A trama extra: the `Feed` whose items the grid shows (the name of the
  /// feed in the JSON).
  final Feed<Object?>? feed;

  /// The name of the [feed]; in a node read from a document, which has no
  /// [Feed], the name in the JSON.
  String? get feedName => feed?.name ?? _feedNames[this];

  /// A trama extra: how many items before the end `endReached` fires (and
  /// the next page of the [feed] loads); 3 when absent.
  final int? endReachedThreshold;

  /// Runs when the grid nears its end.
  final Action? onEndReached;

  /// Shown while the first page of the [feed] loads.
  final Widget? loading;

  /// Shown when the first page failed.
  final Widget? error;

  /// Shown when the feed ended without items.
  final Widget? empty;

  /// Shown after the last item, when the feed ended.
  final Widget? end;

  /// Shown after the items while the next page loads.
  final Widget? loadingMore;

  /// Shown after the items when the next page failed.
  final Widget? moreError;

  @override
  String get type => 'gridView';

  @override
  Map<String, MethodSpec> get methods => _scrollMethods;

  @override
  void encode(NodeWriter w) => w
    ..variant(variant)
    ..value('scrollDirection', scrollDirection)
    ..config('reverse', reverse)
    ..config('primary', primary)
    ..config('physics', physics)
    ..config('shrinkWrap', shrinkWrap)
    ..value('padding', padding)
    ..value('gridDelegate', gridDelegate)
    ..config('addAutomaticKeepAlives', addAutomaticKeepAlives)
    ..config('addRepaintBoundaries', addRepaintBoundaries)
    ..config('addSemanticIndexes', addSemanticIndexes)
    ..value('scrollCacheExtent', scrollCacheExtent)
    ..config('dragStartBehavior', dragStartBehavior)
    ..config('clipBehavior', clipBehavior)
    ..config('keyboardDismissBehavior', keyboardDismissBehavior)
    ..config('hitTestBehavior', hitTestBehavior)
    ..config('crossAxisCount', crossAxisCount)
    ..config('mainAxisSpacing', mainAxisSpacing)
    ..config('crossAxisSpacing', crossAxisSpacing)
    ..config('childAspectRatio', childAspectRatio)
    ..config('mainAxisExtent', mainAxisExtent)
    ..config('maxCrossAxisExtent', maxCrossAxisExtent)
    ..config('feed', feed ?? _feedNames[this])
    ..config('endReachedThreshold', endReachedThreshold)
    ..event('endReached', onEndReached)
    ..slot('loading', loading)
    ..slot('error', error)
    ..slot('empty', empty)
    ..slot('end', end)
    ..slot('loadingMore', loadingMore)
    ..slot('moreError', moreError)
    ..children(children);
}

/// Flutter's `ListView`: the `listView` component, a lazy scrollable list;
/// a child with `ForEach` repeats an item for each element.
///
/// With [separatorBuilder] it is `ListView.separated`; otherwise
/// `ListView.builder`, with [itemExtent] or [prototypeItem]. With [feed],
/// the next page loads near the end and the slots [loading], [error],
/// [empty], [end], [loadingMore] and [moreError] show by status.
///
/// ```dart
/// ListView(
///   separatorBuilder: (context, index) => const Divider(height: 1),
///   children: [ForEach(orders, OrderTile.new, key: (o) => o['id'])],
/// )
/// ```
final class ListView extends TramaWidget {
  /// Flutter's `ListView(...)`, built item by item.
  const ListView({
    super.key,
    this.scrollDirection,
    this.reverse,
    this.primary,
    this.physics,
    this.shrinkWrap,
    this.padding,
    this.itemExtent,
    this.prototypeItem,
    this.addAutomaticKeepAlives,
    this.addRepaintBoundaries,
    this.addSemanticIndexes,
    this.scrollCacheExtent,
    this.children = const [],
    this.dragStartBehavior,
    this.keyboardDismissBehavior,
    this.clipBehavior,
    this.hitTestBehavior,
    this.feed,
    this.endReachedThreshold,
    this.onEndReached,
    this.loading,
    this.error,
    this.empty,
    this.end,
    this.loadingMore,
    this.moreError,
    this.separatorBuilder,
  });

  /// Reads a `listView` node.
  factory ListView.fromJson(NodeReader r) {
    final decoded = _DecodedFeed();
    return decoded.attach(
      ListView(
        scrollDirection: r.axis('scrollDirection'),
        reverse: r.config.boolean('reverse'),
        primary: r.config.boolean('primary'),
        physics: r.config.value<String>('physics', PropType.scrollPhysics),
        shrinkWrap: r.config.boolean('shrinkWrap'),
        padding: r.insets('padding'),
        itemExtent: r.config.number('itemExtent'),
        addAutomaticKeepAlives: r.config.boolean('addAutomaticKeepAlives'),
        addRepaintBoundaries: r.config.boolean('addRepaintBoundaries'),
        addSemanticIndexes: r.config.boolean('addSemanticIndexes'),
        scrollCacheExtent: r.scrollCacheExtent('scrollCacheExtent'),
        dragStartBehavior: r.config.enumValue(
          'dragStartBehavior',
          DragStartBehavior.values,
        ),
        keyboardDismissBehavior: r.config.enumValue(
          'keyboardDismissBehavior',
          ScrollViewKeyboardDismissBehavior.values,
        ),
        clipBehavior: r.config.enumValue('clipBehavior', Clip.values),
        hitTestBehavior: r.config.enumValue(
          'hitTestBehavior',
          HitTestBehavior.values,
        ),
        feed: decoded.read(r),
        endReachedThreshold: r.config.integer('endReachedThreshold'),
        onEndReached: r.event('endReached'),
        prototypeItem: r.slot('prototypeItem'),
        separatorBuilder: r.template('separator', _separatorLocals),
        loading: r.slot('loading'),
        error: r.slot('error'),
        empty: r.slot('empty'),
        end: r.slot('end'),
        loadingMore: r.slot('loadingMore'),
        moreError: r.slot('moreError'),
        children: r.children(),
      ),
    );
  }

  /// The axis along which the list scrolls.
  final Axis? scrollDirection;

  /// Whether the list scrolls against the reading direction.
  final bool? reverse;

  /// Whether this is the primary scroll view of the screen.
  final bool? primary;

  /// How the list responds to the user.
  final String? physics;

  /// Whether the extent of the list follows its content.
  final bool? shrinkWrap;

  /// The space around the items.
  final EdgeInsets? padding;

  /// The fixed extent of each item along the scroll.
  final double? itemExtent;

  /// An item whose extent every item takes, when there is no [itemExtent].
  final Widget? prototypeItem;

  /// Whether to wrap each item in an `AutomaticKeepAlive`.
  final bool? addAutomaticKeepAlives;

  /// Whether to wrap each item in a `RepaintBoundary`.
  final bool? addRepaintBoundaries;

  /// Whether to wrap each item in an `IndexedSemantics`.
  final bool? addSemanticIndexes;

  /// How much the list builds beyond what it shows:
  /// `{'pixels': 500}` or `{'viewport': 0.5}` (Flutter's `ScrollCacheExtent`).
  final ScrollCacheExtent? scrollCacheExtent;

  /// The items of the list.
  final List<Widget> children;

  /// When a drag starts.
  final DragStartBehavior? dragStartBehavior;

  /// How the list dismisses the keyboard.
  final ScrollViewKeyboardDismissBehavior? keyboardDismissBehavior;

  /// How the content is clipped.
  final Clip? clipBehavior;

  /// How the list behaves in hit tests.
  final HitTestBehavior? hitTestBehavior;

  /// A trama extra: the `Feed` whose items the list shows (the name of the
  /// feed in the JSON).
  final Feed<Object?>? feed;

  /// The name of the [feed]; in a node read from a document, which has no
  /// [Feed], the name in the JSON.
  String? get feedName => feed?.name ?? _feedNames[this];

  /// A trama extra: how many items before the end `endReached` fires (and
  /// the next page of the [feed] loads); 3 when absent.
  final int? endReachedThreshold;

  /// Runs when the list nears its end.
  final Action? onEndReached;

  /// Shown while the first page of the [feed] loads.
  final Widget? loading;

  /// Shown when the first page failed.
  final Widget? error;

  /// Shown when the feed ended without items.
  final Widget? empty;

  /// Shown after the last item, when the feed ended.
  final Widget? end;

  /// Shown after the items while the next page loads.
  final Widget? loadingMore;

  /// Shown after the items when the next page failed.
  final Widget? moreError;

  /// Builds the separator between items, with the `index` of the item
  /// before it.
  final Widget Function(BuildContext context, Expr<Object?> index)?
  separatorBuilder;

  @override
  String get type => 'listView';

  @override
  Map<String, MethodSpec> get methods => _scrollMethods;

  @override
  void encode(NodeWriter w) => w
    ..value('scrollDirection', scrollDirection)
    ..config('reverse', reverse)
    ..config('primary', primary)
    ..config('physics', physics)
    ..config('shrinkWrap', shrinkWrap)
    ..value('padding', padding)
    ..config('itemExtent', itemExtent)
    ..config('addAutomaticKeepAlives', addAutomaticKeepAlives)
    ..config('addRepaintBoundaries', addRepaintBoundaries)
    ..config('addSemanticIndexes', addSemanticIndexes)
    ..value('scrollCacheExtent', scrollCacheExtent)
    ..config('dragStartBehavior', dragStartBehavior)
    ..config('keyboardDismissBehavior', keyboardDismissBehavior)
    ..config('clipBehavior', clipBehavior)
    ..config('hitTestBehavior', hitTestBehavior)
    ..config('feed', feed ?? _feedNames[this])
    ..config('endReachedThreshold', endReachedThreshold)
    ..event('endReached', onEndReached)
    ..slot('prototypeItem', prototypeItem)
    ..template('separator', separatorBuilder, _separatorLocals)
    ..slot('loading', loading)
    ..slot('error', error)
    ..slot('empty', empty)
    ..slot('end', end)
    ..slot('loadingMore', loadingMore)
    ..slot('moreError', moreError)
    ..children(children);
}

/// Flutter's `PageView`: the `pageView` component, pages the user swipes
/// through, bound to the page index with [bind] (a write to the state
/// jumps to that page).
///
/// It has the methods `animateToPage`, `jumpToPage`, `nextPage` and
/// `previousPage` of its `PageController`.
///
/// ```dart
/// PageView(bind: page, children: const [Text('A'), Text('B')])
/// ```
final class PageView extends TramaWidget {
  /// Flutter's `PageView(...)`, built page by page.
  const PageView({
    super.key,
    this.scrollDirection,
    this.reverse,
    this.physics,
    this.pageSnapping,
    this.onPageChanged,
    this.children = const [],
    this.dragStartBehavior,
    this.allowImplicitScrolling,
    this.scrollCacheExtent,
    this.clipBehavior,
    this.hitTestBehavior,
    this.padEnds,
    this.feed,
    this.endReachedThreshold,
    this.onEndReached,
    this.loading,
    this.error,
    this.empty,
    this.end,
    this.loadingMore,
    this.moreError,
    this.bind,
  });

  /// Reads a `pageView` node.
  factory PageView.fromJson(NodeReader r) {
    final decoded = _DecodedFeed();
    return decoded.attach(
      PageView(
        scrollDirection: r.axis('scrollDirection'),
        reverse: r.config.boolean('reverse'),
        physics: r.config.value<String>('physics', PropType.scrollPhysics),
        pageSnapping: r.config.boolean('pageSnapping'),
        dragStartBehavior: r.config.enumValue(
          'dragStartBehavior',
          DragStartBehavior.values,
        ),
        allowImplicitScrolling: r.config.boolean('allowImplicitScrolling'),
        scrollCacheExtent: r.scrollCacheExtent('scrollCacheExtent'),
        clipBehavior: r.config.enumValue('clipBehavior', Clip.values),
        hitTestBehavior: r.config.enumValue(
          'hitTestBehavior',
          HitTestBehavior.values,
        ),
        padEnds: r.config.boolean('padEnds'),
        feed: decoded.read(r),
        endReachedThreshold: r.config.integer('endReachedThreshold'),
        onPageChanged: r.event('pageChanged'),
        onEndReached: r.event('endReached'),
        loading: r.slot('loading'),
        error: r.slot('error'),
        empty: r.slot('empty'),
        end: r.slot('end'),
        loadingMore: r.slot('loadingMore'),
        moreError: r.slot('moreError'),
        children: r.children(),
        bind: r.bind<int?>(PropType.integer),
      ),
    );
  }

  /// The axis along which the pages scroll; horizontal when absent.
  final Axis? scrollDirection;

  /// Whether the pages scroll against the reading direction.
  final bool? reverse;

  /// How the pages respond to the user.
  final String? physics;

  /// Whether the view snaps to whole pages.
  final bool? pageSnapping;

  /// Runs when the page in the middle of the view changes; `event` is its
  /// index.
  final Action? onPageChanged;

  /// The pages.
  final List<Widget> children;

  /// When a drag starts.
  final DragStartBehavior? dragStartBehavior;

  /// Whether the pages next to the current one take part in accessibility
  /// scrolling.
  final bool? allowImplicitScrolling;

  /// How much the view builds beyond what it shows:
  /// `{'pixels': 500}` or `{'viewport': 0.5}` (Flutter's `ScrollCacheExtent`).
  final ScrollCacheExtent? scrollCacheExtent;

  /// How the content is clipped.
  final Clip? clipBehavior;

  /// How the view behaves in hit tests.
  final HitTestBehavior? hitTestBehavior;

  /// Whether the first and the last page may sit in the middle.
  final bool? padEnds;

  /// A trama extra: the `Feed` whose items the pages show (the name of the
  /// feed in the JSON).
  final Feed<Object?>? feed;

  /// The name of the [feed]; in a node read from a document, which has no
  /// [Feed], the name in the JSON.
  String? get feedName => feed?.name ?? _feedNames[this];

  /// A trama extra: how many pages before the end `endReached` fires (and
  /// the next page of the [feed] loads); 3 when absent.
  final int? endReachedThreshold;

  /// Runs when the view nears its last page.
  final Action? onEndReached;

  /// Shown while the first page of the [feed] loads.
  final Widget? loading;

  /// Shown when the first page failed.
  final Widget? error;

  /// Shown when the feed ended without items.
  final Widget? empty;

  /// Shown after the last item, when the feed ended.
  final Widget? end;

  /// Shown after the items while the next page loads.
  final Widget? loadingMore;

  /// Shown after the items when the next page failed.
  final Widget? moreError;

  /// The state the view reads and writes: the index of its page.
  final Ref<int?>? bind;

  @override
  String get type => 'pageView';

  @override
  Map<String, MethodSpec> get methods => _pageMethods;

  @override
  void encode(NodeWriter w) => w
    ..value('scrollDirection', scrollDirection)
    ..config('reverse', reverse)
    ..config('physics', physics)
    ..config('pageSnapping', pageSnapping)
    ..config('dragStartBehavior', dragStartBehavior)
    ..config('allowImplicitScrolling', allowImplicitScrolling)
    ..value('scrollCacheExtent', scrollCacheExtent)
    ..config('clipBehavior', clipBehavior)
    ..config('hitTestBehavior', hitTestBehavior)
    ..config('padEnds', padEnds)
    ..config('feed', feed ?? _feedNames[this])
    ..config('endReachedThreshold', endReachedThreshold)
    ..event('pageChanged', onPageChanged)
    ..event('endReached', onEndReached)
    ..slot('loading', loading)
    ..slot('error', error)
    ..slot('empty', empty)
    ..slot('end', end)
    ..slot('loadingMore', loadingMore)
    ..slot('moreError', moreError)
    ..children(children)
    ..bind(bind);
}

/// Flutter's `SingleChildScrollView`: the `singleChildScrollView`
/// component, makes its only child scrollable.
///
/// ```dart
/// SingleChildScrollView(
///   padding: const EdgeInsets.all(16),
///   child: Column(children: [...]),
/// )
/// ```
final class SingleChildScrollView extends TramaWidget {
  /// Flutter's `SingleChildScrollView(...)`.
  const SingleChildScrollView({
    super.key,
    this.scrollDirection,
    this.reverse,
    this.padding,
    this.primary,
    this.physics,
    this.child,
    this.dragStartBehavior,
    this.clipBehavior,
    this.hitTestBehavior,
    this.keyboardDismissBehavior,
  });

  /// Reads a `singleChildScrollView` node.
  factory SingleChildScrollView.fromJson(NodeReader r) => SingleChildScrollView(
    scrollDirection: r.axis('scrollDirection'),
    reverse: r.config.boolean('reverse'),
    padding: r.insets('padding'),
    primary: r.config.boolean('primary'),
    physics: r.config.value<String>('physics', PropType.scrollPhysics),
    dragStartBehavior: r.config.enumValue(
      'dragStartBehavior',
      DragStartBehavior.values,
    ),
    clipBehavior: r.config.enumValue('clipBehavior', Clip.values),
    hitTestBehavior: r.config.enumValue(
      'hitTestBehavior',
      HitTestBehavior.values,
    ),
    keyboardDismissBehavior: r.config.enumValue(
      'keyboardDismissBehavior',
      ScrollViewKeyboardDismissBehavior.values,
    ),
    child: r.child(),
  );

  /// The axis along which the child scrolls.
  final Axis? scrollDirection;

  /// Whether the child scrolls against the reading direction.
  final bool? reverse;

  /// The space around the child.
  final EdgeInsets? padding;

  /// Whether this is the primary scroll view of the screen.
  final bool? primary;

  /// How the view responds to the user.
  final String? physics;

  /// The widget that scrolls.
  final Widget? child;

  /// When a drag starts.
  final DragStartBehavior? dragStartBehavior;

  /// How the content is clipped.
  final Clip? clipBehavior;

  /// How the view behaves in hit tests.
  final HitTestBehavior? hitTestBehavior;

  /// How the view dismisses the keyboard.
  final ScrollViewKeyboardDismissBehavior? keyboardDismissBehavior;

  @override
  String get type => 'singleChildScrollView';

  @override
  Map<String, MethodSpec> get methods => _scrollMethods;

  @override
  void encode(NodeWriter w) => w
    ..value('scrollDirection', scrollDirection)
    ..config('reverse', reverse)
    ..value('padding', padding)
    ..config('primary', primary)
    ..config('physics', physics)
    ..config('dragStartBehavior', dragStartBehavior)
    ..config('clipBehavior', clipBehavior)
    ..config('hitTestBehavior', hitTestBehavior)
    ..config('keyboardDismissBehavior', keyboardDismissBehavior)
    ..child(child);
}

/// Flutter's `SliverList`: the `sliverList` component, a lazy list inside
/// a `CustomScrollView`.
///
/// Its children are built only when the list shows them; a `ForEach` with
/// a `key:` keeps each item's state when the list changes. With [feed], the
/// next page loads near the end and the slots [loading], [error], [empty],
/// [end], [loadingMore] and [moreError] show by status.
///
/// ```dart
/// SliverList(
///   separatorBuilder: (context, index) => const Divider(),
///   children: [ForEach(orders, OrderTile.new, key: (o) => o['id'])],
/// )
/// ```
final class SliverList extends TramaWidget {
  /// Flutter's `SliverList(...)`, built item by item (with
  /// [separatorBuilder], `SliverList.separated`).
  const SliverList({
    super.key,
    this.children = const [],
    this.feed,
    this.endReachedThreshold,
    this.onEndReached,
    this.loading,
    this.error,
    this.empty,
    this.end,
    this.loadingMore,
    this.moreError,
    this.separatorBuilder,
  }) : variant = null,
       addAutomaticKeepAlives = null,
       addRepaintBoundaries = null,
       addSemanticIndexes = null;

  /// Flutter's `SliverList.list(...)`, written as `"variant": "list"`.
  const SliverList.list({
    super.key,
    this.children = const [],
    this.addAutomaticKeepAlives,
    this.addRepaintBoundaries,
    this.addSemanticIndexes,
    this.feed,
    this.endReachedThreshold,
    this.onEndReached,
    this.loading,
    this.error,
    this.empty,
    this.end,
    this.loadingMore,
    this.moreError,
  }) : variant = 'list',
       separatorBuilder = null;

  /// Reads a `sliverList` node.
  factory SliverList.fromJson(NodeReader r) {
    final decoded = _DecodedFeed();
    final list = r.variant(const {'list'}) == 'list';
    final children = r.children();
    final feed = decoded.read(r);
    final endReachedThreshold = r.config.integer('endReachedThreshold');
    final onEndReached = r.event('endReached');
    final loading = r.slot('loading');
    final error = r.slot('error');
    final empty = r.slot('empty');
    final end = r.slot('end');
    final loadingMore = r.slot('loadingMore');
    final moreError = r.slot('moreError');
    if (list) {
      return decoded.attach(
        SliverList.list(
          children: children,
          addAutomaticKeepAlives: r.config.boolean('addAutomaticKeepAlives'),
          addRepaintBoundaries: r.config.boolean('addRepaintBoundaries'),
          addSemanticIndexes: r.config.boolean('addSemanticIndexes'),
          feed: feed,
          endReachedThreshold: endReachedThreshold,
          onEndReached: onEndReached,
          loading: loading,
          error: error,
          empty: empty,
          end: end,
          loadingMore: loadingMore,
          moreError: moreError,
        ),
      );
    }
    return decoded.attach(
      SliverList(
        children: children,
        feed: feed,
        endReachedThreshold: endReachedThreshold,
        onEndReached: onEndReached,
        loading: loading,
        error: error,
        empty: empty,
        end: end,
        loadingMore: loadingMore,
        moreError: moreError,
        separatorBuilder: r.template('separator', _separatorLocals),
      ),
    );
  }

  /// The named constructor the widget was built with, as written in
  /// `"variant"` (`list`); `null` for the unnamed one.
  final String? variant;

  /// The items of the list.
  final List<Widget> children;

  /// Whether to wrap each item in an `AutomaticKeepAlive`.
  final bool? addAutomaticKeepAlives;

  /// Whether to wrap each item in a `RepaintBoundary`.
  final bool? addRepaintBoundaries;

  /// Whether to wrap each item in an `IndexedSemantics`.
  final bool? addSemanticIndexes;

  /// A trama extra: the `Feed` whose items the list shows (the name of the
  /// feed in the JSON).
  final Feed<Object?>? feed;

  /// The name of the [feed]; in a node read from a document, which has no
  /// [Feed], the name in the JSON.
  String? get feedName => feed?.name ?? _feedNames[this];

  /// A trama extra: how many items before the end `endReached` fires (and
  /// the next page of the [feed] loads); 3 when absent.
  final int? endReachedThreshold;

  /// Runs when the list nears its end.
  final Action? onEndReached;

  /// Shown while the first page of the [feed] loads.
  final Widget? loading;

  /// Shown when the first page failed.
  final Widget? error;

  /// Shown when the feed ended without items.
  final Widget? empty;

  /// Shown after the last item, when the feed ended.
  final Widget? end;

  /// Shown after the items while the next page loads.
  final Widget? loadingMore;

  /// Shown after the items when the next page failed.
  final Widget? moreError;

  /// Builds the separator between items, with the `index` of the item
  /// before it.
  final Widget Function(BuildContext context, Expr<Object?> index)?
  separatorBuilder;

  @override
  String get type => 'sliverList';

  @override
  void encode(NodeWriter w) => w
    ..variant(variant)
    ..config('addAutomaticKeepAlives', addAutomaticKeepAlives)
    ..config('addRepaintBoundaries', addRepaintBoundaries)
    ..config('addSemanticIndexes', addSemanticIndexes)
    ..config('feed', feed ?? _feedNames[this])
    ..config('endReachedThreshold', endReachedThreshold)
    ..event('endReached', onEndReached)
    ..template('separator', separatorBuilder, _separatorLocals)
    ..slot('loading', loading)
    ..slot('error', error)
    ..slot('empty', empty)
    ..slot('end', end)
    ..slot('loadingMore', loadingMore)
    ..slot('moreError', moreError)
    ..children(children);
}

/// Flutter's `SliverGrid`: the `sliverGrid` component, a lazy grid inside
/// a `CustomScrollView`.
///
/// The grid comes from [gridDelegate] (also in the variant `list`), or
/// from the props of the variants `count` and `extent`.
///
/// ```dart
/// SliverGrid.count(
///   crossAxisCount: 2,
///   children: [ForEach(products, ProductCard.new, key: (p) => p['id'])],
/// )
/// ```
final class SliverGrid extends TramaWidget {
  /// Flutter's `SliverGrid(...)`, built item by item, with the
  /// [gridDelegate].
  const SliverGrid({
    super.key,
    this.children = const [],
    required SliverGridDelegate this.gridDelegate,
    this.feed,
    this.endReachedThreshold,
    this.onEndReached,
    this.loading,
    this.error,
    this.empty,
    this.end,
    this.loadingMore,
    this.moreError,
  }) : variant = null,
       crossAxisCount = null,
       mainAxisSpacing = null,
       crossAxisSpacing = null,
       childAspectRatio = null,
       maxCrossAxisExtent = null,
       addAutomaticKeepAlives = null,
       addRepaintBoundaries = null,
       addSemanticIndexes = null,
       semanticIndexOffset = null;

  /// Flutter's `SliverGrid.count(...)`, written as `"variant": "count"`.
  const SliverGrid.count({
    super.key,
    required int this.crossAxisCount,
    this.mainAxisSpacing,
    this.crossAxisSpacing,
    this.childAspectRatio,
    this.children = const [],
    this.feed,
    this.endReachedThreshold,
    this.onEndReached,
    this.loading,
    this.error,
    this.empty,
    this.end,
    this.loadingMore,
    this.moreError,
  }) : variant = 'count',
       gridDelegate = null,
       maxCrossAxisExtent = null,
       addAutomaticKeepAlives = null,
       addRepaintBoundaries = null,
       addSemanticIndexes = null,
       semanticIndexOffset = null;

  /// Flutter's `SliverGrid.extent(...)`, written as `"variant": "extent"`.
  const SliverGrid.extent({
    super.key,
    required double this.maxCrossAxisExtent,
    this.mainAxisSpacing,
    this.crossAxisSpacing,
    this.childAspectRatio,
    this.children = const [],
    this.feed,
    this.endReachedThreshold,
    this.onEndReached,
    this.loading,
    this.error,
    this.empty,
    this.end,
    this.loadingMore,
    this.moreError,
  }) : variant = 'extent',
       gridDelegate = null,
       crossAxisCount = null,
       addAutomaticKeepAlives = null,
       addRepaintBoundaries = null,
       addSemanticIndexes = null,
       semanticIndexOffset = null;

  /// Flutter's `SliverGrid.list(...)`, written as `"variant": "list"`.
  const SliverGrid.list({
    super.key,
    required SliverGridDelegate this.gridDelegate,
    this.children = const [],
    this.addAutomaticKeepAlives,
    this.addRepaintBoundaries,
    this.addSemanticIndexes,
    this.semanticIndexOffset,
    this.feed,
    this.endReachedThreshold,
    this.onEndReached,
    this.loading,
    this.error,
    this.empty,
    this.end,
    this.loadingMore,
    this.moreError,
  }) : variant = 'list',
       crossAxisCount = null,
       mainAxisSpacing = null,
       crossAxisSpacing = null,
       childAspectRatio = null,
       maxCrossAxisExtent = null;

  /// Reads a `sliverGrid` node.
  factory SliverGrid.fromJson(NodeReader r) {
    final decoded = _DecodedFeed();
    final variant = r.variant(const {'count', 'extent', 'list'});
    final children = r.children();
    final onEndReached = r.event('endReached');
    final loading = r.slot('loading');
    final error = r.slot('error');
    final empty = r.slot('empty');
    final end = r.slot('end');
    final loadingMore = r.slot('loadingMore');
    final moreError = r.slot('moreError');
    switch (variant) {
      case 'count' || 'extent':
        final count = variant == 'count';
        final crossAxisCount = count
            ? r.config.integer('crossAxisCount', required: true)
            : null;
        final maxCrossAxisExtent = count
            ? null
            : r.config.number('maxCrossAxisExtent', required: true);
        final mainAxisSpacing = r.config.number('mainAxisSpacing');
        final crossAxisSpacing = r.config.number('crossAxisSpacing');
        final childAspectRatio = r.config.number('childAspectRatio');
        final feed = decoded.read(r);
        final endReachedThreshold = r.config.integer('endReachedThreshold');
        if (count) {
          return decoded.attach(
            SliverGrid.count(
              crossAxisCount: crossAxisCount ?? 1,
              mainAxisSpacing: mainAxisSpacing,
              crossAxisSpacing: crossAxisSpacing,
              childAspectRatio: childAspectRatio,
              feed: feed,
              endReachedThreshold: endReachedThreshold,
              onEndReached: onEndReached,
              loading: loading,
              error: error,
              empty: empty,
              end: end,
              loadingMore: loadingMore,
              moreError: moreError,
              children: children,
            ),
          );
        }
        return decoded.attach(
          SliverGrid.extent(
            maxCrossAxisExtent: maxCrossAxisExtent ?? 100,
            mainAxisSpacing: mainAxisSpacing,
            crossAxisSpacing: crossAxisSpacing,
            childAspectRatio: childAspectRatio,
            feed: feed,
            endReachedThreshold: endReachedThreshold,
            onEndReached: onEndReached,
            loading: loading,
            error: error,
            empty: empty,
            end: end,
            loadingMore: loadingMore,
            moreError: moreError,
            children: children,
          ),
        );
      case 'list':
        return decoded.attach(
          SliverGrid.list(
            gridDelegate:
                r.wire(
                  'gridDelegate',
                  PropType.gridDelegate,
                  SliverGridDelegate.of,
                  required: true,
                ) ??
                const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 1,
                ),
            addAutomaticKeepAlives: r.config.boolean('addAutomaticKeepAlives'),
            addRepaintBoundaries: r.config.boolean('addRepaintBoundaries'),
            addSemanticIndexes: r.config.boolean('addSemanticIndexes'),
            semanticIndexOffset: r.config.integer('semanticIndexOffset'),
            feed: decoded.read(r),
            endReachedThreshold: r.config.integer('endReachedThreshold'),
            onEndReached: onEndReached,
            loading: loading,
            error: error,
            empty: empty,
            end: end,
            loadingMore: loadingMore,
            moreError: moreError,
            children: children,
          ),
        );
      default:
        return decoded.attach(
          SliverGrid(
            gridDelegate:
                r.wire(
                  'gridDelegate',
                  PropType.gridDelegate,
                  SliverGridDelegate.of,
                  required: true,
                ) ??
                const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 1,
                ),
            feed: decoded.read(r),
            endReachedThreshold: r.config.integer('endReachedThreshold'),
            onEndReached: onEndReached,
            loading: loading,
            error: error,
            empty: empty,
            end: end,
            loadingMore: loadingMore,
            moreError: moreError,
            children: children,
          ),
        );
    }
  }

  /// The named constructor the widget was built with, as written in
  /// `"variant"` (`count`, `extent`, `list`); `null` for the unnamed one.
  final String? variant;

  /// The items of the grid.
  final List<Widget> children;

  /// The layout of the items, as a map (`crossAxisCount` or
  /// `maxCrossAxisExtent`, the spacings, `childAspectRatio`,
  /// `mainAxisExtent`).
  final SliverGridDelegate? gridDelegate;

  /// The number of columns of [SliverGrid.count].
  final int? crossAxisCount;

  /// The space between the items along the main axis.
  final double? mainAxisSpacing;

  /// The space between the items across the main axis.
  final double? crossAxisSpacing;

  /// The ratio between the cross and the main extent of each item.
  final double? childAspectRatio;

  /// The largest cross extent of an item of [SliverGrid.extent].
  final double? maxCrossAxisExtent;

  /// Whether to wrap each item in an `AutomaticKeepAlive`.
  final bool? addAutomaticKeepAlives;

  /// Whether to wrap each item in a `RepaintBoundary`.
  final bool? addRepaintBoundaries;

  /// Whether to wrap each item in an `IndexedSemantics`.
  final bool? addSemanticIndexes;

  /// The index the semantics of the first item start at.
  final int? semanticIndexOffset;

  /// A trama extra: the `Feed` whose items the grid shows (the name of the
  /// feed in the JSON).
  final Feed<Object?>? feed;

  /// The name of the [feed]; in a node read from a document, which has no
  /// [Feed], the name in the JSON.
  String? get feedName => feed?.name ?? _feedNames[this];

  /// A trama extra: how many items before the end `endReached` fires (and
  /// the next page of the [feed] loads); 3 when absent.
  final int? endReachedThreshold;

  /// Runs when the grid nears its end.
  final Action? onEndReached;

  /// Shown while the first page of the [feed] loads.
  final Widget? loading;

  /// Shown when the first page failed.
  final Widget? error;

  /// Shown when the feed ended without items.
  final Widget? empty;

  /// Shown after the last item, when the feed ended.
  final Widget? end;

  /// Shown after the items while the next page loads.
  final Widget? loadingMore;

  /// Shown after the items when the next page failed.
  final Widget? moreError;

  @override
  String get type => 'sliverGrid';

  @override
  void encode(NodeWriter w) => w
    ..variant(variant)
    ..value('gridDelegate', gridDelegate)
    ..config('crossAxisCount', crossAxisCount)
    ..config('mainAxisSpacing', mainAxisSpacing)
    ..config('crossAxisSpacing', crossAxisSpacing)
    ..config('childAspectRatio', childAspectRatio)
    ..config('maxCrossAxisExtent', maxCrossAxisExtent)
    ..config('addAutomaticKeepAlives', addAutomaticKeepAlives)
    ..config('addRepaintBoundaries', addRepaintBoundaries)
    ..config('addSemanticIndexes', addSemanticIndexes)
    ..config('semanticIndexOffset', semanticIndexOffset)
    ..config('feed', feed ?? _feedNames[this])
    ..config('endReachedThreshold', endReachedThreshold)
    ..event('endReached', onEndReached)
    ..slot('loading', loading)
    ..slot('error', error)
    ..slot('empty', empty)
    ..slot('end', end)
    ..slot('loadingMore', loadingMore)
    ..slot('moreError', moreError)
    ..children(children);
}

/// Flutter's `SliverPadding`: the `sliverPadding` component, insets a
/// sliver by [padding].
///
/// ```dart
/// SliverPadding(
///   padding: const EdgeInsets.all(16),
///   sliver: SliverList(children: [...]),
/// )
/// ```
final class SliverPadding extends TramaWidget {
  /// Flutter's `SliverPadding(...)`.
  const SliverPadding({super.key, required this.padding, this.sliver});

  /// Reads a `sliverPadding` node.
  factory SliverPadding.fromJson(NodeReader r) => SliverPadding(
    padding:
        r.wire(
          'padding',
          PropType.insets,
          EdgeInsets.of,
          required: true,
        ) ??
        EdgeInsets.zero,
    sliver: r.child(),
  );

  /// The space around the [sliver].
  final EdgeInsets padding;

  /// The sliver inside the padding.
  final Widget? sliver;

  @override
  String get type => 'sliverPadding';

  @override
  void encode(NodeWriter w) => w
    ..value('padding', padding)
    ..child(sliver);
}

/// Flutter's `SliverToBoxAdapter`: the `sliverToBoxAdapter` component,
/// puts a common widget inside a `CustomScrollView`.
///
/// ```dart
/// const SliverToBoxAdapter(child: Text('Today'))
/// ```
final class SliverToBoxAdapter extends TramaWidget {
  /// Flutter's `SliverToBoxAdapter(...)`.
  const SliverToBoxAdapter({super.key, this.child});

  /// Reads a `sliverToBoxAdapter` node.
  factory SliverToBoxAdapter.fromJson(NodeReader r) =>
      SliverToBoxAdapter(child: r.child());

  /// The widget inside the sliver.
  final Widget? child;

  @override
  String get type => 'sliverToBoxAdapter';

  @override
  void encode(NodeWriter w) => w.child(child);
}

/// Flutter's `SliverFillRemaining`: the `sliverFillRemaining` component, a
/// widget that fills the space left in the viewport, after the other
/// slivers.
///
/// ```dart
/// const SliverFillRemaining(
///   hasScrollBody: false,
///   child: Center(child: Text('No more orders')),
/// )
/// ```
final class SliverFillRemaining extends TramaWidget {
  /// Flutter's `SliverFillRemaining(...)`.
  const SliverFillRemaining({
    super.key,
    this.child,
    this.hasScrollBody,
    this.fillOverscroll,
  });

  /// Reads a `sliverFillRemaining` node.
  factory SliverFillRemaining.fromJson(NodeReader r) => SliverFillRemaining(
    hasScrollBody: r.config.boolean('hasScrollBody'),
    fillOverscroll: r.config.boolean('fillOverscroll'),
    child: r.child(),
  );

  /// The widget that fills the space.
  final Widget? child;

  /// Whether the [child] scrolls by itself and may extend beyond the
  /// viewport; true when absent.
  final bool? hasScrollBody;

  /// Whether the [child] also fills the overscroll area; false when
  /// absent.
  final bool? fillOverscroll;

  @override
  String get type => 'sliverFillRemaining';

  @override
  void encode(NodeWriter w) => w
    ..config('hasScrollBody', hasScrollBody)
    ..config('fillOverscroll', fillOverscroll)
    ..child(child);
}

/// Flutter's `SliverFixedExtentList`: the `sliverFixedExtentList`
/// component, a lazy list inside a `CustomScrollView` whose items all have
/// [itemExtent] along the scroll.
///
/// As `SliverList`, its children are built only when shown, and with
/// [feed] the next page loads near the end.
///
/// ```dart
/// SliverFixedExtentList(
///   itemExtent: 56,
///   children: [ForEach(orders, OrderTile.new, key: (o) => o['id'])],
/// )
/// ```
final class SliverFixedExtentList extends TramaWidget {
  /// Flutter's `SliverFixedExtentList.builder(...)`, built item by item.
  const SliverFixedExtentList({
    super.key,
    required this.itemExtent,
    this.children = const [],
    this.feed,
    this.endReachedThreshold,
    this.onEndReached,
    this.loading,
    this.error,
    this.empty,
    this.end,
    this.loadingMore,
    this.moreError,
  }) : variant = null,
       addAutomaticKeepAlives = null,
       addRepaintBoundaries = null,
       addSemanticIndexes = null;

  /// Flutter's `SliverFixedExtentList.list(...)`, written as
  /// `"variant": "list"`.
  const SliverFixedExtentList.list({
    super.key,
    required this.itemExtent,
    this.children = const [],
    this.addAutomaticKeepAlives,
    this.addRepaintBoundaries,
    this.addSemanticIndexes,
    this.feed,
    this.endReachedThreshold,
    this.onEndReached,
    this.loading,
    this.error,
    this.empty,
    this.end,
    this.loadingMore,
    this.moreError,
  }) : variant = 'list';

  /// Reads a `sliverFixedExtentList` node.
  factory SliverFixedExtentList.fromJson(NodeReader r) {
    final decoded = _DecodedFeed();
    final list = r.variant(const {'list'}) == 'list';
    final itemExtent = r.config.number('itemExtent', required: true) ?? 0;
    final children = r.children();
    final onEndReached = r.event('endReached');
    final loading = r.slot('loading');
    final error = r.slot('error');
    final empty = r.slot('empty');
    final end = r.slot('end');
    final loadingMore = r.slot('loadingMore');
    final moreError = r.slot('moreError');
    if (list) {
      return decoded.attach(
        SliverFixedExtentList.list(
          itemExtent: itemExtent,
          addAutomaticKeepAlives: r.config.boolean('addAutomaticKeepAlives'),
          addRepaintBoundaries: r.config.boolean('addRepaintBoundaries'),
          addSemanticIndexes: r.config.boolean('addSemanticIndexes'),
          feed: decoded.read(r),
          endReachedThreshold: r.config.integer('endReachedThreshold'),
          onEndReached: onEndReached,
          loading: loading,
          error: error,
          empty: empty,
          end: end,
          loadingMore: loadingMore,
          moreError: moreError,
          children: children,
        ),
      );
    }
    return decoded.attach(
      SliverFixedExtentList(
        itemExtent: itemExtent,
        feed: decoded.read(r),
        endReachedThreshold: r.config.integer('endReachedThreshold'),
        onEndReached: onEndReached,
        loading: loading,
        error: error,
        empty: empty,
        end: end,
        loadingMore: loadingMore,
        moreError: moreError,
        children: children,
      ),
    );
  }

  /// The named constructor the widget was built with, as written in
  /// `"variant"` (`list`); `null` for the unnamed one.
  final String? variant;

  /// The extent of every item along the scroll.
  final double itemExtent;

  /// The items of the list.
  final List<Widget> children;

  /// Whether to wrap each item in an `AutomaticKeepAlive`.
  final bool? addAutomaticKeepAlives;

  /// Whether to wrap each item in a `RepaintBoundary`.
  final bool? addRepaintBoundaries;

  /// Whether to wrap each item in an `IndexedSemantics`.
  final bool? addSemanticIndexes;

  /// A trama extra: the `Feed` whose items the list shows (the name of the
  /// feed in the JSON).
  final Feed<Object?>? feed;

  /// The name of the [feed]; in a node read from a document, which has no
  /// [Feed], the name in the JSON.
  String? get feedName => feed?.name ?? _feedNames[this];

  /// A trama extra: how many items before the end `endReached` fires (and
  /// the next page of the [feed] loads); 3 when absent.
  final int? endReachedThreshold;

  /// Runs when the list nears its end.
  final Action? onEndReached;

  /// Shown while the first page of the [feed] loads.
  final Widget? loading;

  /// Shown when the first page failed.
  final Widget? error;

  /// Shown when the feed ended without items.
  final Widget? empty;

  /// Shown after the last item, when the feed ended.
  final Widget? end;

  /// Shown after the items while the next page loads.
  final Widget? loadingMore;

  /// Shown after the items when the next page failed.
  final Widget? moreError;

  @override
  String get type => 'sliverFixedExtentList';

  @override
  void encode(NodeWriter w) => w
    ..variant(variant)
    ..config('itemExtent', itemExtent)
    ..config('addAutomaticKeepAlives', addAutomaticKeepAlives)
    ..config('addRepaintBoundaries', addRepaintBoundaries)
    ..config('addSemanticIndexes', addSemanticIndexes)
    ..config('feed', feed ?? _feedNames[this])
    ..config('endReachedThreshold', endReachedThreshold)
    ..event('endReached', onEndReached)
    ..slot('loading', loading)
    ..slot('error', error)
    ..slot('empty', empty)
    ..slot('end', end)
    ..slot('loadingMore', loadingMore)
    ..slot('moreError', moreError)
    ..children(children);
}

/// Flutter's `SliverMainAxisGroup`: the `sliverMainAxisGroup` component,
/// slivers in a group, one after the other; a pinned header inside the
/// group stays on screen only while the group does.
///
/// ```dart
/// SliverMainAxisGroup(
///   slivers: [
///     const PinnedHeaderSliver(child: Text('Today')),
///     SliverList(children: [...]),
///   ],
/// )
/// ```
final class SliverMainAxisGroup extends TramaWidget {
  /// Flutter's `SliverMainAxisGroup(...)`.
  const SliverMainAxisGroup({super.key, required this.slivers});

  /// Reads a `sliverMainAxisGroup` node.
  factory SliverMainAxisGroup.fromJson(NodeReader r) =>
      SliverMainAxisGroup(slivers: r.children());

  /// The slivers of the group.
  final List<Widget> slivers;

  @override
  String get type => 'sliverMainAxisGroup';

  @override
  void encode(NodeWriter w) => w.children(slivers);
}

/// Flutter's `SliverSafeArea`: the `sliverSafeArea` component, insets a
/// sliver so the notches and the system bars do not cover it.
///
/// ```dart
/// SliverSafeArea(top: false, sliver: SliverList(children: [...]))
/// ```
final class SliverSafeArea extends TramaWidget {
  /// Flutter's `SliverSafeArea(...)`.
  const SliverSafeArea({
    super.key,
    this.left,
    this.top,
    this.right,
    this.bottom,
    this.minimum,
    required this.sliver,
  });

  /// Reads a `sliverSafeArea` node.
  factory SliverSafeArea.fromJson(NodeReader r) => SliverSafeArea(
    left: r.config.boolean('left'),
    top: r.config.boolean('top'),
    right: r.config.boolean('right'),
    bottom: r.config.boolean('bottom'),
    minimum: r.insets('minimum'),
    sliver: r.child() ?? const NoWidget(),
  );

  /// Whether to avoid the system on the left; true when absent.
  final bool? left;

  /// Whether to avoid the system at the top; true when absent.
  final bool? top;

  /// Whether to avoid the system on the right; true when absent.
  final bool? right;

  /// Whether to avoid the system at the bottom; true when absent.
  final bool? bottom;

  /// The least padding on each side.
  final EdgeInsets? minimum;

  /// The sliver inside the safe area.
  final Widget sliver;

  @override
  String get type => 'sliverSafeArea';

  @override
  void encode(NodeWriter w) => w
    ..config('left', left)
    ..config('top', top)
    ..config('right', right)
    ..config('bottom', bottom)
    ..value('minimum', minimum)
    ..child(sliver);
}

/// Flutter's `SliverVisibility`: the `sliverVisibility` component, shows
/// or hides a sliver, with [replacementSliver] in its place while hidden.
///
/// ```dart
/// SliverVisibility(
///   visible: hasOrders,
///   replacementSliver: const SliverToBoxAdapter(child: Text('No orders')),
///   sliver: SliverList(children: [...]),
/// )
/// ```
final class SliverVisibility extends TramaWidget {
  /// Flutter's `SliverVisibility(...)`.
  const SliverVisibility({
    super.key,
    required this.sliver,
    this.replacementSliver,
    this.visible,
    this.maintainState,
    this.maintainAnimation,
    this.maintainSize,
    this.maintainSemantics,
    this.maintainInteractivity,
  }) : variant = null;

  /// Flutter's `SliverVisibility.maintain(...)`, written as
  /// `"variant": "maintain"`: the hidden sliver keeps its state, size,
  /// semantics and interactivity.
  const SliverVisibility.maintain({
    super.key,
    required this.sliver,
    this.replacementSliver,
    this.visible,
  }) : variant = 'maintain',
       maintainState = null,
       maintainAnimation = null,
       maintainSize = null,
       maintainSemantics = null,
       maintainInteractivity = null;

  /// Reads a `sliverVisibility` node.
  factory SliverVisibility.fromJson(NodeReader r) {
    final maintain = r.variant(const {'maintain'}) == 'maintain';
    final visible = r.boolean('visible');
    final replacementSliver = r.slot('replacementSliver');
    final sliver = r.child() ?? const NoWidget();
    if (maintain) {
      return SliverVisibility.maintain(
        visible: visible,
        replacementSliver: replacementSliver,
        sliver: sliver,
      );
    }
    return SliverVisibility(
      visible: visible,
      maintainState: r.config.boolean('maintainState'),
      maintainAnimation: r.config.boolean('maintainAnimation'),
      maintainSize: r.config.boolean('maintainSize'),
      maintainSemantics: r.config.boolean('maintainSemantics'),
      maintainInteractivity: r.config.boolean('maintainInteractivity'),
      replacementSliver: replacementSliver,
      sliver: sliver,
    );
  }

  /// The named constructor the widget was built with, as written in
  /// `"variant"` (`maintain`); `null` for the unnamed one.
  final String? variant;

  /// The sliver shown or hidden.
  final Widget sliver;

  /// The sliver shown in place of [sliver] while hidden, when nothing is
  /// maintained; an empty sliver when absent.
  final Widget? replacementSliver;

  /// Whether the [sliver] shows; true when absent.
  final Value<bool>? visible;

  /// Whether the hidden [sliver] keeps its state.
  final bool? maintainState;

  /// Whether the hidden [sliver] keeps its animations running.
  final bool? maintainAnimation;

  /// Whether the hidden [sliver] keeps its size.
  final bool? maintainSize;

  /// Whether the hidden [sliver] keeps its semantics.
  final bool? maintainSemantics;

  /// Whether the hidden [sliver] still takes taps.
  final bool? maintainInteractivity;

  @override
  String get type => 'sliverVisibility';

  @override
  void encode(NodeWriter w) => w
    ..variant(variant)
    ..value('visible', visible)
    ..config('maintainState', maintainState)
    ..config('maintainAnimation', maintainAnimation)
    ..config('maintainSize', maintainSize)
    ..config('maintainSemantics', maintainSemantics)
    ..config('maintainInteractivity', maintainInteractivity)
    ..slot('replacementSliver', replacementSliver)
    ..child(sliver);
}

/// Flutter's `PinnedHeaderSliver`: the `pinnedHeaderSliver` component, a
/// header that stays at the top of the viewport while the slivers after it
/// scroll under it.
///
/// ```dart
/// const PinnedHeaderSliver(child: Text('Orders'))
/// ```
final class PinnedHeaderSliver extends TramaWidget {
  /// Flutter's `PinnedHeaderSliver(...)`.
  const PinnedHeaderSliver({super.key, this.child});

  /// Reads a `pinnedHeaderSliver` node.
  factory PinnedHeaderSliver.fromJson(NodeReader r) =>
      PinnedHeaderSliver(child: r.child());

  /// The header.
  final Widget? child;

  @override
  String get type => 'pinnedHeaderSliver';

  @override
  void encode(NodeWriter w) => w.child(child);
}

/// Flutter's `SliverAppBar`: the `sliverAppBar` component, an app bar of
/// Material inside a `CustomScrollView` that collapses, floats or stays
/// pinned as the list scrolls.
///
/// The variants `medium` and `large` are pinned by default, with the
/// collapsing title of Material 3. [onStretchTrigger] holds the stretch
/// until its steps end.
///
/// ```dart
/// const SliverAppBar(pinned: true, expandedHeight: 200, title: Text('Orders'))
/// ```
final class SliverAppBar extends TramaWidget {
  /// Flutter's `SliverAppBar(...)`.
  const SliverAppBar({
    Key? key,
    Widget? leading,
    bool? automaticallyImplyLeading,
    Widget? title,
    List<Widget>? actions,
    bool? automaticallyImplyActions,
    Widget? flexibleSpace,
    Widget? bottom,
    double? elevation,
    double? scrolledUnderElevation,
    Color? shadowColor,
    Color? surfaceTintColor,
    bool? forceElevated,
    Color? backgroundColor,
    Color? foregroundColor,
    IconThemeData? iconTheme,
    IconThemeData? actionsIconTheme,
    bool? primary,
    bool? centerTitle,
    bool? excludeHeaderSemantics,
    double? titleSpacing,
    double? collapsedHeight,
    double? expandedHeight,
    bool? floating,
    bool? pinned,
    bool? snap,
    bool? stretch,
    double? stretchTriggerOffset,
    Action? onStretchTrigger,
    ShapeBorder? shape,
    double? toolbarHeight,
    double? leadingWidth,
    TextStyle? toolbarTextStyle,
    TextStyle? titleTextStyle,
    SystemUiOverlayStyle? systemOverlayStyle,
    bool? forceMaterialTransparency,
    bool? useDefaultSemanticsOrder,
    Clip? clipBehavior,
    EdgeInsets? actionsPadding,
  }) : this._(
         null,
         key: key,
         leading: leading,
         automaticallyImplyLeading: automaticallyImplyLeading,
         title: title,
         actions: actions,
         automaticallyImplyActions: automaticallyImplyActions,
         flexibleSpace: flexibleSpace,
         bottom: bottom,
         elevation: elevation,
         scrolledUnderElevation: scrolledUnderElevation,
         shadowColor: shadowColor,
         surfaceTintColor: surfaceTintColor,
         forceElevated: forceElevated,
         backgroundColor: backgroundColor,
         foregroundColor: foregroundColor,
         iconTheme: iconTheme,
         actionsIconTheme: actionsIconTheme,
         primary: primary,
         centerTitle: centerTitle,
         excludeHeaderSemantics: excludeHeaderSemantics,
         titleSpacing: titleSpacing,
         collapsedHeight: collapsedHeight,
         expandedHeight: expandedHeight,
         floating: floating,
         pinned: pinned,
         snap: snap,
         stretch: stretch,
         stretchTriggerOffset: stretchTriggerOffset,
         onStretchTrigger: onStretchTrigger,
         shape: shape,
         toolbarHeight: toolbarHeight,
         leadingWidth: leadingWidth,
         toolbarTextStyle: toolbarTextStyle,
         titleTextStyle: titleTextStyle,
         systemOverlayStyle: systemOverlayStyle,
         forceMaterialTransparency: forceMaterialTransparency,
         useDefaultSemanticsOrder: useDefaultSemanticsOrder,
         clipBehavior: clipBehavior,
         actionsPadding: actionsPadding,
       );

  /// Flutter's `SliverAppBar.medium(...)`, written as
  /// `"variant": "medium"`.
  const SliverAppBar.medium({
    Key? key,
    Widget? leading,
    bool? automaticallyImplyLeading,
    Widget? title,
    List<Widget>? actions,
    bool? automaticallyImplyActions,
    Widget? flexibleSpace,
    Widget? bottom,
    double? elevation,
    double? scrolledUnderElevation,
    Color? shadowColor,
    Color? surfaceTintColor,
    bool? forceElevated,
    Color? backgroundColor,
    Color? foregroundColor,
    IconThemeData? iconTheme,
    IconThemeData? actionsIconTheme,
    bool? primary,
    bool? centerTitle,
    bool? excludeHeaderSemantics,
    double? titleSpacing,
    double? collapsedHeight,
    double? expandedHeight,
    bool? floating,
    bool? pinned,
    bool? snap,
    bool? stretch,
    double? stretchTriggerOffset,
    Action? onStretchTrigger,
    ShapeBorder? shape,
    double? toolbarHeight,
    double? leadingWidth,
    TextStyle? toolbarTextStyle,
    TextStyle? titleTextStyle,
    SystemUiOverlayStyle? systemOverlayStyle,
    bool? forceMaterialTransparency,
    bool? useDefaultSemanticsOrder,
    Clip? clipBehavior,
    EdgeInsets? actionsPadding,
  }) : this._(
         'medium',
         key: key,
         leading: leading,
         automaticallyImplyLeading: automaticallyImplyLeading,
         title: title,
         actions: actions,
         automaticallyImplyActions: automaticallyImplyActions,
         flexibleSpace: flexibleSpace,
         bottom: bottom,
         elevation: elevation,
         scrolledUnderElevation: scrolledUnderElevation,
         shadowColor: shadowColor,
         surfaceTintColor: surfaceTintColor,
         forceElevated: forceElevated,
         backgroundColor: backgroundColor,
         foregroundColor: foregroundColor,
         iconTheme: iconTheme,
         actionsIconTheme: actionsIconTheme,
         primary: primary,
         centerTitle: centerTitle,
         excludeHeaderSemantics: excludeHeaderSemantics,
         titleSpacing: titleSpacing,
         collapsedHeight: collapsedHeight,
         expandedHeight: expandedHeight,
         floating: floating,
         pinned: pinned,
         snap: snap,
         stretch: stretch,
         stretchTriggerOffset: stretchTriggerOffset,
         onStretchTrigger: onStretchTrigger,
         shape: shape,
         toolbarHeight: toolbarHeight,
         leadingWidth: leadingWidth,
         toolbarTextStyle: toolbarTextStyle,
         titleTextStyle: titleTextStyle,
         systemOverlayStyle: systemOverlayStyle,
         forceMaterialTransparency: forceMaterialTransparency,
         useDefaultSemanticsOrder: useDefaultSemanticsOrder,
         clipBehavior: clipBehavior,
         actionsPadding: actionsPadding,
       );

  /// Flutter's `SliverAppBar.large(...)`, written as `"variant": "large"`.
  const SliverAppBar.large({
    Key? key,
    Widget? leading,
    bool? automaticallyImplyLeading,
    Widget? title,
    List<Widget>? actions,
    bool? automaticallyImplyActions,
    Widget? flexibleSpace,
    Widget? bottom,
    double? elevation,
    double? scrolledUnderElevation,
    Color? shadowColor,
    Color? surfaceTintColor,
    bool? forceElevated,
    Color? backgroundColor,
    Color? foregroundColor,
    IconThemeData? iconTheme,
    IconThemeData? actionsIconTheme,
    bool? primary,
    bool? centerTitle,
    bool? excludeHeaderSemantics,
    double? titleSpacing,
    double? collapsedHeight,
    double? expandedHeight,
    bool? floating,
    bool? pinned,
    bool? snap,
    bool? stretch,
    double? stretchTriggerOffset,
    Action? onStretchTrigger,
    ShapeBorder? shape,
    double? toolbarHeight,
    double? leadingWidth,
    TextStyle? toolbarTextStyle,
    TextStyle? titleTextStyle,
    SystemUiOverlayStyle? systemOverlayStyle,
    bool? forceMaterialTransparency,
    bool? useDefaultSemanticsOrder,
    Clip? clipBehavior,
    EdgeInsets? actionsPadding,
  }) : this._(
         'large',
         key: key,
         leading: leading,
         automaticallyImplyLeading: automaticallyImplyLeading,
         title: title,
         actions: actions,
         automaticallyImplyActions: automaticallyImplyActions,
         flexibleSpace: flexibleSpace,
         bottom: bottom,
         elevation: elevation,
         scrolledUnderElevation: scrolledUnderElevation,
         shadowColor: shadowColor,
         surfaceTintColor: surfaceTintColor,
         forceElevated: forceElevated,
         backgroundColor: backgroundColor,
         foregroundColor: foregroundColor,
         iconTheme: iconTheme,
         actionsIconTheme: actionsIconTheme,
         primary: primary,
         centerTitle: centerTitle,
         excludeHeaderSemantics: excludeHeaderSemantics,
         titleSpacing: titleSpacing,
         collapsedHeight: collapsedHeight,
         expandedHeight: expandedHeight,
         floating: floating,
         pinned: pinned,
         snap: snap,
         stretch: stretch,
         stretchTriggerOffset: stretchTriggerOffset,
         onStretchTrigger: onStretchTrigger,
         shape: shape,
         toolbarHeight: toolbarHeight,
         leadingWidth: leadingWidth,
         toolbarTextStyle: toolbarTextStyle,
         titleTextStyle: titleTextStyle,
         systemOverlayStyle: systemOverlayStyle,
         forceMaterialTransparency: forceMaterialTransparency,
         useDefaultSemanticsOrder: useDefaultSemanticsOrder,
         clipBehavior: clipBehavior,
         actionsPadding: actionsPadding,
       );

  const SliverAppBar._(
    this.variant, {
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
    this.forceElevated,
    this.backgroundColor,
    this.foregroundColor,
    this.iconTheme,
    this.actionsIconTheme,
    this.primary,
    this.centerTitle,
    this.excludeHeaderSemantics,
    this.titleSpacing,
    this.collapsedHeight,
    this.expandedHeight,
    this.floating,
    this.pinned,
    this.snap,
    this.stretch,
    this.stretchTriggerOffset,
    this.onStretchTrigger,
    this.shape,
    this.toolbarHeight,
    this.leadingWidth,
    this.toolbarTextStyle,
    this.titleTextStyle,
    this.systemOverlayStyle,
    this.forceMaterialTransparency,
    this.useDefaultSemanticsOrder,
    this.clipBehavior,
    this.actionsPadding,
  });

  /// Reads a `sliverAppBar` node.
  factory SliverAppBar.fromJson(NodeReader r) => SliverAppBar._(
    switch (r.variant(const {'medium', 'large'})) {
      final variant? when variant == 'medium' || variant == 'large' => variant,
      _ => null,
    },
    automaticallyImplyLeading: r.config.boolean('automaticallyImplyLeading'),
    automaticallyImplyActions: r.config.boolean('automaticallyImplyActions'),
    elevation: r.config.number('elevation'),
    scrolledUnderElevation: r.config.number('scrolledUnderElevation'),
    shadowColor: r.color('shadowColor'),
    surfaceTintColor: r.color('surfaceTintColor'),
    forceElevated: r.config.boolean('forceElevated'),
    backgroundColor: r.color('backgroundColor'),
    foregroundColor: r.color('foregroundColor'),
    iconTheme: r.iconTheme('iconTheme'),
    actionsIconTheme: r.iconTheme('actionsIconTheme'),
    primary: r.config.boolean('primary'),
    centerTitle: r.config.boolean('centerTitle'),
    excludeHeaderSemantics: r.config.boolean('excludeHeaderSemantics'),
    titleSpacing: r.config.number('titleSpacing'),
    collapsedHeight: r.config.number('collapsedHeight'),
    expandedHeight: r.config.number('expandedHeight'),
    floating: r.config.boolean('floating'),
    pinned: r.config.boolean('pinned'),
    snap: r.config.boolean('snap'),
    stretch: r.config.boolean('stretch'),
    stretchTriggerOffset: r.config.number('stretchTriggerOffset'),
    shape: r.shape('shape'),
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
    onStretchTrigger: r.event('stretchTrigger'),
    leading: r.slot('leading'),
    title: r.slot('title'),
    flexibleSpace: r.slot('flexibleSpace'),
    bottom: r.slot('bottom'),
    actions: r.listSlot('actions'),
  );

  /// The named constructor the widget was built with, as written in
  /// `"variant"` (`medium`, `large`); `null` for the unnamed one.
  final String? variant;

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

  /// The widget stacked behind the toolbar, as tall as the bar.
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

  /// Whether to show the shadow even when nothing scrolls under the bar.
  final bool? forceElevated;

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

  /// The height of the bar when collapsed.
  final double? collapsedHeight;

  /// The height of the bar when fully expanded.
  final double? expandedHeight;

  /// Whether the bar shows as soon as the user scrolls back towards it.
  final bool? floating;

  /// Whether the bar stays at the top of the scroll view.
  final bool? pinned;

  /// Whether a [floating] bar snaps into view.
  final bool? snap;

  /// Whether the bar stretches to fill the overscroll.
  final bool? stretch;

  /// How far to overscroll to fire [onStretchTrigger]; 100 when absent.
  final double? stretchTriggerOffset;

  /// Runs when the user overscrolls past [stretchTriggerOffset]; the
  /// stretch holds until its steps end.
  final Action? onStretchTrigger;

  /// The shape of the bar.
  final ShapeBorder? shape;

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

  @override
  String get type => 'sliverAppBar';

  @override
  void encode(NodeWriter w) => w
    ..variant(variant)
    ..config('automaticallyImplyLeading', automaticallyImplyLeading)
    ..config('automaticallyImplyActions', automaticallyImplyActions)
    ..config('elevation', elevation)
    ..config('scrolledUnderElevation', scrolledUnderElevation)
    ..value('shadowColor', shadowColor)
    ..value('surfaceTintColor', surfaceTintColor)
    ..config('forceElevated', forceElevated)
    ..value('backgroundColor', backgroundColor)
    ..value('foregroundColor', foregroundColor)
    ..value('iconTheme', iconTheme)
    ..value('actionsIconTheme', actionsIconTheme)
    ..config('primary', primary)
    ..config('centerTitle', centerTitle)
    ..config('excludeHeaderSemantics', excludeHeaderSemantics)
    ..config('titleSpacing', titleSpacing)
    ..config('collapsedHeight', collapsedHeight)
    ..config('expandedHeight', expandedHeight)
    ..config('floating', floating)
    ..config('pinned', pinned)
    ..config('snap', snap)
    ..config('stretch', stretch)
    ..config('stretchTriggerOffset', stretchTriggerOffset)
    ..value('shape', shape)
    ..config('toolbarHeight', toolbarHeight)
    ..config('leadingWidth', leadingWidth)
    ..value('toolbarTextStyle', toolbarTextStyle)
    ..value('titleTextStyle', titleTextStyle)
    ..value('systemOverlayStyle', systemOverlayStyle)
    ..config('forceMaterialTransparency', forceMaterialTransparency)
    ..config('useDefaultSemanticsOrder', useDefaultSemanticsOrder)
    ..config('clipBehavior', clipBehavior)
    ..value('actionsPadding', actionsPadding)
    ..event('stretchTrigger', onStretchTrigger)
    ..slot('leading', leading)
    ..slot('title', title)
    ..slot('flexibleSpace', flexibleSpace)
    ..slot('bottom', bottom)
    ..listSlot('actions', actions);
}

/// Flutter's `RefreshIndicator`: the `refreshIndicator` component, pull to
/// refresh: the spinner stays until the steps of [onRefresh] end, as the
/// `Future` of `onRefresh` in Flutter.
///
/// The variant `adaptive` shows the Cupertino spinner on iOS and macOS;
/// `noSpinner` shows none and reports the status with [onStatusChange].
/// Its method `show` pulls it by code.
///
/// ```dart
/// RefreshIndicator(onRefresh: orders.refresh(), child: ListView(...))
/// ```
final class RefreshIndicator extends TramaWidget {
  /// Flutter's `RefreshIndicator(...)`.
  const RefreshIndicator({
    Key? key,
    double? displacement,
    double? edgeOffset,
    Action? onRefresh,
    Color? color,
    Color? backgroundColor,
    String? semanticsLabel,
    String? semanticsValue,
    double? strokeWidth,
    RefreshIndicatorTriggerMode? triggerMode,
    double? elevation,
    required Widget child,
  }) : this._(
         null,
         key: key,
         displacement: displacement,
         edgeOffset: edgeOffset,
         onRefresh: onRefresh,
         color: color,
         backgroundColor: backgroundColor,
         semanticsLabel: semanticsLabel,
         semanticsValue: semanticsValue,
         strokeWidth: strokeWidth,
         triggerMode: triggerMode,
         elevation: elevation,
         child: child,
       );

  /// Flutter's `RefreshIndicator.adaptive(...)`, written as
  /// `"variant": "adaptive"`: the Cupertino spinner on iOS and macOS.
  const RefreshIndicator.adaptive({
    Key? key,
    double? displacement,
    double? edgeOffset,
    Action? onRefresh,
    Color? color,
    Color? backgroundColor,
    String? semanticsLabel,
    String? semanticsValue,
    double? strokeWidth,
    RefreshIndicatorTriggerMode? triggerMode,
    double? elevation,
    required Widget child,
  }) : this._(
         'adaptive',
         key: key,
         displacement: displacement,
         edgeOffset: edgeOffset,
         onRefresh: onRefresh,
         color: color,
         backgroundColor: backgroundColor,
         semanticsLabel: semanticsLabel,
         semanticsValue: semanticsValue,
         strokeWidth: strokeWidth,
         triggerMode: triggerMode,
         elevation: elevation,
         child: child,
       );

  /// Flutter's `RefreshIndicator.noSpinner(...)`, written as
  /// `"variant": "noSpinner"`: no spinner, the status goes to
  /// [onStatusChange].
  const RefreshIndicator.noSpinner({
    Key? key,
    Action? onRefresh,
    Action? onStatusChange,
    String? semanticsLabel,
    String? semanticsValue,
    RefreshIndicatorTriggerMode? triggerMode,
    double? elevation,
    required Widget child,
  }) : this._(
         'noSpinner',
         key: key,
         onRefresh: onRefresh,
         onStatusChange: onStatusChange,
         semanticsLabel: semanticsLabel,
         semanticsValue: semanticsValue,
         triggerMode: triggerMode,
         elevation: elevation,
         child: child,
       );

  const RefreshIndicator._(
    this.variant, {
    super.key,
    this.displacement,
    this.edgeOffset,
    this.onRefresh,
    this.color,
    this.backgroundColor,
    this.semanticsLabel,
    this.semanticsValue,
    this.strokeWidth,
    this.triggerMode,
    this.elevation,
    required this.child,
    this.onStatusChange,
  });

  /// Reads a `refreshIndicator` node.
  factory RefreshIndicator.fromJson(NodeReader r) {
    final variant = r.variant(const {'adaptive', 'noSpinner'});
    final onRefresh = r.event('refresh');
    final onStatusChange = r.event('statusChange');
    final child = r.child() ?? const NoWidget();
    if (variant == 'noSpinner') {
      return RefreshIndicator.noSpinner(
        onRefresh: onRefresh,
        onStatusChange: onStatusChange,
        semanticsLabel: r.text('semanticsLabel'),
        semanticsValue: r.text('semanticsValue'),
        triggerMode: r.config.enumValue(
          'triggerMode',
          RefreshIndicatorTriggerMode.values,
        ),
        elevation: r.config.number('elevation'),
        child: child,
      );
    }
    return RefreshIndicator._(
      variant == 'adaptive' ? variant : null,
      displacement: r.config.number('displacement'),
      edgeOffset: r.config.number('edgeOffset'),
      onRefresh: onRefresh,
      color: r.color('color'),
      backgroundColor: r.color('backgroundColor'),
      semanticsLabel: r.text('semanticsLabel'),
      semanticsValue: r.text('semanticsValue'),
      strokeWidth: r.config.number('strokeWidth'),
      triggerMode: r.config.enumValue(
        'triggerMode',
        RefreshIndicatorTriggerMode.values,
      ),
      elevation: r.config.number('elevation'),
      child: child,
    );
  }

  /// The named constructor the widget was built with, as written in
  /// `"variant"` (`adaptive`, `noSpinner`); `null` for the unnamed one.
  final String? variant;

  /// Where the spinner settles, from the top or bottom of the [child];
  /// 40 when absent.
  final double? displacement;

  /// Where the spinner starts to show; 0 when absent.
  final double? edgeOffset;

  /// Runs when the user pulls far enough; the spinner stays until its
  /// steps end.
  final Action? onRefresh;

  /// The color of the spinner.
  final Color? color;

  /// The background color of the spinner.
  final Color? backgroundColor;

  /// The semantics label of the spinner.
  final String? semanticsLabel;

  /// The semantics value of the spinner.
  final String? semanticsValue;

  /// The width of the stroke of the spinner.
  final double? strokeWidth;

  /// Where the pull may start: `onEdge` (default) or `anywhere`.
  final RefreshIndicatorTriggerMode? triggerMode;

  /// The elevation of the spinner; 2 when absent.
  final double? elevation;

  /// The scrollable that is pulled.
  final Widget child;

  /// Runs when the status of [RefreshIndicator.noSpinner] changes; `event`
  /// is its name (`drag`, `armed`, `snap`, `refresh`, `done`, `canceled`)
  /// or `null`.
  final Action? onStatusChange;

  @override
  String get type => 'refreshIndicator';

  @override
  Map<String, MethodSpec> get methods => const {
    'show': MethodSpec(args: {'atTop': Prop(PropType.boolean)}),
  };

  @override
  void encode(NodeWriter w) => w
    ..variant(variant)
    ..config('displacement', displacement)
    ..config('edgeOffset', edgeOffset)
    ..value('color', color)
    ..value('backgroundColor', backgroundColor)
    ..text('semanticsLabel', semanticsLabel)
    ..text('semanticsValue', semanticsValue)
    ..config('strokeWidth', strokeWidth)
    ..config('triggerMode', triggerMode)
    ..config('elevation', elevation)
    ..event('refresh', onRefresh)
    ..event('statusChange', onStatusChange)
    ..child(child);
}
