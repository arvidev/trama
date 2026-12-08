// Group (a) of the component split: layout. The builders of the group live
// here; their nodes in packages/trama/lib/src/nodes/layout.dart.

import 'package:flutter/widgets.dart';
import 'package:trama/widgets.dart' as t;
import 'package:trama_flutter/trama_flutter.dart';

import 'support.dart';

/// The components of this group drawn without Material, with the
/// fallbacks of [tokens].
List<TramaComponent> layoutWidgets(TokenFallbacks tokens) => [
  const TramaComponent(t.Align.fromJson, AlignBuilder()),
  const TramaComponent(t.AspectRatio.fromJson, AspectRatioBuilder()),
  const TramaComponent(t.Center.fromJson, CenterBuilder()),
  const TramaComponent(t.ClipOval.fromJson, ClipOvalBuilder()),
  const TramaComponent(t.ClipRRect.fromJson, ClipRRectBuilder()),
  const TramaComponent(t.Column.fromJson, ColumnBuilder()),
  const TramaComponent(t.ConstrainedBox.fromJson, ConstrainedBoxBuilder()),
  TramaComponent(t.Container.fromJson, ContainerBuilder(tokens)),
  TramaComponent(t.DecoratedBox.fromJson, DecoratedBoxBuilder(tokens)),
  const TramaComponent(t.Expanded.fromJson, ExpandedBuilder()),
  const TramaComponent(t.FittedBox.fromJson, FittedBoxBuilder()),
  const TramaComponent(t.Flexible.fromJson, FlexibleBuilder()),
  const TramaComponent(
    t.FractionallySizedBox.fromJson,
    FractionallySizedBoxBuilder(),
  ),
  const TramaComponent(t.IndexedStack.fromJson, IndexedStackBuilder()),
  const TramaComponent(t.LayoutBuilder.fromJson, LayoutBuilderBuilder()),
  const TramaComponent(t.Opacity.fromJson, OpacityBuilder()),
  const TramaComponent(t.Padding.fromJson, PaddingBuilder()),
  const TramaComponent(t.Positioned.fromJson, PositionedBuilder()),
  const TramaComponent(t.Row.fromJson, RowBuilder()),
  const TramaComponent(t.SafeArea.fromJson, SafeAreaBuilder()),
  const TramaComponent(t.SizedBox.fromJson, SizedBoxBuilder()),
  const TramaComponent(t.Spacer.fromJson, SpacerBuilder()),
  const TramaComponent(t.Stack.fromJson, StackBuilder()),
  const TramaComponent(t.Transform.fromJson, TransformBuilder()),
  const TramaComponent(t.VisibilityNode.fromJson, VisibilityBuilder()),
  const TramaComponent(t.Wrap.fromJson, WrapBuilder()),
];

/// The components of this group drawn with Material.
List<TramaComponent> layoutMaterial() => const [];

/// The builder of `align`: Flutter's `Align`.
final class AlignBuilder extends TramaBuilder<t.Align> {
  /// The builder.
  const AlignBuilder();

  @override
  Widget build(BuildContext context, t.Align node, TramaBuildScope s) => Align(
    alignment: TramaStyle.alignment(s.raw(node.alignment)) ?? Alignment.center,
    widthFactor: node.widthFactor,
    heightFactor: node.heightFactor,
    child: s.child(node.child),
  );
}

/// The builder of `aspectRatio`: Flutter's `AspectRatio`; a ratio that is
/// not positive counts as 1.
final class AspectRatioBuilder extends TramaBuilder<t.AspectRatio> {
  /// The builder.
  const AspectRatioBuilder();

  @override
  Widget build(BuildContext context, t.AspectRatio node, TramaBuildScope s) {
    final ratio = node.aspectRatio;
    return AspectRatio(
      aspectRatio: ratio > 0 ? ratio : 1,
      child: s.child(node.child),
    );
  }
}

/// The builder of `center`: Flutter's `Center`.
final class CenterBuilder extends TramaBuilder<t.Center> {
  /// The builder.
  const CenterBuilder();

