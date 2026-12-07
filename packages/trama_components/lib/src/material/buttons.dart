part of 'material_components.dart';

/// What the buttons of Material share: the callbacks (`null` with
/// `enabled: false`, as Flutter disables a button without `onPressed`),
/// the style, the focus and the parts of the `icon` variants.
typedef _ButtonParts = ({
  VoidCallback? onPressed,
  VoidCallback? onLongPress,
  ValueChanged<bool>? onHover,
  ValueChanged<bool>? onFocusChange,
  ButtonStyle? style,
  FocusNode focusNode,
  bool autofocus,
  Clip? clipBehavior,
  IconAlignment? iconAlignment,
  Widget? icon,
  Widget label,
  Widget? child,
});

_ButtonParts _buttonParts(TramaContext c) {
  final enabled = c.flag('enabled') ?? true;
  return (
    onPressed: enabled ? c.handler('pressed') : null,
    onLongPress: enabled ? c.handler('longPress') : null,
    onHover: c.handlerWith('hover'),
    onFocusChange: c.handlerWith('focusChange'),
    style: buttonStyleOf(_values(c), c.value('style')),
    focusNode: _focusNode(c),
    autofocus: c.flag('autofocus') ?? false,
    clipBehavior: _enum(c, 'clipBehavior', Clip.values),
    iconAlignment: _enum(c, 'iconAlignment', IconAlignment.values),
    icon: c.slot('icon'),
    label: c.slot('label') ?? const SizedBox.shrink(),
    child: c.child,
  );
}

/// The builder of `elevatedButton`, with the variant `icon`.
Widget _elevatedButton(TramaContext c) {
  final b = _buttonParts(c);
  final selected = c.flag('isSelected');
  return c.variant == 'icon'
      ? ElevatedButton.icon(
          onPressed: b.onPressed,
          onLongPress: b.onLongPress,
          onHover: b.onHover,
          onFocusChange: b.onFocusChange,
          style: b.style,
          focusNode: b.focusNode,
          autofocus: b.autofocus,
          clipBehavior: b.clipBehavior,
          isSelected: selected,
          iconAlignment: b.iconAlignment,
          icon: b.icon,
          label: b.label,
        )
      : ElevatedButton(
          onPressed: b.onPressed,
          onLongPress: b.onLongPress,
          onHover: b.onHover,
          onFocusChange: b.onFocusChange,
          style: b.style,
          focusNode: b.focusNode,
          autofocus: b.autofocus,
          clipBehavior: b.clipBehavior,
          isSelected: selected,
          child: b.child,
        );
}

/// The builder of `filledButton`, with the variants `icon`, `tonal` and
/// `tonalIcon`.
Widget _filledButton(TramaContext c) {
  final b = _buttonParts(c);
  return switch (c.variant) {
    'icon' => FilledButton.icon(
      onPressed: b.onPressed,
      onLongPress: b.onLongPress,
      onHover: b.onHover,
      onFocusChange: b.onFocusChange,
      style: b.style,
      focusNode: b.focusNode,
      autofocus: b.autofocus,
      clipBehavior: b.clipBehavior,
      iconAlignment: b.iconAlignment,
      icon: b.icon,
      label: b.label,
    ),
    'tonal' => FilledButton.tonal(
      onPressed: b.onPressed,
      onLongPress: b.onLongPress,
      onHover: b.onHover,
      onFocusChange: b.onFocusChange,
      style: b.style,
      focusNode: b.focusNode,
      autofocus: b.autofocus,
      clipBehavior: b.clipBehavior ?? Clip.none,
      child: b.child,
    ),
    'tonalIcon' => FilledButton.tonalIcon(
      onPressed: b.onPressed,
      onLongPress: b.onLongPress,
      onHover: b.onHover,
      onFocusChange: b.onFocusChange,
      style: b.style,
      focusNode: b.focusNode,
      autofocus: b.autofocus,
      clipBehavior: b.clipBehavior,
      iconAlignment: b.iconAlignment,
      icon: b.icon,
      label: b.label,
    ),
    _ => FilledButton(
      onPressed: b.onPressed,
      onLongPress: b.onLongPress,
      onHover: b.onHover,
      onFocusChange: b.onFocusChange,
      style: b.style,
      focusNode: b.focusNode,
      autofocus: b.autofocus,
      clipBehavior: b.clipBehavior ?? Clip.none,
      child: b.child,
    ),
  };
}

