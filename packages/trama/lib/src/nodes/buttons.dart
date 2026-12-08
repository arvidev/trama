// Group (e) of the component split: buttons and chips. The nodes of the
// group live here; their builders in
// packages/trama_components/lib/src/components/buttons.dart.

import 'package:trama_core/widgets.dart';

import '../enums.dart';

/// The components of this group, by their `fromJson`, for `basicCatalog`.
const buttonNodes = <NodeDecoder>[
  ElevatedButton.fromJson,
  FilledButton.fromJson,
  FloatingActionButton.fromJson,
  IconButton.fromJson,
  OutlinedButton.fromJson,
  PopupMenuButton.fromJson,
  PopupMenuDivider.fromJson,
  PopupMenuItem.fromJson,
  SegmentedButton.fromJson,
  ButtonSegment.fromJson,
  TextButton.fromJson,
  ActionChip.fromJson,
  Chip.fromJson,
  ChoiceChip.fromJson,
  FilterChip.fromJson,
  InputChip.fromJson,
];

/// The methods of the buttons that take the focus.
const _focusMethods = {'requestFocus': MethodSpec(), 'unfocus': MethodSpec()};

/// Flutter's `ElevatedButton`: the `elevatedButton` component, an
/// elevated button of Material 3, with the named constructor
/// [ElevatedButton.icon].
///
/// ```dart
/// ElevatedButton(onPressed: Do.run(save), child: const Text('Save'))
/// ```
///
/// `enabled: false` draws it disabled, as a `null` callback does in
/// Flutter. Steps call `requestFocus` and `unfocus` on it by its key.
final class ElevatedButton extends TramaWidget {
  /// Flutter's `ElevatedButton(...)`.
  const ElevatedButton({
    super.key,
    this.onPressed,
    this.onLongPress,
    this.onHover,
    this.onFocusChange,
    this.style,
    this.autofocus,
    this.clipBehavior,
    this.isSelected,
    required this.child,
    this.enabled,
  }) : variant = null,
       icon = null,
       label = null,
       iconAlignment = null;

  /// Flutter's `ElevatedButton.icon(...)`, written as `"variant": "icon"`.
  const ElevatedButton.icon({
    super.key,
    this.onPressed,
    this.onLongPress,
    this.onHover,
    this.onFocusChange,
    this.style,
    this.autofocus,
    this.clipBehavior,
    this.isSelected,
    this.icon,
    required this.label,
    this.iconAlignment,
    this.enabled,
  }) : variant = 'icon',
       child = null;

  /// Reads an `elevatedButton` node.
  factory ElevatedButton.fromJson(NodeReader r) {
    final variant = r.variant(const {'icon'});
    final onPressed = r.event('pressed');
    final onLongPress = r.event('longPress');
    final onHover = r.event('hover');
    final onFocusChange = r.event('focusChange');
    final style = r.buttonStyle('style');
    final autofocus = r.config.boolean('autofocus');
    final clipBehavior = r.config.enumValue('clipBehavior', Clip.values);
    final isSelected = r.boolean('isSelected');
    if (variant == 'icon') {
      final iconAlignment = r.config.enumValue(
        'iconAlignment',
        IconAlignment.values,
      );
      return ElevatedButton.icon(
        onPressed: onPressed,
        onLongPress: onLongPress,
        onHover: onHover,
        onFocusChange: onFocusChange,
        style: style,
        autofocus: autofocus,
        clipBehavior: clipBehavior,
        isSelected: isSelected,
        icon: r.slot('icon'),
        label: r.slot('label') ?? const NoWidget(),
        iconAlignment: iconAlignment,
        enabled: r.boolean('enabled'),
      );
    }
    return ElevatedButton(
      onPressed: onPressed,
      onLongPress: onLongPress,
      onHover: onHover,
      onFocusChange: onFocusChange,
      style: style,
      autofocus: autofocus,
      clipBehavior: clipBehavior,
      isSelected: isSelected,
      enabled: r.boolean('enabled'),
      child: r.child() ?? const NoWidget(),
    );
  }

  /// The named constructor the widget was built with, as written in
  /// `"variant"` (`icon`); `null` for the unnamed one.
  final String? variant;

  /// Called when the button is tapped or otherwise activated.
  final Action? onPressed;

  /// Called when the button is long-pressed.
  final Action? onLongPress;

  /// Called when a pointer enters or exits the button; `event` is a bool.
  final Action? onHover;

  /// Called when the focus changes; `event` is a bool.
  final Action? onFocusChange;

  /// Customizes this button's appearance (`ButtonStyle`).
  final ButtonStyle? style;

  /// Whether the button takes the focus when it appears.
  final bool? autofocus;

  /// How the content is clipped.
  final Clip? clipBehavior;

  /// Whether the button is in the selected state.
  final Value<bool>? isSelected;

  /// Typically the button's label; `null` in [ElevatedButton.icon].
  final Widget? child;

  /// The icon of [ElevatedButton.icon].
  final Widget? icon;

  /// The label of [ElevatedButton.icon].
  final Widget? label;

  /// Where the icon goes in [ElevatedButton.icon].
  final IconAlignment? iconAlignment;

  /// A trama extra: whether the button accepts input, where Flutter would
  /// get a `null` callback.
  final Value<bool>? enabled;

  @override
  String get type => 'elevatedButton';

  @override
  Map<String, MethodSpec> get methods => _focusMethods;

  @override
  void encode(NodeWriter w) => w
    ..variant(variant)
    ..value('style', style)
    ..config('autofocus', autofocus)
    ..config('clipBehavior', clipBehavior)
    ..value('isSelected', isSelected)
    ..config('iconAlignment', iconAlignment)
    ..value('enabled', enabled)
    ..event('pressed', onPressed)
    ..event('longPress', onLongPress)
    ..event('hover', onHover)
    ..event('focusChange', onFocusChange)
    ..slot('icon', icon)
    ..slot('label', label)
    ..child(child);
}

/// Flutter's `FilledButton`: the `filledButton` component, a filled
/// button of Material 3, with the named constructors [FilledButton.icon],
/// [FilledButton.tonal] and [FilledButton.tonalIcon].
///
/// ```dart
/// FilledButton(onPressed: Do.set(count, count + const .literal(1)), child: const Text('+'))
/// ```
///
/// `enabled: false` draws it disabled, as a `null` callback does in
/// Flutter. Steps call `requestFocus` and `unfocus` on it by its key.
final class FilledButton extends TramaWidget {
  /// Flutter's `FilledButton(...)`.
  const FilledButton({
    super.key,
    this.onPressed,
    this.onLongPress,
    this.onHover,
    this.onFocusChange,
    this.style,
    this.autofocus,
    this.clipBehavior,
    required this.child,
    this.enabled,
  }) : variant = null,
       icon = null,
       label = null,
       iconAlignment = null;

  /// Flutter's `FilledButton.icon(...)`, written as `"variant": "icon"`.
  const FilledButton.icon({
    super.key,
    this.onPressed,
    this.onLongPress,
    this.onHover,
    this.onFocusChange,
    this.style,
    this.autofocus,
    this.clipBehavior,
    this.icon,
    required this.label,
    this.iconAlignment,
    this.enabled,
  }) : variant = 'icon',
       child = null;

  /// Flutter's `FilledButton.tonal(...)`, written as `"variant": "tonal"`.
  const FilledButton.tonal({
    super.key,
    this.onPressed,
    this.onLongPress,
    this.onHover,
    this.onFocusChange,
    this.style,
    this.autofocus,
    this.clipBehavior,
    required this.child,
    this.enabled,
  }) : variant = 'tonal',
       icon = null,
       label = null,
       iconAlignment = null;

  /// Flutter's `FilledButton.tonalIcon(...)`, written as
  /// `"variant": "tonalIcon"`.
  const FilledButton.tonalIcon({
    super.key,
    this.onPressed,
    this.onLongPress,
    this.onHover,
    this.onFocusChange,
    this.style,
    this.autofocus,
    this.clipBehavior,
    this.icon,
    required this.label,
    this.iconAlignment,
    this.enabled,
  }) : variant = 'tonalIcon',
       child = null;

  /// Reads a `filledButton` node.
  factory FilledButton.fromJson(NodeReader r) {
    final variant = r.variant(const {'icon', 'tonal', 'tonalIcon'});
    final onPressed = r.event('pressed');
    final onLongPress = r.event('longPress');
    final onHover = r.event('hover');
    final onFocusChange = r.event('focusChange');
    final style = r.buttonStyle('style');
    final autofocus = r.config.boolean('autofocus');
    final clipBehavior = r.config.enumValue('clipBehavior', Clip.values);
    final enabled = r.boolean('enabled');
    switch (variant) {
      case 'icon' || 'tonalIcon':
        final icon = r.slot('icon');
        final label = r.slot('label') ?? const NoWidget();
        final iconAlignment = r.config.enumValue(
          'iconAlignment',
          IconAlignment.values,
        );
        return variant == 'icon'
            ? FilledButton.icon(
                onPressed: onPressed,
                onLongPress: onLongPress,
                onHover: onHover,
                onFocusChange: onFocusChange,
                style: style,
                autofocus: autofocus,
                clipBehavior: clipBehavior,
                icon: icon,
                label: label,
                iconAlignment: iconAlignment,
                enabled: enabled,
              )
            : FilledButton.tonalIcon(
                onPressed: onPressed,
                onLongPress: onLongPress,
                onHover: onHover,
                onFocusChange: onFocusChange,
                style: style,
                autofocus: autofocus,
                clipBehavior: clipBehavior,
                icon: icon,
                label: label,
                iconAlignment: iconAlignment,
                enabled: enabled,
              );
      default:
        final child = r.child() ?? const NoWidget();
        return variant == 'tonal'
            ? FilledButton.tonal(
                onPressed: onPressed,
                onLongPress: onLongPress,
                onHover: onHover,
                onFocusChange: onFocusChange,
                style: style,
                autofocus: autofocus,
                clipBehavior: clipBehavior,
                enabled: enabled,
                child: child,
              )
            : FilledButton(
                onPressed: onPressed,
                onLongPress: onLongPress,
                onHover: onHover,
                onFocusChange: onFocusChange,
                style: style,
                autofocus: autofocus,
                clipBehavior: clipBehavior,
                enabled: enabled,
                child: child,
              );
    }
  }

  /// The named constructor the widget was built with, as written in
  /// `"variant"` (`icon`, `tonal` or `tonalIcon`); `null` for the unnamed one.
  final String? variant;

  /// Called when the button is tapped or otherwise activated.
  final Action? onPressed;

  /// Called when the button is long-pressed.
  final Action? onLongPress;

  /// Called when a pointer enters or exits the button; `event` is a bool.
  final Action? onHover;

  /// Called when the focus changes; `event` is a bool.
  final Action? onFocusChange;

  /// Customizes this button's appearance (`ButtonStyle`).
  final ButtonStyle? style;

  /// Whether the button takes the focus when it appears.
  final bool? autofocus;

  /// How the content is clipped.
  final Clip? clipBehavior;

  /// Typically the button's label; `null` in the icon variants.
  final Widget? child;

  /// The icon of the icon variants.
  final Widget? icon;

  /// The label of the icon variants.
  final Widget? label;

  /// Where the icon goes in the icon variants.
  final IconAlignment? iconAlignment;

  /// A trama extra: whether the button accepts input, where Flutter would
  /// get a `null` callback.
  final Value<bool>? enabled;

  @override
  String get type => 'filledButton';

  @override
  Map<String, MethodSpec> get methods => _focusMethods;

  @override
  void encode(NodeWriter w) => w
    ..variant(variant)
    ..value('style', style)
    ..config('autofocus', autofocus)
    ..config('clipBehavior', clipBehavior)
    ..config('iconAlignment', iconAlignment)
    ..value('enabled', enabled)
    ..event('pressed', onPressed)
    ..event('longPress', onLongPress)
    ..event('hover', onHover)
    ..event('focusChange', onFocusChange)
    ..slot('icon', icon)
    ..slot('label', label)
    ..child(child);
}

/// Flutter's `FloatingActionButton`: the `floatingActionButton`
/// component, the floating action button of Material 3, with the named
/// constructors [FloatingActionButton.small], [FloatingActionButton.large]
/// and [FloatingActionButton.extended].
///
/// ```dart
/// FloatingActionButton(
///   tooltip: 'New',
///   onPressed: Do.run(create),
///   child: const Icon(Icons.add),
/// )
/// ```
///
/// `heroTag` is `null` unless the node sets it, so several buttons on the
/// screen do not clash in the transitions. `enabled: false` draws it
/// disabled. Steps call `requestFocus` and `unfocus` on it by its key.
final class FloatingActionButton extends TramaWidget {
  /// Flutter's `FloatingActionButton(...)`.
  const FloatingActionButton({
    super.key,
    this.child,
    this.tooltip,
    this.foregroundColor,
    this.backgroundColor,
    this.focusColor,
    this.hoverColor,
    this.splashColor,
    this.heroTag,
    this.elevation,
    this.focusElevation,
    this.hoverElevation,
    this.highlightElevation,
    this.disabledElevation,
    this.onPressed,
    this.mini,
    this.shape,
    this.clipBehavior,
    this.autofocus,
    this.materialTapTargetSize,
    this.isExtended,
    this.enableFeedback,
    this.enabled,
  }) : variant = null,
       extendedIconLabelSpacing = null,
       extendedPadding = null,
       extendedTextStyle = null,
       icon = null,
       label = null;

