// Group (d) of the component split: animation, gestures and semantics. The
// nodes of the group live here; their builders in
// packages/trama_components/lib/src/components/interaction.dart.

import 'package:trama_core/authoring.dart' show failAuthoring;
import 'package:trama_core/widgets.dart';

import '../enums.dart';

/// The components of this group, by their `fromJson`, for `basicCatalog`.
const interactionNodes = <NodeDecoder>[
  AnimatedContainer.fromJson,
  AnimatedCrossFade.fromJson,
  AnimatedOpacity.fromJson,
  AnimatedSize.fromJson,
  AnimatedSwitcher.fromJson,
  Hero.fromJson,
  GestureDetector.fromJson,
  PopScope.fromJson,
  Semantics.fromJson,
  InkWell.fromJson,
  Tooltip.fromJson,
];

/// The methods of the components that take the focus.
const _focusMethods = {'requestFocus': MethodSpec(), 'unfocus': MethodSpec()};

/// The type of a prop with one of the [values] of a Dart enum, to read a
/// required one that the node leaves out (`r.enumValue` gives `null`
/// then, and the field cannot be `null`).
PropType _oneOf(List<Enum> values) =>
    PropType.oneOf([for (final value in values) value.name]);

/// The kinds of pointer named in the JSON list [names], in its order.
Set<PointerDeviceKind>? _deviceKinds(List<Object?>? names) => switch (names) {
  final names? => {
    for (final name in names)
      for (final kind in PointerDeviceKind.values)
        if (kind.name == name) kind,
  },
  null => null,
};

/// The texts of the JSON list [names].
Set<String>? _names(List<Object?>? names) => switch (names) {
  final names? => {...names.whereType<String>()},
  null => null,
};

/// Flutter's `AnimatedContainer`: the `animatedContainer` component, a
/// `container` that animates the change of its props.
///
/// ```dart
/// AnimatedContainer(
///   duration: const Duration(milliseconds: 300),
///   curve: Curves.easeOut,
///   height: when(open, const .literal(200), const .literal(64)),
///   child: const Text('A'),
/// )
/// ```
///
/// As in Flutter, [color] and [decoration] do not go together: put the
/// color in `BoxDecoration(color: ...)`.
final class AnimatedContainer extends TramaWidget {
  /// Flutter's `AnimatedContainer(...)`.
  const AnimatedContainer({
    super.key,
    this.alignment,
    this.padding,
    this.color,
    this.decoration,
    this.foregroundDecoration,
    this.width,
    this.height,
    this.constraints,
    this.margin,
    this.transform,
    this.transformAlignment,
    this.child,
    this.clipBehavior,
    this.curve,
    required this.duration,
    this.onEnd,
  });

  /// Reads an `animatedContainer` node.
  factory AnimatedContainer.fromJson(NodeReader r) => AnimatedContainer(
    alignment: r.alignment('alignment'),
    padding: r.insets('padding'),
    color: r.color('color'),
    decoration: r.boxDecoration('decoration'),
    foregroundDecoration: r.boxDecoration('foregroundDecoration'),
    width: r.number('width'),
    height: r.number('height'),
    constraints: r.constraints('constraints'),
    margin: r.insets('margin'),
    transform: r.value<List<double>>('transform', PropType.matrix4),
    transformAlignment: r.alignment('transformAlignment'),
    clipBehavior: r.config.enumValue('clipBehavior', Clip.values),
    curve: r.curve('curve'),
    duration: r.config.duration('duration', required: true) ?? Duration.zero,
    onEnd: r.event('end'),
    child: r.child(),
  );

  /// Align the `child` within the container.
  final Alignment? alignment;

  /// Empty space to inscribe inside the `decoration`.
  final EdgeInsets? padding;

  /// The `color` of Flutter.
  final Color? color;

  /// The decoration to paint behind the `child`.
  final BoxDecoration? decoration;

  /// The decoration to paint in front of the child.
  final BoxDecoration? foregroundDecoration;

  /// The `width` of Flutter.
  final Value<double>? width;

  /// The `height` of Flutter.
  final Value<double>? height;

  /// Additional constraints to apply to the child.
  final BoxConstraints? constraints;

  /// Empty space to surround the `decoration` and `child`.
  final EdgeInsets? margin;

  /// The transformation matrix to apply before painting the container.
  final Value<List<double>>? transform;

  /// The alignment of the origin, relative to the size of the container, if
  /// `transform` is specified.
  final Alignment? transformAlignment;

  /// The `child` contained by the container.
  final Widget? child;

  /// The clip behavior when `AnimatedContainer.decoration` is not null.
  final Clip? clipBehavior;

  /// The curve to apply when animating the parameters of this container.
  final Curve? curve;

  /// The duration over which to animate the parameters of this container.
  final Duration duration;

  /// Called every time an animation completes.
  final Action? onEnd;

  @override
  String get type => 'animatedContainer';

  @override
  void encode(NodeWriter w) {
    if (color != null && decoration != null) {
      failAuthoring(
        'Container with both color and decoration, which Flutter '
        'rejects too; put the color in BoxDecoration(color: ...)',
      );
    }
    w
      ..value('alignment', alignment)
      ..value('padding', padding)
      ..value('color', color)
      ..value('decoration', decoration)
      ..value('foregroundDecoration', foregroundDecoration)
      ..value('width', width)
      ..value('height', height)
      ..value('constraints', constraints)
      ..value('margin', margin)
      ..value('transform', transform)
      ..value('transformAlignment', transformAlignment)
      ..config('clipBehavior', clipBehavior)
      ..value('curve', curve)
      ..config('duration', duration)
      ..event('end', onEnd)
      ..child(child);
  }
}

/// Flutter's `AnimatedCrossFade`: the `animatedCrossFade` component, fades
/// between [firstChild] and [secondChild] by [crossFadeState].
///
/// ```dart
/// AnimatedCrossFade(
///   duration: const Duration(milliseconds: 200),
///   crossFadeState: when(open, const .literal(CrossFadeState.showSecond),
///       const .literal(CrossFadeState.showFirst)),
///   firstChild: const Text('A'),
///   secondChild: const Text('B'),
/// )
/// ```
final class AnimatedCrossFade extends TramaWidget {
  /// Flutter's `AnimatedCrossFade(...)`.
  const AnimatedCrossFade({
    super.key,
    required this.firstChild,
    required this.secondChild,
    this.firstCurve,
    this.secondCurve,
    this.sizeCurve,
    this.alignment,
    required this.crossFadeState,
    required this.duration,
    this.reverseDuration,
    this.excludeBottomFocus,
    this.clipBehavior,
    this.onEnd,
  });

  /// Reads an `animatedCrossFade` node.
  factory AnimatedCrossFade.fromJson(NodeReader r) => AnimatedCrossFade(
    firstCurve: r.curve('firstCurve'),
    secondCurve: r.curve('secondCurve'),
    sizeCurve: r.curve('sizeCurve'),
    alignment: r.alignment('alignment'),
    crossFadeState:
        r.enumValue(
          'crossFadeState',
          CrossFadeState.values,
          required: true,
        ) ??
        r.require<CrossFadeState>(
          'crossFadeState',
          _oneOf(CrossFadeState.values),
        ),
    duration: r.config.duration('duration', required: true) ?? Duration.zero,
    reverseDuration: r.config.duration('reverseDuration'),
    excludeBottomFocus: r.config.boolean('excludeBottomFocus'),
    clipBehavior: r.config.enumValue('clipBehavior', Clip.values),
    onEnd: r.event('end'),
    firstChild: r.slot('firstChild') ?? const NoWidget(),
    secondChild: r.slot('secondChild') ?? const NoWidget(),
  );

  /// The child that is visible when `crossFadeState` is
  /// `CrossFadeState.showFirst`.
  final Widget firstChild;

  /// The child that is visible when `crossFadeState` is
  /// `CrossFadeState.showSecond`.
  final Widget secondChild;

  /// The fade curve of the first child.
  final Curve? firstCurve;

  /// The fade curve of the second child.
  final Curve? secondCurve;

  /// The curve of the animation between the two children's sizes.
  final Curve? sizeCurve;

  /// How the children should be aligned while the size is animating.
  final Alignment? alignment;

  /// The child that will be shown when the animation has completed.
  final Value<CrossFadeState> crossFadeState;

  /// The duration of the whole orchestrated animation.
  final Duration duration;