/// The builder of `outlinedButton`, with the variant `icon`.
Widget _outlinedButton(TramaContext c) {
  final b = _buttonParts(c);
  return c.variant == 'icon'
      ? OutlinedButton.icon(
          onPressed: b.onPressed,
          onLongPress: b.onLongPress,
          onHover: b.onHover,
          onFocusChange: b.onFocusChange,
          style: b.style,
          focusNode: b.focusNode,
          autofocus: b.autofocus,
          clipBehavior: b.clipBehavior,
          iconAlignment: b.iconAlignment,
          icon: b.icon,
          label: b.label,
        )
      : OutlinedButton(
          onPressed: b.onPressed,
          onLongPress: b.onLongPress,
          onHover: b.onHover,
          onFocusChange: b.onFocusChange,
          style: b.style,
          focusNode: b.focusNode,
          autofocus: b.autofocus,
          clipBehavior: b.clipBehavior ?? Clip.none,
          child: b.child,
        );
}

/// The builder of `textButton`, with the variant `icon`.
Widget _textButton(TramaContext c) {
  final b = _buttonParts(c);
  return c.variant == 'icon'
      ? TextButton.icon(
          onPressed: b.onPressed,
          onLongPress: b.onLongPress,
          onHover: b.onHover,
          onFocusChange: b.onFocusChange,
          style: b.style,
          focusNode: b.focusNode,
          autofocus: b.autofocus,
          clipBehavior: b.clipBehavior,
          iconAlignment: b.iconAlignment,
          icon: b.icon,
          label: b.label,
        )
      : TextButton(
          onPressed: b.onPressed,
          onLongPress: b.onLongPress,
          onHover: b.onHover,
          onFocusChange: b.onFocusChange,
          style: b.style,
          focusNode: b.focusNode,
          autofocus: b.autofocus,
          clipBehavior: b.clipBehavior ?? Clip.none,
          isSemanticButton: c.flag('isSemanticButton') ?? true,
          child: b.child ?? const SizedBox.shrink(),
        );
}

/// The builder of `floatingActionButton`, with the variants `small`,
/// `large` and `extended`. `heroTag` is `null` by default, so several
/// buttons on the screen do not clash in the transitions.
Widget _floatingActionButton(TramaContext c) {
  final values = _values(c);
  final enabled = c.flag('enabled') ?? true;
  final onPressed = enabled ? c.handler('pressed') : null;
  final tooltip = c.string('tooltip');
  final foreground = values.color(c.value('foregroundColor'));
  final background = values.color(c.value('backgroundColor'));
  final focusColor = values.color(c.value('focusColor'));
  final hoverColor = values.color(c.value('hoverColor'));
  final splashColor = values.color(c.value('splashColor'));
  final heroTag = c.has('heroTag') ? c.value('heroTag') : null;
  final elevation = c.number('elevation');
  final focusElevation = c.number('focusElevation');
  final hoverElevation = c.number('hoverElevation');
  final highlightElevation = c.number('highlightElevation');
  final disabledElevation = c.number('disabledElevation');
  final shape = values.shape(c.value('shape'));
  final clip = _enum(c, 'clipBehavior', Clip.values) ?? Clip.none;
  final focusNode = _focusNode(c);
  final autofocus = c.flag('autofocus') ?? false;
  final tapTarget = _enum(
    c,
    'materialTapTargetSize',
    MaterialTapTargetSize.values,
  );
  final feedback = c.flag('enableFeedback');
  switch (c.variant) {
    case 'small' || 'large':
      final create = c.variant == 'small'
          ? FloatingActionButton.small
          : FloatingActionButton.large;
      return create(
        tooltip: tooltip,
        foregroundColor: foreground,
        backgroundColor: background,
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
        clipBehavior: clip,
        focusNode: focusNode,
        autofocus: autofocus,
        materialTapTargetSize: tapTarget,
        enableFeedback: feedback,
        child: c.child,
      );
    case 'extended':
      return FloatingActionButton.extended(
        tooltip: tooltip,
        foregroundColor: foreground,
        backgroundColor: background,
        focusColor: focusColor,
        hoverColor: hoverColor,
        heroTag: heroTag,
        elevation: elevation,
        focusElevation: focusElevation,
        hoverElevation: hoverElevation,
        splashColor: splashColor,
        highlightElevation: highlightElevation,
        disabledElevation: disabledElevation,
        onPressed: onPressed,
        shape: shape,
        isExtended: c.flag('isExtended') ?? true,
        materialTapTargetSize: tapTarget,
        clipBehavior: clip,
        focusNode: focusNode,
        autofocus: autofocus,
        extendedIconLabelSpacing: c.number('extendedIconLabelSpacing'),
        extendedPadding: TramaStyle.insets(c.value('extendedPadding')),
        extendedTextStyle: values.textStyle(c.value('extendedTextStyle')),
        icon: c.slot('icon'),
        label: c.slot('label') ?? const SizedBox.shrink(),
        enableFeedback: feedback,
      );
    default:
      return FloatingActionButton(
        tooltip: tooltip,
        foregroundColor: foreground,
        backgroundColor: background,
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
        mini: c.flag('mini') ?? false,
        shape: shape,
        clipBehavior: clip,
        focusNode: focusNode,
        autofocus: autofocus,
        materialTapTargetSize: tapTarget,
        isExtended: c.flag('isExtended') ?? false,
        enableFeedback: feedback,
        child: c.child,
      );
  }
}

