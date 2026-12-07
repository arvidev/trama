part of 'material_components.dart';

/// The builder of `card`, with the variants `filled` and `outlined`.
Widget _card(TramaContext c) {
  final values = _values(c);
  final create = switch (c.variant) {
    'filled' => Card.filled,
    'outlined' => Card.outlined,
    _ => Card.new,
  };
  return create(
    color: values.color(c.value('color')),
    shadowColor: values.color(c.value('shadowColor')),
    surfaceTintColor: values.color(c.value('surfaceTintColor')),
    elevation: c.number('elevation'),
    shape: values.shape(c.value('shape')),
    borderOnForeground: c.flag('borderOnForeground') ?? true,
    margin: TramaStyle.insets(c.value('margin')),
    clipBehavior: _enum(c, 'clipBehavior', Clip.values),
    semanticContainer: c.flag('semanticContainer') ?? true,
    child: c.child,
  );
}

Widget _divider(TramaContext c) => Divider(
  height: c.number('height'),
  thickness: c.number('thickness'),
  indent: c.number('indent'),
  endIndent: c.number('endIndent'),
  color: _color(c, 'color'),
  radius: TramaStyle.borderRadius(c.value('radius')),
);

Widget _verticalDivider(TramaContext c) => VerticalDivider(
  width: c.number('width'),
  thickness: c.number('thickness'),
  indent: c.number('indent'),
  endIndent: c.number('endIndent'),
  color: _color(c, 'color'),
  radius: TramaStyle.borderRadius(c.value('radius')),
);

/// The builder of `expansionTile`: with `bind`, the tile opens and closes
/// with the state and writes whether it is open; `expand` and `collapse`
/// are its methods.
Widget _expansionTile(TramaContext c) {
  final values = _values(c);
  final binding = c.binding;
  final changed = c.handlerWith('expansionChanged');
  final expansion = c.keep(
    'expansion',
    _Expansion.new,
    dispose: (expansion) => expansion.dispose(),
  );
  final controller = expansion.controller;
  c.expose({
    'expand': (_) {
      controller.expand();
      return null;
    },
    'collapse': (_) {
      controller.collapse();
      return null;
    },
  });
  final expanded = binding == null ? null : tramaTruthy(binding.value);
  if (expanded != null) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (expansion.disposed || controller.isExpanded == expanded) return;
      expanded ? controller.expand() : controller.collapse();
    });
  }
  return ExpansionTile(
    controller: controller,
    leading: c.slot('leading'),
    title: c.slot('title') ?? const SizedBox.shrink(),
    subtitle: c.slot('subtitle'),
    onExpansionChanged: (value) {
      binding?.set(value);
      changed?.call(value);
    },
    trailing: c.slot('trailing'),
    showTrailingIcon: c.flag('showTrailingIcon') ?? true,
    initiallyExpanded: expanded ?? c.flag('initiallyExpanded') ?? false,
    maintainState: c.flag('maintainState') ?? false,
    tilePadding: TramaStyle.insets(c.value('tilePadding')),
    expandedCrossAxisAlignment: _enum(
      c,
      'expandedCrossAxisAlignment',
      CrossAxisAlignment.values,
    ),
    expandedAlignment: TramaStyle.alignment(c.value('expandedAlignment')),
    childrenPadding: TramaStyle.insets(c.value('childrenPadding')),
    backgroundColor: values.color(c.value('backgroundColor')),
    collapsedBackgroundColor: values.color(
      c.value('collapsedBackgroundColor'),
    ),
    textColor: values.color(c.value('textColor')),
    collapsedTextColor: values.color(c.value('collapsedTextColor')),
    iconColor: values.color(c.value('iconColor')),
    collapsedIconColor: values.color(c.value('collapsedIconColor')),
    shape: values.shape(c.value('shape')),
    collapsedShape: values.shape(c.value('collapsedShape')),
    clipBehavior: _enum(c, 'clipBehavior', Clip.values),
    controlAffinity: _enum(
      c,
      'controlAffinity',
      ListTileControlAffinity.values,
    ),
    dense: c.flag('dense'),
    splashColor: values.color(c.value('splashColor')),
    visualDensity: _visualDensity(c.value('visualDensity')),
    minTileHeight: c.number('minTileHeight'),
    enableFeedback: c.flag('enableFeedback') ?? true,
    enabled: c.flag('enabled') ?? true,
    expansionAnimationStyle: TramaStyle.animationStyle(
      c.value('expansionAnimationStyle'),
    ),
    internalAddSemanticForOnTap: c.flag('internalAddSemanticForOnTap') ?? false,
    children: c.children,
  );
}