  /// The duration of the whole orchestrated animation when running in reverse.
  final Duration? reverseDuration;

  /// When true, this is equivalent to wrapping the bottom widget with an
  /// `ExcludeFocus` widget while it is at the bottom of the cross-fade stack.
  final bool? excludeBottomFocus;

  /// Controls whether the content is clipped during the cross-fade transition.
  final Clip? clipBehavior;

  /// Called every time an animation completes.
  final Action? onEnd;

  @override
  String get type => 'animatedCrossFade';

  @override
  void encode(NodeWriter w) => w
    ..value('firstCurve', firstCurve)
    ..value('secondCurve', secondCurve)
    ..value('sizeCurve', sizeCurve)
    ..value('alignment', alignment)
    ..value('crossFadeState', crossFadeState)
    ..config('duration', duration)
    ..config('reverseDuration', reverseDuration)
    ..config('excludeBottomFocus', excludeBottomFocus)
    ..config('clipBehavior', clipBehavior)
    ..event('end', onEnd)
    ..slot('firstChild', firstChild)
    ..slot('secondChild', secondChild);
}

/// Flutter's `AnimatedOpacity`: the `animatedOpacity` component, animates
/// the change of the opacity of its child.
///
/// ```dart
/// AnimatedOpacity(
///   duration: const Duration(milliseconds: 200),
///   opacity: when(visible, const .literal(1), const .literal(0)),
///   child: const Text('A'),
/// )
/// ```
final class AnimatedOpacity extends TramaWidget {
  /// Flutter's `AnimatedOpacity(...)`.
  const AnimatedOpacity({
    super.key,
    this.child,
    required this.opacity,
    this.curve,
    required this.duration,
    this.onEnd,
    this.alwaysIncludeSemantics,
  });

  /// Reads an `animatedOpacity` node.
  factory AnimatedOpacity.fromJson(NodeReader r) => AnimatedOpacity(
    opacity: r.require<double>('opacity', PropType.number),
    curve: r.curve('curve'),
    duration: r.config.duration('duration', required: true) ?? Duration.zero,
    alwaysIncludeSemantics: r.config.boolean('alwaysIncludeSemantics'),
    onEnd: r.event('end'),
    child: r.child(),
  );

  /// The widget below this widget in the tree.
  final Widget? child;

  /// The target opacity.
  final Value<double> opacity;

  /// The curve to apply when animating the parameters of this container.
  final Curve? curve;

  /// The duration over which to animate the parameters of this container.
  final Duration duration;

  /// Called every time an animation completes.
  final Action? onEnd;

  /// Whether the semantic information of the children is always included.
  final bool? alwaysIncludeSemantics;

  @override
  String get type => 'animatedOpacity';

  @override
  void encode(NodeWriter w) => w
    ..value('opacity', opacity)
    ..value('curve', curve)
    ..config('duration', duration)
    ..config('alwaysIncludeSemantics', alwaysIncludeSemantics)
    ..event('end', onEnd)
    ..child(child);
}

/// Flutter's `AnimatedSize`: the `animatedSize` component, animates its
/// size when the size of its child changes.
///
/// ```dart
/// AnimatedSize(
///   duration: const Duration(milliseconds: 200),
///   child: Text(details.asText),
/// )
/// ```
final class AnimatedSize extends TramaWidget {
  /// Flutter's `AnimatedSize(...)`.
  const AnimatedSize({
    super.key,
    this.child,
    this.alignment,
    this.curve,
    required this.duration,
    this.reverseDuration,
    this.clipBehavior,
    this.onEnd,
  });

  /// Reads an `animatedSize` node.
  factory AnimatedSize.fromJson(NodeReader r) => AnimatedSize(
    alignment: r.alignment('alignment'),
    curve: r.curve('curve'),
    duration: r.config.duration('duration', required: true) ?? Duration.zero,
    reverseDuration: r.config.duration('reverseDuration'),
    clipBehavior: r.config.enumValue('clipBehavior', Clip.values),
    onEnd: r.event('end'),
    child: r.child(),
  );

  /// The widget below this widget in the tree.
  final Widget? child;

  /// The alignment of the child within the parent when the parent is not yet
  /// the same size as the child.
  final Alignment? alignment;

  /// The animation curve when transitioning this widget's size to match the
  /// child's size.
  final Curve? curve;

  /// The duration when transitioning this widget's size to match the child's
  /// size.
  final Duration duration;

  /// The duration when transitioning this widget's size to match the child's
  /// size when going in reverse.
  final Duration? reverseDuration;

  /// Defaults to `Clip.hardEdge`.
  final Clip? clipBehavior;

  /// Called every time an animation completes.
  final Action? onEnd;

  @override
  String get type => 'animatedSize';

  @override
  void encode(NodeWriter w) => w
    ..value('alignment', alignment)
    ..value('curve', curve)
    ..config('duration', duration)
    ..config('reverseDuration', reverseDuration)
    ..config('clipBehavior', clipBehavior)
    ..event('end', onEnd)
    ..child(child);
}

/// Flutter's `AnimatedSwitcher`: the `animatedSwitcher` component, fades
/// from the old child to the new one. It shows the first visible of its
/// children, so a child chosen by `if` (a `Visibility`), or the item of a
/// `ForEach` with a new key, counts as a new child. The node takes several
/// children: [child] may be a `ForEach`.
///
/// ```dart
/// AnimatedSwitcher(
///   duration: const Duration(milliseconds: 300),
///   child: Visibility(
///     visible: loading,
///     replacement: Text(total.asText),
///     child: const CircularProgressIndicator(),
///   ),
/// )
/// ```
final class AnimatedSwitcher extends TramaWidget {
  /// Flutter's `AnimatedSwitcher(...)`.
  const AnimatedSwitcher({
    super.key,
    this.child,
    required this.duration,
    this.reverseDuration,
    this.switchInCurve,
    this.switchOutCurve,
  }) : children = const [];

  const AnimatedSwitcher._decoded({
    required this.duration,
    this.reverseDuration,
    this.switchInCurve,
    this.switchOutCurve,
    required this.children,
  }) : child = null;

  /// Reads an `animatedSwitcher` node: its children go to [children].
  factory AnimatedSwitcher.fromJson(NodeReader r) => AnimatedSwitcher._decoded(
    duration: r.config.duration('duration', required: true) ?? Duration.zero,
    reverseDuration: r.config.duration('reverseDuration'),
    switchInCurve: r.curve('switchInCurve'),
    switchOutCurve: r.curve('switchOutCurve'),
    children: r.children(),
  );

  /// The current child widget to display.
  final Widget? child;

  /// The children of a node read back by [AnimatedSwitcher.fromJson]; the
  /// builder shows the first visible one. Empty in a widget a screen
  /// writes, which sets [child].
  final List<Widget> children;

  /// The duration of the transition from the old `child` value to the new one.
  final Duration duration;

  /// The duration of the transition from the new `child` value to the old one.
  final Duration? reverseDuration;

  /// The animation curve to use when transitioning in a new `child`.
  final Curve? switchInCurve;

  /// The animation curve to use when transitioning a previous `child` out.
  final Curve? switchOutCurve;

  @override
  String get type => 'animatedSwitcher';

  @override
  void encode(NodeWriter w) => w
    ..config('duration', duration)
    ..config('reverseDuration', reverseDuration)
    ..value('switchInCurve', switchInCurve)
    ..value('switchOutCurve', switchOutCurve)
    ..children([?child, ...children]);
}

/// Flutter's `Hero`: the `hero` component, flies its child to the hero with
/// the same [tag] on the next page. A node without `tag` uses its `id`.
///
/// ```dart
/// Hero(tag: concat(['product-', '$id']), child: Image.network(photo.asText))
/// ```
final class Hero extends TramaWidget {
  /// Flutter's `Hero(...)`.
  const Hero({
    super.key,
    required this.tag,
    this.transitionOnUserGestures,
    this.curve,
    this.reverseCurve,
    required this.child,
  });

  /// Reads a `hero` node.
  factory Hero.fromJson(NodeReader r) => Hero(
    tag: r.require<String>('tag', PropType.any),
    transitionOnUserGestures: r.config.boolean('transitionOnUserGestures'),
    curve: r.curve('curve'),
    reverseCurve: r.curve('reverseCurve'),
    child: r.child() ?? const NoWidget(),
  );

  /// The identifier for this particular hero: a constant
  /// (`.literal('logo')`) or an expression, so each item of a list has its
  /// own (`concat(['product-', '${item['id']}'])`).
  final Value<String> tag;