  /// Flutter's `FloatingActionButton.small(...)`, written as
  /// `"variant": "small"`.
  const FloatingActionButton.small({
    super.key,
    this.child,
    this.tooltip,
    this.foregroundColor,
    this.backgroundColor,
    this.focusColor,
    this.hoverColor,
    this.splashColor,
    this.heroTag,
    this.elevation,
    this.focusElevation,
    this.hoverElevation,
    this.highlightElevation,
    this.disabledElevation,
    this.onPressed,
    this.shape,
    this.clipBehavior,
    this.autofocus,
    this.materialTapTargetSize,
    this.enableFeedback,
    this.enabled,
  }) : variant = 'small',
       mini = null,
       isExtended = null,
       extendedIconLabelSpacing = null,
       extendedPadding = null,
       extendedTextStyle = null,
       icon = null,
       label = null;

  /// Flutter's `FloatingActionButton.large(...)`, written as
  /// `"variant": "large"`.
  const FloatingActionButton.large({
    super.key,
    this.child,
    this.tooltip,
    this.foregroundColor,
    this.backgroundColor,
    this.focusColor,
    this.hoverColor,
    this.splashColor,
    this.heroTag,
    this.elevation,
    this.focusElevation,
    this.hoverElevation,
    this.highlightElevation,
    this.disabledElevation,
    this.onPressed,
    this.shape,
    this.clipBehavior,
    this.autofocus,
    this.materialTapTargetSize,
    this.enableFeedback,
    this.enabled,
  }) : variant = 'large',
       mini = null,
       isExtended = null,
       extendedIconLabelSpacing = null,
       extendedPadding = null,
       extendedTextStyle = null,
       icon = null,
       label = null;

  /// Flutter's `FloatingActionButton.extended(...)`, written as
  /// `"variant": "extended"`.
  const FloatingActionButton.extended({
    super.key,
    this.tooltip,
    this.foregroundColor,
    this.backgroundColor,
    this.focusColor,
    this.hoverColor,
    this.heroTag,
    this.elevation,
    this.focusElevation,
    this.hoverElevation,
    this.splashColor,
    this.highlightElevation,
    this.disabledElevation,
    this.onPressed,
    this.shape,
    this.isExtended,
    this.materialTapTargetSize,
    this.clipBehavior,
    this.autofocus,
    this.extendedIconLabelSpacing,
    this.extendedPadding,
    this.extendedTextStyle,
    this.icon,
    required this.label,
    this.enableFeedback,
    this.enabled,
  }) : variant = 'extended',
       child = null,
       mini = null;

  /// Reads a `floatingActionButton` node.
  factory FloatingActionButton.fromJson(NodeReader r) {
    final variant = r.variant(const {'small', 'large', 'extended'});
    if (variant == 'extended') {
      // In the order of the parameters of Flutter's constructor.
      return FloatingActionButton.extended(
        tooltip: r.text('tooltip'),
        foregroundColor: r.color('foregroundColor'),
        backgroundColor: r.color('backgroundColor'),
        focusColor: r.color('focusColor'),
        hoverColor: r.color('hoverColor'),
        heroTag: r.config.value<String>('heroTag', PropType.any),
        elevation: r.config.number('elevation'),
        focusElevation: r.config.number('focusElevation'),
        hoverElevation: r.config.number('hoverElevation'),
        splashColor: r.color('splashColor'),
        highlightElevation: r.config.number('highlightElevation'),
        disabledElevation: r.config.number('disabledElevation'),
        onPressed: r.event('pressed'),
        shape: r.shape('shape'),
        isExtended: r.config.boolean('isExtended'),
        materialTapTargetSize: r.config.enumValue(
          'materialTapTargetSize',
          MaterialTapTargetSize.values,
        ),
        clipBehavior: r.config.enumValue('clipBehavior', Clip.values),
        autofocus: r.config.boolean('autofocus'),
        extendedIconLabelSpacing: r.config.number('extendedIconLabelSpacing'),
        extendedPadding: r.insets('extendedPadding'),
        extendedTextStyle: r.textStyle('extendedTextStyle'),
        icon: r.slot('icon'),
        label: r.slot('label') ?? const NoWidget(),
        enableFeedback: r.config.boolean('enableFeedback'),
        enabled: r.boolean('enabled'),
      );
    }
    final tooltip = r.text('tooltip');
    final foregroundColor = r.color('foregroundColor');
    final backgroundColor = r.color('backgroundColor');
    final focusColor = r.color('focusColor');
    final hoverColor = r.color('hoverColor');
    final splashColor = r.color('splashColor');
    final heroTag = r.config.value<String>('heroTag', PropType.any);
    final elevation = r.config.number('elevation');
    final focusElevation = r.config.number('focusElevation');
    final hoverElevation = r.config.number('hoverElevation');
    final highlightElevation = r.config.number('highlightElevation');
    final disabledElevation = r.config.number('disabledElevation');
    final onPressed = r.event('pressed');
    final mini = variant == null ? r.config.boolean('mini') : null;
    final shape = r.shape('shape');
    final clipBehavior = r.config.enumValue('clipBehavior', Clip.values);
    final autofocus = r.config.boolean('autofocus');
    final materialTapTargetSize = r.config.enumValue(
      'materialTapTargetSize',
      MaterialTapTargetSize.values,
    );
    final isExtended = variant == null ? r.config.boolean('isExtended') : null;
    final enableFeedback = r.config.boolean('enableFeedback');
    final enabled = r.boolean('enabled');
    switch (variant) {
      case 'small' || 'large':
        final child = r.child();
        return variant == 'small'
            ? FloatingActionButton.small(
                tooltip: tooltip,
                foregroundColor: foregroundColor,
                backgroundColor: backgroundColor,
                focusColor: focusColor,
                hoverColor: hoverColor,
                splashColor: splashColor,
                heroTag: heroTag,
                elevation: elevation,
                focusElevation: focusElevation,
                hoverElevation: hoverElevation,
                highlightElevation: highlightElevation,
                disabledElevation: disabledElevation,
                onPressed: onPressed,
                shape: shape,
                clipBehavior: clipBehavior,
                autofocus: autofocus,
                materialTapTargetSize: materialTapTargetSize,
                enableFeedback: enableFeedback,
                enabled: enabled,
                child: child,
              )
            : FloatingActionButton.large(
                tooltip: tooltip,
                foregroundColor: foregroundColor,
                backgroundColor: backgroundColor,
                focusColor: focusColor,
                hoverColor: hoverColor,
                splashColor: splashColor,
                heroTag: heroTag,
                elevation: elevation,
                focusElevation: focusElevation,
                hoverElevation: hoverElevation,
                highlightElevation: highlightElevation,
                disabledElevation: disabledElevation,
                onPressed: onPressed,
                shape: shape,
                clipBehavior: clipBehavior,
                autofocus: autofocus,
                materialTapTargetSize: materialTapTargetSize,
                enableFeedback: enableFeedback,
                enabled: enabled,
                child: child,
              );
      default:
        return FloatingActionButton(
          tooltip: tooltip,
          foregroundColor: foregroundColor,
          backgroundColor: backgroundColor,
          focusColor: focusColor,
          hoverColor: hoverColor,
          splashColor: splashColor,
          heroTag: heroTag,
          elevation: elevation,
          focusElevation: focusElevation,
          hoverElevation: hoverElevation,
          highlightElevation: highlightElevation,
          disabledElevation: disabledElevation,
          onPressed: onPressed,
          mini: mini,
          shape: shape,
          clipBehavior: clipBehavior,
          autofocus: autofocus,
          materialTapTargetSize: materialTapTargetSize,
          isExtended: isExtended,
          enableFeedback: enableFeedback,
          enabled: enabled,
          child: r.child(),
        );
    }
  }

  /// The named constructor the widget was built with, as written in
  /// `"variant"` (`small`, `large` or `extended`); `null` for the unnamed
  /// one.
  final String? variant;

  /// The widget below this widget in the tree; `null` in
  /// [FloatingActionButton.extended].
  final Widget? child;

  /// Text that describes the action that will occur when the button is
  /// pressed.
  final String? tooltip;

  /// The default foreground color for icons and text within the button.
  final Color? foregroundColor;

  /// The button's background color.
  final Color? backgroundColor;

  /// The color of the button when it has the input focus.
  final Color? focusColor;

  /// The color of the button when a pointer is hovering over it.
  final Color? hoverColor;

  /// The splash color of the button's `InkWell`.
  final Color? splashColor;

  /// The tag of the button's `Hero`; `null` (no hero) unless set.
  final String? heroTag;

  /// The elevation of the button.
  final double? elevation;

  /// The elevation when the button has the input focus.
  final double? focusElevation;

  /// The elevation when a pointer is hovering over the button.
  final double? hoverElevation;

  /// The elevation while the user is touching the button.
  final double? highlightElevation;

  /// The elevation when the button is disabled.
  final double? disabledElevation;

  /// Called when the button is tapped or otherwise activated.
  final Action? onPressed;

  /// Whether the button is the small one, in the unnamed constructor.
  final bool? mini;

  /// The shape of the button's `Material`.
  final ShapeBorder? shape;

  /// How the content is clipped; `Clip.none` by default.
  final Clip? clipBehavior;

  /// Whether the button takes the focus when it appears.
  final bool? autofocus;

  /// The minimum size of the tap target.
  final MaterialTapTargetSize? materialTapTargetSize;

  /// Whether this is an "extended" floating action button.
  final bool? isExtended;

  /// Whether gestures give acoustic and/or haptic feedback.
  final bool? enableFeedback;

  /// The space between the icon and the label of
  /// [FloatingActionButton.extended].
  final double? extendedIconLabelSpacing;

  /// The padding of the content of [FloatingActionButton.extended].
  final EdgeInsets? extendedPadding;

  /// The text style of the label of [FloatingActionButton.extended].
  final TextStyle? extendedTextStyle;

  /// The icon of [FloatingActionButton.extended].
  final Widget? icon;

  /// The label of [FloatingActionButton.extended].
  final Widget? label;

  /// A trama extra: whether the button accepts input, where Flutter would
  /// get a `null` callback.
  final Value<bool>? enabled;

  @override
  String get type => 'floatingActionButton';

  @override
  Map<String, MethodSpec> get methods => _focusMethods;

  @override
  void encode(NodeWriter w) => w
    ..variant(variant)
    ..text('tooltip', tooltip)
    ..value('foregroundColor', foregroundColor)
    ..value('backgroundColor', backgroundColor)
    ..value('focusColor', focusColor)
    ..value('hoverColor', hoverColor)
    ..value('splashColor', splashColor)
    ..config('heroTag', heroTag)
    ..config('elevation', elevation)
    ..config('focusElevation', focusElevation)
    ..config('hoverElevation', hoverElevation)
    ..config('highlightElevation', highlightElevation)
    ..config('disabledElevation', disabledElevation)
    ..config('mini', mini)
    ..value('shape', shape)
    ..config('clipBehavior', clipBehavior)
    ..config('autofocus', autofocus)
    ..config('materialTapTargetSize', materialTapTargetSize)
    ..config('isExtended', isExtended)
    ..config('enableFeedback', enableFeedback)
    ..config('extendedIconLabelSpacing', extendedIconLabelSpacing)
    ..value('extendedPadding', extendedPadding)
    ..value('extendedTextStyle', extendedTextStyle)
    ..value('enabled', enabled)
    ..event('pressed', onPressed)
    ..slot('icon', icon)
    ..slot('label', label)
    ..child(child);
}

/// Flutter's `IconButton`: the `iconButton` component, a button with an
/// icon, in the styles of Material 3, with the named constructors
/// [IconButton.filled], [IconButton.filledTonal] and [IconButton.outlined].
///
/// ```dart
/// IconButton(
///   tooltip: 'Refresh',
///   onPressed: Do.run(reload),
///   icon: const Icon(Icons.refresh),
/// )
/// ```
///
/// `enabled: false` draws it disabled. Steps call `requestFocus` and
/// `unfocus` on it by its key.
final class IconButton extends TramaWidget {
  /// Flutter's `IconButton(...)`.
  const IconButton({
    super.key,
    this.iconSize,
    this.visualDensity,
    this.padding,
    this.alignment,
    this.splashRadius,
    this.color,
    this.focusColor,
    this.hoverColor,
    this.highlightColor,
    this.splashColor,
    this.disabledColor,
    this.onPressed,
    this.onHover,
    this.onLongPress,
    this.autofocus,
    this.tooltip,
    this.enableFeedback,
    this.constraints,
    this.style,
    this.isSelected,
    this.selectedIcon,
    required this.icon,
    this.enabled,
  }) : variant = null;

  /// Flutter's `IconButton.filled(...)`, written as `"variant": "filled"`.
  const IconButton.filled({
    super.key,
    this.iconSize,
    this.visualDensity,
    this.padding,
    this.alignment,
    this.splashRadius,
    this.color,
    this.focusColor,
    this.hoverColor,
    this.highlightColor,
    this.splashColor,
    this.disabledColor,
    this.onPressed,
    this.onHover,
    this.onLongPress,
    this.autofocus,
    this.tooltip,
    this.enableFeedback,
    this.constraints,
    this.style,
    this.isSelected,
    this.selectedIcon,
    required this.icon,
    this.enabled,
  }) : variant = 'filled';

