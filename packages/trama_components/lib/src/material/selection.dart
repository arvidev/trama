part of 'material_components.dart';

/// The value of a control bound with `bind`: the state, or the prop
/// `value` without `bind`.
Object? _toggleValue(TramaContext c) {
  final binding = c.binding;
  return binding == null ? c.value('value') : binding.value;
}

/// An `ImageProvider` written as text: a URL (with `://`) or the name of
/// an asset.
ImageProvider? _imageProvider(String? source) => switch (source) {
  null => null,
  final String url when url.contains('://') => NetworkImage(url),
  final String name => AssetImage(name),
};

/// The `onChanged` of a boolean control: writes the `bind` and fires
/// `changed`; `null` with `enabled: false`, which disables it.
ValueChanged<bool?>? _onToggle(
  TramaContext c, {
  required bool enabled,
  bool tristate = false,
}) {
  final binding = c.binding;
  final changed = c.handlerWith('changed');
  if (!enabled) return null;
  return (value) {
    final next = tristate ? value : (value ?? false);
    binding?.set(next);
    changed?.call(next);
  };
}

/// The builder of `calendarDatePicker`: dates are ISO 8601 text; with
/// `bind`, the chosen day comes from the state and goes back there as
/// `2026-12-04`. The `day` and `weekday` slots are templates with the
/// local `details` (`{"day": "2026-12-04", "states": ["selected"]}` and
/// `{"weekday": 1}`); `builderChild` is the default widget of the picker.
/// `selectableDayPredicate` is an expression over the local `day`; an
/// initial day it refuses is not selected.
Widget _calendarDatePicker(TramaContext c) {
  final binding = c.binding;
  final changed = c.handlerWith('dateChanged');
  final monthChanged = c.handlerWith('displayedMonthChanged');
  final first = TramaStyle.dateTime(c.value('firstDate')) ?? DateTime(1900);
  final last = TramaStyle.dateTime(c.value('lastDate')) ?? DateTime(2100);
  final initial = TramaStyle.dateTime(
    binding != null ? binding.value : c.value('initialDate'),
  );
  final day = c.template('day');
  final weekday = c.template('weekday');
  final selectable = c.expression('selectableDayPredicate');
  final predicate = selectable == null
      ? null
      : (DateTime date) =>
            tramaTruthy(selectable({'day': TramaStyle.isoDate(date)}));
  final shown = initial == null
      ? null
      : initial.isBefore(first)
      ? first
      : initial.isAfter(last)
      ? last
      : initial;
  return CalendarDatePicker(
    initialDate: shown != null && (predicate == null || predicate(shown))
        ? shown
        : null,
    firstDate: first,
    lastDate: last,
    currentDate: TramaStyle.dateTime(c.value('currentDate')),
    onDateChanged: (date) {
      final iso = TramaStyle.isoDate(date);
      binding?.set(iso);
      changed?.call(iso);
    },
    onDisplayedMonthChanged: monthChanged == null
        ? null
        : (month) => monthChanged(TramaStyle.isoDate(month)),
    initialCalendarMode:
        _enum(c, 'initialCalendarMode', DatePickerMode.values) ??
        DatePickerMode.day,
    selectableDayPredicate: predicate,
    dayBuilder: day == null
        ? null
        : (context, details) => day.build({
            'details': {
              'day': TramaStyle.isoDate(details.day),
              'states': [for (final state in details.states) state.name],
            },
          }, details.child),
    weekdayBuilder: weekday == null
        ? null
        : (context, details) => weekday.build({
            'details': {'weekday': details.weekday},
          }, details.child),
  );
}