/// The builder of `iconButton`, with the variants `filled`, `filledTonal`
/// and `outlined`.
Widget _iconButton(TramaContext c) {
  final values = _values(c);
  final enabled = c.flag('enabled') ?? true;
  final create = switch (c.variant) {
    'filled' => IconButton.filled,
    'filledTonal' => IconButton.filledTonal,
    'outlined' => IconButton.outlined,
    _ => IconButton.new,
  };
  return create(
    iconSize: c.number('iconSize'),
    visualDensity: _visualDensity(c.value('visualDensity')),
    padding: TramaStyle.insets(c.value('padding')),
    alignment: TramaStyle.alignment(c.value('alignment')),
    splashRadius: c.number('splashRadius'),
    color: values.color(c.value('color')),
    focusColor: values.color(c.value('focusColor')),
    hoverColor: values.color(c.value('hoverColor')),
    highlightColor: values.color(c.value('highlightColor')),
    splashColor: values.color(c.value('splashColor')),
    disabledColor: values.color(c.value('disabledColor')),
    onPressed: enabled ? c.handler('pressed') : null,
    onHover: c.handlerWith('hover'),
    onLongPress: enabled ? c.handler('longPress') : null,
    focusNode: _focusNode(c),
    autofocus: c.flag('autofocus') ?? false,
    tooltip: c.string('tooltip'),
    enableFeedback: c.flag('enableFeedback'),
    constraints: TramaStyle.constraints(c.value('constraints')),
    style: buttonStyleOf(values, c.value('style')),
    isSelected: c.flag('isSelected'),
    selectedIcon: c.slot('selectedIcon'),
    icon: c.slot('icon') ?? const SizedBox.shrink(),
  );
}

/// The builder of `popupMenuButton`: the `popupMenuItem` and
/// `popupMenuDivider` nodes of the list slot `items` are the menu; with
/// `bind`, the menu marks the value of the state and the chosen value goes
/// there; `showButtonMenu` opens it.
Widget _popupMenuButton(TramaContext c) {
  final values = _values(c);
  final binding = c.binding;
  final selected = c.handlerWith('selected');
  final key = c.keep('menu', GlobalKey<PopupMenuButtonState<Object?>>.new);
  c.expose({
    'showButtonMenu': (_) {
      key.currentState?.showButtonMenu();
      return null;
    },
  });
  final widgets = c.slotList('items');
  final configs = c.configs('items');
  final entries = <PopupMenuEntry<Object?>>[
    for (var i = 0; i < widgets.length; i++)
      _MenuEntry(
        divider: i < configs.length && configs[i].type == 'popupMenuDivider',
        height: i < configs.length
            ? configs[i].number('height') ?? kMinInteractiveDimension
            : kMinInteractiveDimension,
        value: i < configs.length ? configs[i].value('value') : null,
        child: widgets[i],
      ),
  ];
  return PopupMenuButton<Object?>(
    key: key,
    itemBuilder: (_) => entries,
    initialValue: binding != null ? binding.value : c.value('initialValue'),
    onOpened: c.handler('opened'),
    onSelected: (value) {
      binding?.set(value);
      selected?.call(value);
    },
    onCanceled: c.handler('canceled'),
    tooltip: c.string('tooltip'),
    elevation: c.number('elevation'),
    shadowColor: values.color(c.value('shadowColor')),
    surfaceTintColor: values.color(c.value('surfaceTintColor')),
    padding: TramaStyle.insets(c.value('padding')) ?? const EdgeInsets.all(8),
    menuPadding: TramaStyle.insets(c.value('menuPadding')),
    borderRadius: switch (TramaStyle.borderRadius(c.value('borderRadius'))) {
      final BorderRadius radius => radius,
      _ => null,
    },
    splashRadius: c.number('splashRadius'),
    icon: c.slot('icon'),
    iconSize: c.number('iconSize'),
    offset: TramaStyle.offset(c.value('offset')) ?? Offset.zero,
    enabled: c.flag('enabled') ?? true,
    shape: values.shape(c.value('shape')),
    color: values.color(c.value('color')),
    iconColor: values.color(c.value('iconColor')),
    enableFeedback: c.flag('enableFeedback'),
    constraints: TramaStyle.constraints(c.value('constraints')),
    position: _enum(c, 'position', PopupMenuPosition.values),
    clipBehavior: _enum(c, 'clipBehavior', Clip.values) ?? Clip.none,
    useRootNavigator: c.flag('useRootNavigator') ?? false,
    popUpAnimationStyle: TramaStyle.animationStyle(
      c.value('popUpAnimationStyle'),
    ),
    style: buttonStyleOf(values, c.value('style')),
    requestFocus: c.flag('requestFocus'),
    child: c.child,
  );
}