  /// Whether to perform the hero transition if the `PageRoute` transition was
  /// triggered by a user gesture, such as a back swipe on iOS.
  final bool? transitionOnUserGestures;

  /// The curve to use in the forward direction.
  final Curve? curve;

  /// The curve to use in the reverse direction.
  final Curve? reverseCurve;

  /// The widget subtree that will "fly" from one route to another during a
  /// `Navigator` push or pop transition.
  final Widget child;

  @override
  String get type => 'hero';

  @override
  void encode(NodeWriter w) => w
    ..value('tag', tag)
    ..config('transitionOnUserGestures', transitionOnUserGestures)
    ..value('curve', curve)
    ..value('reverseCurve', reverseCurve)
    ..child(child);
}

/// Flutter's `GestureDetector`: the `gestureDetector` component, makes its
/// child react to gestures. Every callback of Flutter is an event; the
/// details of the gesture come in `event` (positions and deltas as
/// `[x, y]`, velocities in pixels per second).
///
/// ```dart
/// GestureDetector(
///   onTap: Do.set(open, const .literal(true)),
///   child: const Text('A'),
/// )
/// ```
final class GestureDetector extends TramaWidget {
  /// Flutter's `GestureDetector(...)`.
  const GestureDetector({
    super.key,
    this.child,
    this.onTapDown,
    this.onTapUp,
    this.onTap,
    this.onTapMove,
    this.onTapCancel,
    this.onSecondaryTap,
    this.onSecondaryTapDown,
    this.onSecondaryTapUp,
    this.onSecondaryTapCancel,
    this.onTertiaryTapDown,
    this.onTertiaryTapUp,
    this.onTertiaryTapCancel,
    this.onDoubleTapDown,
    this.onDoubleTap,
    this.onDoubleTapCancel,
    this.onLongPressDown,
    this.onLongPressCancel,
    this.onLongPress,
    this.onLongPressStart,
    this.onLongPressMoveUpdate,
    this.onLongPressUp,
    this.onLongPressEnd,
    this.onSecondaryLongPressDown,
    this.onSecondaryLongPressCancel,
    this.onSecondaryLongPress,
    this.onSecondaryLongPressStart,
    this.onSecondaryLongPressMoveUpdate,
    this.onSecondaryLongPressUp,
    this.onSecondaryLongPressEnd,
    this.onTertiaryLongPressDown,
    this.onTertiaryLongPressCancel,
    this.onTertiaryLongPress,
    this.onTertiaryLongPressStart,
    this.onTertiaryLongPressMoveUpdate,
    this.onTertiaryLongPressUp,
    this.onTertiaryLongPressEnd,
    this.onVerticalDragDown,
    this.onVerticalDragStart,
    this.onVerticalDragUpdate,
    this.onVerticalDragEnd,
    this.onVerticalDragCancel,
    this.onHorizontalDragDown,
    this.onHorizontalDragStart,
    this.onHorizontalDragUpdate,
    this.onHorizontalDragEnd,
    this.onHorizontalDragCancel,
    this.onForcePressStart,
    this.onForcePressPeak,
    this.onForcePressUpdate,
    this.onForcePressEnd,
    this.onPanDown,
    this.onPanStart,
    this.onPanUpdate,
    this.onPanEnd,
    this.onPanCancel,
    this.onScaleStart,
    this.onScaleUpdate,
    this.onScaleEnd,
    this.behavior,
    this.excludeFromSemantics,
    this.dragStartBehavior,
    this.trackpadScrollCausesScale,
    this.trackpadScrollToScaleFactor,
    this.supportedDevices,
  });

  /// Reads a `gestureDetector` node.
  factory GestureDetector.fromJson(NodeReader r) => GestureDetector(
    behavior: r.config.enumValue('behavior', HitTestBehavior.values),
    excludeFromSemantics: r.config.boolean('excludeFromSemantics'),
    dragStartBehavior: r.config.enumValue(
      'dragStartBehavior',
      DragStartBehavior.values,
    ),
    trackpadScrollCausesScale: r.config.boolean('trackpadScrollCausesScale'),
    trackpadScrollToScaleFactor: r.config.numbers(
      'trackpadScrollToScaleFactor',
      PropType.offset,
    ),
    supportedDevices: _deviceKinds(r.config.list('supportedDevices')),
    onTapDown: r.event('tapDown'),
    onTapUp: r.event('tapUp'),
    onTap: r.event('tap'),
    onTapMove: r.event('tapMove'),
    onTapCancel: r.event('tapCancel'),
    onSecondaryTap: r.event('secondaryTap'),
    onSecondaryTapDown: r.event('secondaryTapDown'),
    onSecondaryTapUp: r.event('secondaryTapUp'),
    onSecondaryTapCancel: r.event('secondaryTapCancel'),
    onTertiaryTapDown: r.event('tertiaryTapDown'),
    onTertiaryTapUp: r.event('tertiaryTapUp'),
    onTertiaryTapCancel: r.event('tertiaryTapCancel'),
    onDoubleTapDown: r.event('doubleTapDown'),
    onDoubleTap: r.event('doubleTap'),
    onDoubleTapCancel: r.event('doubleTapCancel'),
    onLongPressDown: r.event('longPressDown'),
    onLongPressCancel: r.event('longPressCancel'),
    onLongPress: r.event('longPress'),
    onLongPressStart: r.event('longPressStart'),
    onLongPressMoveUpdate: r.event('longPressMoveUpdate'),
    onLongPressUp: r.event('longPressUp'),
    onLongPressEnd: r.event('longPressEnd'),
    onSecondaryLongPressDown: r.event('secondaryLongPressDown'),
    onSecondaryLongPressCancel: r.event('secondaryLongPressCancel'),
    onSecondaryLongPress: r.event('secondaryLongPress'),
    onSecondaryLongPressStart: r.event('secondaryLongPressStart'),
    onSecondaryLongPressMoveUpdate: r.event('secondaryLongPressMoveUpdate'),
    onSecondaryLongPressUp: r.event('secondaryLongPressUp'),
    onSecondaryLongPressEnd: r.event('secondaryLongPressEnd'),
    onTertiaryLongPressDown: r.event('tertiaryLongPressDown'),
    onTertiaryLongPressCancel: r.event('tertiaryLongPressCancel'),
    onTertiaryLongPress: r.event('tertiaryLongPress'),
    onTertiaryLongPressStart: r.event('tertiaryLongPressStart'),
    onTertiaryLongPressMoveUpdate: r.event('tertiaryLongPressMoveUpdate'),
    onTertiaryLongPressUp: r.event('tertiaryLongPressUp'),
    onTertiaryLongPressEnd: r.event('tertiaryLongPressEnd'),
    onVerticalDragDown: r.event('verticalDragDown'),
    onVerticalDragStart: r.event('verticalDragStart'),
    onVerticalDragUpdate: r.event('verticalDragUpdate'),
    onVerticalDragEnd: r.event('verticalDragEnd'),
    onVerticalDragCancel: r.event('verticalDragCancel'),
    onHorizontalDragDown: r.event('horizontalDragDown'),
    onHorizontalDragStart: r.event('horizontalDragStart'),
    onHorizontalDragUpdate: r.event('horizontalDragUpdate'),
    onHorizontalDragEnd: r.event('horizontalDragEnd'),
    onHorizontalDragCancel: r.event('horizontalDragCancel'),
    onForcePressStart: r.event('forcePressStart'),
    onForcePressPeak: r.event('forcePressPeak'),
    onForcePressUpdate: r.event('forcePressUpdate'),
    onForcePressEnd: r.event('forcePressEnd'),
    onPanDown: r.event('panDown'),
    onPanStart: r.event('panStart'),
    onPanUpdate: r.event('panUpdate'),
    onPanEnd: r.event('panEnd'),
    onPanCancel: r.event('panCancel'),
    onScaleStart: r.event('scaleStart'),
    onScaleUpdate: r.event('scaleUpdate'),
    onScaleEnd: r.event('scaleEnd'),
    child: r.child(),
  );

  /// The widget below this widget in the tree.
  final Widget? child;

  /// A pointer that might cause a tap with a primary button has contacted the
  /// screen at a particular location.
  final Action? onTapDown;

  /// A pointer that will trigger a tap with a primary button has stopped
  /// contacting the screen at a particular location.
  final Action? onTapUp;

