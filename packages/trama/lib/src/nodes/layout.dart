// Group (a) of the component split: layout. The nodes of the group live
// here; their builders in
// packages/trama_components/lib/src/components/layout.dart.

import 'package:trama_core/authoring.dart' show failAuthoring;
import 'package:trama_core/widgets.dart';
import 'package:trama_core/widgets.dart' as core show Visibility;

import '../enums.dart';

/// The components of this group, by their `fromJson`, for `basicCatalog`.
const layoutNodes = <NodeDecoder>[
  Align.fromJson,
  AspectRatio.fromJson,
  Center.fromJson,
  ClipOval.fromJson,
  ClipRRect.fromJson,
  Column.fromJson,
  ConstrainedBox.fromJson,
  Container.fromJson,
  DecoratedBox.fromJson,
  Expanded.fromJson,
  FittedBox.fromJson,
  Flexible.fromJson,
  FractionallySizedBox.fromJson,
  IndexedStack.fromJson,
  LayoutBuilder.fromJson,
  Opacity.fromJson,
  Padding.fromJson,
  Positioned.fromJson,
  Row.fromJson,
  SafeArea.fromJson,
  SizedBox.fromJson,
  Spacer.fromJson,
  Stack.fromJson,
  Transform.fromJson,
  VisibilityNode.fromJson,
  Wrap.fromJson,
];

/// The parents of the children that share the free space of a flex.
const _flex = {'row', 'column'};

/// The parents of a `positioned`.
const _stacks = {'stack', 'indexedStack'};

/// Flutter's `Align`: the `align` component, aligns its child inside
/// itself.
///
/// ```dart
/// Align(alignment: .bottomEnd, child: Text('A'))
/// ```
final class Align extends TramaWidget {
  /// Flutter's `Align(...)`.
  const Align({
    super.key,
    this.alignment,
    this.widthFactor,
    this.heightFactor,
    this.child,
  });

  /// Reads an `align` node.
  factory Align.fromJson(NodeReader r) => Align(
    alignment: r.alignment('alignment'),
    widthFactor: r.config.number('widthFactor'),
    heightFactor: r.config.number('heightFactor'),
    child: r.child(),
  );

  /// How to align the child.
  final Alignment? alignment;

  /// If non-null, sets its width to the child's width multiplied by this
  /// factor.
  final double? widthFactor;

  /// If non-null, sets its height to the child's height multiplied by this
  /// factor.
  final double? heightFactor;

  /// The widget below this widget in the tree.
  final Widget? child;

  @override
  String get type => 'align';

  @override
  void encode(NodeWriter w) => w
    ..value('alignment', alignment)
    ..config('widthFactor', widthFactor)
    ..config('heightFactor', heightFactor)
    ..child(child);
}

/// Flutter's `AspectRatio`: the `aspectRatio` component, sizes its child
/// to a width to height ratio.
///
/// ```dart
/// AspectRatio(aspectRatio: 16 / 9, child: Image.asset('banner.png'))
/// ```
final class AspectRatio extends TramaWidget {
  /// Flutter's `AspectRatio(...)`.
  const AspectRatio({super.key, required this.aspectRatio, this.child});

  /// Reads an `aspectRatio` node.
  factory AspectRatio.fromJson(NodeReader r) => AspectRatio(
    aspectRatio: r.config.number('aspectRatio', required: true) ?? 1,
    child: r.child(),
  );

  /// The aspect ratio to attempt to use; one that is not positive counts
  /// as 1.
  final double aspectRatio;

  /// The widget below this widget in the tree.
  final Widget? child;

  @override
  String get type => 'aspectRatio';

  @override
  void encode(NodeWriter w) => w
    ..config('aspectRatio', aspectRatio)
    ..child(child);
}

/// Flutter's `Center`: the `center` component, centers its child.
///
/// ```dart
/// Center(child: Text('A'))
/// ```
final class Center extends TramaWidget {
  /// Flutter's `Center(...)`.
  const Center({
    super.key,
    this.widthFactor,
    this.heightFactor,
    this.child,
  });

  /// Reads a `center` node.
  factory Center.fromJson(NodeReader r) => Center(
    widthFactor: r.config.number('widthFactor'),
    heightFactor: r.config.number('heightFactor'),
    child: r.child(),
  );

  /// If non-null, sets its width to the child's width multiplied by this
  /// factor.
  final double? widthFactor;

  /// If non-null, sets its height to the child's height multiplied by this
  /// factor.
  final double? heightFactor;

  /// The widget below this widget in the tree.
  final Widget? child;

  @override
  String get type => 'center';

  @override
  void encode(NodeWriter w) => w
    ..config('widthFactor', widthFactor)
    ..config('heightFactor', heightFactor)
    ..child(child);
}

/// Flutter's `ClipOval`: the `clipOval` component, clips its child to an
/// oval.
///
/// ```dart
/// ClipOval(child: Image.asset('avatar.png'))
/// ```
final class ClipOval extends TramaWidget {
  /// Flutter's `ClipOval(...)`.
  const ClipOval({super.key, this.clipBehavior, this.child});

  /// Reads a `clipOval` node.
  factory ClipOval.fromJson(NodeReader r) => ClipOval(
    clipBehavior: r.config.enumValue('clipBehavior', Clip.values),
    child: r.child(),
  );

  /// How to clip; defaults to `Clip.antiAlias`.
  final Clip? clipBehavior;

  /// The widget below this widget in the tree.
  final Widget? child;

  @override
  String get type => 'clipOval';

  @override
  void encode(NodeWriter w) => w
    ..config('clipBehavior', clipBehavior)
    ..child(child);
}

/// Flutter's `ClipRRect`: the `clipRRect` component, clips its child to a
/// rounded rectangle.
///
/// ```dart
/// ClipRRect(borderRadius: .circular(12), child: Image.asset('banner.png'))
/// ```
final class ClipRRect extends TramaWidget {
  /// Flutter's `ClipRRect(...)`.
  const ClipRRect({
    super.key,
    this.borderRadius,
    this.clipBehavior,
    this.child,
  });

  /// Reads a `clipRRect` node.
  factory ClipRRect.fromJson(NodeReader r) => ClipRRect(
    borderRadius: r.borderRadius('borderRadius'),
    clipBehavior: r.config.enumValue('clipBehavior', Clip.values),
    child: r.child(),
  );

  /// The border radius of the rounded corners.
  final BorderRadius? borderRadius;

  /// How to clip; defaults to `Clip.antiAlias`.
  final Clip? clipBehavior;

  /// The widget below this widget in the tree.
  final Widget? child;

  @override
  String get type => 'clipRRect';

  @override
  void encode(NodeWriter w) => w
    ..value('borderRadius', borderRadius)
    ..config('clipBehavior', clipBehavior)
    ..child(child);
}

