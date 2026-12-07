part of 'material_components.dart';

/// The `ChipAnimationStyle` written as a map of `enableAnimation`,
/// `selectAnimation`, `avatarDrawerAnimation` and `deleteDrawerAnimation`,
/// each an `AnimationStyle`.
ChipAnimationStyle? _chipAnimationStyle(Object? value) => value is Map
    ? ChipAnimationStyle(
        enableAnimation: TramaStyle.animationStyle(value['enableAnimation']),
        selectAnimation: TramaStyle.animationStyle(value['selectAnimation']),
        avatarDrawerAnimation: TramaStyle.animationStyle(
          value['avatarDrawerAnimation'],
        ),
        deleteDrawerAnimation: TramaStyle.animationStyle(
          value['deleteDrawerAnimation'],
        ),
      )
    : null;

/// What the chips share.
typedef _ChipParts = ({
  Widget? avatar,
  Widget label,
  TextStyle? labelStyle,
  EdgeInsetsGeometry? labelPadding,
  OutlinedBorder? shape,
  BorderSide? side,
  Clip clipBehavior,
  FocusNode focusNode,
  bool autofocus,
  WidgetStateProperty<Color?>? color,
  Color? backgroundColor,
  EdgeInsetsGeometry? padding,
  VisualDensity? visualDensity,
  MaterialTapTargetSize? materialTapTargetSize,
  double? elevation,
  Color? shadowColor,
  Color? surfaceTintColor,
  IconThemeData? iconTheme,
  BoxConstraints? avatarBoxConstraints,
  ChipAnimationStyle? chipAnimationStyle,
});

_ChipParts _chipParts(TramaContext c, TramaValues values) => (
  avatar: c.slot('avatar'),
  label: c.slot('label') ?? const SizedBox.shrink(),
  labelStyle: values.textStyle(c.value('labelStyle')),
  labelPadding: TramaStyle.insets(c.value('labelPadding')),
  shape: values.shape(c.value('shape')),
  side: values.borderSide(c.value('side')),
  clipBehavior: _enum(c, 'clipBehavior', Clip.values) ?? Clip.none,
  focusNode: _focusNode(c),
  autofocus: c.flag('autofocus') ?? false,
  color: _colorStates(c, 'color'),
  backgroundColor: values.color(c.value('backgroundColor')),
  padding: TramaStyle.insets(c.value('padding')),
  visualDensity: _visualDensity(c.value('visualDensity')),
  materialTapTargetSize: _enum(
    c,
    'materialTapTargetSize',
    MaterialTapTargetSize.values,
  ),
  elevation: c.number('elevation'),
  shadowColor: values.color(c.value('shadowColor')),
  surfaceTintColor: values.color(c.value('surfaceTintColor')),
  iconTheme: values.iconTheme(c.value('iconTheme')),
  avatarBoxConstraints: TramaStyle.constraints(c.value('avatarBoxConstraints')),
  chipAnimationStyle: _chipAnimationStyle(c.value('chipAnimationStyle')),
);

/// Whether the chip is selected: the `bind`, or the prop `selected`.
bool _chipSelected(TramaContext c) {
  final binding = c.binding;
  return tramaTruthy(binding != null ? binding.value : c.value('selected'));
}

/// The `onSelected` of a selectable chip: writes the `bind` and fires
/// `selected`; `null` when nothing would happen or with `enabled: false`.
ValueChanged<bool>? _chipOnSelected(TramaContext c, {required bool enabled}) {
  final binding = c.binding;
  final selected = c.handlerWith('selected');
  if (!enabled || (binding == null && selected == null)) return null;
  return (value) {
    binding?.set(value);
    selected?.call(value);
  };
}