  /// Flutter's `IconButton.filledTonal(...)`, written as
  /// `"variant": "filledTonal"`.
  const IconButton.filledTonal({
    super.key,
    this.iconSize,
    this.visualDensity,
    this.padding,
    this.alignment,
    this.splashRadius,
    this.color,
    this.focusColor,
    this.hoverColor,
    this.highlightColor,
    this.splashColor,
    this.disabledColor,
    this.onPressed,
    this.onHover,
    this.onLongPress,
    this.autofocus,
    this.tooltip,
    this.enableFeedback,
    this.constraints,
    this.style,
    this.isSelected,
    this.selectedIcon,
    required this.icon,
    this.enabled,
  }) : variant = 'filledTonal';

  /// Flutter's `IconButton.outlined(...)`, written as
  /// `"variant": "outlined"`.
  const IconButton.outlined({
    super.key,
    this.iconSize,
    this.visualDensity,
    this.padding,
    this.alignment,
    this.splashRadius,
    this.color,
    this.focusColor,
    this.hoverColor,
    this.highlightColor,
    this.splashColor,
    this.disabledColor,
    this.onPressed,
    this.onHover,
    this.onLongPress,
    this.autofocus,
    this.tooltip,
    this.enableFeedback,
    this.constraints,
    this.style,
    this.isSelected,
    this.selectedIcon,
    required this.icon,
    this.enabled,
  }) : variant = 'outlined';

  /// Reads an `iconButton` node.
  factory IconButton.fromJson(NodeReader r) {
    final variant = r.variant(const {'filled', 'filledTonal', 'outlined'});
    final iconSize = r.config.number('iconSize');
    final visualDensity = r.config.enumValue(
      'visualDensity',
      VisualDensity.values,
    );
    final padding = r.insets('padding');
    final alignment = r.alignment('alignment');
    final splashRadius = r.config.number('splashRadius');
    final color = r.color('color');
    final focusColor = r.color('focusColor');
    final hoverColor = r.color('hoverColor');
    final highlightColor = r.color('highlightColor');
    final splashColor = r.color('splashColor');
    final disabledColor = r.color('disabledColor');
    final onPressed = r.event('pressed');
    final onHover = r.event('hover');
    final onLongPress = r.event('longPress');
    final autofocus = r.config.boolean('autofocus');
    final tooltip = r.text('tooltip');
    final enableFeedback = r.config.boolean('enableFeedback');
    final constraints = r.constraints('constraints');
    final style = r.buttonStyle('style');
    final isSelected = r.boolean('isSelected');
    final selectedIcon = r.slot('selectedIcon');
    final icon = r.slot('icon') ?? const NoWidget();
    final enabled = r.boolean('enabled');
    return switch (variant) {
      'filled' => IconButton.filled(
        iconSize: iconSize,
        visualDensity: visualDensity,
        padding: padding,
        alignment: alignment,
        splashRadius: splashRadius,
        color: color,
        focusColor: focusColor,
        hoverColor: hoverColor,
        highlightColor: highlightColor,
        splashColor: splashColor,
        disabledColor: disabledColor,
        onPressed: onPressed,
        onHover: onHover,
        onLongPress: onLongPress,
        autofocus: autofocus,
        tooltip: tooltip,
        enableFeedback: enableFeedback,
        constraints: constraints,
        style: style,
        isSelected: isSelected,
        selectedIcon: selectedIcon,
        icon: icon,
        enabled: enabled,
      ),
      'filledTonal' => IconButton.filledTonal(
        iconSize: iconSize,
        visualDensity: visualDensity,
        padding: padding,
        alignment: alignment,
        splashRadius: splashRadius,
        color: color,
        focusColor: focusColor,
        hoverColor: hoverColor,
        highlightColor: highlightColor,
        splashColor: splashColor,
        disabledColor: disabledColor,
        onPressed: onPressed,
        onHover: onHover,
        onLongPress: onLongPress,
        autofocus: autofocus,
        tooltip: tooltip,
        enableFeedback: enableFeedback,
        constraints: constraints,
        style: style,
        isSelected: isSelected,
        selectedIcon: selectedIcon,
        icon: icon,
        enabled: enabled,
      ),
      'outlined' => IconButton.outlined(
        iconSize: iconSize,
        visualDensity: visualDensity,
        padding: padding,
        alignment: alignment,
        splashRadius: splashRadius,
        color: color,
        focusColor: focusColor,
        hoverColor: hoverColor,
        highlightColor: highlightColor,
        splashColor: splashColor,
        disabledColor: disabledColor,
        onPressed: onPressed,
        onHover: onHover,
        onLongPress: onLongPress,
        autofocus: autofocus,
        tooltip: tooltip,
        enableFeedback: enableFeedback,
        constraints: constraints,
        style: style,
        isSelected: isSelected,
        selectedIcon: selectedIcon,
        icon: icon,
        enabled: enabled,
      ),
      _ => IconButton(
        iconSize: iconSize,
        visualDensity: visualDensity,
        padding: padding,
        alignment: alignment,
        splashRadius: splashRadius,
        color: color,
        focusColor: focusColor,
        hoverColor: hoverColor,
        highlightColor: highlightColor,
        splashColor: splashColor,
        disabledColor: disabledColor,
        onPressed: onPressed,
        onHover: onHover,
        onLongPress: onLongPress,
        autofocus: autofocus,
        tooltip: tooltip,
        enableFeedback: enableFeedback,
        constraints: constraints,
        style: style,
        isSelected: isSelected,
        selectedIcon: selectedIcon,
        icon: icon,
        enabled: enabled,
      ),
    };
  }

  /// The named constructor the widget was built with, as written in
  /// `"variant"` (`filled`, `filledTonal` or `outlined`); `null` for the
  /// unnamed one.
  final String? variant;

  /// The size of the icon inside the button.
  final double? iconSize;

  /// How compact the layout of the button is: `standard`, `comfortable`,
  /// `compact` or `adaptivePlatformDensity`.
  final VisualDensity? visualDensity;

  /// The padding around the button's icon.
  final EdgeInsets? padding;

  /// How the icon is positioned within the button.
  final Alignment? alignment;

  /// The splash radius.
  final double? splashRadius;

  /// The color of the icon, when the button is enabled.
  final Color? color;

  /// The color of the button when it has the input focus.
  final Color? focusColor;

  /// The color of the button when a pointer is hovering over it.
  final Color? hoverColor;

  /// The secondary color of the button when it is pressed.
  final Color? highlightColor;

  /// The primary color of the button when it is pressed.
  final Color? splashColor;

  /// The color of the icon, when the button is disabled.
  final Color? disabledColor;

  /// Called when the button is tapped or otherwise activated.
  final Action? onPressed;

  /// Called when a pointer enters or exits the button; `event` is a bool.
  final Action? onHover;

  /// Called when the button is long-pressed.
  final Action? onLongPress;

  /// Whether the button takes the focus when it appears.
  final bool? autofocus;

  /// Text that describes the action that will occur when the button is
  /// pressed.
  final String? tooltip;

  /// Whether gestures give acoustic and/or haptic feedback.
  final bool? enableFeedback;

  /// The size constraints of the button (`BoxConstraints`).
  final BoxConstraints? constraints;

  /// Customizes this button's appearance (`ButtonStyle`).
  final ButtonStyle? style;

  /// The selection state of the button.
  final Value<bool>? isSelected;

  /// The icon shown when [isSelected] is true.
  final Widget? selectedIcon;

  /// The icon inside the button.
  final Widget icon;

  /// A trama extra: whether the button accepts input, where Flutter would
  /// get a `null` callback.
  final Value<bool>? enabled;

  @override
  String get type => 'iconButton';

  @override
  Map<String, MethodSpec> get methods => _focusMethods;

  @override
  void encode(NodeWriter w) => w
    ..variant(variant)
    ..config('iconSize', iconSize)
    ..config('visualDensity', visualDensity)
    ..value('padding', padding)
    ..value('alignment', alignment)
    ..config('splashRadius', splashRadius)
    ..value('color', color)
    ..value('focusColor', focusColor)
    ..value('hoverColor', hoverColor)
    ..value('highlightColor', highlightColor)
    ..value('splashColor', splashColor)
    ..value('disabledColor', disabledColor)
    ..config('autofocus', autofocus)
    ..text('tooltip', tooltip)
    ..config('enableFeedback', enableFeedback)
    ..value('constraints', constraints)
    ..value('style', style)
    ..value('isSelected', isSelected)
    ..value('enabled', enabled)
    ..event('pressed', onPressed)
    ..event('hover', onHover)
    ..event('longPress', onLongPress)
    ..slot('selectedIcon', selectedIcon)
    ..slot('icon', icon);
}

/// Flutter's `OutlinedButton`: the `outlinedButton` component, an
/// outlined button of Material 3, with the named constructor
/// [OutlinedButton.icon].
///
/// ```dart
/// OutlinedButton(onPressed: Do.pop(), child: const Text('Cancel'))
/// ```
///
/// `enabled: false` draws it disabled, as a `null` callback does in
/// Flutter. Steps call `requestFocus` and `unfocus` on it by its key.
final class OutlinedButton extends TramaWidget {
  /// Flutter's `OutlinedButton(...)`.
  const OutlinedButton({
    super.key,
    this.onPressed,
    this.onLongPress,
    this.onHover,
    this.onFocusChange,
    this.style,
    this.autofocus,
    this.clipBehavior,
    required this.child,
    this.enabled,
  }) : variant = null,
       icon = null,
       label = null,
       iconAlignment = null;

  /// Flutter's `OutlinedButton.icon(...)`, written as `"variant": "icon"`.
  const OutlinedButton.icon({
    super.key,
    this.onPressed,
    this.onLongPress,
    this.onHover,
    this.onFocusChange,
    this.style,
    this.autofocus,
    this.clipBehavior,
    this.icon,
    required this.label,
    this.iconAlignment,
    this.enabled,
  }) : variant = 'icon',
       child = null;

  /// Reads an `outlinedButton` node.
  factory OutlinedButton.fromJson(NodeReader r) {
    final variant = r.variant(const {'icon'});
    final onPressed = r.event('pressed');
    final onLongPress = r.event('longPress');
    final onHover = r.event('hover');
    final onFocusChange = r.event('focusChange');
    final style = r.buttonStyle('style');
    final autofocus = r.config.boolean('autofocus');
    final clipBehavior = r.config.enumValue('clipBehavior', Clip.values);
    if (variant == 'icon') {
      final iconAlignment = r.config.enumValue(
        'iconAlignment',
        IconAlignment.values,
      );
      return OutlinedButton.icon(
        onPressed: onPressed,
        onLongPress: onLongPress,
        onHover: onHover,
        onFocusChange: onFocusChange,
        style: style,
        autofocus: autofocus,
        clipBehavior: clipBehavior,
        icon: r.slot('icon'),
        label: r.slot('label') ?? const NoWidget(),
        iconAlignment: iconAlignment,
        enabled: r.boolean('enabled'),
      );
    }
    return OutlinedButton(
      onPressed: onPressed,
      onLongPress: onLongPress,
      onHover: onHover,
      onFocusChange: onFocusChange,
      style: style,
      autofocus: autofocus,
      clipBehavior: clipBehavior,
      enabled: r.boolean('enabled'),
      child: r.child() ?? const NoWidget(),
    );
  }

  /// The named constructor the widget was built with, as written in
  /// `"variant"` (`icon`); `null` for the unnamed one.
  final String? variant;

  /// Called when the button is tapped or otherwise activated.
  final Action? onPressed;

  /// Called when the button is long-pressed.
  final Action? onLongPress;

  /// Called when a pointer enters or exits the button; `event` is a bool.
  final Action? onHover;

  /// Called when the focus changes; `event` is a bool.
  final Action? onFocusChange;

  /// Customizes this button's appearance (`ButtonStyle`).
  final ButtonStyle? style;

  /// Whether the button takes the focus when it appears.
  final bool? autofocus;

  /// How the content is clipped.
  final Clip? clipBehavior;

  /// Typically the button's label; `null` in [OutlinedButton.icon].
  final Widget? child;

  /// The icon of [OutlinedButton.icon].
  final Widget? icon;

  /// The label of [OutlinedButton.icon].
  final Widget? label;

  /// Where the icon goes in [OutlinedButton.icon].
  final IconAlignment? iconAlignment;

  /// A trama extra: whether the button accepts input, where Flutter would
  /// get a `null` callback.
  final Value<bool>? enabled;

  @override
  String get type => 'outlinedButton';

  @override
  Map<String, MethodSpec> get methods => _focusMethods;

  @override
  void encode(NodeWriter w) => w
    ..variant(variant)
    ..value('style', style)
    ..config('autofocus', autofocus)
    ..config('clipBehavior', clipBehavior)
    ..config('iconAlignment', iconAlignment)
    ..value('enabled', enabled)
    ..event('pressed', onPressed)
    ..event('longPress', onLongPress)
    ..event('hover', onHover)
    ..event('focusChange', onFocusChange)
    ..slot('icon', icon)
    ..slot('label', label)
    ..child(child);
}

