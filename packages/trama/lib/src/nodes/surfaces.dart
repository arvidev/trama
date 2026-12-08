// Group (h) of the component split: surfaces, dialogs and progress. The
// nodes of the group live here; their builders in
// packages/trama_components/lib/src/components/surfaces.dart.

import 'package:trama_core/widgets.dart';

import '../enums.dart';

/// The components of this group, by their `fromJson`, for `basicCatalog`.
const surfaceNodes = <NodeDecoder>[
  Card.fromJson,
  Divider.fromJson,
  ExpansionTile.fromJson,
  ListTile.fromJson,
  VerticalDivider.fromJson,
  AlertDialog.fromJson,
  Dialog.fromJson,
  SimpleDialog.fromJson,
  SimpleDialogOption.fromJson,
  SnackBar.fromJson,
  SnackBarAction.fromJson,
  CircularProgressIndicator.fromJson,
  LinearProgressIndicator.fromJson,
];

/// The methods of the list tiles that take the focus.
const _focusMethods = {'requestFocus': MethodSpec(), 'unfocus': MethodSpec()};

/// Flutter's `AlertDialog`: the `alertDialog` component, the dialog of
/// Material 3 with [title], [content] and [actions]. It draws in place, or
/// as the content of `Do.showDialog`; [AlertDialog.adaptive] is the
/// Cupertino dialog on iOS and macOS, for `Do.showAdaptiveDialog`.
///
/// ```dart
/// Do.showDialog(child: AlertDialog(
///   title: const Text('Remove?'),
///   actions: [TextButton(onPressed: Do.pop(const .literal(true)), child: const Text('Yes'))],
/// ))
/// ```
final class AlertDialog extends TramaWidget {
  /// Flutter's `AlertDialog(...)`.
  const AlertDialog({
    super.key,
    this.icon,
    this.iconPadding,
    this.iconColor,
    this.title,
    this.titlePadding,
    this.titleTextStyle,
    this.content,
    this.contentPadding,
    this.contentTextStyle,
    this.actions,
    this.actionsPadding,
    this.actionsAlignment,
    this.actionsOverflowAlignment,
    this.actionsOverflowDirection,
    this.actionsOverflowButtonSpacing,
    this.buttonPadding,
    this.backgroundColor,
    this.elevation,
    this.shadowColor,
    this.surfaceTintColor,
    this.semanticLabel,
    this.insetPadding,
    this.clipBehavior,
    this.shape,
    this.alignment,
    this.constraints,
    this.scrollable,
  }) : variant = null,
       insetAnimationDuration = null,
       insetAnimationCurve = null;

  /// Flutter's `AlertDialog.adaptive(...)`, written as
  /// `"variant": "adaptive"`.
  const AlertDialog.adaptive({
    super.key,
    this.icon,
    this.iconPadding,
    this.iconColor,
    this.title,
    this.titlePadding,
    this.titleTextStyle,
    this.content,
    this.contentPadding,
    this.contentTextStyle,
    this.actions,
    this.actionsPadding,
    this.actionsAlignment,
    this.actionsOverflowAlignment,
    this.actionsOverflowDirection,
    this.actionsOverflowButtonSpacing,
    this.buttonPadding,
    this.backgroundColor,
    this.elevation,
    this.shadowColor,
    this.surfaceTintColor,
    this.semanticLabel,
    this.insetPadding,
    this.clipBehavior,
    this.shape,
    this.alignment,
    this.constraints,
    this.scrollable,
    this.insetAnimationDuration,
    this.insetAnimationCurve,
  }) : variant = 'adaptive';

  /// Reads an `alertDialog` node.
  factory AlertDialog.fromJson(NodeReader r) {
    final adaptive = r.variant(const {'adaptive'}) == 'adaptive';
    final icon = r.slot('icon');
    final iconPadding = r.insets('iconPadding');
    final iconColor = r.color('iconColor');
    final title = r.slot('title');
    final titlePadding = r.insets('titlePadding');
    final titleTextStyle = r.textStyle('titleTextStyle');
    final content = r.slot('content');
    final contentPadding = r.insets('contentPadding');
    final contentTextStyle = r.textStyle('contentTextStyle');
    final actions = r.listSlot('actions');
    final actionsPadding = r.insets('actionsPadding');
    final actionsAlignment = r.mainAxisAlignment('actionsAlignment');
    final actionsOverflowAlignment = r.config.enumValue(
      'actionsOverflowAlignment',
      OverflowBarAlignment.values,
    );
    final actionsOverflowDirection = r.config.enumValue(
      'actionsOverflowDirection',
      VerticalDirection.values,
    );
    final actionsOverflowButtonSpacing = r.config.number(
      'actionsOverflowButtonSpacing',
    );
    final buttonPadding = r.insets('buttonPadding');
    final backgroundColor = r.color('backgroundColor');
    final elevation = r.config.number('elevation');
    final shadowColor = r.color('shadowColor');
    final surfaceTintColor = r.color('surfaceTintColor');
    final semanticLabel = r.text('semanticLabel');
    final insetPadding = r.insets('insetPadding');
    final clipBehavior = r.config.enumValue('clipBehavior', Clip.values);
    final shape = r.shape('shape');
    final alignment = r.alignment('alignment');
    final constraints = r.constraints('constraints');
    final scrollable = r.config.boolean('scrollable');
    if (adaptive) {
      return AlertDialog.adaptive(
        icon: icon,
        iconPadding: iconPadding,
        iconColor: iconColor,
        title: title,
        titlePadding: titlePadding,
        titleTextStyle: titleTextStyle,
        content: content,
        contentPadding: contentPadding,
        contentTextStyle: contentTextStyle,
        actions: actions,
        actionsPadding: actionsPadding,
        actionsAlignment: actionsAlignment,
        actionsOverflowAlignment: actionsOverflowAlignment,
        actionsOverflowDirection: actionsOverflowDirection,
        actionsOverflowButtonSpacing: actionsOverflowButtonSpacing,
        buttonPadding: buttonPadding,
        backgroundColor: backgroundColor,
        elevation: elevation,
        shadowColor: shadowColor,
        surfaceTintColor: surfaceTintColor,
        semanticLabel: semanticLabel,
        insetPadding: insetPadding,
        clipBehavior: clipBehavior,
        shape: shape,
        alignment: alignment,
        constraints: constraints,
        scrollable: scrollable,
        insetAnimationDuration: r.config.duration('insetAnimationDuration'),
        insetAnimationCurve: r.curve('insetAnimationCurve'),
      );
    }
    return AlertDialog(
      icon: icon,
      iconPadding: iconPadding,
      iconColor: iconColor,
      title: title,
      titlePadding: titlePadding,
      titleTextStyle: titleTextStyle,
      content: content,
      contentPadding: contentPadding,
      contentTextStyle: contentTextStyle,
      actions: actions,
      actionsPadding: actionsPadding,
      actionsAlignment: actionsAlignment,
      actionsOverflowAlignment: actionsOverflowAlignment,
      actionsOverflowDirection: actionsOverflowDirection,
      actionsOverflowButtonSpacing: actionsOverflowButtonSpacing,
      buttonPadding: buttonPadding,
      backgroundColor: backgroundColor,
      elevation: elevation,
      shadowColor: shadowColor,
      surfaceTintColor: surfaceTintColor,
      semanticLabel: semanticLabel,
      insetPadding: insetPadding,
      clipBehavior: clipBehavior,
      shape: shape,
      alignment: alignment,
      constraints: constraints,
      scrollable: scrollable,
    );
  }