/// Flutter's `Column`: the `column` component, children in a vertical
/// line.
///
/// ```dart
/// Column(
///   mainAxisAlignment: .spaceBetween,
///   spacing: 8,
///   children: [Text('A'), Text('B')],
/// )
/// ```
final class Column extends TramaWidget {
  /// Flutter's `Column(...)`.
  const Column({
    super.key,
    this.mainAxisAlignment,
    this.mainAxisSize,
    this.crossAxisAlignment,
    this.textDirection,
    this.verticalDirection,
    this.textBaseline,
    this.spacing,
    this.children = const [],
  });

  /// Reads a `column` node.
  factory Column.fromJson(NodeReader r) => Column(
    mainAxisAlignment: r.mainAxisAlignment('mainAxisAlignment'),
    mainAxisSize: r.mainAxisSize('mainAxisSize'),
    crossAxisAlignment: r.crossAxisAlignment('crossAxisAlignment'),
    textDirection: r.config.enumValue('textDirection', TextDirection.values),
    verticalDirection: r.config.enumValue(
      'verticalDirection',
      VerticalDirection.values,
    ),
    textBaseline: r.config.enumValue('textBaseline', TextBaseline.values),
    spacing: r.config.number('spacing'),
    children: r.children(),
  );

  /// How the children should be placed along the main axis.
  final MainAxisAlignment? mainAxisAlignment;

  /// How much space should be occupied in the main axis.
  final MainAxisSize? mainAxisSize;

  /// How the children should be placed along the cross axis.
  final CrossAxisAlignment? crossAxisAlignment;

  /// The order to lay children out horizontally.
  final TextDirection? textDirection;

  /// The order to lay children out vertically.
  final VerticalDirection? verticalDirection;

  /// Which baseline to use when aligning items by their baseline.
  final TextBaseline? textBaseline;

  /// The space between the children.
  final double? spacing;

  /// The widgets below this widget in the tree.
  final List<Widget> children;

  @override
  String get type => 'column';

  @override
  void encode(NodeWriter w) => w
    ..value('mainAxisAlignment', mainAxisAlignment)
    ..value('mainAxisSize', mainAxisSize)
    ..value('crossAxisAlignment', crossAxisAlignment)
    ..config('textDirection', textDirection)
    ..config('verticalDirection', verticalDirection)
    ..config('textBaseline', textBaseline)
    ..config('spacing', spacing)
    ..children(children);
}

/// Flutter's `ConstrainedBox`: the `constrainedBox` component, puts extra
/// constraints on its child.
///
/// ```dart
/// ConstrainedBox(constraints: {'maxWidth': 480}, child: Text('A'))
/// ```
final class ConstrainedBox extends TramaWidget {
  /// Flutter's `ConstrainedBox(...)`: [constraints] is a map with
  /// `minWidth`, `maxWidth`, `minHeight` and `maxHeight`.
  const ConstrainedBox({super.key, required this.constraints, this.child});

  /// Reads a `constrainedBox` node.
  factory ConstrainedBox.fromJson(NodeReader r) => ConstrainedBox(
    constraints:
        r.wire(
          'constraints',
          PropType.constraints,
          BoxConstraints.of,
          required: true,
        ) ??
        const BoxConstraints(),
    child: r.child(),
  );

  /// The additional constraints to impose on the child.
  final BoxConstraints constraints;

  /// The widget below this widget in the tree.
  final Widget? child;

  @override
  String get type => 'constrainedBox';

  @override
  void encode(NodeWriter w) => w
    ..value('constraints', constraints)
    ..child(child);
}

/// Flutter's `Container`: the `container` component, a box with size,
/// spacing, color and decoration around a child.
///
/// ```dart
/// Container(
///   padding: const .all(16),
///   decoration: BoxDecoration(color: Color.token('surface')),
///   child: Text('A'),
/// )
/// ```
///
/// [color] and [decoration] together fail when the screen is generated,
/// as Flutter rejects them too: put the color in the decoration.
final class Container extends TramaWidget {
  /// Flutter's `Container(...)`.
  const Container({
    super.key,
    this.alignment,
    this.padding,
    this.color,
    this.isAntiAlias,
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
  });

  /// Reads a `container` node.
  factory Container.fromJson(NodeReader r) => Container(
    alignment: r.alignment('alignment'),
    padding: r.insets('padding'),
    color: r.color('color'),
    isAntiAlias: r.config.boolean('isAntiAlias'),
    decoration: r.boxDecoration('decoration'),
    foregroundDecoration: r.boxDecoration('foregroundDecoration'),
    width: r.config.number('width'),
    height: r.config.number('height'),
    constraints: r.constraints('constraints'),
    margin: r.insets('margin'),
    transform: r.config.numbers('transform', PropType.matrix4),
    transformAlignment: r.alignment('transformAlignment'),
    child: r.child(),
    clipBehavior: r.config.enumValue('clipBehavior', Clip.values),
  );

  /// Align the `child` within the container.
  final Alignment? alignment;

  /// Empty space to inscribe inside the `decoration`.
  final EdgeInsets? padding;

  /// The color to paint behind the `child`.
  final Color? color;

  /// Whether the clip of the decoration is anti-aliased.
  final bool? isAntiAlias;

  /// The decoration to paint behind the `child`.
  final BoxDecoration? decoration;

  /// The decoration to paint in front of the `child`.
  final BoxDecoration? foregroundDecoration;

  /// The width of the box.
  final double? width;

  /// The height of the box.
  final double? height;

  /// Additional constraints to apply to the child, as a map with
  /// `minWidth`, `maxWidth`, `minHeight` and `maxHeight`.
  final BoxConstraints? constraints;

  /// Empty space to surround the `decoration` and `child`.
  final EdgeInsets? margin;

  /// The transformation matrix to apply before painting the container,
  /// as the 16 values of a `Matrix4` in column-major order.
  final List<double>? transform;

  /// The alignment of the origin, relative to the size of the container,
  /// if `transform` is specified.
  final Alignment? transformAlignment;

  /// The `child` contained by the container.
  final Widget? child;

  /// The clip behavior when `Container.decoration` is not null.
  final Clip? clipBehavior;

  @override
  String get type => 'container';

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
      ..config('isAntiAlias', isAntiAlias)
      ..value('decoration', decoration)
      ..value('foregroundDecoration', foregroundDecoration)
      ..config('width', width)
      ..config('height', height)
      ..value('constraints', constraints)
      ..value('margin', margin)
      ..config('transform', transform)
      ..value('transformAlignment', transformAlignment)
      ..config('clipBehavior', clipBehavior)
      ..child(child);
  }
}

/// Flutter's `DecoratedBox`: the `decoratedBox` component, paints a
/// decoration behind or in front of its child.
///
/// ```dart
/// DecoratedBox(
///   decoration: BoxDecoration(color: Color(0xFFFFF3E0)),
///   child: Text('A'),
/// )
/// ```
final class DecoratedBox extends TramaWidget {
  /// Flutter's `DecoratedBox(...)`.
  const DecoratedBox({
    super.key,
    required this.decoration,
    this.position,
    this.child,
  });