/// Flutter's `PopupMenuButton`: the `popupMenuButton` component, a button
/// that opens a menu of [PopupMenuItem] and [PopupMenuDivider] nodes (the
/// list slot `items`), bound to the chosen value with `bind`.
///
/// ```dart
/// PopupMenuButton(
///   bind: sort,
///   itemBuilder: (context) => [
///     const PopupMenuItem(value: .literal('price'), child: Text('Price')),
///     const PopupMenuDivider(),
///     const PopupMenuItem(value: .literal('name'), child: Text('Name')),
///   ],
/// )
/// ```
///
/// [itemBuilder] runs once, when the screen is generated. Steps call
/// `showButtonMenu` on it by its key.
final class PopupMenuButton<T extends Object?> extends TramaWidget {
  /// Flutter's `PopupMenuButton(...)`.
  const PopupMenuButton({
    super.key,
    required this.itemBuilder,
    this.initialValue,
    this.onOpened,
    this.onSelected,
    this.onCanceled,
    this.tooltip,
    this.elevation,
    this.shadowColor,
    this.surfaceTintColor,
    this.padding,
    this.menuPadding,
    this.child,
    this.borderRadius,
    this.splashRadius,
    this.icon,
    this.iconSize,
    this.offset,
    this.enabled,
    this.shape,
    this.color,
    this.iconColor,
    this.enableFeedback,
    this.constraints,
    this.position,
    this.clipBehavior,
    this.useRootNavigator,
    this.popUpAnimationStyle,
    this.style,
    this.requestFocus,
    this.bind,
  }) : items = null;

  PopupMenuButton._decoded(
    List<Widget> this.items, {
    required this.initialValue,
    required this.onOpened,
    required this.onSelected,
    required this.onCanceled,
    required this.tooltip,
    required this.elevation,
    required this.shadowColor,
    required this.surfaceTintColor,
    required this.padding,
    required this.menuPadding,
    required this.child,
    required this.borderRadius,
    required this.splashRadius,
    required this.icon,
    required this.iconSize,
    required this.offset,
    required this.enabled,
    required this.shape,
    required this.color,
    required this.iconColor,
    required this.enableFeedback,
    required this.constraints,
    required this.position,
    required this.clipBehavior,
    required this.useRootNavigator,
    required this.popUpAnimationStyle,
    required this.style,
    required this.requestFocus,
    required this.bind,
  }) : itemBuilder = ((_) => items);

  /// Reads a `popupMenuButton` node.
  factory PopupMenuButton.fromJson(NodeReader r) => PopupMenuButton._decoded(
    r.listSlot('items'),
    initialValue: r.value<T>('initialValue', PropType.any),
    onOpened: r.event('opened'),
    onSelected: r.event('selected'),
    onCanceled: r.event('canceled'),
    tooltip: r.text('tooltip'),
    elevation: r.config.number('elevation'),
    shadowColor: r.color('shadowColor'),
    surfaceTintColor: r.color('surfaceTintColor'),
    padding: r.insets('padding'),
    menuPadding: r.insets('menuPadding'),
    child: r.child(),
    borderRadius: r.borderRadius('borderRadius'),
    splashRadius: r.config.number('splashRadius'),
    icon: r.slot('icon'),
    iconSize: r.config.number('iconSize'),
    offset: r.config.numbers('offset', PropType.offset),
    enabled: r.boolean('enabled'),
    shape: r.shape('shape'),
    color: r.color('color'),
    iconColor: r.color('iconColor'),
    enableFeedback: r.config.boolean('enableFeedback'),
    constraints: r.constraints('constraints'),
    position: r.config.enumValue('position', PopupMenuPosition.values),
    clipBehavior: r.config.enumValue('clipBehavior', Clip.values),
    useRootNavigator: r.config.boolean('useRootNavigator'),
    popUpAnimationStyle: r.animationStyle('popUpAnimationStyle'),
    style: r.buttonStyle('style'),
    requestFocus: r.config.boolean('requestFocus'),
    bind: r.bind<T?>(PropType.any),
  );

  /// Gives the items of the menu, [PopupMenuItem] and [PopupMenuDivider]
  /// widgets (`ForEach` and `Visibility` are welcome). It runs once, when
  /// the screen is generated, and writes the list slot `items`.
  final List<Widget> Function(BuildContext context) itemBuilder;

  /// The items of the menu as read from a document (the list slot
  /// `items`), for the builder of the app; `null` on a widget a screen
  /// builds, which gives [itemBuilder].
  final List<Widget>? items;

  /// The value of the item highlighted when the menu opens; with [bind],
  /// the value of the state.
  final Value<T>? initialValue;

  /// Called when the menu is shown.
  final Action? onOpened;

  /// Called when an item is chosen; `event` is its value.
  final Action? onSelected;

  /// Called when the menu is dismissed without a choice.
  final Action? onCanceled;

  /// Text that describes the action that will occur when the button is
  /// pressed.
  final String? tooltip;

  /// The elevation of the open menu.
  final double? elevation;

  /// The color of the shadow below the menu.
  final Color? shadowColor;

  /// The color of the surface tint overlay of the menu.
  final Color? surfaceTintColor;

  /// The padding of the button; 8 on every side by default.
  final EdgeInsets? padding;

  /// The padding around the items of the menu.
  final EdgeInsets? menuPadding;

  /// The widget of the button, tapped through an `InkWell`, instead of
  /// [icon].
  final Widget? child;

  /// The border radius of the `InkWell` around [child].
  final BorderRadius? borderRadius;

  /// The splash radius.
  final double? splashRadius;

  /// The icon of the button, which behaves as an `IconButton`.
  final Widget? icon;

  /// The size of the [icon].
  final double? iconSize;

  /// The offset of the menu from its [position] (`Offset`).
  final List<double>? offset;

  /// Whether the button opens the menu.
  final Value<bool>? enabled;

  /// The shape of the menu.
  final ShapeBorder? shape;

  /// The background color of the menu.
  final Color? color;

  /// The color of the [icon].
  final Color? iconColor;

  /// Whether gestures give acoustic and/or haptic feedback.
  final bool? enableFeedback;

  /// The size constraints of the menu (`BoxConstraints`).
  final BoxConstraints? constraints;

  /// Whether the menu opens over or under the button.
  final PopupMenuPosition? position;

  /// How the menu is clipped.
  final Clip? clipBehavior;

  /// Whether the menu goes to the root `Navigator`.
  final bool? useRootNavigator;

  /// The curves and durations of the open and close transitions
  /// (`AnimationStyle`), as a map of `duration`, `reverseDuration`,
  /// `curve` and `reverseCurve`; no animation is
  /// `{'duration': 0, 'reverseDuration': 0}`.
  final AnimationStyle? popUpAnimationStyle;

  /// Customizes the appearance of the button (`ButtonStyle`).
  final ButtonStyle? style;

  /// Whether the menu takes the focus when it opens.
  final bool? requestFocus;

  /// The state the component reads and writes (its [initialValue]): the
  /// value of the chosen item goes there.
  final Ref<T?>? bind;

  @override
  String get type => 'popupMenuButton';

  @override
  Map<String, MethodSpec> get methods => const {
    'showButtonMenu': MethodSpec(),
  };

  @override
  void encode(NodeWriter w) {
    w
      ..value('initialValue', initialValue)
      ..text('tooltip', tooltip)
      ..config('elevation', elevation)
      ..value('shadowColor', shadowColor)
      ..value('surfaceTintColor', surfaceTintColor)
      ..value('padding', padding)
      ..value('menuPadding', menuPadding)
      ..value('borderRadius', borderRadius)
      ..config('splashRadius', splashRadius)
      ..config('iconSize', iconSize)
      ..config('offset', offset)
      ..value('enabled', enabled)
      ..value('shape', shape)
      ..value('color', color)
      ..value('iconColor', iconColor)
      ..config('enableFeedback', enableFeedback)
      ..value('constraints', constraints)
      ..config('position', position)
      ..config('clipBehavior', clipBehavior)
      ..config('useRootNavigator', useRootNavigator)
      ..value('popUpAnimationStyle', popUpAnimationStyle)
      ..value('style', style)
      ..config('requestFocus', requestFocus)
      ..event('opened', onOpened)
      ..event('selected', onSelected)
      ..event('canceled', onCanceled)
      ..slot('icon', icon);
    // The writer has no BuildContext of its own: a probe that generates no
    // node gets the one of the generation, then the items replace it.
    BuildContext? context;
    w
      ..listSlot('items', [_ContextProbe((found) => context = found)])
      ..listSlot('items', itemBuilder(context!))
      ..child(child)
      ..bind(bind);
  }
}

/// A widget that hands the `BuildContext` of the generation to [found] and
/// generates no node, for the builders of Flutter that [TramaWidget.encode]
/// calls at once ([PopupMenuButton.itemBuilder]).
final class _ContextProbe extends StatelessWidget {
  const _ContextProbe(this.found);

  final void Function(BuildContext context) found;

  @override
  Widget build(BuildContext context) {
    found(context);
    return const Visibility(visible: .literal(false), child: NoWidget());
  }
}

/// Flutter's `PopupMenuDivider`: the `popupMenuDivider` component, a line
/// between the items of a [PopupMenuButton].
///
/// ```dart
/// const PopupMenuDivider(height: 4)
/// ```
final class PopupMenuDivider extends TramaWidget {
  /// Flutter's `PopupMenuDivider(...)`.
  const PopupMenuDivider({
    super.key,
    this.height,
    this.thickness,
    this.indent,
    this.endIndent,
    this.radius,
    this.color,
  });

  /// Reads a `popupMenuDivider` node.
  factory PopupMenuDivider.fromJson(NodeReader r) => PopupMenuDivider(
    height: r.config.number('height'),
    thickness: r.config.number('thickness'),
    indent: r.config.number('indent'),
    endIndent: r.config.number('endIndent'),
    radius: r.borderRadius('radius'),
    color: r.color('color'),
  );

  /// The height of the divider entry; 16 by default.
  final double? height;

  /// The thickness of the line.
  final double? thickness;

  /// The empty space before the line.
  final double? indent;

  /// The empty space after the line.
  final double? endIndent;

  /// The border radius of the line.
  final BorderRadius? radius;

  /// The color of the line.
  final Color? color;

  @override
  String get type => 'popupMenuDivider';

  @override
  void encode(NodeWriter w) => w
    ..config('height', height)
    ..config('thickness', thickness)
    ..config('indent', indent)
    ..config('endIndent', endIndent)
    ..value('radius', radius)
    ..value('color', color);
}

/// Flutter's `PopupMenuItem`: the `popupMenuItem` component, an item of
/// the menu of a [PopupMenuButton]; choosing it closes the menu with its
/// [value], after [onTap].
///
/// ```dart
/// const PopupMenuItem(value: .literal('price'), child: Text('Price'))
/// ```
final class PopupMenuItem<T extends Object?> extends TramaWidget {
  /// Flutter's `PopupMenuItem(...)`.
  const PopupMenuItem({
    super.key,
    this.value,
    this.onTap,
    this.enabled,
    this.height,
    this.padding,
    this.textStyle,
    this.labelTextStyle,
    required this.child,
  });

  /// Reads a `popupMenuItem` node.
  factory PopupMenuItem.fromJson(NodeReader r) => PopupMenuItem(
    value: r.value<T>('value', PropType.any),
    onTap: r.event('tap'),
    enabled: r.boolean('enabled'),
    height: r.config.number('height'),
    padding: r.insets('padding'),
    textStyle: r.textStyle('textStyle'),
    labelTextStyle: r.value<TextStyle>(
      'labelTextStyle',
      const PropType.states(PropType.textStyle),
    ),
    child: r.child(),
  );

  /// The value the menu closes with when this item is chosen.
  final Value<T>? value;

  /// Called when the item is tapped.
  final Action? onTap;

  /// Whether the user may choose this item.
  final Value<bool>? enabled;

  /// The minimum height of the item.
  final double? height;

  /// The padding of the item.
  final EdgeInsets? padding;

  /// The text style of the item.
  final TextStyle? textStyle;

  /// The label style of the item, one value or a map by widget state.
  final Value<TextStyle>? labelTextStyle;

  /// The content of the item.
  final Widget? child;

  @override
  String get type => 'popupMenuItem';

  @override
  void encode(NodeWriter w) => w
    ..value('value', value)
    ..value('enabled', enabled)
    ..config('height', height)
    ..value('padding', padding)
    ..value('textStyle', textStyle)
    ..value('labelTextStyle', labelTextStyle)
    ..event('tap', onTap)
    ..child(child);
}

/// Flutter's `SegmentedButton`: the `segmentedButton` component, a row of
/// [ButtonSegment] options of Material 3 (the list slot `segments`, read
/// as data), bound to the list of selected values with `bind`.
///
/// ```dart
/// SegmentedButton(
///   bind: period,
///   segments: const [
///     ButtonSegment(value: .literal('day'), label: Text('Day')),
///     ButtonSegment(value: .literal('week'), label: Text('Week')),
///   ],
/// )
/// ```
///
/// `enabled: false` draws it disabled.
final class SegmentedButton<T extends Object?> extends TramaWidget {
  /// Flutter's `SegmentedButton(...)`.
  const SegmentedButton({
    super.key,
    this.segments,
    this.selected,
    this.onSelectionChanged,
    this.multiSelectionEnabled,
    this.emptySelectionAllowed,
    this.expandedInsets,
    this.style,
    this.showSelectedIcon,
    this.selectedIcon,
    this.direction,
    this.enabled,
    this.bind,
  });

  /// Reads a `segmentedButton` node.
  factory SegmentedButton.fromJson(NodeReader r) => SegmentedButton(
    segments: r.listSlot('segments'),
    selected: r.value<List<T>>('selected', PropType.list),
    onSelectionChanged: r.event('selectionChanged'),
    multiSelectionEnabled: r.config.boolean('multiSelectionEnabled'),
    emptySelectionAllowed: r.config.boolean('emptySelectionAllowed'),
    expandedInsets: r.insets('expandedInsets'),
    style: r.buttonStyle('style'),
    showSelectedIcon: r.config.boolean('showSelectedIcon'),
    selectedIcon: r.slot('selectedIcon'),
    direction: r.axis('direction'),
    enabled: r.boolean('enabled'),
    bind: r.bind<List<T>?>(PropType.list),
  );