/// The builder of `checkbox`, with the variant `adaptive`
/// (`Checkbox.adaptive`: the Cupertino checkbox on iOS and macOS).
Widget _checkbox(TramaContext c) {
  final values = _values(c);
  final tristate = c.flag('tristate') ?? false;
  final raw = _toggleValue(c);
  final create = c.variant == 'adaptive' ? Checkbox.adaptive : Checkbox.new;
  return create(
    value: tristate && raw == null ? null : tramaTruthy(raw),
    tristate: tristate,
    onChanged: _onToggle(
      c,
      enabled: c.flag('enabled') ?? true,
      tristate: tristate,
    ),
    activeColor: values.color(c.value('activeColor')),
    fillColor: _colorStates(c, 'fillColor'),
    checkColor: values.color(c.value('checkColor')),
    focusColor: values.color(c.value('focusColor')),
    hoverColor: values.color(c.value('hoverColor')),
    overlayColor: _colorStates(c, 'overlayColor'),
    splashRadius: c.number('splashRadius'),
    materialTapTargetSize: _enum(
      c,
      'materialTapTargetSize',
      MaterialTapTargetSize.values,
    ),
    visualDensity: _visualDensity(c.value('visualDensity')),
    focusNode: _focusNode(c),
    autofocus: c.flag('autofocus') ?? false,
    shape: values.shape(c.value('shape')),
    side: values.borderSide(c.value('side')),
    isError: c.flag('isError') ?? false,
    semanticLabel: c.string('semanticLabel'),
    markInsets: TramaStyle.insets(c.value('markInsets')),
  );
}

/// The parts of `ListTile` that the list tiles with a control share.
typedef _TileParts = ({
  Widget? title,
  Widget? subtitle,
  Widget? secondary,
  bool? isThreeLine,
  bool? dense,
  bool selected,
  ListTileControlAffinity? controlAffinity,
  EdgeInsetsGeometry? contentPadding,
  ShapeBorder? shape,
  Color? tileColor,
  Color? selectedTileColor,
  VisualDensity? visualDensity,
  bool? enableFeedback,
  double? horizontalTitleGap,
  double? minVerticalPadding,
  double? minLeadingWidth,
  double? minTileHeight,
  ValueChanged<bool>? onFocusChange,
  bool internalAddSemanticForOnTap,
});

_TileParts _tileParts(TramaContext c, TramaValues values) => (
  title: c.slot('title'),
  subtitle: c.slot('subtitle'),
  secondary: c.slot('secondary'),
  isThreeLine: c.flag('isThreeLine'),
  dense: c.flag('dense'),
  selected: c.flag('selected') ?? false,
  controlAffinity: _enum(
    c,
    'controlAffinity',
    ListTileControlAffinity.values,
  ),
  contentPadding: TramaStyle.insets(c.value('contentPadding')),
  shape: values.shape(c.value('shape')),
  tileColor: values.color(c.value('tileColor')),
  selectedTileColor: values.color(c.value('selectedTileColor')),
  visualDensity: _visualDensity(c.value('visualDensity')),
  enableFeedback: c.flag('enableFeedback'),
  horizontalTitleGap: c.number('horizontalTitleGap'),
  minVerticalPadding: c.number('minVerticalPadding'),
  minLeadingWidth: c.number('minLeadingWidth'),
  minTileHeight: c.number('minTileHeight'),
  onFocusChange: c.handlerWith('focusChange'),
  internalAddSemanticForOnTap: c.flag('internalAddSemanticForOnTap') ?? false,
);

/// The builder of `checkboxListTile`, with the variant `adaptive`
/// (`CheckboxListTile.adaptive`).
Widget _checkboxListTile(TramaContext c) {
  final values = _values(c);
  final t = _tileParts(c, values);
  final tristate = c.flag('tristate') ?? false;
  final enabled = c.flag('enabled');
  final raw = _toggleValue(c);
  final create = c.variant == 'adaptive'
      ? CheckboxListTile.adaptive
      : CheckboxListTile.new;
  return create(
    value: tristate && raw == null ? null : tramaTruthy(raw),
    onChanged: _onToggle(c, enabled: enabled ?? true, tristate: tristate),
    activeColor: values.color(c.value('activeColor')),
    fillColor: _colorStates(c, 'fillColor'),
    checkColor: values.color(c.value('checkColor')),
    hoverColor: values.color(c.value('hoverColor')),
    overlayColor: _colorStates(c, 'overlayColor'),
    splashRadius: c.number('splashRadius'),
    materialTapTargetSize: _enum(
      c,
      'materialTapTargetSize',
      MaterialTapTargetSize.values,
    ),
    visualDensity: t.visualDensity,
    focusNode: _focusNode(c),
    autofocus: c.flag('autofocus') ?? false,
    shape: t.shape,
    side: values.borderSide(c.value('side')),
    isError: c.flag('isError') ?? false,
    enabled: enabled,
    tileColor: t.tileColor,
    title: t.title,
    subtitle: t.subtitle,
    isThreeLine: t.isThreeLine,
    dense: t.dense,
    secondary: t.secondary,
    selected: t.selected,
    controlAffinity: t.controlAffinity,
    contentPadding: t.contentPadding,
    tristate: tristate,
    checkboxShape: values.shape(c.value('checkboxShape')),
    selectedTileColor: t.selectedTileColor,
    onFocusChange: t.onFocusChange,
    enableFeedback: t.enableFeedback,
    horizontalTitleGap: t.horizontalTitleGap,
    minVerticalPadding: t.minVerticalPadding,
    minLeadingWidth: t.minLeadingWidth,
    minTileHeight: t.minTileHeight,
    checkboxSemanticLabel: c.string('checkboxSemanticLabel'),
    checkboxScaleFactor: c.number('checkboxScaleFactor') ?? 1,
    titleAlignment: _enum(c, 'titleAlignment', ListTileTitleAlignment.values),
    internalAddSemanticForOnTap: t.internalAddSemanticForOnTap,
  );
}

