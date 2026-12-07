part of 'widget_components.dart';

/// The builder of `align`.
Widget buildAlign(TramaContext c) => Align(
  alignment: TramaStyle.alignment(c.value('alignment')) ?? Alignment.center,
  widthFactor: c.number('widthFactor'),
  heightFactor: c.number('heightFactor'),
  child: c.child,
);

/// The builder of `aspectRatio`; a ratio that is not positive counts as 1.
Widget buildAspectRatio(TramaContext c) {
  final ratio = c.number('aspectRatio') ?? 1;
  return AspectRatio(aspectRatio: ratio > 0 ? ratio : 1, child: c.child);
}

/// The builder of `center`.
Widget buildCenter(TramaContext c) => Center(
  widthFactor: c.number('widthFactor'),
  heightFactor: c.number('heightFactor'),
  child: c.child,
);

/// The builder of `clipOval`.
Widget buildClipOval(TramaContext c) => ClipOval(
  clipBehavior: _enum(c, 'clipBehavior', Clip.values) ?? Clip.antiAlias,
  child: c.child,
);

/// The builder of `clipRRect`.
Widget buildClipRRect(TramaContext c) => ClipRRect(
  borderRadius:
      TramaStyle.borderRadius(c.value('borderRadius')) ?? BorderRadius.zero,
  clipBehavior: _enum(c, 'clipBehavior', Clip.values) ?? Clip.antiAlias,
  child: c.child,
);

Widget _flex(TramaContext c, Axis direction) {
  final mainAxisAlignment =
      _enum(c, 'mainAxisAlignment', MainAxisAlignment.values) ??
      MainAxisAlignment.start;
  final mainAxisSize =
      _enum(c, 'mainAxisSize', MainAxisSize.values) ?? MainAxisSize.max;
  final crossAxisAlignment =
      _enum(c, 'crossAxisAlignment', CrossAxisAlignment.values) ??
      CrossAxisAlignment.center;
  final textDirection = _enum(c, 'textDirection', TextDirection.values);
  final verticalDirection =
      _enum(c, 'verticalDirection', VerticalDirection.values) ??
      VerticalDirection.down;
  final textBaseline = _enum(c, 'textBaseline', TextBaseline.values);
  final spacing = c.number('spacing') ?? 0;
  final children = c.children;
  return direction == Axis.vertical
      ? Column(
          mainAxisAlignment: mainAxisAlignment,
          mainAxisSize: mainAxisSize,
          crossAxisAlignment: crossAxisAlignment,
          textDirection: textDirection,
          verticalDirection: verticalDirection,
          textBaseline: textBaseline,
          spacing: spacing,
          children: children,
        )
      : Row(
          mainAxisAlignment: mainAxisAlignment,
          mainAxisSize: mainAxisSize,
          crossAxisAlignment: crossAxisAlignment,
          textDirection: textDirection,
          verticalDirection: verticalDirection,
          textBaseline: textBaseline,
          spacing: spacing,
          children: children,
        );
}

/// The builder of `column`.
Widget buildColumn(TramaContext c) => _flex(c, Axis.vertical);

/// The builder of `row`.
Widget buildRow(TramaContext c) => _flex(c, Axis.horizontal);

/// The builder of `constrainedBox`.
Widget buildConstrainedBox(TramaContext c) => ConstrainedBox(
  constraints:
      TramaStyle.constraints(c.value('constraints')) ?? const BoxConstraints(),
  child: c.child,
);

/// The builder of `container`; color tokens fall back to [colors].
Widget buildContainer(TramaContext c, {ColorTokens? colors}) {
  final values = valuesOf(c, colors: colors);
  return Container(
    alignment: TramaStyle.alignment(c.value('alignment')),
    padding: TramaStyle.insets(c.value('padding')),
    color: values.color(c.value('color')),
    isAntiAlias: c.flag('isAntiAlias') ?? true,
    decoration: values.decoration(c.value('decoration')),
    foregroundDecoration: values.decoration(c.value('foregroundDecoration')),
    width: c.number('width'),
    height: c.number('height'),
    constraints: TramaStyle.constraints(c.value('constraints')),
    margin: TramaStyle.insets(c.value('margin')),
    transform: TramaStyle.matrix4(c.value('transform')),
    transformAlignment: TramaStyle.alignment(c.value('transformAlignment')),
    clipBehavior: _enum(c, 'clipBehavior', Clip.values) ?? Clip.none,
    child: c.child,
  );
}

/// The builder of `expanded`.
Widget buildExpanded(TramaContext c) => Expanded(
  flex: c.integer('flex') ?? 1,
  child: c.child ?? const SizedBox.shrink(),
);

/// The builder of `fittedBox`.
Widget buildFittedBox(TramaContext c) => FittedBox(
  fit: _enum(c, 'fit', BoxFit.values) ?? BoxFit.contain,
  alignment: TramaStyle.alignment(c.value('alignment')) ?? Alignment.center,
  clipBehavior: _enum(c, 'clipBehavior', Clip.values) ?? Clip.none,
  child: c.child,
);

