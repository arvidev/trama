part of 'material_components.dart';

TextInputType? _keyboard(String? name) => switch (name) {
  'text' => TextInputType.text,
  'multiline' => TextInputType.multiline,
  'number' => TextInputType.number,
  'phone' => TextInputType.phone,
  'datetime' => TextInputType.datetime,
  'emailAddress' => TextInputType.emailAddress,
  'url' => TextInputType.url,
  'visiblePassword' => TextInputType.visiblePassword,
  'name' => TextInputType.name,
  'streetAddress' => TextInputType.streetAddress,
  'none' => TextInputType.none,
  'webSearch' => TextInputType.webSearch,
  'twitter' => TextInputType.twitter,
  _ => null,
};

/// The `Locale` of a BCP 47 tag, such as `pt-BR` or `zh-Hant-TW`.
Locale? _locale(Object? tag) {
  if (tag is! String || tag.isEmpty) return null;
  final parts = tag.split(RegExp('[-_]'));
  String? script;
  String? country;
  for (final part in parts.skip(1)) {
    if (part.length == 4 && script == null && country == null) {
      script = part;
    } else if (country == null) {
      country = part;
    }
  }
  return Locale.fromSubtags(
    languageCode: parts.first,
    scriptCode: script,
    countryCode: country,
  );
}

/// The `TextAlignVertical` named by [value].
TextAlignVertical? _textAlignVertical(Object? value) => switch (value) {
  'top' => TextAlignVertical.top,
  'center' => TextAlignVertical.center,
  'bottom' => TextAlignVertical.bottom,
  _ => null,
};

/// The `InputDecorationThemeData` written as the map of an
/// `InputDecoration` (the fields that are not widgets).
InputDecorationThemeData? _decorationTheme(TramaValues values, Object? json) {
  if (json is! Map) return null;
  final d = _decorationOf(
    {for (final entry in json.entries) '${entry.key}': entry.value},
    values,
    (_) => null,
  );
  return InputDecorationThemeData(
    labelStyle: d.labelStyle,
    floatingLabelStyle: d.floatingLabelStyle,
    helperStyle: d.helperStyle,
    helperMaxLines: d.helperMaxLines,
    hintStyle: d.hintStyle,
    hintMaxLines: d.hintMaxLines,
    errorStyle: d.errorStyle,
    errorMaxLines: d.errorMaxLines,
    floatingLabelBehavior:
        d.floatingLabelBehavior ?? FloatingLabelBehavior.auto,
    isDense: d.isDense ?? false,
    contentPadding: d.contentPadding,
    isCollapsed: d.isCollapsed ?? false,
    iconColor: d.iconColor,
    prefixStyle: d.prefixStyle,
    prefixIconColor: d.prefixIconColor,
    suffixStyle: d.suffixStyle,
    suffixIconColor: d.suffixIconColor,
    counterStyle: d.counterStyle,
    filled: d.filled ?? false,
    fillColor: d.fillColor,
    focusColor: d.focusColor,
    hoverColor: d.hoverColor,
    errorBorder: d.errorBorder,
    focusedBorder: d.focusedBorder,
    focusedErrorBorder: d.focusedErrorBorder,
    disabledBorder: d.disabledBorder,
    enabledBorder: d.enabledBorder,
    border: d.border,
    alignLabelWithHint: d.alignLabelWithHint ?? false,
    constraints: d.constraints,
  );
}

/// The `MenuStyle` written as a map of its fields, each a value or a map
/// by state.
MenuStyle? _menuStyle(TramaValues values, Object? json) {
  if (json is! Map) return null;
  WidgetStateProperty<T?>? states<T>(String name, T? Function(Object?) read) =>
      _statesOf(json[name], read);
  return MenuStyle(
    backgroundColor: states('backgroundColor', values.color),
    shadowColor: states('shadowColor', values.color),
    surfaceTintColor: states('surfaceTintColor', values.color),
    elevation: states('elevation', _double),
    padding: states('padding', TramaStyle.insets),
    minimumSize: states('minimumSize', TramaStyle.size),
    fixedSize: states('fixedSize', TramaStyle.size),
    maximumSize: states('maximumSize', TramaStyle.size),
    side: states('side', values.borderSide),
    shape: states('shape', values.shape),
    visualDensity: _visualDensity(json['visualDensity']),
    alignment: TramaStyle.alignment(json['alignment']),
  );
}