  /// A tap with a primary button has occurred.
  final Action? onTap;

  /// A pointer that triggered a tap has moved.
  final Action? onTapMove;

  /// The pointer that previously triggered `onTapDown` will not end up causing
  /// a tap.
  final Action? onTapCancel;

  /// A tap with a secondary button has occurred.
  final Action? onSecondaryTap;

  /// A pointer that might cause a tap with a secondary button has contacted the
  /// screen at a particular location.
  final Action? onSecondaryTapDown;

  /// A pointer that will trigger a tap with a secondary button has stopped
  /// contacting the screen at a particular location.
  final Action? onSecondaryTapUp;

  /// The pointer that previously triggered `onSecondaryTapDown` will not end up
  /// causing a tap.
  final Action? onSecondaryTapCancel;

  /// A pointer that might cause a tap with a tertiary button has contacted the
  /// screen at a particular location.
  final Action? onTertiaryTapDown;

  /// A pointer that will trigger a tap with a tertiary button has stopped
  /// contacting the screen at a particular location.
  final Action? onTertiaryTapUp;

  /// The pointer that previously triggered `onTertiaryTapDown` will not end up
  /// causing a tap.
  final Action? onTertiaryTapCancel;

  /// A pointer that might cause a double tap has contacted the screen at a
  /// particular location.
  final Action? onDoubleTapDown;

  /// The user has tapped the screen with a primary button at the same location
  /// twice in quick succession.
  final Action? onDoubleTap;

  /// The pointer that previously triggered `onDoubleTapDown` will not end up
  /// causing a double tap.
  final Action? onDoubleTapCancel;

  /// The pointer has contacted the screen with a primary button, which might be
  /// the start of a long-press.
  final Action? onLongPressDown;

  /// A pointer that previously triggered `onLongPressDown` will not end up
  /// causing a long-press.
  final Action? onLongPressCancel;

  /// Called when a long press gesture with a primary button has been
  /// recognized.
  final Action? onLongPress;

  /// Called when a long press gesture with a primary button has been
  /// recognized.
  final Action? onLongPressStart;

  /// A pointer has been drag-moved after a long-press with a primary button.
  final Action? onLongPressMoveUpdate;

  /// A pointer that has triggered a long-press with a primary button has
  /// stopped contacting the screen.
  final Action? onLongPressUp;

  /// A pointer that has triggered a long-press with a primary button has
  /// stopped contacting the screen.
  final Action? onLongPressEnd;

  /// The pointer has contacted the screen with a secondary button, which might
  /// be the start of a long-press.
  final Action? onSecondaryLongPressDown;

  /// A pointer that previously triggered `onSecondaryLongPressDown` will not
  /// end up causing a long-press.
  final Action? onSecondaryLongPressCancel;

  /// Called when a long press gesture with a secondary button has been
  /// recognized.
  final Action? onSecondaryLongPress;

  /// Called when a long press gesture with a secondary button has been
  /// recognized.
  final Action? onSecondaryLongPressStart;

  /// A pointer has been drag-moved after a long press with a secondary button.
  final Action? onSecondaryLongPressMoveUpdate;

  /// A pointer that has triggered a long-press with a secondary button has
  /// stopped contacting the screen.
  final Action? onSecondaryLongPressUp;

  /// A pointer that has triggered a long-press with a secondary button has
  /// stopped contacting the screen.
  final Action? onSecondaryLongPressEnd;

  /// The pointer has contacted the screen with a tertiary button, which might
  /// be the start of a long-press.
  final Action? onTertiaryLongPressDown;

  /// A pointer that previously triggered `onTertiaryLongPressDown` will not end
  /// up causing a long-press.
  final Action? onTertiaryLongPressCancel;

  /// Called when a long press gesture with a tertiary button has been
  /// recognized.
  final Action? onTertiaryLongPress;

  /// Called when a long press gesture with a tertiary button has been
  /// recognized.
  final Action? onTertiaryLongPressStart;

  /// A pointer has been drag-moved after a long press with a tertiary button.
  final Action? onTertiaryLongPressMoveUpdate;

  /// A pointer that has triggered a long-press with a tertiary button has
  /// stopped contacting the screen.
  final Action? onTertiaryLongPressUp;

  /// A pointer that has triggered a long-press with a tertiary button has
  /// stopped contacting the screen.
  final Action? onTertiaryLongPressEnd;

  /// A pointer has contacted the screen with a primary button and might begin
  /// to move vertically.
  final Action? onVerticalDragDown;

  /// A pointer has contacted the screen with a primary button and has begun to
  /// move vertically.
  final Action? onVerticalDragStart;

  /// A pointer that is in contact with the screen with a primary button and
  /// moving vertically has moved in the vertical direction.
  final Action? onVerticalDragUpdate;

  /// A pointer that was previously in contact with the screen with a primary
  /// button and moving vertically is no longer in contact with the screen and
  /// was moving at a specific velocity when it stopped contacting the screen.
  final Action? onVerticalDragEnd;

  /// The pointer that previously triggered `onVerticalDragDown` did not
  /// complete.
  final Action? onVerticalDragCancel;

  /// A pointer has contacted the screen with a primary button and might begin
  /// to move horizontally.
  final Action? onHorizontalDragDown;

  /// A pointer has contacted the screen with a primary button and has begun to
  /// move horizontally.
  final Action? onHorizontalDragStart;

  /// A pointer that is in contact with the screen with a primary button and
  /// moving horizontally has moved in the horizontal direction.
  final Action? onHorizontalDragUpdate;

  /// A pointer that was previously in contact with the screen with a primary
  /// button and moving horizontally is no longer in contact with the screen and
  /// was moving at a specific velocity when it stopped contacting the screen.
  final Action? onHorizontalDragEnd;

  /// The pointer that previously triggered `onHorizontalDragDown` did not
  /// complete.
  final Action? onHorizontalDragCancel;

  /// The pointer is in contact with the screen and has pressed with sufficient
  /// force to initiate a force press.
  final Action? onForcePressStart;

  /// The pointer is in contact with the screen and has pressed with the maximum
  /// force.
  final Action? onForcePressPeak;

  /// A pointer is in contact with the screen, has previously passed the
  /// `ForcePressGestureRecognizer.startPressure` and is either moving on the
  /// plane of the screen, pressing the screen with varying forces or both
  /// simultaneously.
  final Action? onForcePressUpdate;

  /// The pointer tracked by `onForcePressStart` is no longer in contact with
  /// the screen.
  final Action? onForcePressEnd;

  /// A pointer has contacted the screen with a primary button and might begin
  /// to move.
  final Action? onPanDown;

  /// A pointer has contacted the screen with a primary button and has begun to
  /// move.
  final Action? onPanStart;

  /// A pointer that is in contact with the screen with a primary button and
  /// moving has moved again.
  final Action? onPanUpdate;

  /// A pointer that was previously in contact with the screen with a primary
  /// button and moving is no longer in contact with the screen and was moving
  /// at a specific velocity when it stopped contacting the screen.
  final Action? onPanEnd;

  /// The pointer that previously triggered `onPanDown` did not complete.
  final Action? onPanCancel;

  /// The pointers in contact with the screen have established a focal point and
  /// initial scale of 1.0.
  final Action? onScaleStart;

  /// The pointers in contact with the screen have indicated a new focal point
  /// and/or scale.
  final Action? onScaleUpdate;

  /// The pointers are no longer in contact with the screen.
  final Action? onScaleEnd;

  /// How this gesture detector should behave during hit testing when deciding
  /// how the hit test propagates to children and whether to consider targets
  /// behind this one.
  final HitTestBehavior? behavior;

  /// Whether to exclude these gestures from the semantics tree.
  final bool? excludeFromSemantics;

  /// Determines the way that drag start behavior is handled.
  final DragStartBehavior? dragStartBehavior;

  /// The `trackpadScrollCausesScale` of Flutter.
  final bool? trackpadScrollCausesScale;

  /// The `trackpadScrollToScaleFactor` of Flutter.
  final List<double>? trackpadScrollToScaleFactor;

  /// The kind of devices that are allowed to be recognized.
  final Set<PointerDeviceKind>? supportedDevices;

  @override
  String get type => 'gestureDetector';