  /// The named constructor the widget was built with, as written in
  /// `"variant"` (`adaptive`); `null` for the unnamed one.
  final String? variant;

  /// The icon above the [title].
  final Widget? icon;

  /// The padding around the [icon].
  final EdgeInsets? iconPadding;

  /// The color of the [icon].
  final Color? iconColor;

  /// The title of the dialog.
  final Widget? title;

  /// The padding around the [title].
  final EdgeInsets? titlePadding;

  /// The style of the [title].
  final TextStyle? titleTextStyle;

  /// The body of the dialog.
  final Widget? content;

  /// The padding around the [content].
  final EdgeInsets? contentPadding;

  /// The style of the text of the [content].
  final TextStyle? contentTextStyle;

  /// The buttons at the bottom of the dialog.
  final List<Widget>? actions;

  /// The padding around the [actions].
  final EdgeInsets? actionsPadding;

  /// How the [actions] are placed along the row.
  final MainAxisAlignment? actionsAlignment;

  /// How the [actions] are aligned when they overflow into a column.
  final OverflowBarAlignment? actionsOverflowAlignment;

  /// The order of the [actions] when they overflow into a column.
  final VerticalDirection? actionsOverflowDirection;

  /// The space between the [actions] when they overflow.
  final double? actionsOverflowButtonSpacing;

  /// The padding around each button of the [actions].
  final EdgeInsets? buttonPadding;

  /// The color of the surface.
  final Color? backgroundColor;

  /// The elevation of the dialog.
  final double? elevation;

  /// The color of the shadow.
  final Color? shadowColor;

  /// The color of the surface tint overlay.
  final Color? surfaceTintColor;

  /// The label read by assistive technologies.
  final String? semanticLabel;

  /// The space between the dialog and the edges of the screen.
  final EdgeInsets? insetPadding;

  /// How the content is clipped.
  final Clip? clipBehavior;

  /// The shape of the dialog.
  final ShapeBorder? shape;

  /// Where the dialog sits on the screen.
  final Alignment? alignment;

  /// The constraints of the dialog.
  final BoxConstraints? constraints;

  /// Whether the [title] and [content] scroll together.
  final bool? scrollable;

  /// How long the inset animation of [AlertDialog.adaptive] takes.
  final Duration? insetAnimationDuration;

  /// The curve of the inset animation of [AlertDialog.adaptive].
  final Curve? insetAnimationCurve;

  @override
  String get type => 'alertDialog';

  @override
  void encode(NodeWriter w) => w
    ..variant(variant)
    ..value('iconPadding', iconPadding)
    ..value('iconColor', iconColor)
    ..value('titlePadding', titlePadding)
    ..value('titleTextStyle', titleTextStyle)
    ..value('contentPadding', contentPadding)
    ..value('contentTextStyle', contentTextStyle)
    ..value('actionsPadding', actionsPadding)
    ..value('actionsAlignment', actionsAlignment)
    ..config('actionsOverflowAlignment', actionsOverflowAlignment)
    ..config('actionsOverflowDirection', actionsOverflowDirection)
    ..config('actionsOverflowButtonSpacing', actionsOverflowButtonSpacing)
    ..value('buttonPadding', buttonPadding)
    ..value('backgroundColor', backgroundColor)
    ..config('elevation', elevation)
    ..value('shadowColor', shadowColor)
    ..value('surfaceTintColor', surfaceTintColor)
    ..text('semanticLabel', semanticLabel)
    ..value('insetPadding', insetPadding)
    ..config('clipBehavior', clipBehavior)
    ..value('shape', shape)
    ..value('alignment', alignment)
    ..value('constraints', constraints)
    ..config('scrollable', scrollable)
    ..config('insetAnimationDuration', insetAnimationDuration)
    ..value('insetAnimationCurve', insetAnimationCurve)
    ..slot('icon', icon)
    ..slot('title', title)
    ..slot('content', content)
    ..listSlot('actions', actions);
}

/// Flutter's `Card`: the `card` component, a Material 3 card around its
/// [child], with the named constructors [Card.filled] and [Card.outlined].
///
/// ```dart
/// Card.outlined(child: ListTile(title: const Text('Order 42')))
/// ```
final class Card extends TramaWidget {
  /// Flutter's `Card(...)`.
  const Card({
    super.key,
    this.color,
    this.shadowColor,
    this.surfaceTintColor,
    this.elevation,
    this.shape,
    this.borderOnForeground,
    this.margin,
    this.clipBehavior,
    this.child,
    this.semanticContainer,
  }) : variant = null;

  /// Flutter's `Card.filled(...)`, written as `"variant": "filled"`.
  const Card.filled({
    super.key,
    this.color,
    this.shadowColor,
    this.surfaceTintColor,
    this.elevation,
    this.shape,
    this.borderOnForeground,
    this.margin,
    this.clipBehavior,
    this.child,
    this.semanticContainer,
  }) : variant = 'filled';

  /// Flutter's `Card.outlined(...)`, written as `"variant": "outlined"`.
  const Card.outlined({
    super.key,
    this.color,
    this.shadowColor,
    this.surfaceTintColor,
    this.elevation,
    this.shape,
    this.borderOnForeground,
    this.margin,
    this.clipBehavior,
    this.child,
    this.semanticContainer,
  }) : variant = 'outlined';

  /// Reads a `card` node.
  factory Card.fromJson(NodeReader r) {
    final variant = r.variant(const {'filled', 'outlined'});
    final color = r.color('color');
    final shadowColor = r.color('shadowColor');
    final surfaceTintColor = r.color('surfaceTintColor');
    final elevation = r.config.number('elevation');
    final shape = r.shape('shape');
    final borderOnForeground = r.config.boolean('borderOnForeground');
    final margin = r.insets('margin');
    final clipBehavior = r.config.enumValue('clipBehavior', Clip.values);
    final semanticContainer = r.config.boolean('semanticContainer');
    final child = r.child();
    return switch (variant) {
      'filled' => Card.filled(
        color: color,
        shadowColor: shadowColor,
        surfaceTintColor: surfaceTintColor,
        elevation: elevation,
        shape: shape,
        borderOnForeground: borderOnForeground,
        margin: margin,
        clipBehavior: clipBehavior,
        semanticContainer: semanticContainer,
        child: child,
      ),
      'outlined' => Card.outlined(
        color: color,
        shadowColor: shadowColor,
        surfaceTintColor: surfaceTintColor,
        elevation: elevation,
        shape: shape,
        borderOnForeground: borderOnForeground,
        margin: margin,
        clipBehavior: clipBehavior,
        semanticContainer: semanticContainer,
        child: child,
      ),
      _ => Card(
        color: color,
        shadowColor: shadowColor,
        surfaceTintColor: surfaceTintColor,
        elevation: elevation,
        shape: shape,
        borderOnForeground: borderOnForeground,
        margin: margin,
        clipBehavior: clipBehavior,
        semanticContainer: semanticContainer,
        child: child,
      ),
    };
  }