/// The `dropdownMenuItem` nodes of the list slot `items` of [c].
List<DropdownMenuItem<Object?>> _dropdownItems(TramaContext c) {
  final widgets = c.slotList('items');
  final configs = c.configs('items');
  return [
    for (var i = 0; i < widgets.length && i < configs.length; i++)
      DropdownMenuItem<Object?>(
        value: configs[i].value('value'),
        onTap: configs[i].handler('tap'),
        enabled: configs[i].flag('enabled') ?? true,
        alignment:
            TramaStyle.alignment(configs[i].value('alignment')) ??
            AlignmentDirectional.centerStart,
        child: widgets[i],
      ),
  ];
}

/// The builder of `dropdownButton`: the `dropdownMenuItem` nodes of the
/// list slot `items` are the options; with `bind`, the chosen value comes
/// from the state and goes back there. A value that no item has shows the
/// `hint`.
Widget _dropdownButton(TramaContext c) {
  final values = _values(c);
  final binding = c.binding;
  final changed = c.handlerWith('changed');
  final enabled = c.flag('enabled') ?? true;
  final items = _dropdownItems(c);
  final raw = binding != null ? binding.value : c.value('value');
  final matches = items.where((item) => item.value == raw).length == 1;
  final selected = c.slotList('selectedItems');
  return DropdownButton<Object?>(
    items: items,
    selectedItemBuilder: selected.isEmpty ? null : (_) => selected,
    value: matches ? raw : null,
    hint: c.slot('hint'),
    disabledHint: c.slot('disabledHint'),
    onChanged: enabled
        ? (value) {
            binding?.set(value);
            changed?.call(value);
          }
        : null,
    onTap: c.handler('tap'),
    elevation: c.integer('elevation') ?? 8,
    style: values.textStyle(c.value('style')),
    underline: c.slot('underline'),
    icon: c.slot('icon'),
    iconDisabledColor: values.color(c.value('iconDisabledColor')),
    iconEnabledColor: values.color(c.value('iconEnabledColor')),
    iconSize: c.number('iconSize') ?? 24,
    isDense: c.flag('isDense') ?? false,
    isExpanded: c.flag('isExpanded') ?? false,
    itemHeight: c.has('itemHeight')
        ? c.number('itemHeight')
        : kMinInteractiveDimension,
    menuWidth: c.number('menuWidth'),
    focusColor: values.color(c.value('focusColor')),
    focusNode: _focusNode(c),
    autofocus: c.flag('autofocus') ?? false,
    dropdownColor: values.color(c.value('dropdownColor')),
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
  );
}

/// The builder of `dropdownMenuItem`: its child; the `dropdownButton`
/// reads its `value`, `enabled`, `alignment` and `tap`.
Widget _dropdownMenuItem(TramaContext c) => c.child ?? const SizedBox.shrink();

