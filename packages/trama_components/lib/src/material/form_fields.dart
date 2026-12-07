part of 'material_components.dart';

/// The `error` slot of a form field: a template with the local
/// `errorText`, built by Flutter when the field has an error.
FormFieldErrorBuilder? _errorBuilder(TramaContext c) {
  final error = c.template('error');
  return error == null
      ? null
      : (context, errorText) => error.build({'errorText': errorText});
}

/// The decoration of a form field: the `error` slot is its error template
/// (`errorBuilder`), not a widget always shown.
InputDecoration _formDecoration(TramaContext c, TramaValues values) =>
    _decorationOf(
      c.map('decoration') ?? const <String, Object?>{},
      values,
      (name) => name == 'error' ? null : c.slot(name),
    );

/// The value a field bound with `bind` had when it appeared, which `reset`
/// brings back; kept while the node is on screen.
(Object?,) _initial(TramaContext c, TramaBinding? binding) =>
    c.keep('initial', () => (binding?.value,));

/// The builder of `textFormField`: Flutter's `TextFormField`, with the
/// methods of its `FormFieldState` (`validate`, `save`, `reset` and
/// `clearError`) and of a `textField`. With `bind`, the field shows what
/// the state holds and `reset` brings back the text it had when it
/// appeared; `validator` is an expression over the local `value`, the
/// text.
Widget _textFormField(TramaContext c) {
  final binding = c.binding;
  final key = c.keep('field', GlobalKey<FormFieldState<String>>.new);
  final (scroll, focusNode) = _textFocus(c, formFieldMethods(key));
  final values = _values(c);
  final t = _TextInput(c, values, _formDecoration(c, values));
  final bound = binding == null ? null : tramaString(binding.value);
  final initialValue = c.string('initialValue');
  final controller = c.keep(
    'controller',
    () => TextEditingController(text: bound ?? initialValue ?? ''),
    dispose: (controller) => controller.dispose(),
  );
  if (bound != null) followBinding(key, bound);
  final changed = c.handlerWith('changed');
  return TextFormField(
    key: key,
    controller: controller,
    focusNode: focusNode,
    forceErrorText: c.string('forceErrorText'),
    decoration: t.decoration,
    keyboardType: t.keyboardType,
    textCapitalization: t.textCapitalization,
    textInputAction: t.textInputAction,
    style: t.style,
    strutStyle: t.strutStyle,
    textDirection: t.textDirection,
    textAlign: t.textAlign,
    textAlignVertical: t.textAlignVertical,
    autofocus: t.autofocus,
    readOnly: t.readOnly,
    showCursor: t.showCursor,
    obscuringCharacter: t.obscuringCharacter,
    obscureText: t.obscureText,
    autocorrect: t.autocorrect ?? true,
    smartDashesType: t.smartDashesType,
    smartQuotesType: t.smartQuotesType,
    enableSuggestions: t.enableSuggestions,
    maxLengthEnforcement: t.maxLengthEnforcement,
    maxLines: t.maxLines,
    minLines: t.minLines,
    expands: t.expands,
    maxLength: t.maxLength,
    onChanged: (text) {
      var shown = text;
      if (binding != null) {
        shown = tramaString(binding.set(text));
        final current = controller.value;
        if (shown != current.text) {
          controller.value = TextEditingValue(
            text: shown,
            selection: _keepFromEnd(current, shown),
          );
        }
      }
      changed?.call(shown);
    },
    onTap: t.onTap,
    onTapAlwaysCalled: t.onTapAlwaysCalled,
    onTapOutside: t.onTapOutside,
    onTapUpOutside: t.onTapUpOutside,
    onEditingComplete: t.onEditingComplete,
    onFieldSubmitted: c.handlerWith('fieldSubmitted'),
    onSaved: c.handlerWith('saved'),
    validator: validatorOf<String>(c, (value) => value ?? ''),
    errorBuilder: _errorBuilder(c),
    inputFormatters: t.inputFormatters,
    enabled: t.enabled,
    ignorePointers: t.ignorePointers,
    cursorWidth: t.cursorWidth,
    cursorHeight: t.cursorHeight,
    cursorRadius: t.cursorRadius,
    cursorColor: t.cursorColor,
    cursorErrorColor: t.cursorErrorColor,
    keyboardAppearance: t.keyboardAppearance,
    scrollPadding: t.scrollPadding,
    enableInteractiveSelection: t.enableInteractiveSelection,
    selectAllOnFocus: t.selectAllOnFocus,
    scrollPhysics: t.scrollPhysics,
    autofillHints: t.autofillHints,
    autovalidateMode: _enum(c, 'autovalidateMode', AutovalidateMode.values),
    scrollController: scroll,
    enableIMEPersonalizedLearning: t.enableIMEPersonalizedLearning,
    enableInlinePrediction: t.enableInlinePrediction,
    cursorOpacityAnimates: t.cursorOpacityAnimates,
    selectionHeightStyle: t.selectionHeightStyle,
    selectionWidthStyle: t.selectionWidthStyle,
    dragStartBehavior: t.dragStartBehavior,
    clipBehavior: t.clipBehavior,
    stylusHandwritingEnabled: t.stylusHandwritingEnabled,
    canRequestFocus: t.canRequestFocus,
    hintLocales: t.hintLocales,
  );
}