/// The builder of `radio`, with the variant `adaptive` (`Radio.adaptive`,
/// with `useCupertinoCheckmarkStyle`): the `radioGroup` above it holds the
/// selected value and receives the new one.
Widget _radio(TramaContext c) {
  final values = _values(c);
  if (c.variant == 'adaptive') {
    return Radio<Object?>.adaptive(
      value: c.value('value'),
      toggleable: c.flag('toggleable') ?? false,
      activeColor: values.color(c.value('activeColor')),
      fillColor: _colorStates(c, 'fillColor'),
      focusColor: values.color(c.value('focusColor')),
      hoverColor: values.color(c.value('hoverColor')),
      overlayColor: _colorStates(c, 'overlayColor'),
      splashRadius: c.number('splashRadius'),
      materialTapTargetSize: _enum(
        c,
        'materialTapTargetSize',
        MaterialTapTargetSize.values,
      ),
      visualDensity: _visualDensity(c.value('visualDensity')),
      focusNode: _focusNode(c),
      autofocus: c.flag('autofocus') ?? false,
      useCupertinoCheckmarkStyle: c.flag('useCupertinoCheckmarkStyle') ?? false,
      enabled: c.flag('enabled'),
      backgroundColor: _colorStates(c, 'backgroundColor'),
      side: values.borderSide(c.value('side')),
      innerRadius: _statesOf(c.value('innerRadius'), _double),
    );
  }
  return Radio<Object?>(
    value: c.value('value'),
    toggleable: c.flag('toggleable') ?? false,
    activeColor: values.color(c.value('activeColor')),
    fillColor: _colorStates(c, 'fillColor'),
    focusColor: values.color(c.value('focusColor')),
    hoverColor: values.color(c.value('hoverColor')),
    overlayColor: _colorStates(c, 'overlayColor'),
    splashRadius: c.number('splashRadius'),
    materialTapTargetSize: _enum(
      c,
      'materialTapTargetSize',
      MaterialTapTargetSize.values,
    ),
    visualDensity: _visualDensity(c.value('visualDensity')),
    focusNode: _focusNode(c),
    autofocus: c.flag('autofocus') ?? false,
    enabled: c.flag('enabled'),
    backgroundColor: _colorStates(c, 'backgroundColor'),
    side: values.borderSide(c.value('side')),
    innerRadius: _statesOf(c.value('innerRadius'), _double),
  );
}