  /// The named constructor the widget was built with, as written in
  /// `"variant"` (`filled` or `outlined`); `null` for the unnamed one.
  final String? variant;

  /// The color of the surface of the card.
  final Color? color;

  /// The color of the shadow below the card.
  final Color? shadowColor;

  /// The color of the surface tint overlay.
  final Color? surfaceTintColor;

  /// The elevation of the card.
  final double? elevation;

  /// The shape of the card.
  final ShapeBorder? shape;

  /// Whether the border of the [shape] is painted in front of the [child].
  final bool? borderOnForeground;

  /// The space around the card.
  final EdgeInsets? margin;

  /// How the content is clipped.
  final Clip? clipBehavior;

  /// The content of the card.
  final Widget? child;

  /// Whether the card is a single semantic container.
  final bool? semanticContainer;

  @override
  String get type => 'card';

  @override
  void encode(NodeWriter w) => w
    ..variant(variant)
    ..value('color', color)
    ..value('shadowColor', shadowColor)
    ..value('surfaceTintColor', surfaceTintColor)
    ..config('elevation', elevation)
    ..value('shape', shape)
    ..config('borderOnForeground', borderOnForeground)
    ..value('margin', margin)
    ..config('clipBehavior', clipBehavior)
    ..config('semanticContainer', semanticContainer)
    ..child(child);
}

/// Flutter's `Divider`: the `divider` component, a thin horizontal line.
///
/// ```dart
/// const Divider(height: 1)
/// ```
final class Divider extends TramaWidget {
  /// Flutter's `Divider(...)`.
  const Divider({
    super.key,
    this.height,
    this.thickness,
    this.indent,
    this.endIndent,
    this.color,
    this.radius,
  });

  /// Reads a `divider` node.
  factory Divider.fromJson(NodeReader r) => Divider(
    height: r.config.number('height'),
    thickness: r.config.number('thickness'),
    indent: r.config.number('indent'),
    endIndent: r.config.number('endIndent'),
    color: r.color('color'),
    radius: r.borderRadius('radius'),
  );

  /// The height the divider takes.
  final double? height;

  /// The thickness of the line.
  final double? thickness;

  /// The empty space before the line.
  final double? indent;

  /// The empty space after the line.
  final double? endIndent;

  /// The color of the line.
  final Color? color;

  /// The radius of the ends of the line.
  final BorderRadius? radius;

  @override
  String get type => 'divider';

  @override
  void encode(NodeWriter w) => w
    ..config('height', height)
    ..config('thickness', thickness)
    ..config('indent', indent)
    ..config('endIndent', endIndent)
    ..value('color', color)
    ..value('radius', radius);
}

/// Flutter's `VerticalDivider`: the `verticalDivider` component, a thin
/// vertical line.
///
/// ```dart
/// const VerticalDivider(width: 1)
/// ```
final class VerticalDivider extends TramaWidget {
  /// Flutter's `VerticalDivider(...)`.
  const VerticalDivider({
    super.key,
    this.width,
    this.thickness,
    this.indent,
    this.endIndent,
    this.color,
    this.radius,
  });

  /// Reads a `verticalDivider` node.
  factory VerticalDivider.fromJson(NodeReader r) => VerticalDivider(
    width: r.config.number('width'),
    thickness: r.config.number('thickness'),
    indent: r.config.number('indent'),
    endIndent: r.config.number('endIndent'),
    color: r.color('color'),
    radius: r.borderRadius('radius'),
  );

  /// The width the divider takes.
  final double? width;

  /// The thickness of the line.
  final double? thickness;

  /// The empty space above the line.
  final double? indent;

  /// The empty space below the line.
  final double? endIndent;

  /// The color of the line.
  final Color? color;

  /// The radius of the ends of the line.
  final BorderRadius? radius;

  @override
  String get type => 'verticalDivider';

  @override
  void encode(NodeWriter w) => w
    ..config('width', width)
    ..config('thickness', thickness)
    ..config('indent', indent)
    ..config('endIndent', endIndent)
    ..value('color', color)
    ..value('radius', radius);
}

/// Flutter's `ExpansionTile`: the `expansionTile` component, a list tile
/// that expands to show its [children].
///
/// ```dart
/// ExpansionTile(
///   key: const Key('faq'),
///   bind: open,
///   title: const Text('How to pay?'),
///   children: [const Text('With a card.')],
/// )
/// ```
///
/// With [bind], the tile opens and closes with the state and writes
/// whether it is open. Steps call `expand` and `collapse` on it by its key.
final class ExpansionTile extends TramaWidget {
  /// Flutter's `ExpansionTile(...)`.
  const ExpansionTile({
    super.key,
    this.leading,
    required this.title,
    this.subtitle,
    this.onExpansionChanged,
    this.children = const [],
    this.trailing,
    this.showTrailingIcon,
    this.initiallyExpanded,
    this.maintainState,
    this.tilePadding,
    this.expandedCrossAxisAlignment,
    this.expandedAlignment,
    this.childrenPadding,
    this.backgroundColor,
    this.collapsedBackgroundColor,
    this.textColor,
    this.collapsedTextColor,
    this.iconColor,
    this.collapsedIconColor,
    this.shape,
    this.collapsedShape,
    this.clipBehavior,
    this.controlAffinity,
    this.dense,
    this.splashColor,
    this.visualDensity,
    this.minTileHeight,
    this.enableFeedback,
    this.enabled,
    this.expansionAnimationStyle,
    this.internalAddSemanticForOnTap,
    this.bind,
  });

  /// Reads an `expansionTile` node.
  factory ExpansionTile.fromJson(NodeReader r) => ExpansionTile(
    showTrailingIcon: r.config.boolean('showTrailingIcon'),
    initiallyExpanded: r.config.boolean('initiallyExpanded'),
    maintainState: r.config.boolean('maintainState'),
    tilePadding: r.insets('tilePadding'),
    expandedCrossAxisAlignment: r.crossAxisAlignment(
      'expandedCrossAxisAlignment',
    ),
    expandedAlignment: r.alignment('expandedAlignment'),
    childrenPadding: r.insets('childrenPadding'),
    backgroundColor: r.color('backgroundColor'),
    collapsedBackgroundColor: r.color('collapsedBackgroundColor'),
    textColor: r.color('textColor'),
    collapsedTextColor: r.color('collapsedTextColor'),
    iconColor: r.color('iconColor'),
    collapsedIconColor: r.color('collapsedIconColor'),
    shape: r.shape('shape'),
    collapsedShape: r.shape('collapsedShape'),
    clipBehavior: r.config.enumValue('clipBehavior', Clip.values),
    controlAffinity: r.config.enumValue(
      'controlAffinity',
      ListTileControlAffinity.values,
    ),
    dense: r.config.boolean('dense'),
    splashColor: r.color('splashColor'),
    visualDensity: r.config.enumValue('visualDensity', VisualDensity.values),
    minTileHeight: r.config.number('minTileHeight'),
    enableFeedback: r.config.boolean('enableFeedback'),
    enabled: r.boolean('enabled'),
    expansionAnimationStyle: r.animationStyle('expansionAnimationStyle'),
    internalAddSemanticForOnTap: r.config.boolean(
      'internalAddSemanticForOnTap',
    ),
    onExpansionChanged: r.event('expansionChanged'),
    leading: r.slot('leading'),
    title: r.slot('title') ?? const NoWidget(),
    subtitle: r.slot('subtitle'),
    trailing: r.slot('trailing'),
    children: r.children(),
    bind: r.bind<bool?>(PropType.boolean),
  );