  @override
  Widget build(BuildContext context, t.Center node, TramaBuildScope s) =>
      Center(
        widthFactor: node.widthFactor,
        heightFactor: node.heightFactor,
        child: s.child(node.child),
      );
}

/// The builder of `clipOval`: Flutter's `ClipOval`.
final class ClipOvalBuilder extends TramaBuilder<t.ClipOval> {
  /// The builder.
  const ClipOvalBuilder();

  @override
  Widget build(BuildContext context, t.ClipOval node, TramaBuildScope s) =>
      ClipOval(
        clipBehavior:
            s.enumOf(node.clipBehavior, Clip.values) ?? Clip.antiAlias,
        child: s.child(node.child),
      );
}

/// The builder of `clipRRect`: Flutter's `ClipRRect`.
final class ClipRRectBuilder extends TramaBuilder<t.ClipRRect> {
  /// The builder.
  const ClipRRectBuilder();

  @override
  Widget build(
    BuildContext context,
    t.ClipRRect node,
    TramaBuildScope s,
  ) => ClipRRect(
    borderRadius:
        TramaStyle.borderRadius(s.raw(node.borderRadius)) ?? BorderRadius.zero,
    clipBehavior: s.enumOf(node.clipBehavior, Clip.values) ?? Clip.antiAlias,
    child: s.child(node.child),
  );
}

/// The builder of `column`: Flutter's `Column`.
final class ColumnBuilder extends TramaBuilder<t.Column> {
  /// The builder.
  const ColumnBuilder();

  @override
  Widget build(BuildContext context, t.Column node, TramaBuildScope s) =>
      Column(
        mainAxisAlignment:
            s.enumOfValue(node.mainAxisAlignment, MainAxisAlignment.values) ??
            MainAxisAlignment.start,
        mainAxisSize:
            s.enumOfValue(node.mainAxisSize, MainAxisSize.values) ??
            MainAxisSize.max,
        crossAxisAlignment:
            s.enumOfValue(node.crossAxisAlignment, CrossAxisAlignment.values) ??
            CrossAxisAlignment.center,
        textDirection: s.enumOf(node.textDirection, TextDirection.values),
        verticalDirection:
            s.enumOf(node.verticalDirection, VerticalDirection.values) ??
            VerticalDirection.down,
        textBaseline: s.enumOf(node.textBaseline, TextBaseline.values),
        spacing: node.spacing ?? 0,
        children: s.children(node.children),
      );
}

/// The builder of `constrainedBox`: Flutter's `ConstrainedBox`.
final class ConstrainedBoxBuilder extends TramaBuilder<t.ConstrainedBox> {
  /// The builder.
  const ConstrainedBoxBuilder();

  @override
  Widget build(
    BuildContext context,
    t.ConstrainedBox node,
    TramaBuildScope s,
  ) => ConstrainedBox(
    constraints:
        TramaStyle.constraints(s.raw(node.constraints)) ??
        const BoxConstraints(),
    child: s.child(node.child),
  );
}

/// The builder of `container`: Flutter's `Container`; color tokens fall
/// back to the [tokens].
final class ContainerBuilder extends TramaBuilder<t.Container> {
  /// The builder with these fallbacks.
  const ContainerBuilder([this.tokens = const TokenFallbacks()]);

  /// The fallbacks of the color tokens.
  final TokenFallbacks tokens;

  @override
  Widget build(BuildContext context, t.Container node, TramaBuildScope s) {
    final values = tokens.values(context);
    return Container(
      alignment: TramaStyle.alignment(s.raw(node.alignment)),
      padding: TramaStyle.insets(s.raw(node.padding)),
      color: values.color(s.raw(node.color)),
      isAntiAlias: node.isAntiAlias ?? true,
      decoration: values.decoration(s.raw(node.decoration)),
      foregroundDecoration: values.decoration(
        s.raw(node.foregroundDecoration),
      ),
      width: node.width,
      height: node.height,
      constraints: TramaStyle.constraints(s.raw(node.constraints)),
      margin: TramaStyle.insets(s.raw(node.margin)),
      transform: TramaStyle.matrix4(node.transform),
      transformAlignment: TramaStyle.alignment(
        s.raw(node.transformAlignment),
      ),
      clipBehavior: s.enumOf(node.clipBehavior, Clip.values) ?? Clip.none,
      child: s.child(node.child),
    );
  }
}