  /// Reads a `decoratedBox` node; a node without `decoration` (an invalid
  /// document) reads as an empty one.
  factory DecoratedBox.fromJson(NodeReader r) => DecoratedBox(
    decoration:
        r.wire(
          'decoration',
          PropType.boxDecoration,
          BoxDecoration.of,
          required: true,
        ) ??
        const BoxDecoration(),
    position: r.config.enumValue('position', DecorationPosition.values),
    child: r.child(),
  );

  /// What decoration to paint.
  final BoxDecoration decoration;

  /// Whether to paint the box decoration behind or in front of the child.
  final DecorationPosition? position;

  /// The widget below this widget in the tree.
  final Widget? child;

  @override
  String get type => 'decoratedBox';

  @override
  void encode(NodeWriter w) => w
    ..value('decoration', decoration)
    ..config('position', position)
    ..child(child);
}

/// Flutter's `Expanded`: the `expanded` component, a child that fills the
/// free space of a row or column.
///
/// ```dart
/// Row(children: [Expanded(flex: 2, child: Text('A'))])
/// ```
final class Expanded extends TramaWidget {
  /// Flutter's `Expanded(...)`.
  const Expanded({super.key, this.flex, required this.child});

  /// Reads an `expanded` node.
  factory Expanded.fromJson(NodeReader r) => Expanded(
    flex: r.config.integer('flex'),
    child: r.child() ?? const NoWidget(),
  );

  /// The flex factor to use for this child.
  final int? flex;

  /// The widget below this widget in the tree.
  final Widget child;

  @override
  String get type => 'expanded';

  @override
  Set<String> get parent => _flex;

  @override
  void encode(NodeWriter w) => w
    ..config('flex', flex)
    ..child(child);
}

/// Flutter's `FittedBox`: the `fittedBox` component, scales and positions
/// its child inside itself by `fit`.
///
/// ```dart
/// FittedBox(fit: .scaleDown, child: Text(r'R$ 1.234,00'))
/// ```
final class FittedBox extends TramaWidget {
  /// Flutter's `FittedBox(...)`.
  const FittedBox({
    super.key,
    this.fit,
    this.alignment,
    this.clipBehavior,
    this.child,
  });

  /// Reads a `fittedBox` node.
  factory FittedBox.fromJson(NodeReader r) => FittedBox(
    fit: r.boxFit('fit'),
    alignment: r.alignment('alignment'),
    clipBehavior: r.config.enumValue('clipBehavior', Clip.values),
    child: r.child(),
  );

  /// How to inscribe the child into the space allocated during layout.
  final BoxFit? fit;

  /// How to align the child within its parent's bounds.
  final Alignment? alignment;

  /// How to clip; defaults to `Clip.none`.
  final Clip? clipBehavior;

  /// The widget below this widget in the tree.
  final Widget? child;

  @override
  String get type => 'fittedBox';

  @override
  void encode(NodeWriter w) => w
    ..value('fit', fit)
    ..value('alignment', alignment)
    ..config('clipBehavior', clipBehavior)
    ..child(child);
}

/// Flutter's `Flexible`: the `flexible` component, a child of a row or
/// column that may take part of the free space.
///
/// ```dart
/// Row(children: [Flexible(fit: .loose, child: Text('A'))])
/// ```
final class Flexible extends TramaWidget {
  /// Flutter's `Flexible(...)`.
  const Flexible({super.key, this.flex, this.fit, required this.child});

  /// Reads a `flexible` node.
  factory Flexible.fromJson(NodeReader r) => Flexible(
    flex: r.config.integer('flex'),
    fit: r.config.enumValue('fit', FlexFit.values),
    child: r.child() ?? const NoWidget(),
  );

  /// The flex factor to use for this child.
  final int? flex;

  /// How a flexible child is inscribed into the available space.
  final FlexFit? fit;

  /// The widget below this widget in the tree.
  final Widget child;

  @override
  String get type => 'flexible';

  @override
  Set<String> get parent => _flex;

  @override
  void encode(NodeWriter w) => w
    ..config('flex', flex)
    ..config('fit', fit)
    ..child(child);
}

/// Flutter's `FractionallySizedBox`: the `fractionallySizedBox` component,
/// sizes its child to a fraction of the space it has.
///
/// ```dart
/// FractionallySizedBox(widthFactor: 0.8, child: Text('A'))
/// ```
final class FractionallySizedBox extends TramaWidget {
  /// Flutter's `FractionallySizedBox(...)`.
  const FractionallySizedBox({
    super.key,
    this.alignment,
    this.widthFactor,
    this.heightFactor,
    this.child,
  });

  /// Reads a `fractionallySizedBox` node.
  factory FractionallySizedBox.fromJson(NodeReader r) => FractionallySizedBox(
    alignment: r.alignment('alignment'),
    widthFactor: r.config.number('widthFactor'),
    heightFactor: r.config.number('heightFactor'),
    child: r.child(),
  );

  /// How to align the child.
  final Alignment? alignment;

  /// If non-null, the fraction of the incoming width given to the child.
  final double? widthFactor;

  /// If non-null, the fraction of the incoming height given to the child.
  final double? heightFactor;

  /// The widget below this widget in the tree.
  final Widget? child;

  @override
  String get type => 'fractionallySizedBox';

  @override
  void encode(NodeWriter w) => w
    ..value('alignment', alignment)
    ..config('widthFactor', widthFactor)
    ..config('heightFactor', heightFactor)
    ..child(child);
}

/// Flutter's `IndexedStack`: the `indexedStack` component, shows only the
/// child at [index], keeping the state of the others.
///
/// ```dart
/// IndexedStack(index: tab, children: [Text('A'), Text('B')])
/// ```
final class IndexedStack extends TramaWidget {
  /// Flutter's `IndexedStack(...)`.
  const IndexedStack({
    super.key,
    this.alignment,
    this.textDirection,
    this.clipBehavior,
    this.sizing,
    this.index,
    this.children = const [],
  });

  /// Reads an `indexedStack` node.
  factory IndexedStack.fromJson(NodeReader r) => IndexedStack(
    alignment: r.alignment('alignment'),
    textDirection: r.config.enumValue('textDirection', TextDirection.values),
    clipBehavior: r.config.enumValue('clipBehavior', Clip.values),
    sizing: r.config.enumValue('sizing', StackFit.values),
    index: r.integer('index'),
    children: r.children(),
  );

  /// How to align the non-positioned and partially-positioned children in
  /// the stack.
  final Alignment? alignment;

  /// The text direction with which to resolve `alignment`.
  final TextDirection? textDirection;

  /// How to clip; defaults to `Clip.hardEdge`.
  final Clip? clipBehavior;

  /// How to size the non-positioned children in the stack.
  final StackFit? sizing;

  /// The index of the child to show; 0 when absent, none when it
  /// evaluates to `null`.
  final Value<int>? index;

  /// The child widgets of the stack.
  final List<Widget> children;

  @override
  String get type => 'indexedStack';

  @override
  void encode(NodeWriter w) => w
    ..value('alignment', alignment)
    ..config('textDirection', textDirection)
    ..config('clipBehavior', clipBehavior)
    ..config('sizing', sizing)
    ..value('index', index)
    ..children(children);
}