  @override
  void encode(NodeWriter w) => w
    ..config('behavior', behavior)
    ..config('excludeFromSemantics', excludeFromSemantics)
    ..config('dragStartBehavior', dragStartBehavior)
    ..config('trackpadScrollCausesScale', trackpadScrollCausesScale)
    ..config('trackpadScrollToScaleFactor', trackpadScrollToScaleFactor)
    ..config('supportedDevices', supportedDevices?.toList())
    ..event('tapDown', onTapDown)
    ..event('tapUp', onTapUp)
    ..event('tap', onTap)
    ..event('tapMove', onTapMove)
    ..event('tapCancel', onTapCancel)
    ..event('secondaryTap', onSecondaryTap)
    ..event('secondaryTapDown', onSecondaryTapDown)
    ..event('secondaryTapUp', onSecondaryTapUp)
    ..event('secondaryTapCancel', onSecondaryTapCancel)
    ..event('tertiaryTapDown', onTertiaryTapDown)
    ..event('tertiaryTapUp', onTertiaryTapUp)
    ..event('tertiaryTapCancel', onTertiaryTapCancel)
    ..event('doubleTapDown', onDoubleTapDown)
    ..event('doubleTap', onDoubleTap)
    ..event('doubleTapCancel', onDoubleTapCancel)
    ..event('longPressDown', onLongPressDown)
    ..event('longPressCancel', onLongPressCancel)
    ..event('longPress', onLongPress)
    ..event('longPressStart', onLongPressStart)
    ..event('longPressMoveUpdate', onLongPressMoveUpdate)
    ..event('longPressUp', onLongPressUp)
    ..event('longPressEnd', onLongPressEnd)
    ..event('secondaryLongPressDown', onSecondaryLongPressDown)
    ..event('secondaryLongPressCancel', onSecondaryLongPressCancel)
    ..event('secondaryLongPress', onSecondaryLongPress)
    ..event('secondaryLongPressStart', onSecondaryLongPressStart)
    ..event('secondaryLongPressMoveUpdate', onSecondaryLongPressMoveUpdate)
    ..event('secondaryLongPressUp', onSecondaryLongPressUp)
    ..event('secondaryLongPressEnd', onSecondaryLongPressEnd)
    ..event('tertiaryLongPressDown', onTertiaryLongPressDown)
    ..event('tertiaryLongPressCancel', onTertiaryLongPressCancel)
    ..event('tertiaryLongPress', onTertiaryLongPress)
    ..event('tertiaryLongPressStart', onTertiaryLongPressStart)
    ..event('tertiaryLongPressMoveUpdate', onTertiaryLongPressMoveUpdate)
    ..event('tertiaryLongPressUp', onTertiaryLongPressUp)
    ..event('tertiaryLongPressEnd', onTertiaryLongPressEnd)
    ..event('verticalDragDown', onVerticalDragDown)
    ..event('verticalDragStart', onVerticalDragStart)
    ..event('verticalDragUpdate', onVerticalDragUpdate)
    ..event('verticalDragEnd', onVerticalDragEnd)
    ..event('verticalDragCancel', onVerticalDragCancel)
    ..event('horizontalDragDown', onHorizontalDragDown)
    ..event('horizontalDragStart', onHorizontalDragStart)
    ..event('horizontalDragUpdate', onHorizontalDragUpdate)
    ..event('horizontalDragEnd', onHorizontalDragEnd)
    ..event('horizontalDragCancel', onHorizontalDragCancel)
    ..event('forcePressStart', onForcePressStart)
    ..event('forcePressPeak', onForcePressPeak)
    ..event('forcePressUpdate', onForcePressUpdate)
    ..event('forcePressEnd', onForcePressEnd)
    ..event('panDown', onPanDown)
    ..event('panStart', onPanStart)
    ..event('panUpdate', onPanUpdate)
    ..event('panEnd', onPanEnd)
    ..event('panCancel', onPanCancel)
    ..event('scaleStart', onScaleStart)
    ..event('scaleUpdate', onScaleUpdate)
    ..event('scaleEnd', onScaleEnd)
    ..child(child);
}

/// Flutter's `PopScope`: the `popScope` component, decides with [canPop]
/// whether the user may leave the page, and reports each try in
/// [onPopInvokedWithResult] (`event` is `{"didPop": ..., "result": ...}`).
///
/// ```dart
/// PopScope(
///   canPop: dirty.not(),
///   onPopInvokedWithResult: Do.set(tries, tries + const .literal(1)),
///   child: form,
/// )
/// ```
final class PopScope extends TramaWidget {
  /// Flutter's `PopScope(...)`.
  const PopScope({
    super.key,
    required this.child,
    this.canPop,
    this.onPopInvokedWithResult,
  });

  /// Reads a `popScope` node.
  factory PopScope.fromJson(NodeReader r) => PopScope(
    canPop: r.boolean('canPop'),
    onPopInvokedWithResult: r.event('popInvokedWithResult'),
    child: r.child() ?? const NoWidget(),
  );

  /// The widget below this widget in the tree.
  final Widget child;

  /// When false, blocks the current route from being popped.
  final Value<bool>? canPop;

  /// Called after a route pop was handled.
  final Action? onPopInvokedWithResult;

  @override
  String get type => 'popScope';

  @override
  void encode(NodeWriter w) => w
    ..value('canPop', canPop)
    ..event('popInvokedWithResult', onPopInvokedWithResult)
    ..child(child);
}

/// Flutter's `Semantics`: the `semantics` component, describes its child to
/// screen readers. The flags left out stay unset, as in Flutter;
/// `setSelection` gets `{"baseOffset": ..., "extentOffset": ...}`, `setText`
/// the text, and the cursor moves whether they extend the selection.
///
/// ```dart
/// const Semantics(label: 'Close', button: true, child: Icon(Icons.close))
/// ```
final class Semantics extends TramaWidget {
  /// Flutter's `Semantics(...)`.
  const Semantics({
    super.key,
    this.child,
    this.container,
    this.explicitChildNodes,
    this.excludeSemantics,
    this.blockUserActions,
    this.enabled,
    this.checked,
    this.mixed,
    this.selected,
    this.toggled,
    this.button,
    this.slider,
    this.keyboardKey,
    this.link,
    this.linkUrl,
    this.header,
    this.headingLevel,
    this.textField,
    this.readOnly,
    this.focusable,
    this.focused,
    this.accessibilityFocusBlockType,
    this.inMutuallyExclusiveGroup,
    this.obscured,
    this.multiline,
    this.scopesRoute,
    this.namesRoute,
    this.hidden,
    this.image,
    this.liveRegion,
    this.expanded,
    this.isRequired,
    this.maxValueLength,
    this.currentValueLength,
    this.identifier,
    this.traversalParentIdentifier,
    this.traversalChildIdentifier,
    this.label,
    this.value,
    this.increasedValue,
    this.decreasedValue,
    this.hint,
    this.tooltip,
    this.onTapHint,
    this.onLongPressHint,
    this.textDirection,
    this.sortKey,
    this.onTap,
    this.onLongPress,
    this.onScrollLeft,
    this.onScrollRight,
    this.onScrollUp,
    this.onScrollDown,
    this.onIncrease,
    this.onDecrease,
    this.onCopy,
    this.onCut,
    this.onPaste,
    this.onDismiss,
    this.onMoveCursorForwardByCharacter,
    this.onMoveCursorBackwardByCharacter,
    this.onSetSelection,
    this.onSetText,
    this.onDidGainAccessibilityFocus,
    this.onDidLoseAccessibilityFocus,
    this.onFocus,
    this.onExpand,
    this.onCollapse,
    this.role,
    this.controlsNodes,
    this.validationResult,
    this.hitTestBehavior,
    this.inputType,
    this.localeForSubtree,
    this.minValue,
    this.maxValue,
  });