  /// The segments of the button, [ButtonSegment] widgets.
  final List<Widget>? segments;

  /// The values of the selected segments; with [bind], those of the state.
  final Value<List<T>>? selected;

  /// Called when the selection changes; `event` is the list of the
  /// selected values.
  final Action? onSelectionChanged;

  /// Whether several segments may be selected at once.
  final bool? multiSelectionEnabled;

  /// Whether no segment selected is allowed.
  final bool? emptySelectionAllowed;

  /// The insets of the button when it takes the whole width.
  final EdgeInsets? expandedInsets;

  /// Customizes this button's appearance (`ButtonStyle`).
  final ButtonStyle? style;

  /// Whether the [selectedIcon] is shown on the selected segments.
  final bool? showSelectedIcon;

  /// The icon of the selected segments.
  final Widget? selectedIcon;

  /// The orientation of the [segments].
  final Axis? direction;

  /// A trama extra: whether the button accepts input, where Flutter would
  /// get a `null` callback.
  final Value<bool>? enabled;

  /// The state the component reads and writes (its [selected]).
  final Ref<List<T>?>? bind;

  @override
  String get type => 'segmentedButton';

  @override
  void encode(NodeWriter w) => w
    ..value('selected', selected)
    ..config('multiSelectionEnabled', multiSelectionEnabled)
    ..config('emptySelectionAllowed', emptySelectionAllowed)
    ..value('expandedInsets', expandedInsets)
    ..value('style', style)
    ..config('showSelectedIcon', showSelectedIcon)
    ..value('direction', direction)
    ..value('enabled', enabled)
    ..event('selectionChanged', onSelectionChanged)
    ..slot('selectedIcon', selectedIcon)
    ..listSlot('segments', segments)
    ..bind(bind);
}

/// Flutter's `ButtonSegment`: the `buttonSegment` component, a segment of
/// a [SegmentedButton], which reads it as data.
///
/// ```dart
/// const ButtonSegment(value: .literal('day'), label: Text('Day'))
/// ```
final class ButtonSegment<T extends Object?> extends TramaWidget {
  /// Flutter's `ButtonSegment(...)`.
  const ButtonSegment({
    super.key,
    required this.value,
    this.icon,
    this.label,
    this.tooltip,
    this.enabled,
  });

  /// Reads a `buttonSegment` node.
  factory ButtonSegment.fromJson(NodeReader r) => ButtonSegment(
    value: r.require<T>('value', PropType.any),
    icon: r.slot('icon'),
    label: r.slot('label'),
    tooltip: r.text('tooltip'),
    enabled: r.boolean('enabled'),
  );

  /// The value that identifies the segment.
  final Value<T> value;

  /// The icon of the segment.
  final Widget? icon;

  /// The label of the segment.
  final Widget? label;

  /// The tooltip of the segment.
  final String? tooltip;

  /// Whether the segment may be selected.
  final Value<bool>? enabled;

  @override
  String get type => 'buttonSegment';

  @override
  void encode(NodeWriter w) => w
    ..value('value', value)
    ..text('tooltip', tooltip)
    ..value('enabled', enabled)
    ..slot('icon', icon)
    ..slot('label', label);
}

/// Flutter's `TextButton`: the `textButton` component, a text button of
/// Material 3, with the named constructor [TextButton.icon].
///
/// ```dart
/// TextButton(onPressed: Do.run(more), child: const Text('More'))
/// ```
///
/// `enabled: false` draws it disabled, as a `null` callback does in
/// Flutter. Steps call `requestFocus` and `unfocus` on it by its key.
final class TextButton extends TramaWidget {
  /// Flutter's `TextButton(...)`.
  const TextButton({
    super.key,
    this.onPressed,
    this.onLongPress,
    this.onHover,
    this.onFocusChange,
    this.style,
    this.autofocus,
    this.clipBehavior,
    this.isSemanticButton,
    required this.child,
    this.enabled,
  }) : variant = null,
       icon = null,
       label = null,
       iconAlignment = null;

  /// Flutter's `TextButton.icon(...)`, written as `"variant": "icon"`.
  const TextButton.icon({
    super.key,
    this.onPressed,
    this.onLongPress,
    this.onHover,
    this.onFocusChange,
    this.style,
    this.autofocus,
    this.clipBehavior,
    this.icon,
    required this.label,
    this.iconAlignment,
    this.enabled,
  }) : variant = 'icon',
       isSemanticButton = null,
       child = null;

  /// Reads a `textButton` node.
  factory TextButton.fromJson(NodeReader r) {
    final variant = r.variant(const {'icon'});
    final onPressed = r.event('pressed');
    final onLongPress = r.event('longPress');
    final onHover = r.event('hover');
    final onFocusChange = r.event('focusChange');
    final style = r.buttonStyle('style');
    final autofocus = r.config.boolean('autofocus');
    final clipBehavior = r.config.enumValue('clipBehavior', Clip.values);
    if (variant == 'icon') {
      final iconAlignment = r.config.enumValue(
        'iconAlignment',
        IconAlignment.values,
      );
      return TextButton.icon(
        onPressed: onPressed,
        onLongPress: onLongPress,
        onHover: onHover,
        onFocusChange: onFocusChange,
        style: style,
        autofocus: autofocus,
        clipBehavior: clipBehavior,
        icon: r.slot('icon'),
        label: r.slot('label') ?? const NoWidget(),
        iconAlignment: iconAlignment,
        enabled: r.boolean('enabled'),
      );
    }
    final isSemanticButton = r.config.boolean('isSemanticButton');
    return TextButton(
      onPressed: onPressed,
      onLongPress: onLongPress,
      onHover: onHover,
      onFocusChange: onFocusChange,
      style: style,
      autofocus: autofocus,
      clipBehavior: clipBehavior,
      isSemanticButton: isSemanticButton,
      enabled: r.boolean('enabled'),
      child: r.child() ?? const NoWidget(),
    );
  }

  /// The named constructor the widget was built with, as written in
  /// `"variant"` (`icon`); `null` for the unnamed one.
  final String? variant;

  /// Called when the button is tapped or otherwise activated.
  final Action? onPressed;

  /// Called when the button is long-pressed.
  final Action? onLongPress;

  /// Called when a pointer enters or exits the button; `event` is a bool.
  final Action? onHover;

  /// Called when the focus changes; `event` is a bool.
  final Action? onFocusChange;

  /// Customizes this button's appearance (`ButtonStyle`).
  final ButtonStyle? style;

  /// Whether the button takes the focus when it appears.
  final bool? autofocus;

  /// How the content is clipped.
  final Clip? clipBehavior;

  /// Whether the button is a button for the semantics; `true` by default.
  final bool? isSemanticButton;

  /// Typically the button's label; `null` in [TextButton.icon].
  final Widget? child;

  /// The icon of [TextButton.icon].
  final Widget? icon;

  /// The label of [TextButton.icon].
  final Widget? label;

  /// Where the icon goes in [TextButton.icon].
  final IconAlignment? iconAlignment;

  /// A trama extra: whether the button accepts input, where Flutter would
  /// get a `null` callback.
  final Value<bool>? enabled;

  @override
  String get type => 'textButton';

  @override
  Map<String, MethodSpec> get methods => _focusMethods;

  @override
  void encode(NodeWriter w) => w
    ..variant(variant)
    ..value('style', style)
    ..config('autofocus', autofocus)
    ..config('clipBehavior', clipBehavior)
    ..config('isSemanticButton', isSemanticButton)
    ..config('iconAlignment', iconAlignment)
    ..value('enabled', enabled)
    ..event('pressed', onPressed)
    ..event('longPress', onLongPress)
    ..event('hover', onHover)
    ..event('focusChange', onFocusChange)
    ..slot('icon', icon)
    ..slot('label', label)
    ..child(child);
}

/// The type of the `color` of the chips: a color, or a map by widget state.
const _colorStates = PropType.states(PropType.color);

/// Flutter's `ActionChip`: the `actionChip` component, a chip that runs an
/// action when pressed, with the named constructor [ActionChip.elevated].
///
/// ```dart
/// ActionChip(label: const Text('Share'), onPressed: Do.run(share))
/// ```
///
/// `enabled: false` draws it disabled. Steps call `requestFocus` and
/// `unfocus` on it by its key.
final class ActionChip extends TramaWidget {
  /// Flutter's `ActionChip(...)`.
  const ActionChip({
    super.key,
    this.avatar,
    required this.label,
    this.labelStyle,
    this.labelPadding,
    this.onPressed,
    this.pressElevation,
    this.tooltip,
    this.side,
    this.shape,
    this.clipBehavior,
    this.autofocus,
    this.color,
    this.backgroundColor,
    this.disabledColor,
    this.padding,
    this.visualDensity,
    this.materialTapTargetSize,
    this.elevation,
    this.shadowColor,
    this.surfaceTintColor,
    this.iconTheme,
    this.avatarBoxConstraints,
    this.chipAnimationStyle,
    this.enabled,
  }) : variant = null;

  /// Flutter's `ActionChip.elevated(...)`, written as
  /// `"variant": "elevated"`.
  const ActionChip.elevated({
    super.key,
    this.avatar,
    required this.label,
    this.labelStyle,
    this.labelPadding,
    this.onPressed,
    this.pressElevation,
    this.tooltip,
    this.side,
    this.shape,
    this.clipBehavior,
    this.autofocus,
    this.color,
    this.backgroundColor,
    this.disabledColor,
    this.padding,
    this.visualDensity,
    this.materialTapTargetSize,
    this.elevation,
    this.shadowColor,
    this.surfaceTintColor,
    this.iconTheme,
    this.avatarBoxConstraints,
    this.chipAnimationStyle,
    this.enabled,
  }) : variant = 'elevated';

  /// Reads an `actionChip` node.
  factory ActionChip.fromJson(NodeReader r) {
    final variant = r.variant(const {'elevated'});
    final avatar = r.slot('avatar');
    final label = r.slot('label') ?? const NoWidget();
    final labelStyle = r.textStyle('labelStyle');
    final labelPadding = r.insets('labelPadding');
    final onPressed = r.event('pressed');
    final pressElevation = r.config.number('pressElevation');
    final tooltip = r.text('tooltip');
    final side = r.borderSide('side');
    final shape = r.shape('shape');
    final clipBehavior = r.config.enumValue('clipBehavior', Clip.values);
    final autofocus = r.config.boolean('autofocus');
    final color = r.value<Color>('color', _colorStates);
    final backgroundColor = r.color('backgroundColor');
    final disabledColor = r.color('disabledColor');
    final padding = r.insets('padding');
    final visualDensity = r.config.enumValue(
      'visualDensity',
      VisualDensity.values,
    );
    final materialTapTargetSize = r.config.enumValue(
      'materialTapTargetSize',
      MaterialTapTargetSize.values,
    );
    final elevation = r.config.number('elevation');
    final shadowColor = r.color('shadowColor');
    final surfaceTintColor = r.color('surfaceTintColor');
    final iconTheme = r.iconTheme('iconTheme');
    final avatarBoxConstraints = r.constraints('avatarBoxConstraints');
    final chipAnimationStyle = r.wire(
      'chipAnimationStyle',
      PropType.chipAnimationStyle,
      ChipAnimationStyle.of,
    );
    final enabled = r.boolean('enabled');
    return variant == 'elevated'
        ? ActionChip.elevated(
            avatar: avatar,
            label: label,
            labelStyle: labelStyle,
            labelPadding: labelPadding,
            onPressed: onPressed,
            pressElevation: pressElevation,
            tooltip: tooltip,
            side: side,
            shape: shape,
            clipBehavior: clipBehavior,
            autofocus: autofocus,
            color: color,
            backgroundColor: backgroundColor,
            disabledColor: disabledColor,
            padding: padding,
            visualDensity: visualDensity,
            materialTapTargetSize: materialTapTargetSize,
            elevation: elevation,
            shadowColor: shadowColor,
            surfaceTintColor: surfaceTintColor,
            iconTheme: iconTheme,
            avatarBoxConstraints: avatarBoxConstraints,
            chipAnimationStyle: chipAnimationStyle,
            enabled: enabled,
          )
        : ActionChip(
            avatar: avatar,
            label: label,
            labelStyle: labelStyle,
            labelPadding: labelPadding,
            onPressed: onPressed,
            pressElevation: pressElevation,
            tooltip: tooltip,
            side: side,
            shape: shape,
            clipBehavior: clipBehavior,
            autofocus: autofocus,
            color: color,
            backgroundColor: backgroundColor,
            disabledColor: disabledColor,
            padding: padding,
            visualDensity: visualDensity,
            materialTapTargetSize: materialTapTargetSize,
            elevation: elevation,
            shadowColor: shadowColor,
            surfaceTintColor: surfaceTintColor,
            iconTheme: iconTheme,
            avatarBoxConstraints: avatarBoxConstraints,
            chipAnimationStyle: chipAnimationStyle,
            enabled: enabled,
          );
  }

  /// The named constructor the widget was built with, as written in
  /// `"variant"` (`elevated`); `null` for the unnamed one.
  final String? variant;

  /// The widget before the [label], usually a `CircleAvatar` or an icon.
  final Widget? avatar;

  /// The label of the chip.
  final Widget label;

  /// The style of the [label].
  final TextStyle? labelStyle;

  /// The padding around the [label].
  final EdgeInsets? labelPadding;

  /// Called when the chip is pressed.
  final Action? onPressed;

  /// The elevation while the chip is pressed.
  final double? pressElevation;

