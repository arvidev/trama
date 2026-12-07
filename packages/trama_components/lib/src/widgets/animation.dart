part of 'widget_components.dart';

Duration _duration(TramaContext c, String prop) =>
    TramaStyle.duration(c.value(prop)) ?? Duration.zero;

Curve _curve(TramaContext c, String prop) =>
    TramaStyle.curve(c.value(prop)) ?? Curves.linear;

/// The builder of `animatedContainer`; color tokens fall back to
/// [colors].
Widget buildAnimatedContainer(TramaContext c, {ColorTokens? colors}) {
  final values = valuesOf(c, colors: colors);
  return AnimatedContainer(
    alignment: TramaStyle.alignment(c.value('alignment')),
    padding: TramaStyle.insets(c.value('padding')),
    color: values.color(c.value('color')),
    decoration: values.decoration(c.value('decoration')),
    foregroundDecoration: values.decoration(c.value('foregroundDecoration')),
    width: c.number('width'),
    height: c.number('height'),
    constraints: TramaStyle.constraints(c.value('constraints')),
    margin: TramaStyle.insets(c.value('margin')),
    transform: TramaStyle.matrix4(c.value('transform')),
    transformAlignment: TramaStyle.alignment(c.value('transformAlignment')),
    clipBehavior: _enum(c, 'clipBehavior', Clip.values) ?? Clip.none,
    curve: _curve(c, 'curve'),
    duration: _duration(c, 'duration'),
    onEnd: c.handler('end'),
    child: c.child,
  );
}

/// The builder of `animatedCrossFade`.
Widget buildAnimatedCrossFade(TramaContext c) => AnimatedCrossFade(
  firstChild: c.slot('firstChild') ?? const SizedBox.shrink(),
  secondChild: c.slot('secondChild') ?? const SizedBox.shrink(),
  firstCurve: _curve(c, 'firstCurve'),
  secondCurve: _curve(c, 'secondCurve'),
  sizeCurve: _curve(c, 'sizeCurve'),
  alignment: TramaStyle.alignment(c.value('alignment')) ?? Alignment.topCenter,
  crossFadeState:
      _enum(c, 'crossFadeState', CrossFadeState.values) ??
      CrossFadeState.showFirst,
  duration: _duration(c, 'duration'),
  reverseDuration: TramaStyle.duration(c.value('reverseDuration')),
  excludeBottomFocus: c.flag('excludeBottomFocus') ?? true,
  clipBehavior: _enum(c, 'clipBehavior', Clip.values) ?? Clip.hardEdge,
  onEnd: c.handler('end'),
);

/// The builder of `animatedOpacity`.
Widget buildAnimatedOpacity(TramaContext c) => AnimatedOpacity(
  opacity: (c.number('opacity') ?? 1).clamp(0, 1).toDouble(),
  curve: _curve(c, 'curve'),
  duration: _duration(c, 'duration'),
  onEnd: c.handler('end'),
  alwaysIncludeSemantics: c.flag('alwaysIncludeSemantics') ?? false,
  child: c.child,
);

/// The builder of `animatedSize`.
Widget buildAnimatedSize(TramaContext c) => AnimatedSize(
  alignment: TramaStyle.alignment(c.value('alignment')) ?? Alignment.center,
  curve: _curve(c, 'curve'),
  duration: _duration(c, 'duration'),
  reverseDuration: TramaStyle.duration(c.value('reverseDuration')),
  clipBehavior: _enum(c, 'clipBehavior', Clip.values) ?? Clip.hardEdge,
  onEnd: c.handler('end'),
  child: c.child,
);

/// The builder of `animatedSwitcher`: shows the first visible of its
/// children and fades when it becomes another node (another branch of `if`,
/// or the item of a `for` with a new key).
Widget buildAnimatedSwitcher(TramaContext c) => AnimatedSwitcher(
  duration: _duration(c, 'duration'),
  reverseDuration: TramaStyle.duration(c.value('reverseDuration')),
  switchInCurve: _curve(c, 'switchInCurve'),
  switchOutCurve: _curve(c, 'switchOutCurve'),
  child: c.child,
);

/// The builder of `hero`; without `tag`, the `id` of the node is the tag.
Widget buildHero(TramaContext c) => Hero(
  tag: c.value('tag') ?? c.id,
  transitionOnUserGestures: c.flag('transitionOnUserGestures') ?? false,
  curve: TramaStyle.curve(c.value('curve')) ?? Curves.fastOutSlowIn,
  reverseCurve: TramaStyle.curve(c.value('reverseCurve')),
  child: c.child ?? const SizedBox.shrink(),
);