/// The builder of `actionChip`, with the variant `elevated`.
Widget _actionChip(TramaContext c) {
  final values = _values(c);
  final p = _chipParts(c, values);
  final enabled = c.flag('enabled') ?? true;
  final create = c.variant == 'elevated' ? ActionChip.elevated : ActionChip.new;
  return create(
    avatar: p.avatar,
    label: p.label,
    labelStyle: p.labelStyle,
    labelPadding: p.labelPadding,
    onPressed: enabled ? c.handler('pressed') : null,
    pressElevation: c.number('pressElevation'),
    tooltip: c.string('tooltip'),
    side: p.side,
    shape: p.shape,
    clipBehavior: p.clipBehavior,
    focusNode: p.focusNode,
    autofocus: p.autofocus,
    color: p.color,
    backgroundColor: p.backgroundColor,
    disabledColor: values.color(c.value('disabledColor')),
    padding: p.padding,
    visualDensity: p.visualDensity,
    materialTapTargetSize: p.materialTapTargetSize,
    elevation: p.elevation,
    shadowColor: p.shadowColor,
    surfaceTintColor: p.surfaceTintColor,
    iconTheme: p.iconTheme,
    avatarBoxConstraints: p.avatarBoxConstraints,
    chipAnimationStyle: p.chipAnimationStyle,
  );
}

/// The builder of `chip`: with steps in `deleted`, it shows the delete
/// button.
Widget _chip(TramaContext c) {
  final values = _values(c);
  final p = _chipParts(c, values);
  return Chip(
    avatar: p.avatar,
    label: p.label,
    labelStyle: p.labelStyle,
    labelPadding: p.labelPadding,
    deleteIcon: c.slot('deleteIcon'),
    onDeleted: c.handler('deleted'),
    deleteIconColor: values.color(c.value('deleteIconColor')),
    deleteButtonTooltipMessage: c.string('deleteButtonTooltipMessage'),
    side: p.side,
    shape: p.shape,
    clipBehavior: p.clipBehavior,
    focusNode: p.focusNode,
    autofocus: p.autofocus,
    color: p.color,
    backgroundColor: p.backgroundColor,
    padding: p.padding,
    visualDensity: p.visualDensity,
    materialTapTargetSize: p.materialTapTargetSize,
    elevation: p.elevation,
    shadowColor: p.shadowColor,
    surfaceTintColor: p.surfaceTintColor,
    iconTheme: p.iconTheme,
    avatarBoxConstraints: p.avatarBoxConstraints,
    deleteIconBoxConstraints: TramaStyle.constraints(
      c.value('deleteIconBoxConstraints'),
    ),
    chipAnimationStyle: p.chipAnimationStyle,
  );
}

/// The builder of `choiceChip`, with the variant `elevated`.
Widget _choiceChip(TramaContext c) {
  final values = _values(c);
  final p = _chipParts(c, values);
  final enabled = c.flag('enabled') ?? true;
  final create = c.variant == 'elevated' ? ChoiceChip.elevated : ChoiceChip.new;
  return create(
    avatar: p.avatar,
    label: p.label,
    labelStyle: p.labelStyle,
    labelPadding: p.labelPadding,
    onSelected: _chipOnSelected(c, enabled: enabled),
    pressElevation: c.number('pressElevation'),
    selected: _chipSelected(c),
    selectedColor: values.color(c.value('selectedColor')),
    disabledColor: values.color(c.value('disabledColor')),
    tooltip: c.string('tooltip'),
    side: p.side,
    shape: p.shape,
    clipBehavior: p.clipBehavior,
    focusNode: p.focusNode,
    autofocus: p.autofocus,
    color: p.color,
    backgroundColor: p.backgroundColor,
    padding: p.padding,
    visualDensity: p.visualDensity,
    materialTapTargetSize: p.materialTapTargetSize,
    elevation: p.elevation,
    shadowColor: p.shadowColor,
    surfaceTintColor: p.surfaceTintColor,
    iconTheme: p.iconTheme,
    selectedShadowColor: values.color(c.value('selectedShadowColor')),
    showCheckmark: c.flag('showCheckmark'),
    checkmarkColor: values.color(c.value('checkmarkColor')),
    avatarBorder: values.shape(c.value('avatarBorder')) ?? const CircleBorder(),
    avatarBoxConstraints: p.avatarBoxConstraints,
    chipAnimationStyle: p.chipAnimationStyle,
  );
}