/// The builder of `flexible`.
Widget buildFlexible(TramaContext c) => Flexible(
  flex: c.integer('flex') ?? 1,
  fit: _enum(c, 'fit', FlexFit.values) ?? FlexFit.loose,
  child: c.child ?? const SizedBox.shrink(),
);

/// The builder of `fractionallySizedBox`.
Widget buildFractionallySizedBox(TramaContext c) => FractionallySizedBox(
  alignment: TramaStyle.alignment(c.value('alignment')) ?? Alignment.center,
  widthFactor: c.number('widthFactor'),
  heightFactor: c.number('heightFactor'),
  child: c.child,
);

/// The builder of `indexedStack`.
Widget buildIndexedStack(TramaContext c) => IndexedStack(
  alignment:
      TramaStyle.alignment(c.value('alignment')) ??
      AlignmentDirectional.topStart,
  textDirection: _enum(c, 'textDirection', TextDirection.values),
  clipBehavior: _enum(c, 'clipBehavior', Clip.values) ?? Clip.hardEdge,
  sizing: _enum(c, 'sizing', StackFit.values) ?? StackFit.loose,
  index: c.has('index') ? c.integer('index') : 0,
  children: c.children,
);

/// The `BoxConstraints` of a `LayoutBuilder` as the local `constraints`.
Map<String, Object?> constraintsLocal(BoxConstraints constraints) => {
  'minWidth': constraints.minWidth,
  'maxWidth': constraints.maxWidth,
  'minHeight': constraints.minHeight,
  'maxHeight': constraints.maxHeight,
};

/// The builder of `layoutBuilder`: its child is a template that reads the
/// constraints of the parent in the local `constraints` (`minWidth`,
/// `maxWidth`, `minHeight`, `maxHeight`; an unbounded side is infinite).
Widget buildLayoutBuilder(TramaContext c) {
  final template = c.template('children');
  return LayoutBuilder(
    builder: (context, constraints) =>
        template?.build({'constraints': constraintsLocal(constraints)}) ??
        const SizedBox.shrink(),
  );
}

/// The builder of `opacity`.
Widget buildOpacity(TramaContext c) => Opacity(
  opacity: (c.number('opacity') ?? 1).clamp(0, 1).toDouble(),
  alwaysIncludeSemantics: c.flag('alwaysIncludeSemantics') ?? false,
  child: c.child,
);

/// The builder of `padding`.
Widget buildPadding(TramaContext c) => Padding(
  padding: TramaStyle.insets(c.value('padding')) ?? EdgeInsets.zero,
  child: c.child,
);

/// The builder of `positioned`, with the variants `fromRect`,
/// `fromRelativeRect`, `fill` and `directional`.
Widget buildPositioned(TramaContext c) {
  final child = c.child ?? const SizedBox.shrink();
  return switch (c.variant) {
    'fromRect' => Positioned.fromRect(
      rect: TramaStyle.rect(c.value('rect')) ?? Rect.zero,
      child: child,
    ),
    'fromRelativeRect' => Positioned.fromRelativeRect(
      rect: TramaStyle.relativeRect(c.value('rect')) ?? RelativeRect.fill,
      child: child,
    ),
    'fill' => Positioned.fill(
      left: c.number('left') ?? 0,
      top: c.number('top') ?? 0,
      right: c.number('right') ?? 0,
      bottom: c.number('bottom') ?? 0,
      child: child,
    ),
    'directional' => Positioned.directional(
      textDirection:
          _enum(c, 'textDirection', TextDirection.values) ??
          Directionality.of(c.context),
      start: c.number('start'),
      top: c.number('top'),
      end: c.number('end'),
      bottom: c.number('bottom'),
      width: c.number('width'),
      height: c.number('height'),
      child: child,
    ),
    _ => Positioned(
      left: c.number('left'),
      top: c.number('top'),
      right: c.number('right'),
      bottom: c.number('bottom'),
      width: c.number('width'),
      height: c.number('height'),
      child: child,
    ),
  };
}

/// The builder of `safeArea`.
Widget buildSafeArea(TramaContext c) => SafeArea(
  left: c.flag('left') ?? true,
  top: c.flag('top') ?? true,
  right: c.flag('right') ?? true,
  bottom: c.flag('bottom') ?? true,
  minimum: TramaStyle.insets(c.value('minimum')) ?? EdgeInsets.zero,
  maintainBottomViewPadding: c.flag('maintainBottomViewPadding') ?? false,
  child: c.child ?? const SizedBox.shrink(),
);