  /// The widget before the [title].
  final Widget? leading;

  /// The title of the tile.
  final Widget title;

  /// The line below the [title].
  final Widget? subtitle;

  /// Fires with whether the tile is now open.
  final Action? onExpansionChanged;

  /// What the tile shows when it is open.
  final List<Widget> children;

  /// The widget after the [title]; the arrow of Material by default.
  final Widget? trailing;

  /// Whether the arrow shows when there is no [trailing].
  final bool? showTrailingIcon;

  /// Whether the tile starts open (without [bind]).
  final bool? initiallyExpanded;

  /// Whether the [children] stay in the tree while the tile is closed.
  final bool? maintainState;

  /// The padding of the tile.
  final EdgeInsets? tilePadding;

  /// How the [children] are aligned across the column.
  final CrossAxisAlignment? expandedCrossAxisAlignment;

  /// How the [children] are aligned in the open tile.
  final Alignment? expandedAlignment;

  /// The padding of the [children].
  final EdgeInsets? childrenPadding;

  /// The color of the open tile.
  final Color? backgroundColor;

  /// The color of the closed tile.
  final Color? collapsedBackgroundColor;

  /// The color of the text of the open tile.
  final Color? textColor;

  /// The color of the text of the closed tile.
  final Color? collapsedTextColor;

  /// The color of the icons of the open tile.
  final Color? iconColor;

  /// The color of the icons of the closed tile.
  final Color? collapsedIconColor;

  /// The shape of the open tile.
  final ShapeBorder? shape;

  /// The shape of the closed tile.
  final ShapeBorder? collapsedShape;

  /// How the content is clipped.
  final Clip? clipBehavior;

  /// Where the arrow goes.
  final ListTileControlAffinity? controlAffinity;

  /// Whether the tile is dense.
  final bool? dense;

  /// The color of the ink splash.
  final Color? splashColor;

  /// The density of the tile: `standard`, `comfortable`, `compact` or
  /// `adaptivePlatformDensity`.
  final VisualDensity? visualDensity;

  /// The minimum height of the tile.
  final double? minTileHeight;

  /// Whether gestures give acoustic and haptic feedback.
  final bool? enableFeedback;

  /// Whether the tile reacts to taps.
  final Value<bool>? enabled;

  /// The animation of opening and closing.
  final AnimationStyle? expansionAnimationStyle;

  /// Whether the tile adds the tap semantics itself.
  final bool? internalAddSemanticForOnTap;

  /// The state boolean the tile follows and writes: whether it is open.
  final Ref<bool?>? bind;

  @override
  String get type => 'expansionTile';

  @override
  Map<String, MethodSpec> get methods => const {
    'expand': MethodSpec(),
    'collapse': MethodSpec(),
  };

  @override
  void encode(NodeWriter w) => w
    ..config('showTrailingIcon', showTrailingIcon)
    ..config('initiallyExpanded', initiallyExpanded)
    ..config('maintainState', maintainState)
    ..value('tilePadding', tilePadding)
    ..value('expandedCrossAxisAlignment', expandedCrossAxisAlignment)
    ..value('expandedAlignment', expandedAlignment)
    ..value('childrenPadding', childrenPadding)
    ..value('backgroundColor', backgroundColor)
    ..value('collapsedBackgroundColor', collapsedBackgroundColor)
    ..value('textColor', textColor)
    ..value('collapsedTextColor', collapsedTextColor)
    ..value('iconColor', iconColor)
    ..value('collapsedIconColor', collapsedIconColor)
    ..value('shape', shape)
    ..value('collapsedShape', collapsedShape)
    ..config('clipBehavior', clipBehavior)
    ..config('controlAffinity', controlAffinity)
    ..config('dense', dense)
    ..value('splashColor', splashColor)
    ..config('visualDensity', visualDensity)
    ..config('minTileHeight', minTileHeight)
    ..config('enableFeedback', enableFeedback)
    ..value('enabled', enabled)
    ..value('expansionAnimationStyle', expansionAnimationStyle)
    ..config('internalAddSemanticForOnTap', internalAddSemanticForOnTap)
    ..event('expansionChanged', onExpansionChanged)
    ..slot('leading', leading)
    ..slot('title', title)
    ..slot('subtitle', subtitle)
    ..slot('trailing', trailing)
    ..children(children)
    ..bind(bind);
}

/// Flutter's `ListTile`: the `listTile` component, a row of a list with a
/// [title], a [subtitle] and [leading] and [trailing] widgets.
///
/// ```dart
/// ListTile(
///   title: const Text('Order 42'),
///   trailing: const Icon(Icons.chevron_right),
///   onTap: Do.push(.id('shop/order')),
/// )
/// ```
///
/// Steps call `requestFocus` and `unfocus` on it by its key.
final class ListTile extends TramaWidget {
  /// Flutter's `ListTile(...)`.
  const ListTile({
    super.key,
    this.leading,
    this.title,
    this.subtitle,
    this.trailing,
    this.isThreeLine,
    this.dense,
    this.visualDensity,
    this.shape,
    this.style,
    this.selectedColor,
    this.iconColor,
    this.textColor,
    this.titleTextStyle,
    this.subtitleTextStyle,
    this.leadingAndTrailingTextStyle,
    this.contentPadding,
    this.enabled,
    this.onTap,
    this.onLongPress,
    this.onFocusChange,
    this.selected,
    this.focusColor,
    this.hoverColor,
    this.splashColor,
    this.autofocus,
    this.tileColor,
    this.selectedTileColor,
    this.enableFeedback,
    this.horizontalTitleGap,
    this.minVerticalPadding,
    this.minLeadingWidth,
    this.minTileHeight,
    this.titleAlignment,
    this.internalAddSemanticForOnTap,
  });