  /// Reads a `semantics` node.
  factory Semantics.fromJson(NodeReader r) => Semantics(
    container: r.config.boolean('container'),
    explicitChildNodes: r.config.boolean('explicitChildNodes'),
    excludeSemantics: r.config.boolean('excludeSemantics'),
    blockUserActions: r.config.boolean('blockUserActions'),
    enabled: r.boolean('enabled'),
    checked: r.boolean('checked'),
    mixed: r.config.boolean('mixed'),
    selected: r.boolean('selected'),
    toggled: r.config.boolean('toggled'),
    button: r.config.boolean('button'),
    slider: r.config.boolean('slider'),
    keyboardKey: r.config.boolean('keyboardKey'),
    link: r.config.boolean('link'),
    linkUrl: r.config.string('linkUrl'),
    header: r.config.boolean('header'),
    headingLevel: r.config.integer('headingLevel'),
    textField: r.config.boolean('textField'),
    readOnly: r.boolean('readOnly'),
    focusable: r.config.boolean('focusable'),
    focused: r.config.boolean('focused'),
    accessibilityFocusBlockType: r.config.enumValue(
      'accessibilityFocusBlockType',
      AccessibilityFocusBlockType.values,
    ),
    inMutuallyExclusiveGroup: r.config.boolean('inMutuallyExclusiveGroup'),
    obscured: r.config.boolean('obscured'),
    multiline: r.config.boolean('multiline'),
    scopesRoute: r.config.boolean('scopesRoute'),
    namesRoute: r.config.boolean('namesRoute'),
    hidden: r.config.boolean('hidden'),
    image: r.config.boolean('image'),
    liveRegion: r.config.boolean('liveRegion'),
    expanded: r.config.boolean('expanded'),
    isRequired: r.config.boolean('isRequired'),
    maxValueLength: r.config.integer('maxValueLength'),
    currentValueLength: r.config.integer('currentValueLength'),
    identifier: r.config.string('identifier'),
    traversalParentIdentifier: r.config.value<String>(
      'traversalParentIdentifier',
      PropType.any,
    ),
    traversalChildIdentifier: r.config.value<String>(
      'traversalChildIdentifier',
      PropType.any,
    ),
    label: r.text('label'),
    value: r.string('value'),
    increasedValue: r.text('increasedValue'),
    decreasedValue: r.text('decreasedValue'),
    hint: r.text('hint'),
    tooltip: r.text('tooltip'),
    onTapHint: r.text('onTapHint'),
    onLongPressHint: r.text('onLongPressHint'),
    textDirection: r.config.enumValue('textDirection', TextDirection.values),
    sortKey: r.config.number('sortKey'),
    role: r.config.enumValue('role', SemanticsRole.values),
    controlsNodes: _names(r.config.list('controlsNodes')),
    validationResult: r.config.enumValue(
      'validationResult',
      SemanticsValidationResult.values,
    ),
    hitTestBehavior: r.config.enumValue(
      'hitTestBehavior',
      SemanticsHitTestBehavior.values,
    ),
    inputType: r.config.enumValue('inputType', SemanticsInputType.values),
    localeForSubtree: r.config.value<String>(
      'localeForSubtree',
      PropType.locale,
    ),
    minValue: r.config.string('minValue'),
    maxValue: r.config.string('maxValue'),
    onTap: r.event('tap'),
    onLongPress: r.event('longPress'),
    onScrollLeft: r.event('scrollLeft'),
    onScrollRight: r.event('scrollRight'),
    onScrollUp: r.event('scrollUp'),
    onScrollDown: r.event('scrollDown'),
    onIncrease: r.event('increase'),
    onDecrease: r.event('decrease'),
    onCopy: r.event('copy'),
    onCut: r.event('cut'),
    onPaste: r.event('paste'),
    onDismiss: r.event('dismiss'),
    onMoveCursorForwardByCharacter: r.event('moveCursorForwardByCharacter'),
    onMoveCursorBackwardByCharacter: r.event('moveCursorBackwardByCharacter'),
    onSetSelection: r.event('setSelection'),
    onSetText: r.event('setText'),
    onDidGainAccessibilityFocus: r.event('didGainAccessibilityFocus'),
    onDidLoseAccessibilityFocus: r.event('didLoseAccessibilityFocus'),
    onFocus: r.event('focus'),
    onExpand: r.event('expand'),
    onCollapse: r.event('collapse'),
    child: r.child(),
  );

  /// The widget below this widget in the tree.
  final Widget? child;

  /// If `container` is true, this widget will introduce a new node in the
  /// semantics tree.
  final bool? container;

  /// Whether descendants of this widget are allowed to add semantic information
  /// to the `SemanticsNode` annotated by this widget.
  final bool? explicitChildNodes;

  /// Whether to replace all child semantics with this node.
  final bool? excludeSemantics;

  /// Whether to block user interactions for the rendering subtree.
  final bool? blockUserActions;

  /// The `enabled` of Flutter.
  final Value<bool>? enabled;

  /// The `checked` of Flutter.
  final Value<bool>? checked;

  /// The `mixed` of Flutter.
  final bool? mixed;

  /// The `selected` of Flutter.
  final Value<bool>? selected;

  /// The `toggled` of Flutter.
  final bool? toggled;

  /// The `button` of Flutter.
  final bool? button;

  /// The `slider` of Flutter.
  final bool? slider;

  /// The `keyboardKey` of Flutter.
  final bool? keyboardKey;

  /// The `link` of Flutter.
  final bool? link;

  /// The `linkUrl` of Flutter.
  final String? linkUrl;

  /// The `header` of Flutter.
  final bool? header;

  /// The `headingLevel` of Flutter.
  final int? headingLevel;

  /// The `textField` of Flutter.
  final bool? textField;

  /// The `readOnly` of Flutter.
  final Value<bool>? readOnly;

  /// The `focusable` of Flutter.
  final bool? focusable;

  /// The `focused` of Flutter.
  final bool? focused;

  /// The `accessibilityFocusBlockType` of Flutter.
  final AccessibilityFocusBlockType? accessibilityFocusBlockType;

  /// The `inMutuallyExclusiveGroup` of Flutter.
  final bool? inMutuallyExclusiveGroup;

  /// The `obscured` of Flutter.
  final bool? obscured;

  /// The `multiline` of Flutter.
  final bool? multiline;

  /// The `scopesRoute` of Flutter.
  final bool? scopesRoute;

  /// The `namesRoute` of Flutter.
  final bool? namesRoute;

  /// The `hidden` of Flutter.
  final bool? hidden;

  /// The `image` of Flutter.
  final bool? image;

  /// The `liveRegion` of Flutter.
  final bool? liveRegion;

  /// The `expanded` of Flutter.
  final bool? expanded;

  /// The `isRequired` of Flutter.
  final bool? isRequired;

  /// The `maxValueLength` of Flutter.
  final int? maxValueLength;

  /// The `currentValueLength` of Flutter.
  final int? currentValueLength;

  /// The `identifier` of Flutter.
  final String? identifier;

  /// The `traversalParentIdentifier` of Flutter.
  final String? traversalParentIdentifier;

  /// The `traversalChildIdentifier` of Flutter.
  final String? traversalChildIdentifier;

  /// The `label` of Flutter.
  final String? label;

  /// The `value` of Flutter.
  final Value<String>? value;

  /// The `increasedValue` of Flutter.
  final String? increasedValue;

  /// The `decreasedValue` of Flutter.
  final String? decreasedValue;

  /// The `hint` of Flutter.
  final String? hint;

  /// The `tooltip` of Flutter.
  final String? tooltip;

  /// The `onTapHint` of Flutter.
  final String? onTapHint;

  /// The `onLongPressHint` of Flutter.
  final String? onLongPressHint;

  /// The `textDirection` of Flutter.
  final TextDirection? textDirection;

  /// The `sortKey` of Flutter.
  final double? sortKey;

  /// Runs when `tap` fires.
  final Action? onTap;

  /// Runs when `longPress` fires.
  final Action? onLongPress;

  /// Runs when `scrollLeft` fires.
  final Action? onScrollLeft;

  /// Runs when `scrollRight` fires.
  final Action? onScrollRight;

  /// Runs when `scrollUp` fires.
  final Action? onScrollUp;

  /// Runs when `scrollDown` fires.
  final Action? onScrollDown;

  /// Runs when `increase` fires.
  final Action? onIncrease;

  /// Runs when `decrease` fires.
  final Action? onDecrease;

  /// Runs when `copy` fires.
  final Action? onCopy;

  /// Runs when `cut` fires.
  final Action? onCut;

  /// Runs when `paste` fires.
  final Action? onPaste;

  /// Runs when `dismiss` fires.
  final Action? onDismiss;

  /// Runs when `moveCursorForwardByCharacter` fires.
  final Action? onMoveCursorForwardByCharacter;

  /// Runs when `moveCursorBackwardByCharacter` fires.
  final Action? onMoveCursorBackwardByCharacter;

  /// Runs when `setSelection` fires.
  final Action? onSetSelection;

  /// Runs when `setText` fires.
  final Action? onSetText;

  /// Runs when `didGainAccessibilityFocus` fires.
  final Action? onDidGainAccessibilityFocus;