  /// The tooltip of the chip.
  final String? tooltip;

  /// The border of the chip.
  final BorderSide? side;

  /// The shape of the chip.
  final ShapeBorder? shape;

  /// How the content is clipped.
  final Clip? clipBehavior;

  /// Whether the chip takes the focus when it appears.
  final bool? autofocus;

  /// The color of the chip, one value or a map by widget state.
  final Value<Color>? color;

  /// The background color of the chip.
  final Color? backgroundColor;

  /// The background color of the chip when it is disabled.
  final Color? disabledColor;

  /// The padding around the content.
  final EdgeInsets? padding;

  /// How compact the layout of the chip is: `standard`, `comfortable`,
  /// `compact` or `adaptivePlatformDensity`.
  final VisualDensity? visualDensity;

  /// The minimum size of the tap target.
  final MaterialTapTargetSize? materialTapTargetSize;

  /// The elevation of the chip.
  final double? elevation;

  /// The color of the shadow.
  final Color? shadowColor;

  /// The color of the surface tint overlay.
  final Color? surfaceTintColor;

  /// The theme of the icons of the chip.
  final IconThemeData? iconTheme;

  /// The size constraints of the [avatar] (`BoxConstraints`).
  final BoxConstraints? avatarBoxConstraints;

  /// The animations of the chip (`ChipAnimationStyle`).
  final ChipAnimationStyle? chipAnimationStyle;

  /// A trama extra: whether the chip accepts input, where Flutter would get
  /// a `null` callback.
  final Value<bool>? enabled;

  @override
  String get type => 'actionChip';

  @override
  Map<String, MethodSpec> get methods => _focusMethods;

  @override
  void encode(NodeWriter w) => w
    ..variant(variant)
    ..value('labelStyle', labelStyle)
    ..value('labelPadding', labelPadding)
    ..config('pressElevation', pressElevation)
    ..text('tooltip', tooltip)
    ..value('side', side)
    ..value('shape', shape)
    ..config('clipBehavior', clipBehavior)
    ..config('autofocus', autofocus)
    ..value('color', color)
    ..value('backgroundColor', backgroundColor)
    ..value('disabledColor', disabledColor)
    ..value('padding', padding)
    ..config('visualDensity', visualDensity)
    ..config('materialTapTargetSize', materialTapTargetSize)
    ..config('elevation', elevation)
    ..value('shadowColor', shadowColor)
    ..value('surfaceTintColor', surfaceTintColor)
    ..value('iconTheme', iconTheme)
    ..value('avatarBoxConstraints', avatarBoxConstraints)
    ..value('chipAnimationStyle', chipAnimationStyle)
    ..value('enabled', enabled)
    ..event('pressed', onPressed)
    ..slot('avatar', avatar)
    ..slot('label', label);
}

/// Flutter's `Chip`: the `chip` component, a compact element with a label,
/// an avatar and, with steps in [onDeleted], a delete button.
///
/// ```dart
/// Chip(label: const Text('Ana'), onDeleted: Do.run(remove))
/// ```
///
/// Steps call `requestFocus` and `unfocus` on it by its key.
final class Chip extends TramaWidget {
  /// Flutter's `Chip(...)`.
  const Chip({
    super.key,
    this.avatar,
    required this.label,
    this.labelStyle,
    this.labelPadding,
    this.deleteIcon,
    this.onDeleted,
    this.deleteIconColor,
    this.deleteButtonTooltipMessage,
    this.side,
    this.shape,
    this.clipBehavior,
    this.autofocus,
    this.color,
    this.backgroundColor,
    this.padding,
    this.visualDensity,
    this.materialTapTargetSize,
    this.elevation,
    this.shadowColor,
    this.surfaceTintColor,
    this.iconTheme,
    this.avatarBoxConstraints,
    this.deleteIconBoxConstraints,
    this.chipAnimationStyle,
  });

  /// Reads a `chip` node.
  factory Chip.fromJson(NodeReader r) => Chip(
    avatar: r.slot('avatar'),
    label: r.slot('label') ?? const NoWidget(),
    labelStyle: r.textStyle('labelStyle'),
    labelPadding: r.insets('labelPadding'),
    deleteIcon: r.slot('deleteIcon'),
    onDeleted: r.event('deleted'),
    deleteIconColor: r.color('deleteIconColor'),
    deleteButtonTooltipMessage: r.text('deleteButtonTooltipMessage'),
    side: r.borderSide('side'),
    shape: r.shape('shape'),
    clipBehavior: r.config.enumValue('clipBehavior', Clip.values),
    autofocus: r.config.boolean('autofocus'),
    color: r.value<Color>('color', _colorStates),
    backgroundColor: r.color('backgroundColor'),
    padding: r.insets('padding'),
    visualDensity: r.config.enumValue('visualDensity', VisualDensity.values),
    materialTapTargetSize: r.config.enumValue(
      'materialTapTargetSize',
      MaterialTapTargetSize.values,
    ),
    elevation: r.config.number('elevation'),
    shadowColor: r.color('shadowColor'),
    surfaceTintColor: r.color('surfaceTintColor'),
    iconTheme: r.iconTheme('iconTheme'),
    avatarBoxConstraints: r.constraints('avatarBoxConstraints'),
    deleteIconBoxConstraints: r.constraints('deleteIconBoxConstraints'),
    chipAnimationStyle: r.wire(
      'chipAnimationStyle',
      PropType.chipAnimationStyle,
      ChipAnimationStyle.of,
    ),
  );

  /// The widget before the [label], usually a `CircleAvatar` or an icon.
  final Widget? avatar;

  /// The label of the chip.
  final Widget label;

  /// The style of the [label].
  final TextStyle? labelStyle;

  /// The padding around the [label].
  final EdgeInsets? labelPadding;

  /// The icon of the delete button.
  final Widget? deleteIcon;

  /// Called when the delete button is pressed; without steps, the chip has
  /// no delete button.
  final Action? onDeleted;

  /// The color of the [deleteIcon].
  final Color? deleteIconColor;

  /// The tooltip of the delete button.
  final String? deleteButtonTooltipMessage;

  /// The border of the chip.
  final BorderSide? side;

  /// The shape of the chip.
  final ShapeBorder? shape;

  /// How the content is clipped.
  final Clip? clipBehavior;

  /// Whether the chip takes the focus when it appears.
  final bool? autofocus;

  /// The color of the chip, one value or a map by widget state.
  final Value<Color>? color;

  /// The background color of the chip.
  final Color? backgroundColor;

  /// The padding around the content.
  final EdgeInsets? padding;

  /// How compact the layout of the chip is: `standard`, `comfortable`,
  /// `compact` or `adaptivePlatformDensity`.
  final VisualDensity? visualDensity;

  /// The minimum size of the tap target.
  final MaterialTapTargetSize? materialTapTargetSize;

  /// The elevation of the chip.
  final double? elevation;

  /// The color of the shadow.
  final Color? shadowColor;

  /// The color of the surface tint overlay.
  final Color? surfaceTintColor;

  /// The theme of the icons of the chip.
  final IconThemeData? iconTheme;

  /// The size constraints of the [avatar] (`BoxConstraints`).
  final BoxConstraints? avatarBoxConstraints;

  /// The size constraints of the [deleteIcon] (`BoxConstraints`).
  final BoxConstraints? deleteIconBoxConstraints;

  /// The animations of the chip (`ChipAnimationStyle`).
  final ChipAnimationStyle? chipAnimationStyle;

  @override
  String get type => 'chip';

  @override
  Map<String, MethodSpec> get methods => _focusMethods;

  @override
  void encode(NodeWriter w) => w
    ..value('labelStyle', labelStyle)
    ..value('labelPadding', labelPadding)
    ..value('deleteIconColor', deleteIconColor)
    ..text('deleteButtonTooltipMessage', deleteButtonTooltipMessage)
    ..value('side', side)
    ..value('shape', shape)
    ..config('clipBehavior', clipBehavior)
    ..config('autofocus', autofocus)
    ..value('color', color)
    ..value('backgroundColor', backgroundColor)
    ..value('padding', padding)
    ..config('visualDensity', visualDensity)
    ..config('materialTapTargetSize', materialTapTargetSize)
    ..config('elevation', elevation)
    ..value('shadowColor', shadowColor)
    ..value('surfaceTintColor', surfaceTintColor)
    ..value('iconTheme', iconTheme)
    ..value('avatarBoxConstraints', avatarBoxConstraints)
    ..value('deleteIconBoxConstraints', deleteIconBoxConstraints)
    ..value('chipAnimationStyle', chipAnimationStyle)
    ..event('deleted', onDeleted)
    ..slot('avatar', avatar)
    ..slot('label', label)
    ..slot('deleteIcon', deleteIcon);
}

/// Flutter's `ChoiceChip`: the `choiceChip` component, a chip that stands
/// for one choice of a set, bound to whether it is selected with `bind`,
/// with the named constructor [ChoiceChip.elevated].
///
/// ```dart
/// ChoiceChip(
///   label: const Text('M'),
///   selected: size.eq(const .literal('M')),
///   onSelected: Do.set(size, const .literal('M')),
/// )
/// ```
///
/// `enabled: false` draws it disabled. Steps call `requestFocus` and
/// `unfocus` on it by its key.
final class ChoiceChip extends TramaWidget {
  /// Flutter's `ChoiceChip(...)`.
  const ChoiceChip({
    super.key,
    this.avatar,
    required this.label,
    this.labelStyle,
    this.labelPadding,
    this.onSelected,
    this.pressElevation,
    this.selected,
    this.selectedColor,
    this.disabledColor,
    this.tooltip,
    this.side,
    this.shape,
    this.clipBehavior,
    this.autofocus,
    this.color,
    this.backgroundColor,
    this.padding,
    this.visualDensity,
    this.materialTapTargetSize,
    this.elevation,
    this.shadowColor,
    this.surfaceTintColor,
    this.iconTheme,
    this.selectedShadowColor,
    this.showCheckmark,
    this.checkmarkColor,
    this.avatarBorder,
    this.avatarBoxConstraints,
    this.chipAnimationStyle,
    this.enabled,
    this.bind,
  }) : variant = null;

  /// Flutter's `ChoiceChip.elevated(...)`, written as
  /// `"variant": "elevated"`.
  const ChoiceChip.elevated({
    super.key,
    this.avatar,
    required this.label,
    this.labelStyle,
    this.labelPadding,
    this.onSelected,
    this.pressElevation,
    this.selected,
    this.selectedColor,
    this.disabledColor,
    this.tooltip,
    this.side,
    this.shape,
    this.clipBehavior,
    this.autofocus,
    this.color,
    this.backgroundColor,
    this.padding,
    this.visualDensity,
    this.materialTapTargetSize,
    this.elevation,
    this.shadowColor,
    this.surfaceTintColor,
    this.iconTheme,
    this.selectedShadowColor,
    this.showCheckmark,
    this.checkmarkColor,
    this.avatarBorder,
    this.avatarBoxConstraints,
    this.chipAnimationStyle,
    this.enabled,
    this.bind,
  }) : variant = 'elevated';

  /// Reads a `choiceChip` node.
  factory ChoiceChip.fromJson(NodeReader r) {
    final variant = r.variant(const {'elevated'});
    final avatar = r.slot('avatar');
    final label = r.slot('label') ?? const NoWidget();
    final labelStyle = r.textStyle('labelStyle');
    final labelPadding = r.insets('labelPadding');
    final onSelected = r.event('selected');
    final pressElevation = r.config.number('pressElevation');
    final selected = r.boolean('selected');
    final selectedColor = r.color('selectedColor');
    final disabledColor = r.color('disabledColor');
    final tooltip = r.text('tooltip');
    final side = r.borderSide('side');
    final shape = r.shape('shape');
    final clipBehavior = r.config.enumValue('clipBehavior', Clip.values);
    final autofocus = r.config.boolean('autofocus');
    final color = r.value<Color>('color', _colorStates);
    final backgroundColor = r.color('backgroundColor');
    final padding = r.insets('padding');
    final visualDensity = r.config.enumValue(
      'visualDensity',
      VisualDensity.values,
    );
    final materialTapTargetSize = r.config.enumValue(
      'materialTapTargetSize',
      MaterialTapTargetSize.values,
    );
    final elevation = r.config.number('elevation');
    final shadowColor = r.color('shadowColor');
    final surfaceTintColor = r.color('surfaceTintColor');
    final iconTheme = r.iconTheme('iconTheme');
    final selectedShadowColor = r.color('selectedShadowColor');
    final showCheckmark = r.config.boolean('showCheckmark');
    final checkmarkColor = r.color('checkmarkColor');
    final avatarBorder = r.shape('avatarBorder');
    final avatarBoxConstraints = r.constraints('avatarBoxConstraints');
    final chipAnimationStyle = r.wire(
      'chipAnimationStyle',
      PropType.chipAnimationStyle,
      ChipAnimationStyle.of,
    );
    final enabled = r.boolean('enabled');
    final bind = r.bind<bool?>(PropType.boolean);
    return variant == 'elevated'
        ? ChoiceChip.elevated(
            avatar: avatar,
            label: label,
            labelStyle: labelStyle,
            labelPadding: labelPadding,
            onSelected: onSelected,
            pressElevation: pressElevation,
            selected: selected,
            selectedColor: selectedColor,
            disabledColor: disabledColor,
            tooltip: tooltip,
            side: side,
            shape: shape,
            clipBehavior: clipBehavior,
            autofocus: autofocus,
            color: color,
            backgroundColor: backgroundColor,
            padding: padding,
            visualDensity: visualDensity,
            materialTapTargetSize: materialTapTargetSize,
            elevation: elevation,
            shadowColor: shadowColor,
            surfaceTintColor: surfaceTintColor,
            iconTheme: iconTheme,
            selectedShadowColor: selectedShadowColor,
            showCheckmark: showCheckmark,
            checkmarkColor: checkmarkColor,
            avatarBorder: avatarBorder,
            avatarBoxConstraints: avatarBoxConstraints,
            chipAnimationStyle: chipAnimationStyle,
            enabled: enabled,
            bind: bind,
          )
        : ChoiceChip(
            avatar: avatar,
            label: label,
            labelStyle: labelStyle,
            labelPadding: labelPadding,
            onSelected: onSelected,
            pressElevation: pressElevation,
            selected: selected,
            selectedColor: selectedColor,
            disabledColor: disabledColor,
            tooltip: tooltip,
            side: side,
            shape: shape,
            clipBehavior: clipBehavior,
            autofocus: autofocus,
            color: color,
            backgroundColor: backgroundColor,
            padding: padding,
            visualDensity: visualDensity,
            materialTapTargetSize: materialTapTargetSize,
            elevation: elevation,
            shadowColor: shadowColor,
            surfaceTintColor: surfaceTintColor,
            iconTheme: iconTheme,
            selectedShadowColor: selectedShadowColor,
            showCheckmark: showCheckmark,
            checkmarkColor: checkmarkColor,
            avatarBorder: avatarBorder,
            avatarBoxConstraints: avatarBoxConstraints,
            chipAnimationStyle: chipAnimationStyle,
            enabled: enabled,
            bind: bind,
          );
  }

