part of 'widget_components.dart';

/// The details of a gesture of Flutter as the `event` of its handler:
/// positions and deltas as `[x, y]`, velocities in pixels per second.
Map<String, Object?> gestureDetails(Object details) => switch (details) {
  TapDownDetails() => {
    'globalPosition': _point(details.globalPosition),
    'localPosition': _point(details.localPosition),
    'kind': details.kind?.name,
  },
  TapUpDetails() => {
    'globalPosition': _point(details.globalPosition),
    'localPosition': _point(details.localPosition),
    'kind': details.kind.name,
  },
  TapMoveDetails() => {
    'globalPosition': _point(details.globalPosition),
    'localPosition': _point(details.localPosition),
    'delta': _point(details.delta),
    'kind': details.kind.name,
  },
  LongPressDownDetails() => {
    'globalPosition': _point(details.globalPosition),
    'localPosition': _point(details.localPosition),
    'kind': details.kind?.name,
  },
  LongPressStartDetails() => {
    'globalPosition': _point(details.globalPosition),
    'localPosition': _point(details.localPosition),
  },
  LongPressMoveUpdateDetails() => {
    'globalPosition': _point(details.globalPosition),
    'localPosition': _point(details.localPosition),
    'offsetFromOrigin': _point(details.offsetFromOrigin),
    'localOffsetFromOrigin': _point(details.localOffsetFromOrigin),
  },
  LongPressEndDetails() => {
    'globalPosition': _point(details.globalPosition),
    'localPosition': _point(details.localPosition),
    'velocity': _point(details.velocity.pixelsPerSecond),
  },
  DragDownDetails() => {
    'globalPosition': _point(details.globalPosition),
    'localPosition': _point(details.localPosition),
  },
  DragStartDetails() => {
    'globalPosition': _point(details.globalPosition),
    'localPosition': _point(details.localPosition),
    'kind': details.kind?.name,
  },
  DragUpdateDetails() => {
    'globalPosition': _point(details.globalPosition),
    'localPosition': _point(details.localPosition),
    'delta': _point(details.delta),
    'primaryDelta': details.primaryDelta,
  },
  DragEndDetails() => {
    'globalPosition': _point(details.globalPosition),
    'localPosition': _point(details.localPosition),
    'velocity': _point(details.velocity.pixelsPerSecond),
    'primaryVelocity': details.primaryVelocity,
  },
  ForcePressDetails() => {
    'globalPosition': _point(details.globalPosition),
    'localPosition': _point(details.localPosition),
    'pressure': details.pressure,
  },
  ScaleStartDetails() => {
    'focalPoint': _point(details.focalPoint),
    'localFocalPoint': _point(details.localFocalPoint),
    'pointerCount': details.pointerCount,
  },
  ScaleUpdateDetails() => {
    'focalPoint': _point(details.focalPoint),
    'localFocalPoint': _point(details.localFocalPoint),
    'focalPointDelta': _point(details.focalPointDelta),
    'scale': details.scale,
    'horizontalScale': details.horizontalScale,
    'verticalScale': details.verticalScale,
    'rotation': details.rotation,
    'pointerCount': details.pointerCount,
  },
  ScaleEndDetails() => {
    'velocity': _point(details.velocity.pixelsPerSecond),
    'scaleVelocity': details.scaleVelocity,
    'pointerCount': details.pointerCount,
  },
  PointerEvent() => {
    'globalPosition': _point(details.position),
    'localPosition': _point(details.localPosition),
    'kind': details.kind.name,
  },
  _ => const {},
};