/// The builder of `dropdownButtonFormField`: Flutter's
/// `DropdownButtonFormField` with the `dropdownMenuItem` nodes of the list
/// slot `items` and the methods of its `FormFieldState`. With `bind`, the
/// chosen value comes from the state and goes back there, and `reset`
/// brings back the value it had when it appeared.
Widget _dropdownButtonFormField(TramaContext c) {
  final values = _values(c);
  final binding = c.binding;
  final key = c.keep('field', GlobalKey<FormFieldState<Object?>>.new);
  final focusNode = _focusNode(c, formFieldMethods(key));
  final changed = c.handlerWith('changed');
  final items = _dropdownItems(c);
  final selected = c.slotList('selectedItems');
  if (binding != null) followBinding(key, binding.value);
  return DropdownButtonFormField<Object?>(
    key: key,
    items: items,
    selectedItemBuilder: selected.isEmpty ? null : (_) => selected,
    initialValue: binding != null
        ? _initial(c, binding).$1
        : c.value('initialValue'),
    hint: c.slot('hint'),
    disabledHint: c.slot('disabledHint'),
    onChanged: (value) {
      binding?.set(value);
      changed?.call(value);
    },
    onTap: c.handler('tap'),
    elevation: c.integer('elevation') ?? 8,
    style: values.textStyle(c.value('style')),
    icon: c.slot('icon'),
    iconDisabledColor: values.color(c.value('iconDisabledColor')),
    iconEnabledColor: values.color(c.value('iconEnabledColor')),
    iconSize: c.number('iconSize') ?? 24,
    isDense: c.flag('isDense') ?? true,
    isExpanded: c.flag('isExpanded') ?? false,
    itemHeight: c.number('itemHeight'),
    focusColor: values.color(c.value('focusColor')),
    focusNode: focusNode,
    autofocus: c.flag('autofocus') ?? false,
    dropdownColor: values.color(c.value('dropdownColor')),
    decoration: _formDecoration(c, values),
    onSaved: c.handlerWith('saved'),
    validator: validatorOf<Object?>(c),
    errorBuilder: _errorBuilder(c),
    forceErrorText: c.string('forceErrorText'),
    enabled: c.flag('enabled'),
    autovalidateMode: _enum(c, 'autovalidateMode', AutovalidateMode.values),
    menuMaxHeight: c.number('menuMaxHeight'),
    enableFeedback: c.flag('enableFeedback'),
    alignment:
        TramaStyle.alignment(c.value('alignment')) ??
        AlignmentDirectional.centerStart,
    borderRadius: switch (TramaStyle.borderRadius(c.value('borderRadius'))) {
      final BorderRadius radius => radius,
      _ => null,
    },
    padding: TramaStyle.insets(c.value('padding')),
    barrierDismissible: c.flag('barrierDismissible') ?? true,
    isVerticallyExpanded: c.flag('isVerticallyExpanded') ?? false,
  );
}