  /// The named constructor the widget was built with, as written in
  /// `"variant"` (`elevated`); `null` for the unnamed one.
  final String? variant;

  /// The widget before the [label], usually a `CircleAvatar` or an icon.
  final Widget? avatar;

  /// The label of the chip.
  final Widget label;

  /// The style of the [label].
  final TextStyle? labelStyle;

  /// The padding around the [label].
  final EdgeInsets? labelPadding;

  /// Called when the chip is selected or unselected; `event` is a bool.
  final Action? onSelected;

  /// The elevation while the chip is pressed.
  final double? pressElevation;

  /// Whether the chip is selected; with [bind], the value of the state.
  final Value<bool>? selected;

  /// The color of the chip when it is selected.
  final Color? selectedColor;

  /// The background color of the chip when it is disabled.
  final Color? disabledColor;

  /// The tooltip of the chip.
  final String? tooltip;

  /// The border of the chip.
  final BorderSide? side;

  /// The shape of the chip.
  final ShapeBorder? shape;

  /// How the content is clipped.
  final Clip? clipBehavior;

  /// Whether the chip takes the focus when it appears.
  final bool? autofocus;

  /// The color of the chip, one value or a map by widget state.
  final Value<Color>? color;

  /// The background color of the chip.
  final Color? backgroundColor;

  /// The padding around the content.
  final EdgeInsets? padding;

  /// How compact the layout of the chip is: `standard`, `comfortable`,
  /// `compact` or `adaptivePlatformDensity`.
  final VisualDensity? visualDensity;

  /// The minimum size of the tap target.
  final MaterialTapTargetSize? materialTapTargetSize;

  /// The elevation of the chip.
  final double? elevation;

  /// The color of the shadow.
  final Color? shadowColor;

  /// The color of the surface tint overlay.
  final Color? surfaceTintColor;

  /// The theme of the icons of the chip.
  final IconThemeData? iconTheme;

  /// The color of the shadow when the chip is selected.
  final Color? selectedShadowColor;

  /// Whether a check mark shows when the chip is selected.
  final bool? showCheckmark;

  /// The color of the check mark.
  final Color? checkmarkColor;

  /// The shape of the selected overlay of the [avatar]; a circle by
  /// default.
  final ShapeBorder? avatarBorder;

  /// The size constraints of the [avatar] (`BoxConstraints`).
  final BoxConstraints? avatarBoxConstraints;

  /// The animations of the chip (`ChipAnimationStyle`).
  final ChipAnimationStyle? chipAnimationStyle;

  /// A trama extra: whether the chip accepts input, where Flutter would get
  /// a `null` callback.
  final Value<bool>? enabled;

  /// The state the component reads and writes (its [selected]).
  final Ref<bool?>? bind;

  @override
  String get type => 'choiceChip';

  @override
  Map<String, MethodSpec> get methods => _focusMethods;

  @override
  void encode(NodeWriter w) => w
    ..variant(variant)
    ..value('labelStyle', labelStyle)
    ..value('labelPadding', labelPadding)
    ..config('pressElevation', pressElevation)
    ..value('selected', selected)
    ..value('selectedColor', selectedColor)
    ..value('disabledColor', disabledColor)
    ..text('tooltip', tooltip)
    ..value('side', side)
    ..value('shape', shape)
    ..config('clipBehavior', clipBehavior)
    ..config('autofocus', autofocus)
    ..value('color', color)
    ..value('backgroundColor', backgroundColor)
    ..value('padding', padding)
    ..config('visualDensity', visualDensity)
    ..config('materialTapTargetSize', materialTapTargetSize)
    ..config('elevation', elevation)
    ..value('shadowColor', shadowColor)
    ..value('surfaceTintColor', surfaceTintColor)
    ..value('iconTheme', iconTheme)
    ..value('selectedShadowColor', selectedShadowColor)
    ..config('showCheckmark', showCheckmark)
    ..value('checkmarkColor', checkmarkColor)
    ..value('avatarBorder', avatarBorder)
    ..value('avatarBoxConstraints', avatarBoxConstraints)
    ..value('chipAnimationStyle', chipAnimationStyle)
    ..value('enabled', enabled)
    ..event('selected', onSelected)
    ..slot('avatar', avatar)
    ..slot('label', label)
    ..bind(bind);
}

/// Flutter's `FilterChip`: the `filterChip` component, a chip that turns a
/// filter on and off, bound to whether it is selected with `bind`, with the
/// named constructor [FilterChip.elevated].
///
/// ```dart
/// FilterChip(bind: onlyOpen, label: const Text('Open'))
/// ```
///
/// With steps in [onDeleted] it shows a delete button. `enabled: false`
/// draws it disabled. Steps call `requestFocus` and `unfocus` on it by its
/// key.
final class FilterChip extends TramaWidget {
  /// Flutter's `FilterChip(...)`.
  const FilterChip({
    super.key,
    this.avatar,
    required this.label,
    this.labelStyle,
    this.labelPadding,
    this.selected,
    this.onSelected,
    this.deleteIcon,
    this.onDeleted,
    this.deleteIconColor,
    this.deleteButtonTooltipMessage,
    this.pressElevation,
    this.disabledColor,
    this.selectedColor,
    this.tooltip,
    this.side,
    this.shape,
    this.clipBehavior,
    this.autofocus,
    this.color,
    this.backgroundColor,
    this.padding,
    this.visualDensity,
    this.materialTapTargetSize,
    this.elevation,
    this.shadowColor,
    this.surfaceTintColor,
    this.iconTheme,
    this.selectedShadowColor,
    this.showCheckmark,
    this.checkmarkColor,
    this.avatarBorder,
    this.avatarBoxConstraints,
    this.deleteIconBoxConstraints,
    this.chipAnimationStyle,
    this.enabled,
    this.bind,
  }) : variant = null;

  /// Flutter's `FilterChip.elevated(...)`, written as
  /// `"variant": "elevated"`.
  const FilterChip.elevated({
    super.key,
    this.avatar,
    required this.label,
    this.labelStyle,
    this.labelPadding,
    this.selected,
    this.onSelected,
    this.deleteIcon,
    this.onDeleted,
    this.deleteIconColor,
    this.deleteButtonTooltipMessage,
    this.pressElevation,
    this.disabledColor,
    this.selectedColor,
    this.tooltip,
    this.side,
    this.shape,
    this.clipBehavior,
    this.autofocus,
    this.color,
    this.backgroundColor,
    this.padding,
    this.visualDensity,
    this.materialTapTargetSize,
    this.elevation,
    this.shadowColor,
    this.surfaceTintColor,
    this.iconTheme,
    this.selectedShadowColor,
    this.showCheckmark,
    this.checkmarkColor,
    this.avatarBorder,
    this.avatarBoxConstraints,
    this.deleteIconBoxConstraints,
    this.chipAnimationStyle,
    this.enabled,
    this.bind,
  }) : variant = 'elevated';

  /// Reads a `filterChip` node.
  factory FilterChip.fromJson(NodeReader r) {
    final variant = r.variant(const {'elevated'});
    final avatar = r.slot('avatar');
    final label = r.slot('label') ?? const NoWidget();
    final labelStyle = r.textStyle('labelStyle');
    final labelPadding = r.insets('labelPadding');
    final selected = r.boolean('selected');
    final onSelected = r.event('selected');
    final deleteIcon = r.slot('deleteIcon');
    final onDeleted = r.event('deleted');
    final deleteIconColor = r.color('deleteIconColor');
    final deleteButtonTooltipMessage = r.text('deleteButtonTooltipMessage');
    final pressElevation = r.config.number('pressElevation');
    final disabledColor = r.color('disabledColor');
    final selectedColor = r.color('selectedColor');
    final tooltip = r.text('tooltip');
    final side = r.borderSide('side');
    final shape = r.shape('shape');
    final clipBehavior = r.config.enumValue('clipBehavior', Clip.values);
    final autofocus = r.config.boolean('autofocus');
    final color = r.value<Color>('color', _colorStates);
    final backgroundColor = r.color('backgroundColor');
    final padding = r.insets('padding');
    final visualDensity = r.config.enumValue(
      'visualDensity',
      VisualDensity.values,
    );
    final materialTapTargetSize = r.config.enumValue(
      'materialTapTargetSize',
      MaterialTapTargetSize.values,
    );
    final elevation = r.config.number('elevation');
    final shadowColor = r.color('shadowColor');
    final surfaceTintColor = r.color('surfaceTintColor');
    final iconTheme = r.iconTheme('iconTheme');
    final selectedShadowColor = r.color('selectedShadowColor');
    final showCheckmark = r.config.boolean('showCheckmark');
    final checkmarkColor = r.color('checkmarkColor');
    final avatarBorder = r.shape('avatarBorder');
    final avatarBoxConstraints = r.constraints('avatarBoxConstraints');
    final deleteIconBoxConstraints = r.constraints('deleteIconBoxConstraints');
    final chipAnimationStyle = r.wire(
      'chipAnimationStyle',
      PropType.chipAnimationStyle,
      ChipAnimationStyle.of,
    );
    final enabled = r.boolean('enabled');
    final bind = r.bind<bool?>(PropType.boolean);
    return variant == 'elevated'
        ? FilterChip.elevated(
            avatar: avatar,
            label: label,
            labelStyle: labelStyle,
            labelPadding: labelPadding,
            selected: selected,
            onSelected: onSelected,
            deleteIcon: deleteIcon,
            onDeleted: onDeleted,
            deleteIconColor: deleteIconColor,
            deleteButtonTooltipMessage: deleteButtonTooltipMessage,
            pressElevation: pressElevation,
            disabledColor: disabledColor,
            selectedColor: selectedColor,
            tooltip: tooltip,
            side: side,
            shape: shape,
            clipBehavior: clipBehavior,
            autofocus: autofocus,
            color: color,
            backgroundColor: backgroundColor,
            padding: padding,
            visualDensity: visualDensity,
            materialTapTargetSize: materialTapTargetSize,
            elevation: elevation,
            shadowColor: shadowColor,
            surfaceTintColor: surfaceTintColor,
            iconTheme: iconTheme,
            selectedShadowColor: selectedShadowColor,
            showCheckmark: showCheckmark,
            checkmarkColor: checkmarkColor,
            avatarBorder: avatarBorder,
            avatarBoxConstraints: avatarBoxConstraints,
            deleteIconBoxConstraints: deleteIconBoxConstraints,
            chipAnimationStyle: chipAnimationStyle,
            enabled: enabled,
            bind: bind,
          )
        : FilterChip(
            avatar: avatar,
            label: label,
            labelStyle: labelStyle,
            labelPadding: labelPadding,
            selected: selected,
            onSelected: onSelected,
            deleteIcon: deleteIcon,
            onDeleted: onDeleted,
            deleteIconColor: deleteIconColor,
            deleteButtonTooltipMessage: deleteButtonTooltipMessage,
            pressElevation: pressElevation,
            disabledColor: disabledColor,
            selectedColor: selectedColor,
            tooltip: tooltip,
            side: side,
            shape: shape,
            clipBehavior: clipBehavior,
            autofocus: autofocus,
            color: color,
            backgroundColor: backgroundColor,
            padding: padding,
            visualDensity: visualDensity,
            materialTapTargetSize: materialTapTargetSize,
            elevation: elevation,
            shadowColor: shadowColor,
            surfaceTintColor: surfaceTintColor,
            iconTheme: iconTheme,
            selectedShadowColor: selectedShadowColor,
            showCheckmark: showCheckmark,
            checkmarkColor: checkmarkColor,
            avatarBorder: avatarBorder,
            avatarBoxConstraints: avatarBoxConstraints,
            deleteIconBoxConstraints: deleteIconBoxConstraints,
            chipAnimationStyle: chipAnimationStyle,
            enabled: enabled,
            bind: bind,
          );
  }

  /// The named constructor the widget was built with, as written in
  /// `"variant"` (`elevated`); `null` for the unnamed one.
  final String? variant;