/// The builder of `radioListTile`, with the variant `adaptive`
/// (`RadioListTile.adaptive`, with `useCupertinoCheckmarkStyle`): the
/// `radioGroup` above it holds the selected value and receives the new
/// one.
Widget _radioListTile(TramaContext c) {
  final values = _values(c);
  final t = _tileParts(c, values);
  if (c.variant == 'adaptive') {
    return RadioListTile<Object?>.adaptive(
      value: c.value('value'),
      toggleable: c.flag('toggleable') ?? false,
      activeColor: values.color(c.value('activeColor')),
      fillColor: _colorStates(c, 'fillColor'),
      hoverColor: values.color(c.value('hoverColor')),
      overlayColor: _colorStates(c, 'overlayColor'),
      splashRadius: c.number('splashRadius'),
      materialTapTargetSize: _enum(
        c,
        'materialTapTargetSize',
        MaterialTapTargetSize.values,
      ),
      title: t.title,
      subtitle: t.subtitle,
      isThreeLine: t.isThreeLine,
      dense: t.dense,
      secondary: t.secondary,
      selected: t.selected,
      controlAffinity: t.controlAffinity,
      autofocus: c.flag('autofocus') ?? false,
      contentPadding: t.contentPadding,
      shape: t.shape,
      tileColor: t.tileColor,
      selectedTileColor: t.selectedTileColor,
      visualDensity: t.visualDensity,
      focusNode: _focusNode(c),
      onFocusChange: t.onFocusChange,
      enableFeedback: t.enableFeedback,
      horizontalTitleGap: t.horizontalTitleGap,
      minVerticalPadding: t.minVerticalPadding,
      minLeadingWidth: t.minLeadingWidth,
      minTileHeight: t.minTileHeight,
      radioScaleFactor: c.number('radioScaleFactor') ?? 1,
      titleAlignment: _enum(c, 'titleAlignment', ListTileTitleAlignment.values),
      enabled: c.flag('enabled'),
      internalAddSemanticForOnTap: t.internalAddSemanticForOnTap,
      radioBackgroundColor: _colorStates(c, 'radioBackgroundColor'),
      radioSide: values.borderSide(c.value('radioSide')),
      radioInnerRadius: _statesOf(c.value('radioInnerRadius'), _double),
      useCupertinoCheckmarkStyle: c.flag('useCupertinoCheckmarkStyle') ?? false,
    );
  }
  return RadioListTile<Object?>(
    value: c.value('value'),
    toggleable: c.flag('toggleable') ?? false,
    activeColor: values.color(c.value('activeColor')),
    fillColor: _colorStates(c, 'fillColor'),
    hoverColor: values.color(c.value('hoverColor')),
    overlayColor: _colorStates(c, 'overlayColor'),
    splashRadius: c.number('splashRadius'),
    materialTapTargetSize: _enum(
      c,
      'materialTapTargetSize',
      MaterialTapTargetSize.values,
    ),
    title: t.title,
    subtitle: t.subtitle,
    isThreeLine: t.isThreeLine,
    dense: t.dense,
    secondary: t.secondary,
    selected: t.selected,
    controlAffinity: t.controlAffinity,
    autofocus: c.flag('autofocus') ?? false,
    contentPadding: t.contentPadding,
    shape: t.shape,
    tileColor: t.tileColor,
    selectedTileColor: t.selectedTileColor,
    visualDensity: t.visualDensity,
    focusNode: _focusNode(c),
    onFocusChange: t.onFocusChange,
    enableFeedback: t.enableFeedback,
    horizontalTitleGap: t.horizontalTitleGap,
    minVerticalPadding: t.minVerticalPadding,
    minLeadingWidth: t.minLeadingWidth,
    minTileHeight: t.minTileHeight,
    radioScaleFactor: c.number('radioScaleFactor') ?? 1,
    titleAlignment: _enum(c, 'titleAlignment', ListTileTitleAlignment.values),
    enabled: c.flag('enabled'),
    internalAddSemanticForOnTap: t.internalAddSemanticForOnTap,
    radioBackgroundColor: _colorStates(c, 'radioBackgroundColor'),
    radioSide: values.borderSide(c.value('radioSide')),
    radioInnerRadius: _statesOf(c.value('radioInnerRadius'), _double),
  );
}

double? _double(Object? value) => value is num ? value.toDouble() : null;