/// The `ExpansibleController` of an `expansionTile`, and whether the tile
/// already left the tree.
final class _Expansion {
  final controller = ExpansibleController();
  bool disposed = false;

  void dispose() {
    disposed = true;
    controller.dispose();
  }
}

/// The builder of `inkWell`: every callback of Flutter is an event, with
/// the details of the gesture in `event`.
Widget _inkWell(TramaContext c) {
  final values = _values(c);
  ValueChanged<T>? details<T extends Object>(String event) {
    final handler = c.handlerWith(event);
    return handler == null ? null : (value) => handler(gestureDetails(value));
  }

  return InkWell(
    onTap: c.handler('tap'),
    onDoubleTap: c.handler('doubleTap'),
    onLongPress: c.handler('longPress'),
    onLongPressUp: c.handler('longPressUp'),
    onTapDown: details<TapDownDetails>('tapDown'),
    onTapUp: details<TapUpDetails>('tapUp'),
    onTapCancel: c.handler('tapCancel'),
    onSecondaryTap: c.handler('secondaryTap'),
    onSecondaryTapUp: details<TapUpDetails>('secondaryTapUp'),
    onSecondaryTapDown: details<TapDownDetails>('secondaryTapDown'),
    onSecondaryTapCancel: c.handler('secondaryTapCancel'),
    onTertiaryTapUp: details<TapUpDetails>('tertiaryTapUp'),
    onTertiaryTapDown: details<TapDownDetails>('tertiaryTapDown'),
    onTertiaryTapCancel: c.handler('tertiaryTapCancel'),
    onHighlightChanged: c.handlerWith('highlightChanged'),
    onHover: c.handlerWith('hover'),
    focusColor: values.color(c.value('focusColor')),
    hoverColor: values.color(c.value('hoverColor')),
    highlightColor: values.color(c.value('highlightColor')),
    overlayColor: _colorStates(c, 'overlayColor'),
    splashColor: values.color(c.value('splashColor')),
    radius: c.number('radius'),
    borderRadius: switch (TramaStyle.borderRadius(c.value('borderRadius'))) {
      final BorderRadius radius => radius,
      _ => null,
    },
    customBorder: values.shape(c.value('customBorder')),
    enableFeedback: c.flag('enableFeedback') ?? true,
    excludeFromSemantics: c.flag('excludeFromSemantics') ?? false,
    focusNode: _focusNode(c),
    canRequestFocus: c.flag('canRequestFocus') ?? true,
    onFocusChange: c.handlerWith('focusChange'),
    autofocus: c.flag('autofocus') ?? false,
    hoverDuration: TramaStyle.duration(c.value('hoverDuration')),
    child: c.child,
  );
}