/// Flutter's `LayoutBuilder`: the `layoutBuilder` component, builds its
/// child from the constraints of its parent, as the local `constraints`
/// (`minWidth`, `maxWidth`, `minHeight`, `maxHeight`; an unbounded side is
/// infinite).
///
/// ```dart
/// LayoutBuilder(
///   builder: (context, constraints) =>
///       Text('Width: ${constraints['maxWidth']}'),
/// )
/// ```
final class LayoutBuilder extends TramaWidget {
  /// Flutter's `LayoutBuilder(...)`.
  const LayoutBuilder({
    super.key,
    required Widget Function(BuildContext context, Expr<Object?> constraints)
    this.builder,
  });

  const LayoutBuilder._decoded(this.builder);

  /// Reads a `layoutBuilder` node: its children are the template of
  /// [builder].
  factory LayoutBuilder.fromJson(NodeReader r) => LayoutBuilder._decoded(
    r.template('children', _locals, single: true),
  );

  static const _locals = ['constraints'];

  /// Builds the child, with the constraints of the parent as the local
  /// `constraints`; `null` only in a node decoded from a document without
  /// children.
  final Widget Function(BuildContext context, Expr<Object?> constraints)?
  builder;

  @override
  String get type => 'layoutBuilder';

  @override
  void encode(NodeWriter w) => w.template('children', builder, _locals);
}

/// Flutter's `Opacity`: the `opacity` component, makes its child partially
/// transparent.
///
/// ```dart
/// Opacity(opacity: 0.5, child: Text('A'))
/// ```
final class Opacity extends TramaWidget {
  /// Flutter's `Opacity(...)`.
  const Opacity({
    super.key,
    required this.opacity,
    this.alwaysIncludeSemantics,
    this.child,
  });

  /// Reads an `opacity` node.
  factory Opacity.fromJson(NodeReader r) => Opacity(
    opacity: r.require<double>('opacity', PropType.number),
    alwaysIncludeSemantics: r.config.boolean('alwaysIncludeSemantics'),
    child: r.child(),
  );

  /// The fraction to scale the child's alpha value, from 0 to 1.
  final Value<double> opacity;

  /// Whether the semantic information of the children is always included.
  final bool? alwaysIncludeSemantics;

  /// The widget below this widget in the tree.
  final Widget? child;

  @override
  String get type => 'opacity';

  @override
  void encode(NodeWriter w) => w
    ..value('opacity', opacity)
    ..config('alwaysIncludeSemantics', alwaysIncludeSemantics)
    ..child(child);
}

/// Flutter's `Padding`: the `padding` component, insets its child by
/// [padding].
///
/// ```dart
/// Padding(padding: const .symmetric(horizontal: 16), child: Text('A'))
/// ```
final class Padding extends TramaWidget {
  /// Flutter's `Padding(...)`.
  const Padding({super.key, required this.padding, this.child});

  /// Reads a `padding` node; a node without `padding` (an invalid
  /// document) reads as no space.
  factory Padding.fromJson(NodeReader r) => Padding(
    padding:
        r.wire(
          'padding',
          PropType.insets,
          EdgeInsets.of,
          required: true,
        ) ??
        EdgeInsets.zero,
    child: r.child(),
  );

  /// The amount of space by which to inset the child.
  final EdgeInsets padding;

  /// The widget below this widget in the tree.
  final Widget? child;

  @override
  String get type => 'padding';

  @override
  void encode(NodeWriter w) => w
    ..value('padding', padding)
    ..child(child);
}

/// Flutter's `Positioned`: the `positioned` component, places a child of a
/// stack by its edges or size, with the named constructors
/// [Positioned.fromRect], [Positioned.fromRelativeRect], [Positioned.fill]
/// and [Positioned.directional].
///
/// ```dart
/// Stack(children: [Positioned(top: 8, right: 8, child: Text('A'))])
/// ```
final class Positioned extends TramaWidget {
  /// Flutter's `Positioned(...)`.
  const Positioned({
    super.key,
    this.left,
    this.top,
    this.right,
    this.bottom,
    this.width,
    this.height,
    required this.child,
  }) : variant = null,
       rect = null,
       textDirection = null,
       start = null,
       end = null;

  /// Flutter's `Positioned.fromRect(...)`, written as
  /// `"variant": "fromRect"`: [rect] is `[left, top, right, bottom]`.
  const Positioned.fromRect({
    super.key,
    required this.rect,
    required this.child,
  }) : variant = 'fromRect',
       left = null,
       top = null,
       right = null,
       bottom = null,
       width = null,
       height = null,
       textDirection = null,
       start = null,
       end = null;

  /// Flutter's `Positioned.fromRelativeRect(...)`, written as
  /// `"variant": "fromRelativeRect"`: [rect] is the distance to each edge,
  /// `[left, top, right, bottom]`.
  const Positioned.fromRelativeRect({
    super.key,
    required this.rect,
    required this.child,
  }) : variant = 'fromRelativeRect',
       left = null,
       top = null,
       right = null,
       bottom = null,
       width = null,
       height = null,
       textDirection = null,
       start = null,
       end = null;

  /// Flutter's `Positioned.fill(...)`, written as `"variant": "fill"`.
  const Positioned.fill({
    super.key,
    this.left,
    this.top,
    this.right,
    this.bottom,
    required this.child,
  }) : variant = 'fill',
       width = null,
       height = null,
       rect = null,
       textDirection = null,
       start = null,
       end = null;

  /// Flutter's `Positioned.directional(...)`, written as
  /// `"variant": "directional"`.
  const Positioned.directional({
    super.key,
    required this.textDirection,
    this.start,
    this.top,
    this.end,
    this.bottom,
    this.width,
    this.height,
    required this.child,
  }) : variant = 'directional',
       left = null,
       right = null,
       rect = null;

  /// Reads a `positioned` node.
  factory Positioned.fromJson(NodeReader r) {
    final variant = r.variant(const {
      'fromRect',
      'fromRelativeRect',
      'fill',
      'directional',
    });
    final child = r.child() ?? const NoWidget();
    switch (variant) {
      case 'fromRect':
        return Positioned.fromRect(
          rect: r.config.numbers('rect', PropType.rect, required: true),
          child: child,
        );
      case 'fromRelativeRect':
        return Positioned.fromRelativeRect(
          rect: r.config.numbers('rect', PropType.relativeRect, required: true),
          child: child,
        );
      case 'fill':
        return Positioned.fill(
          left: r.config.number('left'),
          top: r.config.number('top'),
          right: r.config.number('right'),
          bottom: r.config.number('bottom'),
          child: child,
        );
      case 'directional':
        return Positioned.directional(
          textDirection: r.config.enumValue(
            'textDirection',
            TextDirection.values,
            required: true,
          ),
          start: r.config.number('start'),
          top: r.config.number('top'),
          end: r.config.number('end'),
          bottom: r.config.number('bottom'),
          width: r.config.number('width'),
          height: r.config.number('height'),
          child: child,
        );
    }
    return Positioned(
      left: r.config.number('left'),
      top: r.config.number('top'),
      right: r.config.number('right'),
      bottom: r.config.number('bottom'),
      width: r.config.number('width'),
      height: r.config.number('height'),
      child: child,
    );
  }