/// The builder of `slider`, with the variant `adaptive` (`Slider.adaptive`,
/// without `padding`): with `bind`, the value comes from the state
/// and each change goes back there; `changeStart` and `changeEnd` get the
/// value too. `semanticFormatterCallback` is an expression over the local
/// `value`, the text a screen reader says.
Widget _slider(TramaContext c) {
  final values = _values(c);
  final binding = c.binding;
  final changed = c.handlerWith('changed');
  final enabled = c.flag('enabled') ?? true;
  final min = c.number('min') ?? 0;
  final max = c.number('max') ?? 1;
  final raw = _toggleValue(c);
  final value = raw is num ? raw.toDouble().clamp(min, max) : min;
  final secondary = c.number('secondaryTrackValue');
  final formatter = c.expression('semanticFormatterCallback');
  if (c.variant == 'adaptive') {
    return Slider.adaptive(
      value: value,
      secondaryTrackValue: secondary?.clamp(min, max),
      onChanged: enabled
          ? (next) {
              binding?.set(next);
              changed?.call(next);
            }
          : null,
      semanticFormatterCallback: formatter == null
          ? null
          : (value) => switch (formatter({'value': value})) {
              null => '$value',
              final Object text => tramaString(text),
            },
      onChangeStart: c.handlerWith('changeStart'),
      onChangeEnd: c.handlerWith('changeEnd'),
      min: min,
      max: max,
      divisions: c.integer('divisions'),
      label: c.string('label'),
      activeColor: values.color(c.value('activeColor')),
      inactiveColor: values.color(c.value('inactiveColor')),
      secondaryActiveColor: values.color(c.value('secondaryActiveColor')),
      thumbColor: values.color(c.value('thumbColor')),
      overlayColor: _colorStates(c, 'overlayColor'),
      focusNode: _focusNode(c),
      autofocus: c.flag('autofocus') ?? false,
      allowedInteraction: _enum(
        c,
        'allowedInteraction',
        SliderInteraction.values,
      ),
      showValueIndicator: _enum(
        c,
        'showValueIndicator',
        ShowValueIndicator.values,
      ),
    );
  }
  return Slider(
    value: value,
    secondaryTrackValue: secondary?.clamp(min, max),
    onChanged: enabled
        ? (next) {
            binding?.set(next);
            changed?.call(next);
          }
        : null,
    semanticFormatterCallback: formatter == null
        ? null
        : (value) => switch (formatter({'value': value})) {
            null => '$value',
            final Object text => tramaString(text),
          },
    onChangeStart: c.handlerWith('changeStart'),
    onChangeEnd: c.handlerWith('changeEnd'),
    min: min,
    max: max,
    divisions: c.integer('divisions'),
    label: c.string('label'),
    activeColor: values.color(c.value('activeColor')),
    inactiveColor: values.color(c.value('inactiveColor')),
    secondaryActiveColor: values.color(c.value('secondaryActiveColor')),
    thumbColor: values.color(c.value('thumbColor')),
    overlayColor: _colorStates(c, 'overlayColor'),
    focusNode: _focusNode(c),
    autofocus: c.flag('autofocus') ?? false,
    allowedInteraction: _enum(
      c,
      'allowedInteraction',
      SliderInteraction.values,
    ),
    padding: TramaStyle.insets(c.value('padding')),
    showValueIndicator: _enum(
      c,
      'showValueIndicator',
      ShowValueIndicator.values,
    ),
  );
}

/// The parts the switches share.
typedef _SwitchParts = ({
  bool value,
  ValueChanged<bool>? onChanged,
  Color? activeThumbColor,
  Color? activeTrackColor,
  Color? inactiveThumbColor,
  Color? inactiveTrackColor,
  ImageProvider? activeThumbImage,
  ImageErrorListener? onActiveThumbImageError,
  ImageProvider? inactiveThumbImage,
  ImageErrorListener? onInactiveThumbImageError,
  WidgetStateProperty<Color?>? thumbColor,
  WidgetStateProperty<Color?>? trackColor,
  WidgetStateProperty<Color?>? trackOutlineColor,
  WidgetStateProperty<Icon?>? thumbIcon,
  MaterialTapTargetSize? materialTapTargetSize,
  DragStartBehavior dragStartBehavior,
  WidgetStateProperty<Color?>? overlayColor,
  double? splashRadius,
  FocusNode focusNode,
  ValueChanged<bool>? onFocusChange,
  bool autofocus,
  Color? hoverColor,
});