  /// Runs when `didLoseAccessibilityFocus` fires.
  final Action? onDidLoseAccessibilityFocus;

  /// Runs when `focus` fires.
  final Action? onFocus;

  /// Runs when `expand` fires.
  final Action? onExpand;

  /// Runs when `collapse` fires.
  final Action? onCollapse;

  /// The `role` of Flutter.
  final SemanticsRole? role;

  /// The `controlsNodes` of Flutter.
  final Set<String>? controlsNodes;

  /// The `validationResult` of Flutter.
  final SemanticsValidationResult? validationResult;

  /// The `hitTestBehavior` of Flutter.
  final SemanticsHitTestBehavior? hitTestBehavior;

  /// The `inputType` of Flutter.
  final SemanticsInputType? inputType;

  /// The `Locale` for widgets in the subtree.
  final String? localeForSubtree;

  /// The `minValue` of Flutter.
  final String? minValue;

  /// The `maxValue` of Flutter.
  final String? maxValue;

  @override
  String get type => 'semantics';

  @override
  void encode(NodeWriter w) => w
    ..config('container', container)
    ..config('explicitChildNodes', explicitChildNodes)
    ..config('excludeSemantics', excludeSemantics)
    ..config('blockUserActions', blockUserActions)
    ..value('enabled', enabled)
    ..value('checked', checked)
    ..config('mixed', mixed)
    ..value('selected', selected)
    ..config('toggled', toggled)
    ..config('button', button)
    ..config('slider', slider)
    ..config('keyboardKey', keyboardKey)
    ..config('link', link)
    ..config('linkUrl', linkUrl)
    ..config('header', header)
    ..config('headingLevel', headingLevel)
    ..config('textField', textField)
    ..value('readOnly', readOnly)
    ..config('focusable', focusable)
    ..config('focused', focused)
    ..config('accessibilityFocusBlockType', accessibilityFocusBlockType)
    ..config('inMutuallyExclusiveGroup', inMutuallyExclusiveGroup)
    ..config('obscured', obscured)
    ..config('multiline', multiline)
    ..config('scopesRoute', scopesRoute)
    ..config('namesRoute', namesRoute)
    ..config('hidden', hidden)
    ..config('image', image)
    ..config('liveRegion', liveRegion)
    ..config('expanded', expanded)
    ..config('isRequired', isRequired)
    ..config('maxValueLength', maxValueLength)
    ..config('currentValueLength', currentValueLength)
    ..config('identifier', identifier)
    ..config('traversalParentIdentifier', traversalParentIdentifier)
    ..config('traversalChildIdentifier', traversalChildIdentifier)
    ..text('label', label)
    ..value('value', value)
    ..text('increasedValue', increasedValue)
    ..text('decreasedValue', decreasedValue)
    ..text('hint', hint)
    ..text('tooltip', tooltip)
    ..text('onTapHint', onTapHint)
    ..text('onLongPressHint', onLongPressHint)
    ..config('textDirection', textDirection)
    ..config('sortKey', sortKey)
    ..config('role', role)
    ..config('controlsNodes', controlsNodes?.toList())
    ..config('validationResult', validationResult)
    ..config('hitTestBehavior', hitTestBehavior)
    ..config('inputType', inputType)
    ..config('localeForSubtree', localeForSubtree)
    ..config('minValue', minValue)
    ..config('maxValue', maxValue)
    ..event('tap', onTap)
    ..event('longPress', onLongPress)
    ..event('scrollLeft', onScrollLeft)
    ..event('scrollRight', onScrollRight)
    ..event('scrollUp', onScrollUp)
    ..event('scrollDown', onScrollDown)
    ..event('increase', onIncrease)
    ..event('decrease', onDecrease)
    ..event('copy', onCopy)
    ..event('cut', onCut)
    ..event('paste', onPaste)
    ..event('dismiss', onDismiss)
    ..event('moveCursorForwardByCharacter', onMoveCursorForwardByCharacter)
    ..event('moveCursorBackwardByCharacter', onMoveCursorBackwardByCharacter)
    ..event('setSelection', onSetSelection)
    ..event('setText', onSetText)
    ..event('didGainAccessibilityFocus', onDidGainAccessibilityFocus)
    ..event('didLoseAccessibilityFocus', onDidLoseAccessibilityFocus)
    ..event('focus', onFocus)
    ..event('expand', onExpand)
    ..event('collapse', onCollapse)
    ..child(child);
}

/// Flutter's `InkWell`: the `inkWell` component, makes its child react to
/// touch with the Material ink splash. Every callback of Flutter is an
/// event, with the details of the gesture in `event`. Steps call
/// `requestFocus` and `unfocus` on it by its key.
///
/// ```dart
/// InkWell(onTap: Do.set(open, const .literal(true)), child: Text(title))
/// ```
final class InkWell extends TramaWidget {
  /// Flutter's `InkWell(...)`.
  const InkWell({
    super.key,
    this.child,
    this.onTap,
    this.onDoubleTap,
    this.onLongPress,
    this.onLongPressUp,
    this.onTapDown,
    this.onTapUp,
    this.onTapCancel,
    this.onSecondaryTap,
    this.onSecondaryTapUp,
    this.onSecondaryTapDown,
    this.onSecondaryTapCancel,
    this.onTertiaryTapUp,
    this.onTertiaryTapDown,
    this.onTertiaryTapCancel,
    this.onHighlightChanged,
    this.onHover,
    this.focusColor,
    this.hoverColor,
    this.highlightColor,
    this.overlayColor,
    this.splashColor,
    this.radius,
    this.borderRadius,
    this.customBorder,
    this.enableFeedback,
    this.excludeFromSemantics,
    this.canRequestFocus,
    this.onFocusChange,
    this.autofocus,
    this.hoverDuration,
  });

  /// Reads an `inkWell` node.
  factory InkWell.fromJson(NodeReader r) => InkWell(
    focusColor: r.color('focusColor'),
    hoverColor: r.color('hoverColor'),
    highlightColor: r.color('highlightColor'),
    overlayColor: r.value<Color>(
      'overlayColor',
      const PropType.states(PropType.color),
    ),
    splashColor: r.color('splashColor'),
    radius: r.config.number('radius'),
    borderRadius: r.borderRadius('borderRadius'),
    customBorder: r.shape('customBorder'),
    enableFeedback: r.config.boolean('enableFeedback'),
    excludeFromSemantics: r.config.boolean('excludeFromSemantics'),
    canRequestFocus: r.config.boolean('canRequestFocus'),
    autofocus: r.config.boolean('autofocus'),
    hoverDuration: r.config.duration('hoverDuration'),
    onTap: r.event('tap'),
    onDoubleTap: r.event('doubleTap'),
    onLongPress: r.event('longPress'),
    onLongPressUp: r.event('longPressUp'),
    onTapDown: r.event('tapDown'),
    onTapUp: r.event('tapUp'),
    onTapCancel: r.event('tapCancel'),
    onSecondaryTap: r.event('secondaryTap'),
    onSecondaryTapUp: r.event('secondaryTapUp'),
    onSecondaryTapDown: r.event('secondaryTapDown'),
    onSecondaryTapCancel: r.event('secondaryTapCancel'),
    onTertiaryTapUp: r.event('tertiaryTapUp'),
    onTertiaryTapDown: r.event('tertiaryTapDown'),
    onTertiaryTapCancel: r.event('tertiaryTapCancel'),
    onHighlightChanged: r.event('highlightChanged'),
    onHover: r.event('hover'),
    onFocusChange: r.event('focusChange'),
    child: r.child(),
  );

  /// The widget below this widget in the tree.
  final Widget? child;

  /// Called when the user taps this part of the material.
  final Action? onTap;

  /// Called when the user double taps this part of the material.
  final Action? onDoubleTap;

  /// Called when the user long-presses on this part of the material.
  final Action? onLongPress;

  /// Called when the user lifts their finger after a long press on the button.
  final Action? onLongPressUp;

  /// Called when the user taps down this part of the material.
  final Action? onTapDown;

  /// Called when the user releases a tap that was started on this part of the
  /// material.
  final Action? onTapUp;

  /// Called when the user cancels a tap that was started on this part of the
  /// material.
  final Action? onTapCancel;

  /// Called when the user taps this part of the material with a secondary
  /// button.
  final Action? onSecondaryTap;

  /// Called when the user releases a secondary button tap that was started on
  /// this part of the material.
  final Action? onSecondaryTapUp;