/// The builder of `sizedBox`, with the variants `expand`, `shrink`,
/// `fromSize` and `square`.
Widget buildSizedBox(TramaContext c) => switch (c.variant) {
  'expand' => SizedBox.expand(child: c.child),
  'shrink' => SizedBox.shrink(child: c.child),
  'fromSize' => SizedBox.fromSize(
    size: TramaStyle.size(c.value('size')),
    child: c.child,
  ),
  'square' => SizedBox.square(dimension: c.number('dimension'), child: c.child),
  _ => SizedBox(
    width: c.number('width'),
    height: c.number('height'),
    child: c.child,
  ),
};

/// The builder of `spacer`.
Widget buildSpacer(TramaContext c) => Spacer(flex: c.integer('flex') ?? 1);

/// The builder of `stack`.
Widget buildStack(TramaContext c) => Stack(
  alignment:
      TramaStyle.alignment(c.value('alignment')) ??
      AlignmentDirectional.topStart,
  textDirection: _enum(c, 'textDirection', TextDirection.values),
  fit: _enum(c, 'fit', StackFit.values) ?? StackFit.loose,
  clipBehavior: _enum(c, 'clipBehavior', Clip.values) ?? Clip.hardEdge,
  children: c.children,
);

/// The builder of `transform`, with the variants `rotate`, `translate`,
/// `scale` and `flip`.
Widget buildTransform(TramaContext c) {
  final origin = TramaStyle.offset(c.value('origin'));
  final hitTests = c.flag('transformHitTests') ?? true;
  final quality = _enum(c, 'filterQuality', FilterQuality.values);
  final child = c.child;
  switch (c.variant) {
    case 'rotate':
      return Transform.rotate(
        angle: c.number('angle') ?? 0,
        origin: origin,
        alignment:
            TramaStyle.alignment(c.value('alignment')) ?? Alignment.center,
        transformHitTests: hitTests,
        filterQuality: quality,
        child: child,
      );
    case 'translate':
      return Transform.translate(
        offset: TramaStyle.offset(c.value('offset')) ?? Offset.zero,
        transformHitTests: hitTests,
        filterQuality: quality,
        child: child,
      );
    case 'scale':
      final scale = c.number('scale');
      final scaleX = c.number('scaleX');
      final scaleY = c.number('scaleY');
      final none = scale == null && scaleX == null && scaleY == null;
      return Transform.scale(
        scale: none ? 1 : (scaleX == null && scaleY == null ? scale : null),
        scaleX: scaleX,
        scaleY: scaleY,
        origin: origin,
        alignment:
            TramaStyle.alignment(c.value('alignment')) ?? Alignment.center,
        transformHitTests: hitTests,
        filterQuality: quality,
        child: child,
      );
    case 'flip':
      return Transform.flip(
        flipX: c.flag('flipX') ?? false,
        flipY: c.flag('flipY') ?? false,
        origin: origin,
        transformHitTests: hitTests,
        filterQuality: quality,
        child: child,
      );
    default:
      return Transform(
        transform:
            TramaStyle.matrix4(c.value('transform')) ?? Matrix4.identity(),
        origin: origin,
        alignment: TramaStyle.alignment(c.value('alignment')),
        transformHitTests: hitTests,
        filterQuality: quality,
        child: child,
      );
  }
}

/// The builder of `visibility`, with the variant `maintain`.
Widget buildVisibility(TramaContext c) {
  final child = c.child ?? const SizedBox.shrink();
  final visible = c.flag('visible') ?? true;
  if (c.variant == 'maintain') {
    return Visibility.maintain(visible: visible, child: child);
  }
  return Visibility(
    replacement: c.slot('replacement') ?? const SizedBox.shrink(),
    visible: visible,
    maintainState: c.flag('maintainState') ?? false,
    maintainAnimation: c.flag('maintainAnimation') ?? false,
    maintainSize: c.flag('maintainSize') ?? false,
    maintainSemantics: c.flag('maintainSemantics') ?? false,
    maintainInteractivity: c.flag('maintainInteractivity') ?? false,
    maintainFocusability: c.flag('maintainFocusability') ?? false,
    child: child,
  );
}

/// The builder of `wrap`.
Widget buildWrap(TramaContext c) => Wrap(
  direction: _enum(c, 'direction', Axis.values) ?? Axis.horizontal,
  alignment: _enum(c, 'alignment', WrapAlignment.values) ?? WrapAlignment.start,
  spacing: c.number('spacing') ?? 0,
  runAlignment:
      _enum(c, 'runAlignment', WrapAlignment.values) ?? WrapAlignment.start,
  runSpacing: c.number('runSpacing') ?? 0,
  crossAxisAlignment:
      _enum(c, 'crossAxisAlignment', WrapCrossAlignment.values) ??
      WrapCrossAlignment.start,
  textDirection: _enum(c, 'textDirection', TextDirection.values),
  verticalDirection:
      _enum(c, 'verticalDirection', VerticalDirection.values) ??
      VerticalDirection.down,
  clipBehavior: _enum(c, 'clipBehavior', Clip.values) ?? Clip.none,
  children: c.children,
);