/// The builder of `decoratedBox`: Flutter's `DecoratedBox`; color tokens
/// fall back to the [tokens].
final class DecoratedBoxBuilder extends TramaBuilder<t.DecoratedBox> {
  /// The builder with these fallbacks.
  const DecoratedBoxBuilder([this.tokens = const TokenFallbacks()]);

  /// The fallbacks of the color tokens.
  final TokenFallbacks tokens;

  @override
  Widget build(BuildContext context, t.DecoratedBox node, TramaBuildScope s) =>
      DecoratedBox(
        decoration:
            tokens.values(context).decoration(s.raw(node.decoration)) ??
            const BoxDecoration(),
        position:
            s.enumOf(node.position, DecorationPosition.values) ??
            DecorationPosition.background,
        child: s.child(node.child),
      );
}

/// The builder of `expanded`: Flutter's `Expanded`.
final class ExpandedBuilder extends TramaBuilder<t.Expanded> {
  /// The builder.
  const ExpandedBuilder();

  @override
  Widget build(BuildContext context, t.Expanded node, TramaBuildScope s) =>
      Expanded(
        flex: node.flex ?? 1,
        child: s.child(node.child) ?? const SizedBox.shrink(),
      );
}

/// The builder of `fittedBox`: Flutter's `FittedBox`.
final class FittedBoxBuilder extends TramaBuilder<t.FittedBox> {
  /// The builder.
  const FittedBoxBuilder();

  @override
  Widget build(BuildContext context, t.FittedBox node, TramaBuildScope s) =>
      FittedBox(
        fit: s.enumOfValue(node.fit, BoxFit.values) ?? BoxFit.contain,
        alignment:
            TramaStyle.alignment(s.raw(node.alignment)) ?? Alignment.center,
        clipBehavior: s.enumOf(node.clipBehavior, Clip.values) ?? Clip.none,
        child: s.child(node.child),
      );
}

/// The builder of `flexible`: Flutter's `Flexible`.
final class FlexibleBuilder extends TramaBuilder<t.Flexible> {
  /// The builder.
  const FlexibleBuilder();

  @override
  Widget build(BuildContext context, t.Flexible node, TramaBuildScope s) =>
      Flexible(
        flex: node.flex ?? 1,
        fit: s.enumOf(node.fit, FlexFit.values) ?? FlexFit.loose,
        child: s.child(node.child) ?? const SizedBox.shrink(),
      );
}

/// The builder of `fractionallySizedBox`: Flutter's
/// `FractionallySizedBox`.
final class FractionallySizedBoxBuilder
    extends TramaBuilder<t.FractionallySizedBox> {
  /// The builder.
  const FractionallySizedBoxBuilder();

  @override
  Widget build(
    BuildContext context,
    t.FractionallySizedBox node,
    TramaBuildScope s,
  ) => FractionallySizedBox(
    alignment: TramaStyle.alignment(s.raw(node.alignment)) ?? Alignment.center,
    widthFactor: node.widthFactor,
    heightFactor: node.heightFactor,
    child: s.child(node.child),
  );
}

/// The builder of `indexedStack`: Flutter's `IndexedStack`; the child 0
/// when the node has no `index`.
final class IndexedStackBuilder extends TramaBuilder<t.IndexedStack> {
  /// The builder.
  const IndexedStackBuilder();

  @override
  Widget build(BuildContext context, t.IndexedStack node, TramaBuildScope s) =>
      IndexedStack(
        alignment:
            TramaStyle.alignment(s.raw(node.alignment)) ??
            AlignmentDirectional.topStart,
        textDirection: s.enumOf(node.textDirection, TextDirection.values),
        clipBehavior: s.enumOf(node.clipBehavior, Clip.values) ?? Clip.hardEdge,
        sizing: s.enumOf(node.sizing, StackFit.values) ?? StackFit.loose,
        index: node.index == null ? 0 : s.watch(node.index),
        children: s.children(node.children),
      );
}