_SwitchParts _switchParts(TramaContext c, TramaValues values) {
  final toggle = _onToggle(c, enabled: c.flag('enabled') ?? true);
  ImageErrorListener? imageError(String event) {
    final handler = c.handlerWith(event);
    return handler == null ? null : (error, _) => handler('$error');
  }

  return (
    value: tramaTruthy(_toggleValue(c)),
    onChanged: toggle,
    activeThumbColor: values.color(c.value('activeThumbColor')),
    activeTrackColor: values.color(c.value('activeTrackColor')),
    inactiveThumbColor: values.color(c.value('inactiveThumbColor')),
    inactiveTrackColor: values.color(c.value('inactiveTrackColor')),
    activeThumbImage: _imageProvider(c.string('activeThumbImage')),
    onActiveThumbImageError: imageError('activeThumbImageError'),
    inactiveThumbImage: _imageProvider(c.string('inactiveThumbImage')),
    onInactiveThumbImageError: imageError('inactiveThumbImageError'),
    thumbColor: _colorStates(c, 'thumbColor'),
    trackColor: _colorStates(c, 'trackColor'),
    trackOutlineColor: _colorStates(c, 'trackOutlineColor'),
    thumbIcon: _statesOf(
      c.value('thumbIcon'),
      (name) => switch (name is String ? c.iconNamed(name) : null) {
        final IconData icon => Icon(icon),
        null => null,
      },
    ),
    materialTapTargetSize: _enum(
      c,
      'materialTapTargetSize',
      MaterialTapTargetSize.values,
    ),
    dragStartBehavior:
        _enum(c, 'dragStartBehavior', DragStartBehavior.values) ??
        DragStartBehavior.start,
    overlayColor: _colorStates(c, 'overlayColor'),
    splashRadius: c.number('splashRadius'),
    focusNode: _focusNode(c),
    onFocusChange: c.handlerWith('focusChange'),
    autofocus: c.flag('autofocus') ?? false,
    hoverColor: values.color(c.value('hoverColor')),
  );
}

/// The builder of `switch`, with the variant `adaptive` (`Switch.adaptive`,
/// with `applyCupertinoTheme`).
Widget _switch(TramaContext c) {
  final values = _values(c);
  final s = _switchParts(c, values);
  if (c.variant == 'adaptive') {
    return Switch.adaptive(
      value: s.value,
      onChanged: s.onChanged,
      activeThumbColor: s.activeThumbColor,
      activeTrackColor: s.activeTrackColor,
      inactiveThumbColor: s.inactiveThumbColor,
      inactiveTrackColor: s.inactiveTrackColor,
      activeThumbImage: s.activeThumbImage,
      onActiveThumbImageError: s.onActiveThumbImageError,
      inactiveThumbImage: s.inactiveThumbImage,
      onInactiveThumbImageError: s.onInactiveThumbImageError,
      thumbColor: s.thumbColor,
      trackColor: s.trackColor,
      trackOutlineColor: s.trackOutlineColor,
      trackOutlineWidth: _statesOf(c.value('trackOutlineWidth'), _double),
      thumbIcon: s.thumbIcon,
      materialTapTargetSize: s.materialTapTargetSize,
      dragStartBehavior: s.dragStartBehavior,
      focusColor: values.color(c.value('focusColor')),
      hoverColor: s.hoverColor,
      overlayColor: s.overlayColor,
      splashRadius: s.splashRadius,
      focusNode: s.focusNode,
      onFocusChange: s.onFocusChange,
      autofocus: s.autofocus,
      padding: TramaStyle.insets(c.value('padding')),
      applyCupertinoTheme: c.flag('applyCupertinoTheme'),
    );
  }
  return Switch(
    value: s.value,
    onChanged: s.onChanged,
    activeThumbColor: s.activeThumbColor,
    activeTrackColor: s.activeTrackColor,
    inactiveThumbColor: s.inactiveThumbColor,
    inactiveTrackColor: s.inactiveTrackColor,
    activeThumbImage: s.activeThumbImage,
    onActiveThumbImageError: s.onActiveThumbImageError,
    inactiveThumbImage: s.inactiveThumbImage,
    onInactiveThumbImageError: s.onInactiveThumbImageError,
    thumbColor: s.thumbColor,
    trackColor: s.trackColor,
    trackOutlineColor: s.trackOutlineColor,
    trackOutlineWidth: _statesOf(c.value('trackOutlineWidth'), _double),
    thumbIcon: s.thumbIcon,
    materialTapTargetSize: s.materialTapTargetSize,
    dragStartBehavior: s.dragStartBehavior,
    focusColor: values.color(c.value('focusColor')),
    hoverColor: s.hoverColor,
    overlayColor: s.overlayColor,
    splashRadius: s.splashRadius,
    focusNode: s.focusNode,
    onFocusChange: s.onFocusChange,
    autofocus: s.autofocus,
    padding: TramaStyle.insets(c.value('padding')),
  );
}