  /// The named constructor the widget was built with, as written in
  /// `"variant"` (`fromRect`, `fromRelativeRect`, `fill`, `directional`);
  /// `null` for the unnamed one.
  final String? variant;

  /// The distance that the child's left edge is inset from the left of
  /// the stack.
  final double? left;

  /// The distance that the child's top edge is inset from the top of the
  /// stack.
  final double? top;

  /// The distance that the child's right edge is inset from the right of
  /// the stack.
  final double? right;

  /// The distance that the child's bottom edge is inset from the bottom of
  /// the stack.
  final double? bottom;

  /// The child's width.
  final double? width;

  /// The child's height.
  final double? height;

  /// The widget below this widget in the tree.
  final Widget child;

  /// The rectangle of [Positioned.fromRect] and
  /// [Positioned.fromRelativeRect], as `[left, top, right, bottom]`.
  final List<double>? rect;

  /// The text direction of [Positioned.directional], which resolves
  /// [start] and [end]; the ambient one when absent.
  final TextDirection? textDirection;

  /// The distance of the start edge in [Positioned.directional].
  final double? start;

  /// The distance of the end edge in [Positioned.directional].
  final double? end;

  @override
  String get type => 'positioned';

  @override
  Set<String> get parent => _stacks;

  @override
  void encode(NodeWriter w) => w
    ..variant(variant)
    ..config('left', left)
    ..config('top', top)
    ..config('right', right)
    ..config('bottom', bottom)
    ..config('width', width)
    ..config('height', height)
    ..config('rect', rect)
    ..config('textDirection', textDirection)
    ..config('start', start)
    ..config('end', end)
    ..child(child);
}

/// Flutter's `Row`: the `row` component, children in a horizontal line.
///
/// ```dart
/// Row(mainAxisAlignment: .spaceBetween, children: [Text('A'), Text('B')])
/// ```
final class Row extends TramaWidget {
  /// Flutter's `Row(...)`.
  const Row({
    super.key,
    this.mainAxisAlignment,
    this.mainAxisSize,
    this.crossAxisAlignment,
    this.textDirection,
    this.verticalDirection,
    this.textBaseline,
    this.spacing,
    this.children = const [],
  });

  /// Reads a `row` node.
  factory Row.fromJson(NodeReader r) => Row(
    mainAxisAlignment: r.mainAxisAlignment('mainAxisAlignment'),
    mainAxisSize: r.mainAxisSize('mainAxisSize'),
    crossAxisAlignment: r.crossAxisAlignment('crossAxisAlignment'),
    textDirection: r.config.enumValue('textDirection', TextDirection.values),
    verticalDirection: r.config.enumValue(
      'verticalDirection',
      VerticalDirection.values,
    ),
    textBaseline: r.config.enumValue('textBaseline', TextBaseline.values),
    spacing: r.config.number('spacing'),
    children: r.children(),
  );

  /// How the children should be placed along the main axis.
  final MainAxisAlignment? mainAxisAlignment;

  /// How much space should be occupied in the main axis.
  final MainAxisSize? mainAxisSize;

  /// How the children should be placed along the cross axis.
  final CrossAxisAlignment? crossAxisAlignment;

  /// The order to lay children out horizontally.
  final TextDirection? textDirection;

  /// The order to lay children out vertically.
  final VerticalDirection? verticalDirection;

  /// Which baseline to use when aligning items by their baseline.
  final TextBaseline? textBaseline;

  /// The space between the children.
  final double? spacing;

  /// The widgets below this widget in the tree.
  final List<Widget> children;

  @override
  String get type => 'row';

  @override
  void encode(NodeWriter w) => w
    ..value('mainAxisAlignment', mainAxisAlignment)
    ..value('mainAxisSize', mainAxisSize)
    ..value('crossAxisAlignment', crossAxisAlignment)
    ..config('textDirection', textDirection)
    ..config('verticalDirection', verticalDirection)
    ..config('textBaseline', textBaseline)
    ..config('spacing', spacing)
    ..children(children);
}

/// Flutter's `SafeArea`: the `safeArea` component, insets its child away
/// from the notches and system bars.
///
/// ```dart
/// SafeArea(bottom: false, child: Text('A'))
/// ```
final class SafeArea extends TramaWidget {
  /// Flutter's `SafeArea(...)`.
  const SafeArea({
    super.key,
    this.left,
    this.top,
    this.right,
    this.bottom,
    this.minimum,
    this.maintainBottomViewPadding,
    required this.child,
  });

  /// Reads a `safeArea` node.
  factory SafeArea.fromJson(NodeReader r) => SafeArea(
    left: r.config.boolean('left'),
    top: r.config.boolean('top'),
    right: r.config.boolean('right'),
    bottom: r.config.boolean('bottom'),
    minimum: r.insets('minimum'),
    maintainBottomViewPadding: r.config.boolean('maintainBottomViewPadding'),
    child: r.child() ?? const NoWidget(),
  );

  /// Whether to avoid system intrusions on the left.
  final bool? left;

  /// Whether to avoid system intrusions at the top of the screen,
  /// typically the system status bar.
  final bool? top;

  /// Whether to avoid system intrusions on the right.
  final bool? right;

  /// Whether to avoid system intrusions on the bottom side of the screen.
  final bool? bottom;

  /// This minimum padding to apply.
  final EdgeInsets? minimum;

  /// Whether the `SafeArea` keeps the bottom `viewPadding` instead of the
  /// bottom `padding` of the `MediaQuery`; false when absent.
  final bool? maintainBottomViewPadding;

  /// The widget below this widget in the tree.
  final Widget child;

  @override
  String get type => 'safeArea';

  @override
  void encode(NodeWriter w) => w
    ..config('left', left)
    ..config('top', top)
    ..config('right', right)
    ..config('bottom', bottom)
    ..value('minimum', minimum)
    ..config('maintainBottomViewPadding', maintainBottomViewPadding)
    ..child(child);
}

/// Flutter's `SizedBox`: the `sizedBox` component, a box of a fixed size,
/// with or without a child, with the named constructors
/// [SizedBox.expand], [SizedBox.shrink], [SizedBox.fromSize] and
/// [SizedBox.square].
///
/// ```dart
/// const SizedBox(height: 16)
/// ```
final class SizedBox extends TramaWidget {
  /// Flutter's `SizedBox(...)`.
  const SizedBox({super.key, this.width, this.height, this.child})
    : variant = null,
      size = null,
      dimension = null;

  /// Flutter's `SizedBox.expand(...)`, written as `"variant": "expand"`.
  const SizedBox.expand({super.key, this.child})
    : variant = 'expand',
      width = null,
      height = null,
      size = null,
      dimension = null;