  /// Reads a `listTile` node.
  factory ListTile.fromJson(NodeReader r) => ListTile(
    isThreeLine: r.config.boolean('isThreeLine'),
    dense: r.config.boolean('dense'),
    visualDensity: r.config.enumValue('visualDensity', VisualDensity.values),
    shape: r.shape('shape'),
    style: r.enumValue('style', ListTileStyle.values),
    selectedColor: r.color('selectedColor'),
    iconColor: r.color('iconColor'),
    textColor: r.color('textColor'),
    titleTextStyle: r.textStyle('titleTextStyle'),
    subtitleTextStyle: r.textStyle('subtitleTextStyle'),
    leadingAndTrailingTextStyle: r.textStyle('leadingAndTrailingTextStyle'),
    contentPadding: r.insets('contentPadding'),
    enabled: r.boolean('enabled'),
    selected: r.boolean('selected'),
    focusColor: r.color('focusColor'),
    hoverColor: r.color('hoverColor'),
    splashColor: r.color('splashColor'),
    autofocus: r.config.boolean('autofocus'),
    tileColor: r.color('tileColor'),
    selectedTileColor: r.color('selectedTileColor'),
    enableFeedback: r.config.boolean('enableFeedback'),
    horizontalTitleGap: r.config.number('horizontalTitleGap'),
    minVerticalPadding: r.config.number('minVerticalPadding'),
    minLeadingWidth: r.config.number('minLeadingWidth'),
    minTileHeight: r.config.number('minTileHeight'),
    titleAlignment: r.config.enumValue(
      'titleAlignment',
      ListTileTitleAlignment.values,
    ),
    internalAddSemanticForOnTap: r.config.boolean(
      'internalAddSemanticForOnTap',
    ),
    onTap: r.event('tap'),
    onLongPress: r.event('longPress'),
    onFocusChange: r.event('focusChange'),
    leading: r.slot('leading'),
    title: r.slot('title'),
    subtitle: r.slot('subtitle'),
    trailing: r.slot('trailing'),
  );

  /// The widget before the [title].
  final Widget? leading;

  /// The title of the tile.
  final Widget? title;

  /// The line below the [title].
  final Widget? subtitle;

  /// The widget after the [title].
  final Widget? trailing;

  /// Whether the [subtitle] takes two lines.
  final bool? isThreeLine;

  /// Whether the tile is dense.
  final bool? dense;

  /// The density of the tile: `standard`, `comfortable`, `compact` or
  /// `adaptivePlatformDensity`.
  final VisualDensity? visualDensity;

  /// The shape of the tile.
  final ShapeBorder? shape;

  /// The style of the tile: a list or a drawer.
  final Value<ListTileStyle>? style;

  /// The color of the text and icons of the selected tile.
  final Color? selectedColor;

  /// The color of the icons.
  final Color? iconColor;

  /// The color of the text.
  final Color? textColor;

  /// The style of the [title].
  final TextStyle? titleTextStyle;

  /// The style of the [subtitle].
  final TextStyle? subtitleTextStyle;

  /// The style of the text of [leading] and [trailing].
  final TextStyle? leadingAndTrailingTextStyle;

  /// The padding of the tile.
  final EdgeInsets? contentPadding;

  /// Whether the tile reacts to taps.
  final Value<bool>? enabled;

  /// Fires when the tile is tapped.
  final Action? onTap;

  /// Fires when the tile is long pressed.
  final Action? onLongPress;

  /// Fires with whether the tile has the focus.
  final Action? onFocusChange;

  /// Whether the tile is selected.
  final Value<bool>? selected;

  /// The color of the focused tile.
  final Color? focusColor;

  /// The color of the hovered tile.
  final Color? hoverColor;

  /// The color of the ink splash.
  final Color? splashColor;

  /// Whether the tile takes the focus when it appears.
  final bool? autofocus;

  /// The color of the tile.
  final Color? tileColor;

  /// The color of the selected tile.
  final Color? selectedTileColor;

  /// Whether gestures give acoustic and haptic feedback.
  final bool? enableFeedback;

  /// The space between [leading] and the [title].
  final double? horizontalTitleGap;

  /// The minimum padding above and below the [title].
  final double? minVerticalPadding;

  /// The minimum width of [leading].
  final double? minLeadingWidth;

  /// The minimum height of the tile.
  final double? minTileHeight;

  /// How [leading] and [trailing] are aligned with the [title].
  final ListTileTitleAlignment? titleAlignment;

  /// Whether the tile adds the tap semantics itself.
  final bool? internalAddSemanticForOnTap;

  @override
  String get type => 'listTile';

  @override
  Map<String, MethodSpec> get methods => _focusMethods;

  @override
  void encode(NodeWriter w) => w
    ..config('isThreeLine', isThreeLine)
    ..config('dense', dense)
    ..config('visualDensity', visualDensity)
    ..value('shape', shape)
    ..value('style', style)
    ..value('selectedColor', selectedColor)
    ..value('iconColor', iconColor)
    ..value('textColor', textColor)
    ..value('titleTextStyle', titleTextStyle)
    ..value('subtitleTextStyle', subtitleTextStyle)
    ..value('leadingAndTrailingTextStyle', leadingAndTrailingTextStyle)
    ..value('contentPadding', contentPadding)
    ..value('enabled', enabled)
    ..value('selected', selected)
    ..value('focusColor', focusColor)
    ..value('hoverColor', hoverColor)
    ..value('splashColor', splashColor)
    ..config('autofocus', autofocus)
    ..value('tileColor', tileColor)
    ..value('selectedTileColor', selectedTileColor)
    ..config('enableFeedback', enableFeedback)
    ..config('horizontalTitleGap', horizontalTitleGap)
    ..config('minVerticalPadding', minVerticalPadding)
    ..config('minLeadingWidth', minLeadingWidth)
    ..config('minTileHeight', minTileHeight)
    ..config('titleAlignment', titleAlignment)
    ..config('internalAddSemanticForOnTap', internalAddSemanticForOnTap)
    ..event('tap', onTap)
    ..event('longPress', onLongPress)
    ..event('focusChange', onFocusChange)
    ..slot('leading', leading)
    ..slot('title', title)
    ..slot('subtitle', subtitle)
    ..slot('trailing', trailing);
}

/// Flutter's `Dialog`: the `dialog` component, the Material surface of a
/// dialog around its [child], with the named constructor
/// [Dialog.fullscreen]. It draws in place, or as the content of
/// `Do.showDialog`.
///
/// ```dart
/// Do.showDialog(child: Dialog(child: Padding(
///   padding: const .all(24),
///   child: const Text('Saved'),
/// )))
/// ```
final class Dialog extends TramaWidget {
  /// Flutter's `Dialog(...)`.
  const Dialog({
    super.key,
    this.backgroundColor,
    this.elevation,
    this.shadowColor,
    this.surfaceTintColor,
    this.insetAnimationDuration,
    this.insetAnimationCurve,
    this.insetPadding,
    this.clipBehavior,
    this.shape,
    this.alignment,
    this.child,
    this.semanticsRole,
    this.constraints,
  }) : variant = null;

  /// Flutter's `Dialog.fullscreen(...)`, written as
  /// `"variant": "fullscreen"`.
  const Dialog.fullscreen({
    super.key,
    this.backgroundColor,
    this.insetAnimationDuration,
    this.insetAnimationCurve,
    this.child,
    this.semanticsRole,
  }) : variant = 'fullscreen',
       elevation = null,
       shadowColor = null,
       surfaceTintColor = null,
       insetPadding = null,
       clipBehavior = null,
       shape = null,
       alignment = null,
       constraints = null;