/// The builder of `dropdownMenu`: the `dropdownMenuEntry` nodes of the
/// list slot `dropdownMenuEntries` are read as data; with `bind`, the
/// chosen value comes from the state and goes back there. `open` and
/// `close` open and close the menu. `filterCallback` and `searchCallback`
/// are expressions over the locals `entries` (the options as maps of
/// `value`, `label` and `enabled`) and `filter` or `query` (the text):
/// the first gives the options to show (or their values), the second the
/// index of the option to highlight.
Widget _dropdownMenu(TramaContext c) {
  final values = _values(c);
  final binding = c.binding;
  final selected = c.handlerWith('selected');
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
  });
  final entries = _menuEntries(c, values);
  final enableFilter = c.flag('enableFilter') ?? false;
  return DropdownMenu<Object?>(
    enabled: c.flag('enabled') ?? true,
    width: c.number('width'),
    menuHeight: c.number('menuHeight'),
    leadingIcon: c.slot('leadingIcon'),
    trailingIcon: c.slot('trailingIcon'),
    showTrailingIcon: c.flag('showTrailingIcon') ?? true,
    label: c.slot('label'),
    hintText: c.string('hintText'),
    helperText: c.string('helperText'),
    errorText: c.string('errorText'),
    selectedTrailingIcon: c.slot('selectedTrailingIcon'),
    enableFilter: enableFilter,
    enableSearch: c.flag('enableSearch') ?? true,
    keyboardType: _keyboard(c.string('keyboardType')),
    textStyle: values.textStyle(c.value('textStyle')),
    textAlign: _enum(c, 'textAlign', TextAlign.values) ?? TextAlign.start,
    inputDecorationTheme: _decorationTheme(
      values,
      c.value('inputDecorationTheme'),
    ),
    menuStyle: _menuStyle(values, c.value('menuStyle')),
    initialSelection: binding != null
        ? binding.value
        : c.value('initialSelection'),
    onSelected: (value) {
      binding?.set(value);
      selected?.call(value);
    },
    focusNode: focusNode,
    requestFocusOnTap: c.flag('requestFocusOnTap'),
    selectOnly: c.flag('selectOnly') ?? false,
    expandedInsets: TramaStyle.insets(c.value('expandedInsets')),
    filterCallback: _filterCallback(c, enableFilter),
    searchCallback: _searchCallback(c),
    alignmentOffset: TramaStyle.offset(c.value('alignmentOffset')),
    dropdownMenuEntries: entries,
    inputFormatters: TramaStyle.textInputFormatters(
      c.value('inputFormatters'),
    ),
    closeBehavior:
        _enum(c, 'closeBehavior', DropdownMenuCloseBehavior.values) ??
        DropdownMenuCloseBehavior.all,
    maxLines: c.has('maxLines') ? c.integer('maxLines') : 1,
    textInputAction: _enum(c, 'textInputAction', TextInputAction.values),
    cursorHeight: c.number('cursorHeight'),
    menuController: menu,
    scrollPadding:
        TramaStyle.insets(c.value('scrollPadding')) ?? const EdgeInsets.all(20),
  );
}

/// The `dropdownMenuEntry` nodes of the list slot `dropdownMenuEntries`
/// of [c], read as data.
List<DropdownMenuEntry<Object?>> _menuEntries(
  TramaContext c,
  TramaValues values,
) => [
  for (final entry in c.configs('dropdownMenuEntries'))
    if (entry.type == 'dropdownMenuEntry')
      DropdownMenuEntry<Object?>(
        value: entry.value('value'),
        label: entry.string('label') ?? '',
        labelWidget: entry.slot('labelWidget'),
        leadingIcon: entry.slot('leadingIcon'),
        trailingIcon: entry.slot('trailingIcon'),
        enabled: entry.flag('enabled') ?? true,
        style: buttonStyleOf(values, entry.value('style')),
      ),
];

/// The options of a menu as the local `entries` of its callbacks.
List<Map<String, Object?>> _entriesLocal(
  List<DropdownMenuEntry<Object?>> list,
) => [
  for (final entry in list)
    {'value': entry.value, 'label': entry.label, 'enabled': entry.enabled},
];

/// The `filterCallback` of [c]: its expression over `entries` and
/// `filter` gives the options to show, or their values.
FilterCallback<Object?>? _filterCallback(TramaContext c, bool enableFilter) {
  final filter = c.expression('filterCallback');
  if (filter == null || !enableFilter) return null;
  return (list, text) {
    final kept = filter({'entries': _entriesLocal(list), 'filter': text});
    if (kept is! List) return list;
    final values = [
      for (final item in kept) item is Map ? item['value'] : item,
    ];
    return [
      for (final entry in list)
        if (values.contains(entry.value)) entry,
    ];
  };
}

/// The `searchCallback` of [c]: its expression over `entries` and `query`
/// gives the index of the option to highlight.
SearchCallback<Object?>? _searchCallback(TramaContext c) {
  final search = c.expression('searchCallback');
  if (search == null) return null;
  return (list, query) =>
      switch (search({'entries': _entriesLocal(list), 'query': query})) {
        final num index when index >= 0 && index < list.length => index.toInt(),
        _ => null,
      };
}

/// The builder of `dropdownMenuEntry` out of a `dropdownMenu`, which reads
/// it as data: its label.
Widget _dropdownMenuEntry(TramaContext c) =>
    c.slot('labelWidget') ?? Text(c.string('label') ?? '');