/// The builder of `listTile`.
Widget _listTile(TramaContext c) {
  final values = _values(c);
  return ListTile(
    leading: c.slot('leading'),
    title: c.slot('title'),
    subtitle: c.slot('subtitle'),
    trailing: c.slot('trailing'),
    isThreeLine: c.flag('isThreeLine'),
    dense: c.flag('dense'),
    visualDensity: _visualDensity(c.value('visualDensity')),
    shape: values.shape(c.value('shape')),
    style: _enum(c, 'style', ListTileStyle.values),
    selectedColor: values.color(c.value('selectedColor')),
    iconColor: values.color(c.value('iconColor')),
    textColor: values.color(c.value('textColor')),
    titleTextStyle: values.textStyle(c.value('titleTextStyle')),
    subtitleTextStyle: values.textStyle(c.value('subtitleTextStyle')),
    leadingAndTrailingTextStyle: values.textStyle(
      c.value('leadingAndTrailingTextStyle'),
    ),
    contentPadding: TramaStyle.insets(c.value('contentPadding')),
    enabled: c.flag('enabled') ?? true,
    onTap: c.handler('tap'),
    onLongPress: c.handler('longPress'),
    onFocusChange: c.handlerWith('focusChange'),
    selected: c.flag('selected') ?? false,
    focusColor: values.color(c.value('focusColor')),
    hoverColor: values.color(c.value('hoverColor')),
    splashColor: values.color(c.value('splashColor')),
    focusNode: _focusNode(c),
    autofocus: c.flag('autofocus') ?? false,
    tileColor: values.color(c.value('tileColor')),
    selectedTileColor: values.color(c.value('selectedTileColor')),
    enableFeedback: c.flag('enableFeedback'),
    horizontalTitleGap: c.number('horizontalTitleGap'),
    minVerticalPadding: c.number('minVerticalPadding'),
    minLeadingWidth: c.number('minLeadingWidth'),
    minTileHeight: c.number('minTileHeight'),
    titleAlignment: _enum(
      c,
      'titleAlignment',
      ListTileTitleAlignment.values,
    ),
    internalAddSemanticForOnTap: c.flag('internalAddSemanticForOnTap') ?? true,
  );
}