  /// Reads a `dialog` node.
  factory Dialog.fromJson(NodeReader r) {
    final variant = r.variant(const {'fullscreen'});
    if (variant == 'fullscreen') {
      return Dialog.fullscreen(
        backgroundColor: r.color('backgroundColor'),
        insetAnimationDuration: r.config.duration('insetAnimationDuration'),
        insetAnimationCurve: r.curve('insetAnimationCurve'),
        semanticsRole: r.config.enumValue(
          'semanticsRole',
          SemanticsRole.values,
        ),
        child: r.child(),
      );
    }
    return Dialog(
      backgroundColor: r.color('backgroundColor'),
      elevation: r.config.number('elevation'),
      shadowColor: r.color('shadowColor'),
      surfaceTintColor: r.color('surfaceTintColor'),
      insetAnimationDuration: r.config.duration('insetAnimationDuration'),
      insetAnimationCurve: r.curve('insetAnimationCurve'),
      insetPadding: r.insets('insetPadding'),
      clipBehavior: r.config.enumValue('clipBehavior', Clip.values),
      shape: r.shape('shape'),
      alignment: r.alignment('alignment'),
      semanticsRole: r.config.enumValue('semanticsRole', SemanticsRole.values),
      constraints: r.constraints('constraints'),
      child: r.child(),
    );
  }

  /// The named constructor the widget was built with, as written in
  /// `"variant"` (`fullscreen`); `null` for the unnamed one.
  final String? variant;

  /// The color of the surface.
  final Color? backgroundColor;

  /// The elevation of the dialog.
  final double? elevation;

  /// The color of the shadow.
  final Color? shadowColor;

  /// The color of the surface tint overlay.
  final Color? surfaceTintColor;

  /// How long the inset animation takes.
  final Duration? insetAnimationDuration;

  /// The curve of the inset animation.
  final Curve? insetAnimationCurve;

  /// The space between the dialog and the edges of the screen.
  final EdgeInsets? insetPadding;

  /// How the content is clipped.
  final Clip? clipBehavior;

  /// The shape of the dialog.
  final ShapeBorder? shape;

  /// Where the dialog sits on the screen.
  final Alignment? alignment;

  /// The content of the dialog.
  final Widget? child;

  /// The semantic role of the dialog; `dialog` by default.
  final SemanticsRole? semanticsRole;

  /// The constraints of the dialog.
  final BoxConstraints? constraints;

  @override
  String get type => 'dialog';

  @override
  void encode(NodeWriter w) => w
    ..variant(variant)
    ..value('backgroundColor', backgroundColor)
    ..config('elevation', elevation)
    ..value('shadowColor', shadowColor)
    ..value('surfaceTintColor', surfaceTintColor)
    ..config('insetAnimationDuration', insetAnimationDuration)
    ..value('insetAnimationCurve', insetAnimationCurve)
    ..value('insetPadding', insetPadding)
    ..config('clipBehavior', clipBehavior)
    ..value('shape', shape)
    ..value('alignment', alignment)
    ..config('semanticsRole', semanticsRole)
    ..value('constraints', constraints)
    ..child(child);
}

/// Flutter's `SimpleDialog`: the `simpleDialog` component, a dialog with a
/// [title] and a list of options ([children], usually
/// [SimpleDialogOption]s).
///
/// ```dart
/// Do.showDialog(child: SimpleDialog(
///   title: const Text('Size'),
///   children: [
///     SimpleDialogOption(onPressed: Do.pop(const .literal('S')), child: const Text('S')),
///     SimpleDialogOption(onPressed: Do.pop(const .literal('M')), child: const Text('M')),
///   ],
/// ))
/// ```
final class SimpleDialog extends TramaWidget {
  /// Flutter's `SimpleDialog(...)`.
  const SimpleDialog({
    super.key,
    this.title,
    this.titlePadding,
    this.titleTextStyle,
    this.children = const [],
    this.contentPadding,
    this.contentTextStyle,
    this.backgroundColor,
    this.elevation,
    this.shadowColor,
    this.surfaceTintColor,
    this.semanticLabel,
    this.insetPadding,
    this.clipBehavior,
    this.shape,
    this.alignment,
    this.constraints,
  });

  /// Reads a `simpleDialog` node.
  factory SimpleDialog.fromJson(NodeReader r) => SimpleDialog(
    titlePadding: r.insets('titlePadding'),
    titleTextStyle: r.textStyle('titleTextStyle'),
    contentPadding: r.insets('contentPadding'),
    contentTextStyle: r.textStyle('contentTextStyle'),
    backgroundColor: r.color('backgroundColor'),
    elevation: r.config.number('elevation'),
    shadowColor: r.color('shadowColor'),
    surfaceTintColor: r.color('surfaceTintColor'),
    semanticLabel: r.text('semanticLabel'),
    insetPadding: r.insets('insetPadding'),
    clipBehavior: r.config.enumValue('clipBehavior', Clip.values),
    shape: r.shape('shape'),
    alignment: r.alignment('alignment'),
    constraints: r.constraints('constraints'),
    title: r.slot('title'),
    children: r.children(),
  );

  /// The title of the dialog.
  final Widget? title;

  /// The padding around the [title].
  final EdgeInsets? titlePadding;

  /// The style of the [title].
  final TextStyle? titleTextStyle;

  /// The options of the dialog.
  final List<Widget> children;

  /// The padding around the [children].
  final EdgeInsets? contentPadding;

  /// The style of the text of the [children].
  final TextStyle? contentTextStyle;

  /// The color of the surface.
  final Color? backgroundColor;

  /// The elevation of the dialog.
  final double? elevation;

  /// The color of the shadow.
  final Color? shadowColor;

  /// The color of the surface tint overlay.
  final Color? surfaceTintColor;

  /// The label read by assistive technologies.
  final String? semanticLabel;

  /// The space between the dialog and the edges of the screen.
  final EdgeInsets? insetPadding;

  /// How the content is clipped.
  final Clip? clipBehavior;

  /// The shape of the dialog.
  final ShapeBorder? shape;

  /// Where the dialog sits on the screen.
  final Alignment? alignment;

  /// The constraints of the dialog.
  final BoxConstraints? constraints;

  @override
  String get type => 'simpleDialog';

  @override
  void encode(NodeWriter w) => w
    ..value('titlePadding', titlePadding)
    ..value('titleTextStyle', titleTextStyle)
    ..value('contentPadding', contentPadding)
    ..value('contentTextStyle', contentTextStyle)
    ..value('backgroundColor', backgroundColor)
    ..config('elevation', elevation)
    ..value('shadowColor', shadowColor)
    ..value('surfaceTintColor', surfaceTintColor)
    ..text('semanticLabel', semanticLabel)
    ..value('insetPadding', insetPadding)
    ..config('clipBehavior', clipBehavior)
    ..value('shape', shape)
    ..value('alignment', alignment)
    ..value('constraints', constraints)
    ..slot('title', title)
    ..children(children);
}