/// The builder of `layoutBuilder`: Flutter's `LayoutBuilder`, whose child
/// is the template of the node, built with the constraints of the parent
/// in the local `constraints` (`minWidth`, `maxWidth`, `minHeight`,
/// `maxHeight`; an unbounded side is infinite).
final class LayoutBuilderBuilder extends TramaBuilder<t.LayoutBuilder> {
  /// The builder.
  const LayoutBuilderBuilder();

  @override
  Widget build(BuildContext context, t.LayoutBuilder node, TramaBuildScope s) {
    final template = s.template(node.builder);
    return LayoutBuilder(
      builder: (context, constraints) =>
          template?.build({'constraints': _constraintsLocal(constraints)}) ??
          const SizedBox.shrink(),
    );
  }
}

/// The `BoxConstraints` of a `LayoutBuilder` as the local `constraints`.
Map<String, Object?> _constraintsLocal(BoxConstraints constraints) => {
  'minWidth': constraints.minWidth,
  'maxWidth': constraints.maxWidth,
  'minHeight': constraints.minHeight,
  'maxHeight': constraints.maxHeight,
};

/// The builder of `opacity`: Flutter's `Opacity`, with the opacity clamped
/// to 0 and 1.
final class OpacityBuilder extends TramaBuilder<t.Opacity> {
  /// The builder.
  const OpacityBuilder();

  @override
  Widget build(BuildContext context, t.Opacity node, TramaBuildScope s) =>
      Opacity(
        opacity: (s.watch(node.opacity) ?? 1).clamp(0, 1).toDouble(),
        alwaysIncludeSemantics: node.alwaysIncludeSemantics ?? false,
        child: s.child(node.child),
      );
}

/// The builder of `padding`: Flutter's `Padding`.
final class PaddingBuilder extends TramaBuilder<t.Padding> {
  /// The builder.
  const PaddingBuilder();

  @override
  Widget build(BuildContext context, t.Padding node, TramaBuildScope s) =>
      Padding(
        padding: TramaStyle.insets(s.raw(node.padding)) ?? EdgeInsets.zero,
        child: s.child(node.child),
      );
}

/// The builder of `positioned`: Flutter's `Positioned`, with the variants
/// `fromRect`, `fromRelativeRect`, `fill` and `directional`.
final class PositionedBuilder extends TramaBuilder<t.Positioned> {
  /// The builder.
  const PositionedBuilder();

  @override
  Widget build(BuildContext context, t.Positioned node, TramaBuildScope s) {
    final child = s.child(node.child) ?? const SizedBox.shrink();
    return switch (node.variant) {
      'fromRect' => Positioned.fromRect(
        rect: TramaStyle.rect(node.rect) ?? Rect.zero,
        child: child,
      ),
      'fromRelativeRect' => Positioned.fromRelativeRect(
        rect: TramaStyle.relativeRect(node.rect) ?? RelativeRect.fill,
        child: child,
      ),
      'fill' => Positioned.fill(
        left: node.left ?? 0,
        top: node.top ?? 0,
        right: node.right ?? 0,
        bottom: node.bottom ?? 0,
        child: child,
      ),
      'directional' => Positioned.directional(
        textDirection:
            s.enumOf(node.textDirection, TextDirection.values) ??
            Directionality.of(context),
        start: node.start,
        top: node.top,
        end: node.end,
        bottom: node.bottom,
        width: node.width,
        height: node.height,
        child: child,
      ),
      _ => Positioned(
        left: node.left,
        top: node.top,
        right: node.right,
        bottom: node.bottom,
        width: node.width,
        height: node.height,
        child: child,
      ),
    };
  }
}

/// The builder of `row`: Flutter's `Row`.
final class RowBuilder extends TramaBuilder<t.Row> {
  /// The builder.
  const RowBuilder();