/// The builder of `gestureDetector`: every callback of Flutter is an
/// event; the details of the gesture come in `event` ([gestureDetails]).
Widget buildGestureDetector(TramaContext c) {
  ValueChanged<T>? on<T extends Object>(String event) {
    final handler = c.handlerWith(event);
    return handler == null
        ? null
        : (details) => handler(gestureDetails(details));
  }

  final devices = c.list('supportedDevices');
  return GestureDetector(
    onTapDown: on('tapDown'),
    onTapUp: on('tapUp'),
    onTap: c.handler('tap'),
    onTapMove: on('tapMove'),
    onTapCancel: c.handler('tapCancel'),
    onSecondaryTap: c.handler('secondaryTap'),
    onSecondaryTapDown: on('secondaryTapDown'),
    onSecondaryTapUp: on('secondaryTapUp'),
    onSecondaryTapCancel: c.handler('secondaryTapCancel'),
    onTertiaryTapDown: on('tertiaryTapDown'),
    onTertiaryTapUp: on('tertiaryTapUp'),
    onTertiaryTapCancel: c.handler('tertiaryTapCancel'),
    onDoubleTapDown: on('doubleTapDown'),
    onDoubleTap: c.handler('doubleTap'),
    onDoubleTapCancel: c.handler('doubleTapCancel'),
    onLongPressDown: on('longPressDown'),
    onLongPressCancel: c.handler('longPressCancel'),
    onLongPress: c.handler('longPress'),
    onLongPressStart: on('longPressStart'),
    onLongPressMoveUpdate: on('longPressMoveUpdate'),
    onLongPressUp: c.handler('longPressUp'),
    onLongPressEnd: on('longPressEnd'),
    onSecondaryLongPressDown: on('secondaryLongPressDown'),
    onSecondaryLongPressCancel: c.handler('secondaryLongPressCancel'),
    onSecondaryLongPress: c.handler('secondaryLongPress'),
    onSecondaryLongPressStart: on('secondaryLongPressStart'),
    onSecondaryLongPressMoveUpdate: on('secondaryLongPressMoveUpdate'),
    onSecondaryLongPressUp: c.handler('secondaryLongPressUp'),
    onSecondaryLongPressEnd: on('secondaryLongPressEnd'),
    onTertiaryLongPressDown: on('tertiaryLongPressDown'),
    onTertiaryLongPressCancel: c.handler('tertiaryLongPressCancel'),
    onTertiaryLongPress: c.handler('tertiaryLongPress'),
    onTertiaryLongPressStart: on('tertiaryLongPressStart'),
    onTertiaryLongPressMoveUpdate: on('tertiaryLongPressMoveUpdate'),
    onTertiaryLongPressUp: c.handler('tertiaryLongPressUp'),
    onTertiaryLongPressEnd: on('tertiaryLongPressEnd'),
    onVerticalDragDown: on('verticalDragDown'),
    onVerticalDragStart: on('verticalDragStart'),
    onVerticalDragUpdate: on('verticalDragUpdate'),
    onVerticalDragEnd: on('verticalDragEnd'),
    onVerticalDragCancel: c.handler('verticalDragCancel'),
    onHorizontalDragDown: on('horizontalDragDown'),
    onHorizontalDragStart: on('horizontalDragStart'),
    onHorizontalDragUpdate: on('horizontalDragUpdate'),
    onHorizontalDragEnd: on('horizontalDragEnd'),
    onHorizontalDragCancel: c.handler('horizontalDragCancel'),
    onForcePressStart: on('forcePressStart'),
    onForcePressPeak: on('forcePressPeak'),
    onForcePressUpdate: on('forcePressUpdate'),
    onForcePressEnd: on('forcePressEnd'),
    onPanDown: on('panDown'),
    onPanStart: on('panStart'),
    onPanUpdate: on('panUpdate'),
    onPanEnd: on('panEnd'),
    onPanCancel: c.handler('panCancel'),
    onScaleStart: on('scaleStart'),
    onScaleUpdate: on('scaleUpdate'),
    onScaleEnd: on('scaleEnd'),
    behavior: _enum(c, 'behavior', HitTestBehavior.values),
    excludeFromSemantics: c.flag('excludeFromSemantics') ?? false,
    dragStartBehavior:
        _enum(c, 'dragStartBehavior', DragStartBehavior.values) ??
        DragStartBehavior.start,
    trackpadScrollCausesScale: c.flag('trackpadScrollCausesScale') ?? false,
    trackpadScrollToScaleFactor:
        TramaStyle.offset(c.value('trackpadScrollToScaleFactor')) ??
        kDefaultTrackpadScrollToScaleFactor,
    supportedDevices: devices == null
        ? null
        : {
            for (final name in devices)
              ?TramaStyle.enumValue(PointerDeviceKind.values, name),
          },
    child: c.child,
  );
}

/// The builder of `popScope`: `popInvokedWithResult` gets
/// `{"didPop": ..., "result": ...}`.
Widget buildPopScope(TramaContext c) {
  final invoked = c.handlerWith('popInvokedWithResult');
  return PopScope<Object?>(
    canPop: c.flag('canPop') ?? true,
    onPopInvokedWithResult: invoked == null
        ? null
        : (didPop, result) => invoked({'didPop': didPop, 'result': result}),
    child: c.child ?? const SizedBox.shrink(),
  );
}