/// Flutter's `SimpleDialogOption`: the `simpleDialogOption` component, an
/// option of a [SimpleDialog].
///
/// ```dart
/// SimpleDialogOption(onPressed: Do.pop(const .literal('S')), child: const Text('Small'))
/// ```
final class SimpleDialogOption extends TramaWidget {
  /// Flutter's `SimpleDialogOption(...)`.
  const SimpleDialogOption({
    super.key,
    this.onPressed,
    this.padding,
    this.child,
  });

  /// Reads a `simpleDialogOption` node.
  factory SimpleDialogOption.fromJson(NodeReader r) => SimpleDialogOption(
    padding: r.insets('padding'),
    onPressed: r.event('pressed'),
    child: r.child(),
  );

  /// Fires when the option is chosen.
  final Action? onPressed;

  /// The padding around the [child].
  final EdgeInsets? padding;

  /// The content of the option.
  final Widget? child;

  @override
  String get type => 'simpleDialogOption';

  @override
  void encode(NodeWriter w) => w
    ..value('padding', padding)
    ..event('pressed', onPressed)
    ..child(child);
}

/// Flutter's `SnackBar`: the `snackBar` component, a short message at the
/// bottom of the page, shown with `Do.showSnackBar`.
///
/// ```dart
/// Do.showSnackBar(SnackBar(
///   content: const Text('Removed'),
///   action: SnackBarAction(label: 'Undo', onPressed: Do.run(undo)),
/// ))
/// ```
///
/// Its [action] is read as data: a [SnackBarAction]. Drawn anywhere else
/// than in `showSnackBar`, it shows in place, fully shown.
final class SnackBar extends TramaWidget {
  /// Flutter's `SnackBar(...)`.
  const SnackBar({
    super.key,
    required this.content,
    this.backgroundColor,
    this.elevation,
    this.margin,
    this.padding,
    this.width,
    this.shape,
    this.hitTestBehavior,
    this.behavior,
    this.action,
    this.actionOverflowThreshold,
    this.showCloseIcon,
    this.closeIconColor,
    this.duration,
    this.persist,
    this.onVisible,
    this.dismissDirection,
    this.clipBehavior,
  });

  /// Reads a `snackBar` node.
  factory SnackBar.fromJson(NodeReader r) => SnackBar(
    backgroundColor: r.color('backgroundColor'),
    elevation: r.config.number('elevation'),
    margin: r.insets('margin'),
    padding: r.insets('padding'),
    width: r.config.number('width'),
    shape: r.shape('shape'),
    hitTestBehavior: r.config.enumValue(
      'hitTestBehavior',
      HitTestBehavior.values,
    ),
    behavior: r.config.enumValue('behavior', SnackBarBehavior.values),
    actionOverflowThreshold: r.config.number('actionOverflowThreshold'),
    showCloseIcon: r.config.boolean('showCloseIcon'),
    closeIconColor: r.color('closeIconColor'),
    duration: r.config.duration('duration'),
    persist: r.config.boolean('persist'),
    dismissDirection: r.config.enumValue(
      'dismissDirection',
      DismissDirection.values,
    ),
    clipBehavior: r.config.enumValue('clipBehavior', Clip.values),
    onVisible: r.event('visible'),
    content: r.slot('content') ?? const NoWidget(),
    action: r.slot('action'),
  );

  /// The message.
  final Widget content;

  /// The color of the snack bar.
  final Color? backgroundColor;

  /// The elevation of the snack bar.
  final double? elevation;

  /// The space around a floating snack bar.
  final EdgeInsets? margin;

  /// The padding of the [content].
  final EdgeInsets? padding;

  /// The width of a floating snack bar.
  final double? width;

  /// The shape of the snack bar.
  final ShapeBorder? shape;

  /// How the snack bar takes the touches.
  final HitTestBehavior? hitTestBehavior;

  /// Whether the snack bar is fixed or floating.
  final SnackBarBehavior? behavior;

  /// The button of the snack bar: a [SnackBarAction].
  final Widget? action;

  /// How wide the [action] may be before it goes below the [content].
  final double? actionOverflowThreshold;

  /// Whether a close button shows.
  final bool? showCloseIcon;

  /// The color of the close button.
  final Color? closeIconColor;

  /// How long the snack bar stays; 4 seconds by default.
  final Duration? duration;

  /// Whether the snack bar stays until it is closed, even with an
  /// [action].
  final bool? persist;

  /// Fires when the snack bar is first shown.
  final Action? onVisible;

  /// The direction the snack bar is swiped away.
  final DismissDirection? dismissDirection;

  /// How the content is clipped; `hardEdge` by default.
  final Clip? clipBehavior;

  @override
  String get type => 'snackBar';

  @override
  void encode(NodeWriter w) => w
    ..value('backgroundColor', backgroundColor)
    ..config('elevation', elevation)
    ..value('margin', margin)
    ..value('padding', padding)
    ..config('width', width)
    ..value('shape', shape)
    ..config('hitTestBehavior', hitTestBehavior)
    ..config('behavior', behavior)
    ..config('actionOverflowThreshold', actionOverflowThreshold)
    ..config('showCloseIcon', showCloseIcon)
    ..value('closeIconColor', closeIconColor)
    ..config('duration', duration)
    ..config('persist', persist)
    ..config('dismissDirection', dismissDirection)
    ..config('clipBehavior', clipBehavior)
    ..event('visible', onVisible)
    ..slot('content', content)
    ..slot('action', action);
}

/// Flutter's `SnackBarAction`: the `snackBarAction` component, the button
/// of a [SnackBar]; pressing it closes the snack bar, as in Flutter.
///
/// ```dart
/// SnackBarAction(label: 'Undo', onPressed: Do.run(undo))
/// ```
final class SnackBarAction extends TramaWidget {
  /// Flutter's `SnackBarAction(...)`.
  const SnackBarAction({
    super.key,
    this.textColor,
    this.disabledTextColor,
    this.backgroundColor,
    this.disabledBackgroundColor,
    required this.label,
    this.onPressed,
  });

  /// Reads a `snackBarAction` node.
  factory SnackBarAction.fromJson(NodeReader r) => SnackBarAction(
    textColor: r.color('textColor'),
    disabledTextColor: r.color('disabledTextColor'),
    backgroundColor: r.color('backgroundColor'),
    disabledBackgroundColor: r.color('disabledBackgroundColor'),
    label: r.requireText('label'),
    onPressed: r.event('pressed'),
  );

  /// The color of the [label].
  final Color? textColor;

  /// The color of the [label] when disabled.
  final Color? disabledTextColor;

  /// The color of the button.
  final Color? backgroundColor;

  /// The color of the button when disabled.
  final Color? disabledBackgroundColor;

  /// The text of the button.
  final String label;

  /// Fires when the button is pressed, before the snack bar closes.
  final Action? onPressed;

  @override
  String get type => 'snackBarAction';