/// The builder of `filterChip`, with the variant `elevated`.
Widget _filterChip(TramaContext c) {
  final values = _values(c);
  final p = _chipParts(c, values);
  final enabled = c.flag('enabled') ?? true;
  final create = c.variant == 'elevated' ? FilterChip.elevated : FilterChip.new;
  return create(
    avatar: p.avatar,
    label: p.label,
    labelStyle: p.labelStyle,
    labelPadding: p.labelPadding,
    selected: _chipSelected(c),
    onSelected: _chipOnSelected(c, enabled: enabled),
    deleteIcon: c.slot('deleteIcon'),
    onDeleted: c.handler('deleted'),
    deleteIconColor: values.color(c.value('deleteIconColor')),
    deleteButtonTooltipMessage: c.string('deleteButtonTooltipMessage'),
    pressElevation: c.number('pressElevation'),
    disabledColor: values.color(c.value('disabledColor')),
    selectedColor: values.color(c.value('selectedColor')),
    tooltip: c.string('tooltip'),
    side: p.side,
    shape: p.shape,
    clipBehavior: p.clipBehavior,
    focusNode: p.focusNode,
    autofocus: p.autofocus,
    color: p.color,
    backgroundColor: p.backgroundColor,
    padding: p.padding,
    visualDensity: p.visualDensity,
    materialTapTargetSize: p.materialTapTargetSize,
    elevation: p.elevation,
    shadowColor: p.shadowColor,
    surfaceTintColor: p.surfaceTintColor,
    iconTheme: p.iconTheme,
    selectedShadowColor: values.color(c.value('selectedShadowColor')),
    showCheckmark: c.flag('showCheckmark'),
    checkmarkColor: values.color(c.value('checkmarkColor')),
    avatarBorder: values.shape(c.value('avatarBorder')) ?? const CircleBorder(),
    avatarBoxConstraints: p.avatarBoxConstraints,
    deleteIconBoxConstraints: TramaStyle.constraints(
      c.value('deleteIconBoxConstraints'),
    ),
    chipAnimationStyle: p.chipAnimationStyle,
  );
}

/// The builder of `inputChip`: selectable with `bind` or steps in
/// `selected`, pressable with `pressed` and deletable with `deleted`.
Widget _inputChip(TramaContext c) {
  final values = _values(c);
  final p = _chipParts(c, values);
  final enabled = c.flag('isEnabled') ?? true;
  return InputChip(
    avatar: p.avatar,
    label: p.label,
    labelStyle: p.labelStyle,
    labelPadding: p.labelPadding,
    selected: _chipSelected(c),
    isEnabled: enabled,
    onSelected: _chipOnSelected(c, enabled: true),
    deleteIcon: c.slot('deleteIcon'),
    onDeleted: c.handler('deleted'),
    deleteIconColor: values.color(c.value('deleteIconColor')),
    deleteButtonTooltipMessage: c.string('deleteButtonTooltipMessage'),
    onPressed: c.handler('pressed'),
    pressElevation: c.number('pressElevation'),
    disabledColor: values.color(c.value('disabledColor')),
    selectedColor: values.color(c.value('selectedColor')),
    tooltip: c.string('tooltip'),
    side: p.side,
    shape: p.shape,
    clipBehavior: p.clipBehavior,
    focusNode: p.focusNode,
    autofocus: p.autofocus,
    color: p.color,
    backgroundColor: p.backgroundColor,
    padding: p.padding,
    visualDensity: p.visualDensity,
    materialTapTargetSize: p.materialTapTargetSize,
    elevation: p.elevation,
    shadowColor: p.shadowColor,
    surfaceTintColor: p.surfaceTintColor,
    iconTheme: p.iconTheme,
    selectedShadowColor: values.color(c.value('selectedShadowColor')),
    showCheckmark: c.flag('showCheckmark'),
    checkmarkColor: values.color(c.value('checkmarkColor')),
    avatarBorder: values.shape(c.value('avatarBorder')) ?? const CircleBorder(),
    avatarBoxConstraints: p.avatarBoxConstraints,
    deleteIconBoxConstraints: TramaStyle.constraints(
      c.value('deleteIconBoxConstraints'),
    ),
    chipAnimationStyle: p.chipAnimationStyle,
  );
}