/// The props `textField` and `textFormField` share, read during the build
/// of the node.
final class _TextInput {
  _TextInput(TramaContext c, TramaValues values, this.decoration)
    : keyboardType = _keyboard(c.string('keyboardType')),
      textInputAction = _enum(c, 'textInputAction', TextInputAction.values),
      textCapitalization =
          _enum(c, 'textCapitalization', TextCapitalization.values) ??
          TextCapitalization.none,
      style = values.textStyle(c.value('style')),
      strutStyle = TramaStyle.strutStyle(c.value('strutStyle')),
      textAlign = _enum(c, 'textAlign', TextAlign.values) ?? TextAlign.start,
      textAlignVertical = _textAlignVertical(c.value('textAlignVertical')),
      textDirection = _enum(c, 'textDirection', TextDirection.values),
      readOnly = c.flag('readOnly') ?? false,
      showCursor = c.flag('showCursor'),
      autofocus = c.flag('autofocus') ?? false,
      obscuringCharacter = switch (c.string('obscuringCharacter')) {
        final String char when char.characters.length == 1 => char,
        _ => '•',
      },
      obscureText = c.flag('obscureText') ?? false,
      autocorrect = c.flag('autocorrect'),
      smartDashesType = _enum(c, 'smartDashesType', SmartDashesType.values),
      smartQuotesType = _enum(c, 'smartQuotesType', SmartQuotesType.values),
      enableSuggestions = c.flag('enableSuggestions') ?? true,
      expands = c.flag('expands') ?? false,
      maxLinesSet = c.has('maxLines'),
      maxLinesValue = c.integer('maxLines'),
      minLines = c.integer('minLines'),
      maxLength = c.integer('maxLength'),
      maxLengthEnforcement = _enum(
        c,
        'maxLengthEnforcement',
        MaxLengthEnforcement.values,
      ),
      inputFormatters = TramaStyle.textInputFormatters(
        c.value('inputFormatters'),
      ),
      enabled = c.flag('enabled'),
      ignorePointers = c.flag('ignorePointers'),
      cursorWidth = c.number('cursorWidth') ?? 2,
      cursorHeight = c.number('cursorHeight'),
      cursorRadius = switch (c.number('cursorRadius')) {
        final double radius => Radius.circular(radius),
        null => null,
      },
      cursorOpacityAnimates = c.flag('cursorOpacityAnimates'),
      cursorColor = values.color(c.value('cursorColor')),
      cursorErrorColor = values.color(c.value('cursorErrorColor')),
      selectionHeightStyle = _enum(
        c,
        'selectionHeightStyle',
        BoxHeightStyle.values,
      ),
      selectionWidthStyle = _enum(
        c,
        'selectionWidthStyle',
        BoxWidthStyle.values,
      ),
      keyboardAppearance = _enum(c, 'keyboardAppearance', Brightness.values),
      scrollPadding =
          TramaStyle.insets(c.value('scrollPadding')) ??
          const EdgeInsets.all(20),
      dragStartBehavior =
          _enum(c, 'dragStartBehavior', DragStartBehavior.values) ??
          DragStartBehavior.start,
      enableInteractiveSelection = c.flag('enableInteractiveSelection'),
      selectAllOnFocus = c.flag('selectAllOnFocus'),
      onTapAlwaysCalled = c.flag('onTapAlwaysCalled') ?? false,
      scrollPhysics = TramaStyle.scrollPhysics(c.value('scrollPhysics')),
      autofillHints = c.list('autofillHints')?.whereType<String>().toList(),
      clipBehavior = _enum(c, 'clipBehavior', Clip.values) ?? Clip.hardEdge,
      stylusHandwritingEnabled = c.flag('stylusHandwritingEnabled') ?? true,
      enableIMEPersonalizedLearning =
          c.flag('enableIMEPersonalizedLearning') ?? true,
      enableInlinePrediction = c.flag('enableInlinePrediction'),
      canRequestFocus = c.flag('canRequestFocus') ?? true,
      hintLocales = c
          .list('hintLocales')
          ?.map(_locale)
          .whereType<Locale>()
          .toList(),
      onEditingComplete = c.handler('editingComplete'),
      onTap = c.handler('tap'),
      tapOutside = c.handlerWith('tapOutside'),
      tapUpOutside = c.handlerWith('tapUpOutside');