  @override
  void encode(NodeWriter w) => w
    ..value('textColor', textColor)
    ..value('disabledTextColor', disabledTextColor)
    ..value('backgroundColor', backgroundColor)
    ..value('disabledBackgroundColor', disabledBackgroundColor)
    ..text('label', label)
    ..event('pressed', onPressed);
}

/// Flutter's `CircularProgressIndicator`: the `circularProgressIndicator`
/// component, the circular progress indicator of Material 3, with the
/// named constructor [CircularProgressIndicator.adaptive] (the
/// `CupertinoActivityIndicator` on iOS and macOS).
///
/// ```dart
/// const CircularProgressIndicator(strokeWidth: 3)
/// ```
final class CircularProgressIndicator extends TramaWidget {
  /// Flutter's `CircularProgressIndicator(...)`.
  const CircularProgressIndicator({
    super.key,
    this.value,
    this.backgroundColor,
    this.color,
    this.strokeWidth,
    this.strokeAlign,
    this.semanticsLabel,
    this.semanticsValue,
    this.strokeCap,
    this.constraints,
    this.trackGap,
    this.padding,
  }) : variant = null;

  /// Flutter's `CircularProgressIndicator.adaptive(...)`, written as
  /// `"variant": "adaptive"`; it has no [color].
  const CircularProgressIndicator.adaptive({
    super.key,
    this.value,
    this.backgroundColor,
    this.strokeWidth,
    this.semanticsLabel,
    this.semanticsValue,
    this.strokeCap,
    this.strokeAlign,
    this.constraints,
    this.trackGap,
    this.padding,
  }) : variant = 'adaptive',
       color = null;

  /// Reads a `circularProgressIndicator` node.
  factory CircularProgressIndicator.fromJson(NodeReader r) {
    final variant = r.variant(const {'adaptive'});
    if (variant == 'adaptive') {
      return CircularProgressIndicator.adaptive(
        value: r.number('value'),
        backgroundColor: r.color('backgroundColor'),
        strokeWidth: r.config.number('strokeWidth'),
        semanticsLabel: r.text('semanticsLabel'),
        semanticsValue: r.text('semanticsValue'),
        strokeCap: r.config.enumValue('strokeCap', StrokeCap.values),
        strokeAlign: r.config.number('strokeAlign'),
        constraints: r.constraints('constraints'),
        trackGap: r.config.number('trackGap'),
        padding: r.insets('padding'),
      );
    }
    return CircularProgressIndicator(
      value: r.number('value'),
      backgroundColor: r.color('backgroundColor'),
      color: r.color('color'),
      strokeWidth: r.config.number('strokeWidth'),
      strokeAlign: r.config.number('strokeAlign'),
      semanticsLabel: r.text('semanticsLabel'),
      semanticsValue: r.text('semanticsValue'),
      strokeCap: r.config.enumValue('strokeCap', StrokeCap.values),
      constraints: r.constraints('constraints'),
      trackGap: r.config.number('trackGap'),
      padding: r.insets('padding'),
    );
  }

  /// The named constructor the widget was built with, as written in
  /// `"variant"` (`adaptive`); `null` for the unnamed one.
  final String? variant;

  /// The progress, from 0 to 1; `null` spins without end.
  final Value<double>? value;

  /// The color of the track.
  final Color? backgroundColor;

  /// The color of the progress.
  final Color? color;

  /// The width of the stroke.
  final double? strokeWidth;

  /// Where the stroke sits relative to the circle.
  final double? strokeAlign;

  /// The label read by assistive technologies.
  final String? semanticsLabel;

  /// The value read by assistive technologies.
  final String? semanticsValue;

  /// The shape of the ends of the stroke.
  final StrokeCap? strokeCap;

  /// The constraints of the indicator.
  final BoxConstraints? constraints;

  /// The gap between the progress and the track.
  final double? trackGap;

  /// The padding around the indicator.
  final EdgeInsets? padding;

  @override
  String get type => 'circularProgressIndicator';

  @override
  void encode(NodeWriter w) => w
    ..variant(variant)
    ..value('value', value)
    ..value('backgroundColor', backgroundColor)
    ..value('color', color)
    ..config('strokeWidth', strokeWidth)
    ..config('strokeAlign', strokeAlign)
    ..text('semanticsLabel', semanticsLabel)
    ..text('semanticsValue', semanticsValue)
    ..config('strokeCap', strokeCap)
    ..value('constraints', constraints)
    ..config('trackGap', trackGap)
    ..value('padding', padding);
}

/// Flutter's `LinearProgressIndicator`: the `linearProgressIndicator`
/// component, the linear progress indicator of Material 3.
///
/// ```dart
/// LinearProgressIndicator(value: progress)
/// ```
final class LinearProgressIndicator extends TramaWidget {
  /// Flutter's `LinearProgressIndicator(...)`.
  const LinearProgressIndicator({
    super.key,
    this.value,
    this.backgroundColor,
    this.color,
    this.minHeight,
    this.semanticsLabel,
    this.semanticsValue,
    this.borderRadius,
    this.stopIndicatorColor,
    this.stopIndicatorRadius,
    this.trackGap,
  });

  /// Reads a `linearProgressIndicator` node.
  factory LinearProgressIndicator.fromJson(NodeReader r) =>
      LinearProgressIndicator(
        value: r.number('value'),
        backgroundColor: r.color('backgroundColor'),
        color: r.color('color'),
        minHeight: r.config.number('minHeight'),
        semanticsLabel: r.text('semanticsLabel'),
        semanticsValue: r.text('semanticsValue'),
        borderRadius: r.borderRadius('borderRadius'),
        stopIndicatorColor: r.color('stopIndicatorColor'),
        stopIndicatorRadius: r.config.number('stopIndicatorRadius'),
        trackGap: r.config.number('trackGap'),
      );

  /// The progress, from 0 to 1; `null` moves without end.
  final Value<double>? value;

  /// The color of the track.
  final Color? backgroundColor;

  /// The color of the progress.
  final Color? color;

  /// The height of the bar.
  final double? minHeight;

  /// The label read by assistive technologies.
  final String? semanticsLabel;

  /// The value read by assistive technologies.
  final String? semanticsValue;

  /// The radius of the corners of the bar.
  final BorderRadius? borderRadius;

  /// The color of the dot at the end of the track.
  final Color? stopIndicatorColor;

  /// The radius of the dot at the end of the track.
  final double? stopIndicatorRadius;

  /// The gap between the progress and the track.
  final double? trackGap;

  @override
  String get type => 'linearProgressIndicator';

  @override
  void encode(NodeWriter w) => w
    ..value('value', value)
    ..value('backgroundColor', backgroundColor)
    ..value('color', color)
    ..config('minHeight', minHeight)
    ..text('semanticsLabel', semanticsLabel)
    ..text('semanticsValue', semanticsValue)
    ..value('borderRadius', borderRadius)
    ..value('stopIndicatorColor', stopIndicatorColor)
    ..config('stopIndicatorRadius', stopIndicatorRadius)
    ..config('trackGap', trackGap);
}