  /// The widget before the [label], usually a `CircleAvatar` or an icon.
  final Widget? avatar;

  /// The label of the chip.
  final Widget label;

  /// The style of the [label].
  final TextStyle? labelStyle;

  /// The padding around the [label].
  final EdgeInsets? labelPadding;

  /// Whether the chip is selected; with [bind], the value of the state.
  final Value<bool>? selected;

  /// Called when the chip is selected or unselected; `event` is a bool.
  final Action? onSelected;

  /// The icon of the delete button.
  final Widget? deleteIcon;

  /// Called when the delete button is pressed; without steps, the chip has
  /// no delete button.
  final Action? onDeleted;

  /// The color of the [deleteIcon].
  final Color? deleteIconColor;

  /// The tooltip of the delete button.
  final String? deleteButtonTooltipMessage;

  /// The elevation while the chip is pressed.
  final double? pressElevation;

  /// The background color of the chip when it is disabled.
  final Color? disabledColor;

  /// The color of the chip when it is selected.
  final Color? selectedColor;

  /// The tooltip of the chip.
  final String? tooltip;

  /// The border of the chip.
  final BorderSide? side;

  /// The shape of the chip.
  final ShapeBorder? shape;

  /// How the content is clipped.
  final Clip? clipBehavior;

  /// Whether the chip takes the focus when it appears.
  final bool? autofocus;

  /// The color of the chip, one value or a map by widget state.
  final Value<Color>? color;

  /// The background color of the chip.
  final Color? backgroundColor;

  /// The padding around the content.
  final EdgeInsets? padding;

  /// How compact the layout of the chip is: `standard`, `comfortable`,
  /// `compact` or `adaptivePlatformDensity`.
  final VisualDensity? visualDensity;

  /// The minimum size of the tap target.
  final MaterialTapTargetSize? materialTapTargetSize;

  /// The elevation of the chip.
  final double? elevation;

  /// The color of the shadow.
  final Color? shadowColor;

  /// The color of the surface tint overlay.
  final Color? surfaceTintColor;

  /// The theme of the icons of the chip.
  final IconThemeData? iconTheme;

  /// The color of the shadow when the chip is selected.
  final Color? selectedShadowColor;

  /// Whether a check mark shows when the chip is selected.
  final bool? showCheckmark;

  /// The color of the check mark.
  final Color? checkmarkColor;

  /// The shape of the selected overlay of the [avatar]; a circle by
  /// default.
  final ShapeBorder? avatarBorder;

  /// The size constraints of the [avatar] (`BoxConstraints`).
  final BoxConstraints? avatarBoxConstraints;

  /// The size constraints of the [deleteIcon] (`BoxConstraints`).
  final BoxConstraints? deleteIconBoxConstraints;

  /// The animations of the chip (`ChipAnimationStyle`).
  final ChipAnimationStyle? chipAnimationStyle;

  /// A trama extra: whether the chip accepts input, where Flutter would get
  /// a `null` callback.
  final Value<bool>? enabled;

  /// The state the component reads and writes (its [selected]).
  final Ref<bool?>? bind;

  @override
  String get type => 'filterChip';

  @override
  Map<String, MethodSpec> get methods => _focusMethods;

  @override
  void encode(NodeWriter w) => w
    ..variant(variant)
    ..value('labelStyle', labelStyle)
    ..value('labelPadding', labelPadding)
    ..value('selected', selected)
    ..value('deleteIconColor', deleteIconColor)
    ..text('deleteButtonTooltipMessage', deleteButtonTooltipMessage)
    ..config('pressElevation', pressElevation)
    ..value('disabledColor', disabledColor)
    ..value('selectedColor', selectedColor)
    ..text('tooltip', tooltip)
    ..value('side', side)
    ..value('shape', shape)
    ..config('clipBehavior', clipBehavior)
    ..config('autofocus', autofocus)
    ..value('color', color)
    ..value('backgroundColor', backgroundColor)
    ..value('padding', padding)
    ..config('visualDensity', visualDensity)
    ..config('materialTapTargetSize', materialTapTargetSize)
    ..config('elevation', elevation)
    ..value('shadowColor', shadowColor)
    ..value('surfaceTintColor', surfaceTintColor)
    ..value('iconTheme', iconTheme)
    ..value('selectedShadowColor', selectedShadowColor)
    ..config('showCheckmark', showCheckmark)
    ..value('checkmarkColor', checkmarkColor)
    ..value('avatarBorder', avatarBorder)
    ..value('avatarBoxConstraints', avatarBoxConstraints)
    ..value('deleteIconBoxConstraints', deleteIconBoxConstraints)
    ..value('chipAnimationStyle', chipAnimationStyle)
    ..value('enabled', enabled)
    ..event('selected', onSelected)
    ..event('deleted', onDeleted)
    ..slot('avatar', avatar)
    ..slot('label', label)
    ..slot('deleteIcon', deleteIcon)
    ..bind(bind);
}

/// Flutter's `InputChip`: the `inputChip` component, a chip for a piece of
/// input, such as a contact, that can be selected (with `bind` or steps in
/// [onSelected]), pressed and deleted.
///
/// ```dart
/// InputChip(label: const Text('ana@example.com'), onDeleted: Do.run(remove))
/// ```
///
/// `isEnabled: false` draws it disabled. Steps call `requestFocus` and
/// `unfocus` on it by its key.
final class InputChip extends TramaWidget {
  /// Flutter's `InputChip(...)`.
  const InputChip({
    super.key,
    this.avatar,
    required this.label,
    this.labelStyle,
    this.labelPadding,
    this.selected,
    this.isEnabled,
    this.onSelected,
    this.deleteIcon,
    this.onDeleted,
    this.deleteIconColor,
    this.deleteButtonTooltipMessage,
    this.onPressed,
    this.pressElevation,
    this.disabledColor,
    this.selectedColor,
    this.tooltip,
    this.side,
    this.shape,
    this.clipBehavior,
    this.autofocus,
    this.color,
    this.backgroundColor,
    this.padding,
    this.visualDensity,
    this.materialTapTargetSize,
    this.elevation,
    this.shadowColor,
    this.surfaceTintColor,
    this.iconTheme,
    this.selectedShadowColor,
    this.showCheckmark,
    this.checkmarkColor,
    this.avatarBorder,
    this.avatarBoxConstraints,
    this.deleteIconBoxConstraints,
    this.chipAnimationStyle,
    this.bind,
  });

  /// Reads an `inputChip` node.
  factory InputChip.fromJson(NodeReader r) => InputChip(
    avatar: r.slot('avatar'),
    label: r.slot('label') ?? const NoWidget(),
    labelStyle: r.textStyle('labelStyle'),
    labelPadding: r.insets('labelPadding'),
    selected: r.boolean('selected'),
    isEnabled: r.boolean('isEnabled'),
    onSelected: r.event('selected'),
    deleteIcon: r.slot('deleteIcon'),
    onDeleted: r.event('deleted'),
    deleteIconColor: r.color('deleteIconColor'),
    deleteButtonTooltipMessage: r.text('deleteButtonTooltipMessage'),
    onPressed: r.event('pressed'),
    pressElevation: r.config.number('pressElevation'),
    disabledColor: r.color('disabledColor'),
    selectedColor: r.color('selectedColor'),
    tooltip: r.text('tooltip'),
    side: r.borderSide('side'),
    shape: r.shape('shape'),
    clipBehavior: r.config.enumValue('clipBehavior', Clip.values),
    autofocus: r.config.boolean('autofocus'),
    color: r.value<Color>('color', _colorStates),
    backgroundColor: r.color('backgroundColor'),
    padding: r.insets('padding'),
    visualDensity: r.config.enumValue('visualDensity', VisualDensity.values),
    materialTapTargetSize: r.config.enumValue(
      'materialTapTargetSize',
      MaterialTapTargetSize.values,
    ),
    elevation: r.config.number('elevation'),
    shadowColor: r.color('shadowColor'),
    surfaceTintColor: r.color('surfaceTintColor'),
    iconTheme: r.iconTheme('iconTheme'),
    selectedShadowColor: r.color('selectedShadowColor'),
    showCheckmark: r.config.boolean('showCheckmark'),
    checkmarkColor: r.color('checkmarkColor'),
    avatarBorder: r.shape('avatarBorder'),
    avatarBoxConstraints: r.constraints('avatarBoxConstraints'),
    deleteIconBoxConstraints: r.constraints('deleteIconBoxConstraints'),
    chipAnimationStyle: r.wire(
      'chipAnimationStyle',
      PropType.chipAnimationStyle,
      ChipAnimationStyle.of,
    ),
    bind: r.bind<bool?>(PropType.boolean),
  );

  /// The widget before the [label], usually a `CircleAvatar` or an icon.
  final Widget? avatar;

  /// The label of the chip.
  final Widget label;

  /// The style of the [label].
  final TextStyle? labelStyle;

  /// The padding around the [label].
  final EdgeInsets? labelPadding;

  /// Whether the chip is selected; with [bind], the value of the state.
  final Value<bool>? selected;

  /// Whether the chip accepts input; `true` by default.
  final Value<bool>? isEnabled;

  /// Called when the chip is selected or unselected; `event` is a bool.
  final Action? onSelected;

  /// The icon of the delete button.
  final Widget? deleteIcon;

  /// Called when the delete button is pressed; without steps, the chip has
  /// no delete button.
  final Action? onDeleted;

  /// The color of the [deleteIcon].
  final Color? deleteIconColor;

  /// The tooltip of the delete button.
  final String? deleteButtonTooltipMessage;

  /// Called when the chip is pressed.
  final Action? onPressed;

  /// The elevation while the chip is pressed.
  final double? pressElevation;

  /// The background color of the chip when it is disabled.
  final Color? disabledColor;

  /// The color of the chip when it is selected.
  final Color? selectedColor;

  /// The tooltip of the chip.
  final String? tooltip;

  /// The border of the chip.
  final BorderSide? side;

  /// The shape of the chip.
  final ShapeBorder? shape;

  /// How the content is clipped.
  final Clip? clipBehavior;

  /// Whether the chip takes the focus when it appears.
  final bool? autofocus;

  /// The color of the chip, one value or a map by widget state.
  final Value<Color>? color;

  /// The background color of the chip.
  final Color? backgroundColor;

  /// The padding around the content.
  final EdgeInsets? padding;

  /// How compact the layout of the chip is: `standard`, `comfortable`,
  /// `compact` or `adaptivePlatformDensity`.
  final VisualDensity? visualDensity;

  /// The minimum size of the tap target.
  final MaterialTapTargetSize? materialTapTargetSize;

  /// The elevation of the chip.
  final double? elevation;

  /// The color of the shadow.
  final Color? shadowColor;

  /// The color of the surface tint overlay.
  final Color? surfaceTintColor;

  /// The theme of the icons of the chip.
  final IconThemeData? iconTheme;

  /// The color of the shadow when the chip is selected.
  final Color? selectedShadowColor;

  /// Whether a check mark shows when the chip is selected.
  final bool? showCheckmark;

  /// The color of the check mark.
  final Color? checkmarkColor;

  /// The shape of the selected overlay of the [avatar]; a circle by
  /// default.
  final ShapeBorder? avatarBorder;

  /// The size constraints of the [avatar] (`BoxConstraints`).
  final BoxConstraints? avatarBoxConstraints;

  /// The size constraints of the [deleteIcon] (`BoxConstraints`).
  final BoxConstraints? deleteIconBoxConstraints;

  /// The animations of the chip (`ChipAnimationStyle`).
  final ChipAnimationStyle? chipAnimationStyle;

  /// The state the component reads and writes (its [selected]).
  final Ref<bool?>? bind;

  @override
  String get type => 'inputChip';

  @override
  Map<String, MethodSpec> get methods => _focusMethods;

  @override
  void encode(NodeWriter w) => w
    ..value('labelStyle', labelStyle)
    ..value('labelPadding', labelPadding)
    ..value('selected', selected)
    ..value('isEnabled', isEnabled)
    ..value('deleteIconColor', deleteIconColor)
    ..text('deleteButtonTooltipMessage', deleteButtonTooltipMessage)
    ..config('pressElevation', pressElevation)
    ..value('disabledColor', disabledColor)
    ..value('selectedColor', selectedColor)
    ..text('tooltip', tooltip)
    ..value('side', side)
    ..value('shape', shape)
    ..config('clipBehavior', clipBehavior)
    ..config('autofocus', autofocus)
    ..value('color', color)
    ..value('backgroundColor', backgroundColor)
    ..value('padding', padding)
    ..config('visualDensity', visualDensity)
    ..config('materialTapTargetSize', materialTapTargetSize)
    ..config('elevation', elevation)
    ..value('shadowColor', shadowColor)
    ..value('surfaceTintColor', surfaceTintColor)
    ..value('iconTheme', iconTheme)
    ..value('selectedShadowColor', selectedShadowColor)
    ..config('showCheckmark', showCheckmark)
    ..value('checkmarkColor', checkmarkColor)
    ..value('avatarBorder', avatarBorder)
    ..value('avatarBoxConstraints', avatarBoxConstraints)
    ..value('deleteIconBoxConstraints', deleteIconBoxConstraints)
    ..value('chipAnimationStyle', chipAnimationStyle)
    ..event('selected', onSelected)
    ..event('deleted', onDeleted)
    ..event('pressed', onPressed)
    ..slot('avatar', avatar)
    ..slot('label', label)
    ..slot('deleteIcon', deleteIcon)
    ..bind(bind);
}