/// The builder of `semantics`: the flags left out stay unset (`null`), as
/// in Flutter; `setSelection` gets `{"baseOffset": ..., "extentOffset":
/// ...}`, `setText` the text and the cursor moves whether they extend the
/// selection.
Widget buildSemantics(TramaContext c) {
  bool? flag(String name) => c.has(name) ? c.flag(name) : null;
  final setSelection = c.handlerWith('setSelection');
  final setText = c.handlerWith('setText');
  final sortKey = c.number('sortKey');
  final linkUrl = c.string('linkUrl');
  final controls = c.list('controlsNodes');
  return Semantics(
    container: c.flag('container') ?? false,
    explicitChildNodes: c.flag('explicitChildNodes') ?? false,
    excludeSemantics: c.flag('excludeSemantics') ?? false,
    blockUserActions: c.flag('blockUserActions') ?? false,
    enabled: flag('enabled'),
    checked: flag('checked'),
    mixed: flag('mixed'),
    selected: flag('selected'),
    toggled: flag('toggled'),
    button: flag('button'),
    slider: flag('slider'),
    keyboardKey: flag('keyboardKey'),
    link: flag('link'),
    linkUrl: linkUrl == null ? null : Uri.tryParse(linkUrl),
    header: flag('header'),
    headingLevel: c.integer('headingLevel'),
    textField: flag('textField'),
    readOnly: flag('readOnly'),
    focusable: flag('focusable'),
    focused: flag('focused'),
    accessibilityFocusBlockType: _enum(
      c,
      'accessibilityFocusBlockType',
      AccessibilityFocusBlockType.values,
    ),
    inMutuallyExclusiveGroup: flag('inMutuallyExclusiveGroup'),
    obscured: flag('obscured'),
    multiline: flag('multiline'),
    scopesRoute: flag('scopesRoute'),
    namesRoute: flag('namesRoute'),
    hidden: flag('hidden'),
    image: flag('image'),
    liveRegion: flag('liveRegion'),
    expanded: flag('expanded'),
    isRequired: flag('isRequired'),
    maxValueLength: c.integer('maxValueLength'),
    currentValueLength: c.integer('currentValueLength'),
    identifier: c.string('identifier'),
    traversalParentIdentifier: c.value('traversalParentIdentifier'),
    traversalChildIdentifier: c.value('traversalChildIdentifier'),
    label: c.string('label'),
    value: c.string('value'),
    increasedValue: c.string('increasedValue'),
    decreasedValue: c.string('decreasedValue'),
    hint: c.string('hint'),
    tooltip: c.string('tooltip'),
    onTapHint: c.string('onTapHint'),
    onLongPressHint: c.string('onLongPressHint'),
    textDirection: _enum(c, 'textDirection', TextDirection.values),
    sortKey: sortKey == null ? null : OrdinalSortKey(sortKey),
    onTap: c.handler('tap'),
    onLongPress: c.handler('longPress'),
    onScrollLeft: c.handler('scrollLeft'),
    onScrollRight: c.handler('scrollRight'),
    onScrollUp: c.handler('scrollUp'),
    onScrollDown: c.handler('scrollDown'),
    onIncrease: c.handler('increase'),
    onDecrease: c.handler('decrease'),
    onCopy: c.handler('copy'),
    onCut: c.handler('cut'),
    onPaste: c.handler('paste'),
    onDismiss: c.handler('dismiss'),
    onMoveCursorForwardByCharacter: c.handlerWith(
      'moveCursorForwardByCharacter',
    ),
    onMoveCursorBackwardByCharacter: c.handlerWith(
      'moveCursorBackwardByCharacter',
    ),
    onSetSelection: setSelection == null
        ? null
        : (selection) => setSelection({
            'baseOffset': selection.baseOffset,
            'extentOffset': selection.extentOffset,
          }),
    onSetText: setText,
    onDidGainAccessibilityFocus: c.handler('didGainAccessibilityFocus'),
    onDidLoseAccessibilityFocus: c.handler('didLoseAccessibilityFocus'),
    onFocus: c.handler('focus'),
    onExpand: c.handler('expand'),
    onCollapse: c.handler('collapse'),
    role: _enum(c, 'role', SemanticsRole.values),
    controlsNodes: controls == null ? null : {for (final id in controls) '$id'},
    validationResult:
        _enum(c, 'validationResult', SemanticsValidationResult.values) ??
        SemanticsValidationResult.none,
    hitTestBehavior: _enum(
      c,
      'hitTestBehavior',
      SemanticsHitTestBehavior.values,
    ),
    inputType: _enum(c, 'inputType', SemanticsInputType.values),
    localeForSubtree: _locale(c.value('localeForSubtree')),
    minValue: c.string('minValue'),
    maxValue: c.string('maxValue'),
    child: c.child,
  );
}

/// The builder of `radioGroup`: the radios below it select a value, which
/// goes to the `bind` and to `changed`.
Widget buildRadioGroup(TramaContext c) {
  final binding = c.binding;
  final changed = c.handlerWith('changed');
  return RadioGroup<Object?>(
    groupValue: binding != null ? binding.value : c.value('groupValue'),
    onChanged: (value) {
      binding?.set(value);
      changed?.call(value);
    },
    child: c.child ?? const SizedBox.shrink(),
  );
}