  @override
  Widget build(BuildContext context, t.Row node, TramaBuildScope s) => Row(
    mainAxisAlignment:
        s.enumOfValue(node.mainAxisAlignment, MainAxisAlignment.values) ??
        MainAxisAlignment.start,
    mainAxisSize:
        s.enumOfValue(node.mainAxisSize, MainAxisSize.values) ??
        MainAxisSize.max,
    crossAxisAlignment:
        s.enumOfValue(node.crossAxisAlignment, CrossAxisAlignment.values) ??
        CrossAxisAlignment.center,
    textDirection: s.enumOf(node.textDirection, TextDirection.values),
    verticalDirection:
        s.enumOf(node.verticalDirection, VerticalDirection.values) ??
        VerticalDirection.down,
    textBaseline: s.enumOf(node.textBaseline, TextBaseline.values),
    spacing: node.spacing ?? 0,
    children: s.children(node.children),
  );
}

/// The builder of `safeArea`: Flutter's `SafeArea`.
final class SafeAreaBuilder extends TramaBuilder<t.SafeArea> {
  /// The builder.
  const SafeAreaBuilder();

  @override
  Widget build(BuildContext context, t.SafeArea node, TramaBuildScope s) =>
      SafeArea(
        left: node.left ?? true,
        top: node.top ?? true,
        right: node.right ?? true,
        bottom: node.bottom ?? true,
        minimum: TramaStyle.insets(s.raw(node.minimum)) ?? EdgeInsets.zero,
        maintainBottomViewPadding: node.maintainBottomViewPadding ?? false,
        child: s.child(node.child) ?? const SizedBox.shrink(),
      );
}

/// The builder of `sizedBox`: Flutter's `SizedBox`, with the variants
/// `expand`, `shrink`, `fromSize` and `square`.
final class SizedBoxBuilder extends TramaBuilder<t.SizedBox> {
  /// The builder.
  const SizedBoxBuilder();

  @override
  Widget build(BuildContext context, t.SizedBox node, TramaBuildScope s) {
    final child = s.child(node.child);
    return switch (node.variant) {
      'expand' => SizedBox.expand(child: child),
      'shrink' => SizedBox.shrink(child: child),
      'fromSize' => SizedBox.fromSize(
        size: TramaStyle.size(node.size),
        child: child,
      ),
      'square' => SizedBox.square(
        dimension: node.dimension,
        child: child,
      ),
      _ => SizedBox(
        width: node.width,
        height: node.height,
        child: child,
      ),
    };
  }
}

/// The builder of `spacer`: Flutter's `Spacer`.
final class SpacerBuilder extends TramaBuilder<t.Spacer> {
  /// The builder.
  const SpacerBuilder();

  @override
  Widget build(BuildContext context, t.Spacer node, TramaBuildScope s) =>
      Spacer(flex: node.flex ?? 1);
}

/// The builder of `stack`: Flutter's `Stack`.
final class StackBuilder extends TramaBuilder<t.Stack> {
  /// The builder.
  const StackBuilder();

  @override
  Widget build(BuildContext context, t.Stack node, TramaBuildScope s) => Stack(
    alignment:
        TramaStyle.alignment(s.raw(node.alignment)) ??
        AlignmentDirectional.topStart,
    textDirection: s.enumOf(node.textDirection, TextDirection.values),
    fit: s.enumOf(node.fit, StackFit.values) ?? StackFit.loose,
    clipBehavior: s.enumOf(node.clipBehavior, Clip.values) ?? Clip.hardEdge,
    children: s.children(node.children),
  );
}

/// The builder of `transform`: Flutter's `Transform`, with the variants
/// `rotate`, `translate`, `scale` and `flip`.
final class TransformBuilder extends TramaBuilder<t.Transform> {
  /// The builder.
  const TransformBuilder();