  /// Flutter's `SizedBox.shrink(...)`, written as `"variant": "shrink"`.
  const SizedBox.shrink({super.key, this.child})
    : variant = 'shrink',
      width = null,
      height = null,
      size = null,
      dimension = null;

  /// Flutter's `SizedBox.fromSize(...)`, written as
  /// `"variant": "fromSize"`: [size] is `[width, height]`.
  const SizedBox.fromSize({super.key, this.child, this.size})
    : variant = 'fromSize',
      width = null,
      height = null,
      dimension = null;

  /// Flutter's `SizedBox.square(...)`, written as `"variant": "square"`.
  const SizedBox.square({super.key, this.child, this.dimension})
    : variant = 'square',
      width = null,
      height = null,
      size = null;

  /// Reads a `sizedBox` node.
  factory SizedBox.fromJson(NodeReader r) {
    final variant = r.variant(const {'expand', 'shrink', 'fromSize', 'square'});
    final child = r.child();
    switch (variant) {
      case 'expand':
        return SizedBox.expand(child: child);
      case 'shrink':
        return SizedBox.shrink(child: child);
      case 'fromSize':
        return SizedBox.fromSize(
          size: r.config.numbers('size', PropType.size),
          child: child,
        );
      case 'square':
        return SizedBox.square(
          dimension: r.config.number('dimension'),
          child: child,
        );
    }
    return SizedBox(
      width: r.config.number('width'),
      height: r.config.number('height'),
      child: child,
    );
  }

  /// The named constructor the widget was built with, as written in
  /// `"variant"` (`expand`, `shrink`, `fromSize`, `square`); `null` for the
  /// unnamed one.
  final String? variant;

  /// If non-null, requires the child to have exactly this width.
  final double? width;

  /// If non-null, requires the child to have exactly this height.
  final double? height;

  /// The widget below this widget in the tree.
  final Widget? child;

  /// The size of [SizedBox.fromSize], as `[width, height]`.
  final List<double>? size;

  /// The side of [SizedBox.square].
  final double? dimension;

  @override
  String get type => 'sizedBox';

  @override
  void encode(NodeWriter w) => w
    ..variant(variant)
    ..config('width', width)
    ..config('height', height)
    ..config('size', size)
    ..config('dimension', dimension)
    ..child(child);
}

/// Flutter's `Spacer`: the `spacer` component, an empty space that takes
/// part of the free space of a row or column.
///
/// ```dart
/// Row(children: [Text('A'), Spacer(), Text('B')])
/// ```
final class Spacer extends TramaWidget {
  /// Flutter's `Spacer(...)`.
  const Spacer({super.key, this.flex});

  /// Reads a `spacer` node.
  factory Spacer.fromJson(NodeReader r) =>
      Spacer(flex: r.config.integer('flex'));

  /// The flex factor to use in determining how much space to take up.
  final int? flex;

  @override
  String get type => 'spacer';

  @override
  Set<String> get parent => _flex;

  @override
  void encode(NodeWriter w) => w.config('flex', flex);
}

/// Flutter's `Stack`: the `stack` component, children painted on top of
/// each other, the last on top.
///
/// ```dart
/// Stack(alignment: .center, children: [Text('A'), Text('B')])
/// ```
final class Stack extends TramaWidget {
  /// Flutter's `Stack(...)`.
  const Stack({
    super.key,
    this.alignment,
    this.textDirection,
    this.fit,
    this.clipBehavior,
    this.children = const [],
  });

  /// Reads a `stack` node.
  factory Stack.fromJson(NodeReader r) => Stack(
    alignment: r.alignment('alignment'),
    textDirection: r.config.enumValue('textDirection', TextDirection.values),
    fit: r.config.enumValue('fit', StackFit.values),
    clipBehavior: r.config.enumValue('clipBehavior', Clip.values),
    children: r.children(),
  );

  /// How to align the non-positioned and partially-positioned children in
  /// the stack.
  final Alignment? alignment;

  /// The text direction with which to resolve `alignment`.
  final TextDirection? textDirection;

  /// How to size the non-positioned children in the stack.
  final StackFit? fit;

  /// How to clip children whose geometry overflows the stack; defaults to
  /// `Clip.hardEdge`.
  final Clip? clipBehavior;

  /// The widgets below this widget in the tree.
  final List<Widget> children;

  @override
  String get type => 'stack';

  @override
  void encode(NodeWriter w) => w
    ..value('alignment', alignment)
    ..config('textDirection', textDirection)
    ..config('fit', fit)
    ..config('clipBehavior', clipBehavior)
    ..children(children);
}

/// Flutter's `Transform`: the `transform` component, paints its child by a
/// matrix, or rotated ([Transform.rotate]), moved ([Transform.translate]),
/// scaled ([Transform.scale]) or flipped ([Transform.flip]).
///
/// ```dart
/// Transform.rotate(angle: 0.1, child: Text('A'))
/// ```
final class Transform extends TramaWidget {
  /// Flutter's `Transform(...)`: [transform] is the 16 values of a
  /// `Matrix4` in column-major order.
  const Transform({
    super.key,
    required this.transform,
    this.origin,
    this.alignment,
    this.transformHitTests,
    this.filterQuality,
    this.child,
  }) : variant = null,
       angle = null,
       offset = null,
       scale = null,
       scaleX = null,
       scaleY = null,
       flipX = null,
       flipY = null;

  /// Flutter's `Transform.rotate(...)`, written as `"variant": "rotate"`.
  const Transform.rotate({
    super.key,
    required this.angle,
    this.origin,
    this.alignment,
    this.transformHitTests,
    this.filterQuality,
    this.child,
  }) : variant = 'rotate',
       transform = null,
       offset = null,
       scale = null,
       scaleX = null,
       scaleY = null,
       flipX = null,
       flipY = null;

  /// Flutter's `Transform.translate(...)`, written as
  /// `"variant": "translate"`: [offset] is `[dx, dy]`.
  const Transform.translate({
    super.key,
    required this.offset,
    this.transformHitTests,
    this.filterQuality,
    this.child,
  }) : variant = 'translate',
       transform = null,
       origin = null,
       alignment = null,
       angle = null,
       scale = null,
       scaleX = null,
       scaleY = null,
       flipX = null,
       flipY = null;

  /// Flutter's `Transform.scale(...)`, written as `"variant": "scale"`.
  const Transform.scale({
    super.key,
    this.scale,
    this.scaleX,
    this.scaleY,
    this.origin,
    this.alignment,
    this.transformHitTests,
    this.filterQuality,
    this.child,
  }) : variant = 'scale',
       transform = null,
       angle = null,
       offset = null,
       flipX = null,
       flipY = null;

  /// Flutter's `Transform.flip(...)`, written as `"variant": "flip"`.
  const Transform.flip({
    super.key,
    this.flipX,
    this.flipY,
    this.origin,
    this.transformHitTests,
    this.filterQuality,
    this.child,
  }) : variant = 'flip',
       transform = null,
       alignment = null,
       angle = null,
       offset = null,
       scale = null,
       scaleX = null,
       scaleY = null;