/// The builder of `selectableText`, with the variant `rich` (the
/// `textSpan` node of the slot `textSpan`); `selectionChanged` gets
/// `{"selection": {"baseOffset", "extentOffset"}, "cause"}`.
Widget _selectableText(TramaContext c) {
  final values = _values(c);
  final selectionChanged = c.handlerWith('selectionChanged');
  final cursorRadius = c.number('cursorRadius');
  final style = values.textStyle(c.value('style'));
  final strutStyle = TramaStyle.strutStyle(c.value('strutStyle'));
  final textAlign = _enum(c, 'textAlign', TextAlign.values);
  final textDirection = _enum(c, 'textDirection', TextDirection.values);
  final textScaler = TramaStyle.textScaler(c.value('textScaler'));
  final showCursor = c.flag('showCursor') ?? false;
  final autofocus = c.flag('autofocus') ?? false;
  final minLines = c.integer('minLines');
  final maxLines = c.integer('maxLines');
  final cursorWidth = c.number('cursorWidth') ?? 2;
  final cursorHeight = c.number('cursorHeight');
  final cursorColor = values.color(c.value('cursorColor'));
  final selectionColor = values.color(c.value('selectionColor'));
  final selectionHeightStyle = _enum(
    c,
    'selectionHeightStyle',
    BoxHeightStyle.values,
  );
  final selectionWidthStyle = _enum(
    c,
    'selectionWidthStyle',
    BoxWidthStyle.values,
  );
  final dragStartBehavior =
      _enum(c, 'dragStartBehavior', DragStartBehavior.values) ??
      DragStartBehavior.start;
  final enableInteractiveSelection =
      c.flag('enableInteractiveSelection') ?? true;
  final onTap = c.handler('tap');
  final scrollPhysics = TramaStyle.scrollPhysics(c.value('scrollPhysics'));
  final semanticsLabel = c.string('semanticsLabel');
  final textHeightBehavior = TramaStyle.textHeightBehavior(
    c.value('textHeightBehavior'),
  );
  final textWidthBasis = _enum(c, 'textWidthBasis', TextWidthBasis.values);
  final onSelectionChanged = selectionChanged == null
      ? null
      : (TextSelection selection, SelectionChangedCause? cause) =>
            selectionChanged({
              'selection': {
                'baseOffset': selection.baseOffset,
                'extentOffset': selection.extentOffset,
              },
              'cause': cause?.name,
            });
  final focusNode = _focusNode(c);
  if (c.variant == 'rich') {
    final spans = c.configs('textSpan');
    return SelectableText.rich(
      spans.isEmpty ? const TextSpan() : textSpanOf(c, spans.first, values),
      focusNode: focusNode,
      style: style,
      strutStyle: strutStyle,
      textAlign: textAlign,
      textDirection: textDirection,
      textScaler: textScaler,
      showCursor: showCursor,
      autofocus: autofocus,
      minLines: minLines,
      maxLines: maxLines,
      cursorWidth: cursorWidth,
      cursorHeight: cursorHeight,
      cursorRadius: cursorRadius == null ? null : Radius.circular(cursorRadius),
      cursorColor: cursorColor,
      selectionColor: selectionColor,
      selectionHeightStyle: selectionHeightStyle,
      selectionWidthStyle: selectionWidthStyle,
      dragStartBehavior: dragStartBehavior,
      enableInteractiveSelection: enableInteractiveSelection,
      onTap: onTap,
      scrollPhysics: scrollPhysics,
      semanticsLabel: semanticsLabel,
      textHeightBehavior: textHeightBehavior,
      textWidthBasis: textWidthBasis,
      onSelectionChanged: onSelectionChanged,
    );
  }
  return SelectableText(
    c.string('data') ?? '',
    focusNode: focusNode,
    style: style,
    strutStyle: strutStyle,
    textAlign: textAlign,
    textDirection: textDirection,
    textScaler: textScaler,
    showCursor: showCursor,
    autofocus: autofocus,
    minLines: minLines,
    maxLines: maxLines,
    cursorWidth: cursorWidth,
    cursorHeight: cursorHeight,
    cursorRadius: cursorRadius == null ? null : Radius.circular(cursorRadius),
    cursorColor: cursorColor,
    selectionColor: selectionColor,
    selectionHeightStyle: selectionHeightStyle,
    selectionWidthStyle: selectionWidthStyle,
    dragStartBehavior: dragStartBehavior,
    enableInteractiveSelection: enableInteractiveSelection,
    onTap: onTap,
    scrollPhysics: scrollPhysics,
    semanticsLabel: semanticsLabel,
    textHeightBehavior: textHeightBehavior,
    textWidthBasis: textWidthBasis,
    onSelectionChanged: onSelectionChanged,
  );
}

/// The builder of `tooltip`: `message`, or the `textSpan` node of the
/// slot `richMessage`.
Widget _tooltip(TramaContext c) {
  final values = _values(c);
  final rich = c.configs('richMessage');
  return Tooltip(
    message: rich.isEmpty ? c.string('message') : null,
    richMessage: rich.isEmpty ? null : textSpanOf(c, rich.first, values),
    constraints: TramaStyle.constraints(c.value('constraints')),
    padding: TramaStyle.insets(c.value('padding')),
    margin: TramaStyle.insets(c.value('margin')),
    verticalOffset: c.number('verticalOffset'),
    preferBelow: c.flag('preferBelow'),
    excludeFromSemantics: c.flag('excludeFromSemantics'),
    decoration: values.decoration(c.value('decoration')),
    textStyle: values.textStyle(c.value('textStyle')),
    textAlign: _enum(c, 'textAlign', TextAlign.values),
    waitDuration: TramaStyle.duration(c.value('waitDuration')),
    showDuration: TramaStyle.duration(c.value('showDuration')),
    exitDuration: TramaStyle.duration(c.value('exitDuration')),
    enableTapToDismiss: c.flag('enableTapToDismiss') ?? true,
    triggerMode: _enum(c, 'triggerMode', TooltipTriggerMode.values),
    enableFeedback: c.flag('enableFeedback'),
    onTriggered: c.handler('triggered'),
    ignorePointer: c.flag('ignorePointer'),
    child: c.child,
  );
}