  @override
  Widget build(BuildContext context, t.Transform node, TramaBuildScope s) {
    final origin = TramaStyle.offset(node.origin);
    final hitTests = node.transformHitTests ?? true;
    final quality = s.enumOf(node.filterQuality, FilterQuality.values);
    final child = s.child(node.child);
    switch (node.variant) {
      case 'rotate':
        return Transform.rotate(
          angle: node.angle ?? 0,
          origin: origin,
          alignment:
              TramaStyle.alignment(s.raw(node.alignment)) ?? Alignment.center,
          transformHitTests: hitTests,
          filterQuality: quality,
          child: child,
        );
      case 'translate':
        return Transform.translate(
          offset: TramaStyle.offset(node.offset) ?? Offset.zero,
          transformHitTests: hitTests,
          filterQuality: quality,
          child: child,
        );
      case 'scale':
        final scale = node.scale;
        final scaleX = node.scaleX;
        final scaleY = node.scaleY;
        final none = scale == null && scaleX == null && scaleY == null;
        return Transform.scale(
          scale: none ? 1 : (scaleX == null && scaleY == null ? scale : null),
          scaleX: scaleX,
          scaleY: scaleY,
          origin: origin,
          alignment:
              TramaStyle.alignment(s.raw(node.alignment)) ?? Alignment.center,
          transformHitTests: hitTests,
          filterQuality: quality,
          child: child,
        );
      case 'flip':
        return Transform.flip(
          flipX: node.flipX ?? false,
          flipY: node.flipY ?? false,
          origin: origin,
          transformHitTests: hitTests,
          filterQuality: quality,
          child: child,
        );
      default:
        return Transform(
          transform: TramaStyle.matrix4(node.transform) ?? Matrix4.identity(),
          origin: origin,
          alignment: TramaStyle.alignment(s.raw(node.alignment)),
          transformHitTests: hitTests,
          filterQuality: quality,
          child: child,
        );
    }
  }
}

/// The builder of `visibility`: Flutter's `Visibility`, with the variant
/// `maintain`.
final class VisibilityBuilder extends TramaBuilder<t.VisibilityNode> {
  /// The builder.
  const VisibilityBuilder();

  @override
  Widget build(
    BuildContext context,
    t.VisibilityNode node,
    TramaBuildScope s,
  ) {
    final child = s.child(node.child) ?? const SizedBox.shrink();
    final visible = s.watch(node.visible) ?? true;
    if (node.variant == 'maintain') {
      return Visibility.maintain(visible: visible, child: child);
    }
    return Visibility(
      replacement: s.child(node.replacement) ?? const SizedBox.shrink(),
      visible: visible,
      maintainState: node.maintainState ?? false,
      maintainAnimation: node.maintainAnimation ?? false,
      maintainSize: node.maintainSize ?? false,
      maintainSemantics: node.maintainSemantics ?? false,
      maintainInteractivity: node.maintainInteractivity ?? false,
      maintainFocusability: node.maintainFocusability ?? false,
      child: child,
    );
  }
}

/// The builder of `wrap`: Flutter's `Wrap`.
final class WrapBuilder extends TramaBuilder<t.Wrap> {
  /// The builder.
  const WrapBuilder();

  @override
  Widget build(BuildContext context, t.Wrap node, TramaBuildScope s) => Wrap(
    direction: s.enumOfValue(node.direction, Axis.values) ?? Axis.horizontal,
    alignment:
        s.enumOf(node.alignment, WrapAlignment.values) ?? WrapAlignment.start,
    spacing: node.spacing ?? 0,
    runAlignment:
        s.enumOf(node.runAlignment, WrapAlignment.values) ??
        WrapAlignment.start,
    runSpacing: node.runSpacing ?? 0,
    crossAxisAlignment:
        s.enumOf(node.crossAxisAlignment, WrapCrossAlignment.values) ??
        WrapCrossAlignment.start,
    textDirection: s.enumOf(node.textDirection, TextDirection.values),
    verticalDirection:
        s.enumOf(node.verticalDirection, VerticalDirection.values) ??
        VerticalDirection.down,
    clipBehavior: s.enumOf(node.clipBehavior, Clip.values) ?? Clip.none,
    children: s.children(node.children),
  );
}