  /// Reads a `transform` node.
  factory Transform.fromJson(NodeReader r) {
    final variant = r.variant(const {'rotate', 'translate', 'scale', 'flip'});
    final child = r.child();
    switch (variant) {
      case 'rotate':
        return Transform.rotate(
          angle: r.config.number('angle', required: true),
          origin: r.config.numbers('origin', PropType.offset),
          alignment: r.alignment('alignment'),
          transformHitTests: r.config.boolean('transformHitTests'),
          filterQuality: r.config.enumValue(
            'filterQuality',
            FilterQuality.values,
          ),
          child: child,
        );
      case 'translate':
        return Transform.translate(
          offset: r.config.numbers('offset', PropType.offset, required: true),
          transformHitTests: r.config.boolean('transformHitTests'),
          filterQuality: r.config.enumValue(
            'filterQuality',
            FilterQuality.values,
          ),
          child: child,
        );
      case 'scale':
        return Transform.scale(
          scale: r.config.number('scale'),
          scaleX: r.config.number('scaleX'),
          scaleY: r.config.number('scaleY'),
          origin: r.config.numbers('origin', PropType.offset),
          alignment: r.alignment('alignment'),
          transformHitTests: r.config.boolean('transformHitTests'),
          filterQuality: r.config.enumValue(
            'filterQuality',
            FilterQuality.values,
          ),
          child: child,
        );
      case 'flip':
        return Transform.flip(
          flipX: r.config.boolean('flipX'),
          flipY: r.config.boolean('flipY'),
          origin: r.config.numbers('origin', PropType.offset),
          transformHitTests: r.config.boolean('transformHitTests'),
          filterQuality: r.config.enumValue(
            'filterQuality',
            FilterQuality.values,
          ),
          child: child,
        );
    }
    return Transform(
      transform: r.config.numbers(
        'transform',
        PropType.matrix4,
        required: true,
      ),
      origin: r.config.numbers('origin', PropType.offset),
      alignment: r.alignment('alignment'),
      transformHitTests: r.config.boolean('transformHitTests'),
      filterQuality: r.config.enumValue('filterQuality', FilterQuality.values),
      child: child,
    );
  }

  /// The named constructor the widget was built with, as written in
  /// `"variant"` (`rotate`, `translate`, `scale`, `flip`); `null` for the
  /// unnamed one.
  final String? variant;

  /// The matrix to transform the child by during painting, as the 16
  /// values of a `Matrix4` in column-major order.
  final List<double>? transform;

  /// The origin of the coordinate system in which to apply the matrix,
  /// described relative to the point given by `alignment`, as `[dx, dy]`.
  final List<double>? origin;

  /// The alignment of the origin, relative to the size of the box.
  final Alignment? alignment;

  /// Whether to transform registered hits into the child's resulting
  /// coordinate system.
  final bool? transformHitTests;

  /// The filter quality with which to apply the transform as a bitmap
  /// operation.
  final FilterQuality? filterQuality;

  /// The widget below this widget in the tree.
  final Widget? child;

  /// The angle of [Transform.rotate], in radians.
  final double? angle;

  /// The offset of [Transform.translate], as `[dx, dy]`.
  final List<double>? offset;

  /// The scale on both axes of [Transform.scale]; ignored when [scaleX] or
  /// [scaleY] is set.
  final double? scale;

  /// The horizontal scale of [Transform.scale].
  final double? scaleX;

  /// The vertical scale of [Transform.scale].
  final double? scaleY;

  /// Whether [Transform.flip] flips horizontally.
  final bool? flipX;

  /// Whether [Transform.flip] flips vertically.
  final bool? flipY;

  @override
  String get type => 'transform';

  @override
  void encode(NodeWriter w) => w
    ..variant(variant)
    ..config('transform', transform)
    ..config('origin', origin)
    ..value('alignment', alignment)
    ..config('transformHitTests', transformHitTests)
    ..config('filterQuality', filterQuality)
    ..config('angle', angle)
    ..config('offset', offset)
    ..config('scale', scale)
    ..config('scaleX', scaleX)
    ..config('scaleY', scaleY)
    ..config('flipX', flipX)
    ..config('flipY', flipY)
    ..child(child);
}

/// Flutter's `Visibility`: shows its [child] or the [replacement], with
/// the API of Flutter.
///
/// With no `maintain` prop nor [replacement] it writes an `if` on its
/// child, as the `Visibility` of `package:trama_core/widgets.dart` does
/// (a constant [visible] writes the child or nothing); otherwise it writes
/// the `visibility` node, a [VisibilityNode].
///
/// ```dart
/// Visibility(visible: ready, child: Text('A'))
/// Visibility(
///   visible: ready,
///   maintainSize: true,
///   maintainAnimation: true,
///   maintainState: true,
///   child: Text('A'),
/// )
/// ```
final class Visibility extends StatelessWidget {
  /// Flutter's `Visibility(...)`.
  const Visibility({
    super.key,
    required this.child,
    this.replacement,
    this.visible,
    this.maintainState,
    this.maintainAnimation,
    this.maintainSize,
    this.maintainSemantics,
    this.maintainInteractivity,
    this.maintainFocusability,
  }) : variant = null;

  /// Flutter's `Visibility.maintain(...)`, written as
  /// `"variant": "maintain"`.
  const Visibility.maintain({super.key, required this.child, this.visible})
    : variant = 'maintain',
      replacement = null,
      maintainState = null,
      maintainAnimation = null,
      maintainSize = null,
      maintainSemantics = null,
      maintainInteractivity = null,
      maintainFocusability = null;

  /// The named constructor the widget was built with (`maintain`); `null`
  /// for the unnamed one.
  final String? variant;

  /// The widget to show or hide, as controlled by [visible].
  final Widget child;

  /// The widget to use when the child is not [visible], assuming that none
  /// of the `maintain` flags (in particular, [maintainState]) are set.
  final Widget? replacement;

  /// Switches between showing the [child] or hiding it: an `Expr<bool>`
  /// or `.literal(x)`; true when absent.
  final Value<bool>? visible;

  /// Whether to maintain the `State` objects of the [child] subtree when
  /// it is not [visible].
  final bool? maintainState;

  /// Whether to maintain animations within the [child] subtree when it is
  /// not [visible].
  final bool? maintainAnimation;

  /// Whether to maintain space for where the widget would have been.
  final bool? maintainSize;

  /// Whether to maintain the semantics for the widget when it is hidden.
  final bool? maintainSemantics;

  /// Whether to allow the widget to be interactive when hidden.
  final bool? maintainInteractivity;

  /// Whether to allow the widget to receive focus when hidden.
  final bool? maintainFocusability;