/// An item of the menu of `popupMenuButton`: the widget of a node of
/// `items`, with the height and the value Flutter asks of a
/// `PopupMenuEntry`.
final class _MenuEntry extends PopupMenuEntry<Object?> {
  const _MenuEntry({
    required this.divider,
    required this.height,
    required this.value,
    required this.child,
  });

  final bool divider;
  final Object? value;
  final Widget child;

  @override
  final double height;

  @override
  bool represents(Object? value) => !divider && value == this.value;

  @override
  State<_MenuEntry> createState() => _MenuEntryState();
}

class _MenuEntryState extends State<_MenuEntry> {
  @override
  Widget build(BuildContext context) => widget.child;
}

/// The builder of `popupMenuItem`: choosing it closes the menu with its
/// `value`, after `tap`.
Widget _popupMenuItem(TramaContext c) {
  final values = _values(c);
  return PopupMenuItem<Object?>(
    value: c.value('value'),
    onTap: c.handler('tap'),
    enabled: c.flag('enabled') ?? true,
    height: c.number('height') ?? kMinInteractiveDimension,
    padding: TramaStyle.insets(c.value('padding')),
    textStyle: values.textStyle(c.value('textStyle')),
    labelTextStyle: _statesOf(c.value('labelTextStyle'), values.textStyle),
    child: c.child,
  );
}

Widget _popupMenuDivider(TramaContext c) => PopupMenuDivider(
  height: c.number('height') ?? 16,
  thickness: c.number('thickness'),
  indent: c.number('indent'),
  endIndent: c.number('endIndent'),
  radius: switch (TramaStyle.borderRadius(c.value('radius'))) {
    final BorderRadius radius => radius,
    _ => null,
  },
  color: _color(c, 'color'),
);

/// The builder of `segmentedButton`: the `buttonSegment` nodes of the list
/// slot `segments` are read as data; with `bind`, the list of the
/// selected values comes from the state and goes back there.
Widget _segmentedButton(TramaContext c) {
  final values = _values(c);
  final binding = c.binding;
  final changed = c.handlerWith('selectionChanged');
  final enabled = c.flag('enabled') ?? true;
  final raw = binding != null ? binding.value : c.value('selected');
  final segments = [
    for (final segment in c.configs('segments'))
      if (segment.type == 'buttonSegment')
        ButtonSegment<Object?>(
          value: segment.value('value'),
          icon: segment.slot('icon'),
          label: segment.slot('label'),
          tooltip: segment.string('tooltip'),
          enabled: segment.flag('enabled') ?? true,
        ),
  ];
  return SegmentedButton<Object?>(
    segments: segments,
    selected: {if (raw is List) ...raw},
    onSelectionChanged: enabled
        ? (selection) {
            final list = selection.toList();
            binding?.set(list);
            changed?.call(list);
          }
        : null,
    multiSelectionEnabled: c.flag('multiSelectionEnabled') ?? false,
    emptySelectionAllowed: c.flag('emptySelectionAllowed') ?? false,
    expandedInsets: TramaStyle.insets(c.value('expandedInsets')),
    style: buttonStyleOf(values, c.value('style')),
    showSelectedIcon: c.flag('showSelectedIcon') ?? true,
    selectedIcon: c.slot('selectedIcon'),
    direction: _enum(c, 'direction', Axis.values) ?? Axis.horizontal,
  );
}

/// The builder of `buttonSegment` out of a `segmentedButton`, which reads
/// it as data: its label, or its icon.
Widget _buttonSegment(TramaContext c) =>
    c.slot('label') ?? c.slot('icon') ?? const SizedBox.shrink();