  final InputDecoration decoration;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final TextStyle? style;
  final StrutStyle? strutStyle;
  final TextAlign textAlign;
  final TextAlignVertical? textAlignVertical;
  final TextDirection? textDirection;
  final bool readOnly;
  final bool? showCursor;
  final bool autofocus;
  final String obscuringCharacter;
  final bool obscureText;
  final bool? autocorrect;
  final SmartDashesType? smartDashesType;
  final SmartQuotesType? smartQuotesType;
  final bool enableSuggestions;
  final bool expands;
  final bool maxLinesSet;
  final int? maxLinesValue;
  final int? minLines;
  final int? maxLength;
  final MaxLengthEnforcement? maxLengthEnforcement;
  final List<TextInputFormatter>? inputFormatters;
  final bool? enabled;
  final bool? ignorePointers;
  final double cursorWidth;
  final double? cursorHeight;
  final Radius? cursorRadius;
  final bool? cursorOpacityAnimates;
  final Color? cursorColor;
  final Color? cursorErrorColor;
  final BoxHeightStyle? selectionHeightStyle;
  final BoxWidthStyle? selectionWidthStyle;
  final Brightness? keyboardAppearance;
  final EdgeInsets scrollPadding;
  final DragStartBehavior dragStartBehavior;
  final bool? enableInteractiveSelection;
  final bool? selectAllOnFocus;
  final bool onTapAlwaysCalled;
  final ScrollPhysics? scrollPhysics;
  final List<String>? autofillHints;
  final Clip clipBehavior;
  final bool stylusHandwritingEnabled;
  final bool enableIMEPersonalizedLearning;
  final bool? enableInlinePrediction;
  final bool canRequestFocus;
  final List<Locale>? hintLocales;
  final VoidCallback? onEditingComplete;
  final VoidCallback? onTap;
  final ValueChanged<Object?>? tapOutside;
  final ValueChanged<Object?>? tapUpOutside;

  /// The lines of the field: one when the text is obscured, as Flutter
  /// asks, and none (as many as fit) when it expands.
  int? get maxLines => obscureText
      ? 1
      : maxLinesSet
      ? maxLinesValue
      : (expands ? null : 1);

  TapRegionCallback? get onTapOutside {
    final tapOutside = this.tapOutside;
    return tapOutside == null
        ? null
        : (event) => tapOutside(gestureDetails(event));
  }

  TapRegionUpCallback? get onTapUpOutside {
    final tapUpOutside = this.tapUpOutside;
    return tapUpOutside == null
        ? null
        : (event) => tapUpOutside(gestureDetails(event));
  }
}

/// The `ScrollController` of a text field node, kept while it is on screen,
/// with its focus node and the methods `requestFocus`, `unfocus`,
/// `animateTo` and `jumpTo` exposed, plus the [more] methods of the node.
(ScrollController, FocusNode) _textFocus(
  TramaContext c, [
  Map<String, NodeMethod> more = const {},
]) {
  final scroll = c.keep(
    'scroll',
    ScrollController.new,
    dispose: (controller) => controller.dispose(),
  );
  final focusNode = _focusNode(c, {
    'animateTo': (args) {
      if (!scroll.hasClients) return null;
      return scroll.animateTo(
        _double(args['offset']) ?? 0,
        duration: TramaStyle.duration(args['duration']) ?? Duration.zero,
        curve: TramaStyle.curve(args['curve']) ?? Curves.linear,
      );
    },
    'jumpTo': (args) {
      if (scroll.hasClients) scroll.jumpTo(_double(args['value']) ?? 0);
      return null;
    },
    ...more,
  });
  return (scroll, focusNode);
}