/// The builder of `dropdownMenuFormField`: Flutter's
/// `DropdownMenuFormField` with the `dropdownMenuEntry` nodes of the list
/// slot `dropdownMenuEntries`, the methods `open` and `close` and those of
/// its `FormFieldState`. With `bind`, the chosen value comes from the
/// state and goes back there, and `reset` brings back the value it had
/// when it appeared.
Widget _dropdownMenuFormField(TramaContext c) {
  final values = _values(c);
  final binding = c.binding;
  final selected = c.handlerWith('selected');
  final key = c.keep('field', GlobalKey<FormFieldState<Object?>>.new);
  final menu = c.keep('menu', MenuController.new);
  final focusNode = _focusNode(c, {
    'open': (_) {
      menu.open();
      return null;
    },
    'close': (_) {
      menu.close();
      return null;
    },
    ...formFieldMethods(key),
  });
  final enableFilter = c.flag('enableFilter') ?? false;
  if (binding != null) followBinding(key, binding.value);
  return DropdownMenuFormField<Object?>(
    key: key,
    enabled: c.flag('enabled') ?? true,
    width: c.number('width'),
    menuHeight: c.number('menuHeight'),
    leadingIcon: c.slot('leadingIcon'),
    trailingIcon: c.slot('trailingIcon'),
    showTrailingIcon: c.flag('showTrailingIcon') ?? true,
    label: c.slot('label'),
    hintText: c.string('hintText'),
    helperText: c.string('helperText'),
    selectedTrailingIcon: c.slot('selectedTrailingIcon'),
    enableFilter: enableFilter,
    enableSearch: c.flag('enableSearch') ?? true,
    keyboardType: _keyboard(c.string('keyboardType')),
    scrollPadding:
        TramaStyle.insets(c.value('scrollPadding')) ?? const EdgeInsets.all(20),
    textStyle: values.textStyle(c.value('textStyle')),
    textAlign: _enum(c, 'textAlign', TextAlign.values) ?? TextAlign.start,
    inputDecorationTheme: _decorationTheme(
      values,
      c.value('inputDecorationTheme'),
    ),
    menuStyle: _menuStyle(values, c.value('menuStyle')),
    initialSelection: binding != null
        ? _initial(c, binding).$1
        : c.value('initialSelection'),
    onSelected: (value) {
      binding?.set(value);
      selected?.call(value);
    },
    focusNode: focusNode,
    requestFocusOnTap: c.flag('requestFocusOnTap'),
    selectOnly: c.flag('selectOnly') ?? false,
    expandedInsets: TramaStyle.insets(c.value('expandedInsets')),
    alignmentOffset: TramaStyle.offset(c.value('alignmentOffset')),
    filterCallback: _filterCallback(c, enableFilter),
    searchCallback: _searchCallback(c),
    dropdownMenuEntries: _menuEntries(c, values),
    inputFormatters: TramaStyle.textInputFormatters(
      c.value('inputFormatters'),
    ),
    closeBehavior:
        _enum(c, 'closeBehavior', DropdownMenuCloseBehavior.values) ??
        DropdownMenuCloseBehavior.all,
    maxLines: c.has('maxLines') ? c.integer('maxLines') ?? 1 : 1,
    textInputAction: _enum(c, 'textInputAction', TextInputAction.values),
    cursorHeight: c.number('cursorHeight'),
    menuController: menu,
    onSaved: c.handlerWith('saved'),
    autovalidateMode:
        _enum(c, 'autovalidateMode', AutovalidateMode.values) ??
        AutovalidateMode.disabled,
    validator: validatorOf<Object?>(c),
    forceErrorText: c.string('forceErrorText'),
    errorBuilder: _errorBuilder(c),
  );
}

/// The builder of `inputDatePickerFormField`: Flutter's
/// `InputDatePickerFormField`, which checks the typed date against
/// `firstDate`, `lastDate` and `selectableDayPredicate` (an expression over
/// the local `day`, ISO 8601 text). With `bind`, the field shows the day the
/// state holds (ISO 8601 text) and the state gets the typed day when the
/// field is submitted or the form is saved.
Widget _inputDatePickerFormField(TramaContext c) {
  final binding = c.binding;
  final first = TramaStyle.dateTime(c.value('firstDate')) ?? DateTime(1900);
  final last = TramaStyle.dateTime(c.value('lastDate')) ?? DateTime(2100);
  final initial = TramaStyle.dateTime(
    binding != null ? binding.value : c.value('initialDate'),
  );
  final selectable = c.expression('selectableDayPredicate');
  final predicate = selectable == null
      ? null
      : (DateTime date) =>
            tramaTruthy(selectable({'day': TramaStyle.isoDate(date)}));
  final day = initial == null
      ? null
      : DateTime(initial.year, initial.month, initial.day);
  final inRange =
      day != null &&
      !day.isBefore(DateTime(first.year, first.month, first.day)) &&
      !day.isAfter(DateTime(last.year, last.month, last.day)) &&
      (predicate == null || predicate(day));
  ValueChanged<DateTime>? write(String event) {
    final handler = c.handlerWith(event);
    if (binding == null && handler == null) return null;
    return (date) {
      final iso = TramaStyle.isoDate(date);
      binding?.set(iso);
      handler?.call(iso);
    };
  }

  return InputDatePickerFormField(
    initialDate: inRange ? day : null,
    firstDate: first,
    lastDate: last.isBefore(first) ? first : last,
    onDateSubmitted: write('dateSubmitted'),
    onDateSaved: write('dateSaved'),
    selectableDayPredicate: predicate,
    errorFormatText: c.string('errorFormatText'),
    errorInvalidText: c.string('errorInvalidText'),
    fieldHintText: c.string('fieldHintText'),
    fieldLabelText: c.string('fieldLabelText'),
    keyboardType: _keyboard(c.string('keyboardType')),
    autofocus: c.flag('autofocus') ?? false,
    acceptEmptyDate: c.flag('acceptEmptyDate') ?? false,
    focusNode: _focusNode(c),
  );
}