  /// Called when the user taps down on this part of the material with a
  /// secondary button.
  final Action? onSecondaryTapDown;

  /// Called when the user cancels a secondary button tap that was started on
  /// this part of the material.
  final Action? onSecondaryTapCancel;

  /// Called when the user releases a tertiary button tap that was started on
  /// this part of the material.
  final Action? onTertiaryTapUp;

  /// Called when the user taps down on this part of the material with a
  /// tertiary button.
  final Action? onTertiaryTapDown;

  /// Called when the user cancels a tertiary button tap that was started on
  /// this part of the material.
  final Action? onTertiaryTapCancel;

  /// Called when this part of the material either becomes highlighted or stops
  /// being highlighted.
  final Action? onHighlightChanged;

  /// Called when a pointer enters or exits the ink response area.
  final Action? onHover;

  /// The color of the ink response when the parent widget is focused.
  final Color? focusColor;

  /// The color of the ink response when a pointer is hovering over it.
  final Color? hoverColor;

  /// The highlight color of the ink response when pressed.
  final Color? highlightColor;

  /// Defines the ink response focus, hover, and splash colors.
  final Value<Color>? overlayColor;

  /// The splash color of the ink response.
  final Color? splashColor;

  /// The radius of the ink splash.
  final double? radius;

  /// The border radius of the containing rectangle.
  final BorderRadius? borderRadius;

  /// The custom clip border.
  final ShapeBorder? customBorder;

  /// Whether detected gestures should provide acoustic and/or haptic feedback.
  final bool? enableFeedback;

  /// Whether to exclude the gestures introduced by this widget from the
  /// semantics tree.
  final bool? excludeFromSemantics;

  /// The `canRequestFocus` of Flutter.
  final bool? canRequestFocus;

  /// Runs when `focusChange` fires.
  final Action? onFocusChange;

  /// The `autofocus` of Flutter.
  final bool? autofocus;

  /// The duration of the animation that animates the hover effect.
  final Duration? hoverDuration;

  @override
  String get type => 'inkWell';

  @override
  Map<String, MethodSpec> get methods => _focusMethods;

  @override
  void encode(NodeWriter w) => w
    ..value('focusColor', focusColor)
    ..value('hoverColor', hoverColor)
    ..value('highlightColor', highlightColor)
    ..value('overlayColor', overlayColor)
    ..value('splashColor', splashColor)
    ..config('radius', radius)
    ..value('borderRadius', borderRadius)
    ..value('customBorder', customBorder)
    ..config('enableFeedback', enableFeedback)
    ..config('excludeFromSemantics', excludeFromSemantics)
    ..config('canRequestFocus', canRequestFocus)
    ..config('autofocus', autofocus)
    ..config('hoverDuration', hoverDuration)
    ..event('tap', onTap)
    ..event('doubleTap', onDoubleTap)
    ..event('longPress', onLongPress)
    ..event('longPressUp', onLongPressUp)
    ..event('tapDown', onTapDown)
    ..event('tapUp', onTapUp)
    ..event('tapCancel', onTapCancel)
    ..event('secondaryTap', onSecondaryTap)
    ..event('secondaryTapUp', onSecondaryTapUp)
    ..event('secondaryTapDown', onSecondaryTapDown)
    ..event('secondaryTapCancel', onSecondaryTapCancel)
    ..event('tertiaryTapUp', onTertiaryTapUp)
    ..event('tertiaryTapDown', onTertiaryTapDown)
    ..event('tertiaryTapCancel', onTertiaryTapCancel)
    ..event('highlightChanged', onHighlightChanged)
    ..event('hover', onHover)
    ..event('focusChange', onFocusChange)
    ..child(child);
}

/// Flutter's `Tooltip`: the `tooltip` component, shows a [message], or the
/// [TextSpan] of [richMessage], when the user hovers or long presses its
/// child.
///
/// ```dart
/// const Tooltip(message: 'Refresh', child: Icon(Icons.refresh))
/// ```
final class Tooltip extends TramaWidget {
  /// Flutter's `Tooltip(...)`.
  const Tooltip({
    super.key,
    this.message,
    this.richMessage,
    this.constraints,
    this.padding,
    this.margin,
    this.verticalOffset,
    this.preferBelow,
    this.excludeFromSemantics,
    this.decoration,
    this.textStyle,
    this.textAlign,
    this.waitDuration,
    this.showDuration,
    this.exitDuration,
    this.enableTapToDismiss,
    this.triggerMode,
    this.enableFeedback,
    this.onTriggered,
    this.ignorePointer,
    this.child,
  });

  /// Reads a `tooltip` node.
  factory Tooltip.fromJson(NodeReader r) => Tooltip(
    message: r.text('message'),
    constraints: r.constraints('constraints'),
    padding: r.insets('padding'),
    margin: r.insets('margin'),
    verticalOffset: r.config.number('verticalOffset'),
    preferBelow: r.config.boolean('preferBelow'),
    excludeFromSemantics: r.config.boolean('excludeFromSemantics'),
    decoration: r.boxDecoration('decoration'),
    textStyle: r.textStyle('textStyle'),
    textAlign: r.textAlign('textAlign'),
    waitDuration: r.config.duration('waitDuration'),
    showDuration: r.config.duration('showDuration'),
    exitDuration: r.config.duration('exitDuration'),
    enableTapToDismiss: r.config.boolean('enableTapToDismiss'),
    triggerMode: r.config.enumValue('triggerMode', TooltipTriggerMode.values),
    enableFeedback: r.config.boolean('enableFeedback'),
    ignorePointer: r.config.boolean('ignorePointer'),
    onTriggered: r.event('triggered'),
    richMessage: r.slot('richMessage'),
    child: r.child(),
  );

  /// The text to display in the tooltip.
  final String? message;

  /// The rich text to display in the tooltip.
  final Widget? richMessage;

  /// Constrains the size of the `Tooltip`'s message.
  final BoxConstraints? constraints;

  /// The amount of space by which to inset the `Tooltip`'s message.
  final EdgeInsets? padding;

  /// The empty space that surrounds the tooltip.
  final EdgeInsets? margin;

  /// The vertical gap between the widget and the displayed tooltip.
  final double? verticalOffset;

  /// Whether the tooltip defaults to being displayed below the widget.
  final bool? preferBelow;

  /// Whether the tooltip's `message` or `richMessage` should be excluded from
  /// the semantics tree.
  final bool? excludeFromSemantics;

  /// Specifies the tooltip's shape and background color.
  final BoxDecoration? decoration;

  /// The style to use for the message of the tooltip.
  final TextStyle? textStyle;

  /// How the message of the tooltip is aligned horizontally.
  final TextAlign? textAlign;

  /// How long the pointer must stay over the child before the tooltip
  /// shows.
  final Duration? waitDuration;

  /// How long the tooltip stays after a long press is released.
  final Duration? showDuration;

  /// How long the tooltip stays after the pointer leaves the child.
  final Duration? exitDuration;

  /// The `enableTapToDismiss` of Flutter.
  final bool? enableTapToDismiss;

  /// If this property is null, then `TooltipThemeData.triggerMode` is used.
  final TooltipTriggerMode? triggerMode;

  /// The `enableFeedback` of Flutter.
  final bool? enableFeedback;

  /// Runs when `triggered` fires.
  final Action? onTriggered;

  /// Whether this tooltip should be invisible to hit testing.
  final bool? ignorePointer;

  /// The widget below this widget in the tree.
  final Widget? child;

  @override
  String get type => 'tooltip';

  @override
  void encode(NodeWriter w) => w
    ..text('message', message)
    ..value('constraints', constraints)
    ..value('padding', padding)
    ..value('margin', margin)
    ..config('verticalOffset', verticalOffset)
    ..config('preferBelow', preferBelow)
    ..config('excludeFromSemantics', excludeFromSemantics)
    ..value('decoration', decoration)
    ..value('textStyle', textStyle)
    ..value('textAlign', textAlign)
    ..config('waitDuration', waitDuration)
    ..config('showDuration', showDuration)
    ..config('exitDuration', exitDuration)
    ..config('enableTapToDismiss', enableTapToDismiss)
    ..config('triggerMode', triggerMode)
    ..config('enableFeedback', enableFeedback)
    ..config('ignorePointer', ignorePointer)
    ..event('triggered', onTriggered)
    ..slot('richMessage', richMessage)
    ..child(child);
}