/// The builder of `switchListTile`, with the variant `adaptive`
/// (`SwitchListTile.adaptive`, with `applyCupertinoTheme`).
Widget _switchListTile(TramaContext c) {
  final values = _values(c);
  final s = _switchParts(c, values);
  final t = _tileParts(c, values);
  if (c.variant == 'adaptive') {
    return SwitchListTile.adaptive(
      value: s.value,
      onChanged: s.onChanged,
      activeThumbColor: s.activeThumbColor,
      activeTrackColor: s.activeTrackColor,
      inactiveThumbColor: s.inactiveThumbColor,
      inactiveTrackColor: s.inactiveTrackColor,
      activeThumbImage: s.activeThumbImage,
      onActiveThumbImageError: s.onActiveThumbImageError,
      inactiveThumbImage: s.inactiveThumbImage,
      onInactiveThumbImageError: s.onInactiveThumbImageError,
      thumbColor: s.thumbColor,
      trackColor: s.trackColor,
      trackOutlineColor: s.trackOutlineColor,
      thumbIcon: s.thumbIcon,
      materialTapTargetSize: s.materialTapTargetSize,
      dragStartBehavior: s.dragStartBehavior,
      overlayColor: s.overlayColor,
      splashRadius: s.splashRadius,
      focusNode: s.focusNode,
      onFocusChange: s.onFocusChange,
      autofocus: s.autofocus,
      tileColor: t.tileColor,
      title: t.title,
      subtitle: t.subtitle,
      isThreeLine: t.isThreeLine,
      dense: t.dense,
      contentPadding: t.contentPadding,
      secondary: t.secondary,
      selected: t.selected,
      controlAffinity: t.controlAffinity,
      shape: t.shape,
      selectedTileColor: t.selectedTileColor,
      visualDensity: t.visualDensity,
      enableFeedback: t.enableFeedback,
      horizontalTitleGap: t.horizontalTitleGap,
      minVerticalPadding: t.minVerticalPadding,
      minLeadingWidth: t.minLeadingWidth,
      minTileHeight: t.minTileHeight,
      hoverColor: s.hoverColor,
      internalAddSemanticForOnTap: t.internalAddSemanticForOnTap,
      applyCupertinoTheme: c.flag('applyCupertinoTheme'),
    );
  }
  return SwitchListTile(
    value: s.value,
    onChanged: s.onChanged,
    activeThumbColor: s.activeThumbColor,
    activeTrackColor: s.activeTrackColor,
    inactiveThumbColor: s.inactiveThumbColor,
    inactiveTrackColor: s.inactiveTrackColor,
    activeThumbImage: s.activeThumbImage,
    onActiveThumbImageError: s.onActiveThumbImageError,
    inactiveThumbImage: s.inactiveThumbImage,
    onInactiveThumbImageError: s.onInactiveThumbImageError,
    thumbColor: s.thumbColor,
    trackColor: s.trackColor,
    trackOutlineColor: s.trackOutlineColor,
    thumbIcon: s.thumbIcon,
    materialTapTargetSize: s.materialTapTargetSize,
    dragStartBehavior: s.dragStartBehavior,
    overlayColor: s.overlayColor,
    splashRadius: s.splashRadius,
    focusNode: s.focusNode,
    onFocusChange: s.onFocusChange,
    autofocus: s.autofocus,
    tileColor: t.tileColor,
    title: t.title,
    subtitle: t.subtitle,
    isThreeLine: t.isThreeLine,
    dense: t.dense,
    contentPadding: t.contentPadding,
    secondary: t.secondary,
    selected: t.selected,
    controlAffinity: t.controlAffinity,
    shape: t.shape,
    selectedTileColor: t.selectedTileColor,
    visualDensity: t.visualDensity,
    enableFeedback: t.enableFeedback,
    horizontalTitleGap: t.horizontalTitleGap,
    minVerticalPadding: t.minVerticalPadding,
    minLeadingWidth: t.minLeadingWidth,
    minTileHeight: t.minTileHeight,
    hoverColor: s.hoverColor,
    internalAddSemanticForOnTap: t.internalAddSemanticForOnTap,
  );
}