/// The builder of `textField`: with `bind`, the field always shows what
/// the state holds; `requestFocus`, `unfocus`, `animateTo` and `jumpTo`
/// are its methods.
Widget _textField(TramaContext c) {
  final binding = c.binding;
  final changed = c.handlerWith('changed');
  final (scroll, focusNode) = _textFocus(c);
  final t = _TextInput(c, _values(c), inputDecorationOf(c, _values(c)));
  final onSubmitted = c.handlerWith('submitted');
  return _BoundText(
    value: binding == null ? null : tramaString(binding.value),
    onChanged: (text) {
      final shown = binding == null ? text : tramaString(binding.set(text));
      changed?.call(shown);
      return shown;
    },
    builder: (controller, onChanged) => TextField(
      controller: controller,
      focusNode: focusNode,
      decoration: t.decoration,
      keyboardType: t.keyboardType,
      textInputAction: t.textInputAction,
      textCapitalization: t.textCapitalization,
      style: t.style,
      strutStyle: t.strutStyle,
      textAlign: t.textAlign,
      textAlignVertical: t.textAlignVertical,
      textDirection: t.textDirection,
      readOnly: t.readOnly,
      showCursor: t.showCursor,
      autofocus: t.autofocus,
      obscuringCharacter: t.obscuringCharacter,
      obscureText: t.obscureText,
      autocorrect: t.autocorrect,
      smartDashesType: t.smartDashesType,
      smartQuotesType: t.smartQuotesType,
      enableSuggestions: t.enableSuggestions,
      maxLines: t.maxLines,
      minLines: t.minLines,
      expands: t.expands,
      maxLength: t.maxLength,
      maxLengthEnforcement: t.maxLengthEnforcement,
      onChanged: onChanged,
      onEditingComplete: t.onEditingComplete,
      onSubmitted: onSubmitted,
      inputFormatters: t.inputFormatters,
      enabled: t.enabled,
      ignorePointers: t.ignorePointers,
      cursorWidth: t.cursorWidth,
      cursorHeight: t.cursorHeight,
      cursorRadius: t.cursorRadius,
      cursorOpacityAnimates: t.cursorOpacityAnimates,
      cursorColor: t.cursorColor,
      cursorErrorColor: t.cursorErrorColor,
      selectionHeightStyle: t.selectionHeightStyle,
      selectionWidthStyle: t.selectionWidthStyle,
      keyboardAppearance: t.keyboardAppearance,
      scrollPadding: t.scrollPadding,
      dragStartBehavior: t.dragStartBehavior,
      enableInteractiveSelection: t.enableInteractiveSelection,
      selectAllOnFocus: t.selectAllOnFocus,
      onTap: t.onTap,
      onTapAlwaysCalled: t.onTapAlwaysCalled,
      onTapOutside: t.onTapOutside,
      onTapUpOutside: t.onTapUpOutside,
      scrollController: scroll,
      scrollPhysics: t.scrollPhysics,
      autofillHints: t.autofillHints,
      clipBehavior: t.clipBehavior,
      stylusHandwritingEnabled: t.stylusHandwritingEnabled,
      enableIMEPersonalizedLearning: t.enableIMEPersonalizedLearning,
      enableInlinePrediction: t.enableInlinePrediction,
      canRequestFocus: t.canRequestFocus,
      hintLocales: t.hintLocales,
    ),
  );
}

/// Keeps the `TextEditingController` of a field bound with `bind`: the
/// field always shows [value] (when not `null`), keeping the cursor at the
/// same distance from the end of the text when a `StateMiddleware`
/// normalizes or vetoes the input.
class _BoundText extends StatefulWidget {
  const _BoundText({
    required this.value,
    required this.onChanged,
    required this.builder,
  });

  final String? value;

  /// Takes the typed text and gives the text to show.
  final String Function(String text) onChanged;

  final Widget Function(
    TextEditingController controller,
    ValueChanged<String> onChanged,
  )
  builder;

  @override
  State<_BoundText> createState() => _BoundTextState();
}

class _BoundTextState extends State<_BoundText> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.value ?? '',
  );

  @override
  void didUpdateWidget(_BoundText oldWidget) {
    super.didUpdateWidget(oldWidget);
    final value = widget.value;
    if (value != null) _show(value);
  }

  void _changed(String text) => _show(widget.onChanged(text));

  void _show(String text) {
    final current = _controller.value;
    if (text == current.text) return;
    _controller.value = TextEditingValue(
      text: text,
      selection: _keepFromEnd(current, text),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(_controller, _changed);
}

/// The selection of [old] moved to [text], at the same distance from the
/// end, for a text a `StateMiddleware` changed while it was typed.
TextSelection _keepFromEnd(TextEditingValue old, String text) {
  final selection = old.selection;
  if (!selection.isValid) return TextSelection.collapsed(offset: text.length);
  int place(int offset) =>
      (text.length - (old.text.length - offset)).clamp(0, text.length);
  return TextSelection(
    baseOffset: place(selection.baseOffset),
    extentOffset: place(selection.extentOffset),
  );
}