  @override
  Widget build(BuildContext context) {
    if (variant == null &&
        replacement == null &&
        maintainState == null &&
        maintainAnimation == null &&
        maintainSize == null &&
        maintainSemantics == null &&
        maintainInteractivity == null &&
        maintainFocusability == null) {
      return core.Visibility(
        key: key,
        visible: visible ?? const .literal(true),
        child: child,
      );
    }
    if (variant == 'maintain') {
      return VisibilityNode.maintain(key: key, visible: visible, child: child);
    }
    return VisibilityNode(
      key: key,
      visible: visible,
      maintainState: maintainState,
      maintainAnimation: maintainAnimation,
      maintainSize: maintainSize,
      maintainSemantics: maintainSemantics,
      maintainInteractivity: maintainInteractivity,
      maintainFocusability: maintainFocusability,
      replacement: replacement,
      child: child,
    );
  }
}

/// The `visibility` component, Flutter's `Visibility` as a node: shows its
/// child or the `replacement`, keeping what the `maintain` props say.
///
/// Screens write it through [Visibility], which writes an `if` instead
/// when no `maintain` prop nor `replacement` is set; the app decodes the
/// node into this class.
///
/// ```json
/// {"type": "visibility", "visible": {"$": "ready"}, "maintainSize": true,
///  "maintainAnimation": true, "maintainState": true,
///  "children": [{"type": "text", "data": "A"}]}
/// ```
final class VisibilityNode extends TramaWidget {
  /// The node of `Visibility(...)`.
  const VisibilityNode({
    super.key,
    required this.child,
    this.replacement,
    this.visible,
    this.maintainState,
    this.maintainAnimation,
    this.maintainSize,
    this.maintainSemantics,
    this.maintainInteractivity,
    this.maintainFocusability,
  }) : variant = null;

  /// The node of `Visibility.maintain(...)`, written as
  /// `"variant": "maintain"`.
  const VisibilityNode.maintain({
    super.key,
    required this.child,
    this.visible,
  }) : variant = 'maintain',
       replacement = null,
       maintainState = null,
       maintainAnimation = null,
       maintainSize = null,
       maintainSemantics = null,
       maintainInteractivity = null,
       maintainFocusability = null;

  /// Reads a `visibility` node.
  factory VisibilityNode.fromJson(NodeReader r) {
    final maintain = r.variant(const {'maintain'}) == 'maintain';
    final visible = r.boolean('visible');
    final child = r.child() ?? const NoWidget();
    if (maintain) {
      return VisibilityNode.maintain(visible: visible, child: child);
    }
    return VisibilityNode(
      visible: visible,
      maintainState: r.config.boolean('maintainState'),
      maintainAnimation: r.config.boolean('maintainAnimation'),
      maintainSize: r.config.boolean('maintainSize'),
      maintainSemantics: r.config.boolean('maintainSemantics'),
      maintainInteractivity: r.config.boolean('maintainInteractivity'),
      maintainFocusability: r.config.boolean('maintainFocusability'),
      replacement: r.slot('replacement'),
      child: child,
    );
  }

  /// The named constructor the widget was built with, as written in
  /// `"variant"` (`maintain`); `null` for the unnamed one.
  final String? variant;

  /// The widget to show or hide, as controlled by [visible].
  final Widget child;

  /// The widget to use when the child is not [visible].
  final Widget? replacement;

  /// Switches between showing the [child] or hiding it; true when absent.
  final Value<bool>? visible;

  /// Whether to maintain the `State` objects of the [child] subtree when
  /// it is not [visible].
  final bool? maintainState;

  /// Whether to maintain animations within the [child] subtree when it is
  /// not [visible].
  final bool? maintainAnimation;

  /// Whether to maintain space for where the widget would have been.
  final bool? maintainSize;

  /// Whether to maintain the semantics for the widget when it is hidden.
  final bool? maintainSemantics;

  /// Whether to allow the widget to be interactive when hidden.
  final bool? maintainInteractivity;

  /// Whether to allow the widget to receive focus when hidden.
  final bool? maintainFocusability;

  @override
  String get type => 'visibility';

  @override
  void encode(NodeWriter w) => w
    ..variant(variant)
    ..value('visible', visible)
    ..config('maintainState', maintainState)
    ..config('maintainAnimation', maintainAnimation)
    ..config('maintainSize', maintainSize)
    ..config('maintainSemantics', maintainSemantics)
    ..config('maintainInteractivity', maintainInteractivity)
    ..config('maintainFocusability', maintainFocusability)
    ..slot('replacement', replacement)
    ..child(child);
}

/// Flutter's `Wrap`: the `wrap` component, children in lines that wrap
/// when they run out of space.
///
/// ```dart
/// Wrap(spacing: 8, runSpacing: 8, children: [Text('A'), Text('B')])
/// ```
final class Wrap extends TramaWidget {
  /// Flutter's `Wrap(...)`.
  const Wrap({
    super.key,
    this.direction,
    this.alignment,
    this.spacing,
    this.runAlignment,
    this.runSpacing,
    this.crossAxisAlignment,
    this.textDirection,
    this.verticalDirection,
    this.clipBehavior,
    this.children = const [],
  });

  /// Reads a `wrap` node.
  factory Wrap.fromJson(NodeReader r) => Wrap(
    direction: r.axis('direction'),
    alignment: r.config.enumValue('alignment', WrapAlignment.values),
    spacing: r.config.number('spacing'),
    runAlignment: r.config.enumValue('runAlignment', WrapAlignment.values),
    runSpacing: r.config.number('runSpacing'),
    crossAxisAlignment: r.config.enumValue(
      'crossAxisAlignment',
      WrapCrossAlignment.values,
    ),
    textDirection: r.config.enumValue('textDirection', TextDirection.values),
    verticalDirection: r.config.enumValue(
      'verticalDirection',
      VerticalDirection.values,
    ),
    clipBehavior: r.config.enumValue('clipBehavior', Clip.values),
    children: r.children(),
  );

  /// The direction to use as the main axis.
  final Axis? direction;

  /// How the children within a run should be placed in the main axis.
  final WrapAlignment? alignment;

  /// How much space to place between children in a run in the main axis.
  final double? spacing;

  /// How the runs themselves should be placed in the cross axis.
  final WrapAlignment? runAlignment;

  /// How much space to place between the runs themselves in the cross
  /// axis.
  final double? runSpacing;

  /// How the children within a run should be aligned relative to each
  /// other in the cross axis.
  final WrapCrossAlignment? crossAxisAlignment;

  /// The order to lay children out horizontally.
  final TextDirection? textDirection;

  /// The order to lay children out vertically.
  final VerticalDirection? verticalDirection;

  /// How to clip; defaults to `Clip.none`.
  final Clip? clipBehavior;

  /// The widgets below this widget in the tree.
  final List<Widget> children;

  @override
  String get type => 'wrap';

  @override
  void encode(NodeWriter w) => w
    ..value('direction', direction)
    ..config('alignment', alignment)
    ..config('spacing', spacing)
    ..config('runAlignment', runAlignment)
    ..config('runSpacing', runSpacing)
    ..config('crossAxisAlignment', crossAxisAlignment)
    ..config('textDirection', textDirection)
    ..config('verticalDirection', verticalDirection)
    ..config('clipBehavior', clipBehavior)
    ..children(children);
}
