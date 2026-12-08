// Group (d) of the component split: animation, gestures and semantics. The
// builders of the group live here; their nodes in
// packages/trama/lib/src/nodes/interaction.dart.

import 'dart:ui' show SemanticsHitTestBehavior, SemanticsInputType;

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trama/widgets.dart' as t;
import 'package:trama_flutter/trama_flutter.dart';

import '../material/material_components.dart' show materialValuesOf;
import 'support.dart';

/// The components of this group drawn without Material, with the
/// fallbacks of [tokens].
List<TramaComponent> interactionWidgets(TokenFallbacks tokens) => [
  TramaComponent(
    t.AnimatedContainer.fromJson,
    AnimatedContainerBuilder(tokens),
  ),
  const TramaComponent(
    t.AnimatedCrossFade.fromJson,
    AnimatedCrossFadeBuilder(),
  ),
  const TramaComponent(t.AnimatedOpacity.fromJson, AnimatedOpacityBuilder()),
  const TramaComponent(t.AnimatedSize.fromJson, AnimatedSizeBuilder()),
  const TramaComponent(t.AnimatedSwitcher.fromJson, AnimatedSwitcherBuilder()),
  const TramaComponent(t.Hero.fromJson, HeroBuilder()),
  const TramaComponent(t.GestureDetector.fromJson, GestureDetectorBuilder()),
  const TramaComponent(t.PopScope.fromJson, PopScopeBuilder()),
  const TramaComponent(t.Semantics.fromJson, SemanticsBuilder()),
];

/// The components of this group drawn with Material.
List<TramaComponent> interactionMaterial() => const [
  TramaComponent(t.InkWell.fromJson, InkWellBuilder()),
  TramaComponent(t.Tooltip.fromJson, TooltipBuilder()),
];

Curve _curve(
  TramaBuildScope s,
  t.Curve? value, [
  Curve fallback = Curves.linear,
]) => TramaStyle.curve(s.raw(value)) ?? fallback;

/// The builder of `animatedContainer`: Flutter's `AnimatedContainer`;
/// color tokens fall back to [tokens].
final class AnimatedContainerBuilder extends TramaBuilder<t.AnimatedContainer> {
  /// The builder with the fallbacks of [tokens].
  const AnimatedContainerBuilder(this.tokens);

  /// The fallbacks of the color tokens.
  final TokenFallbacks tokens;

  @override
  Widget build(
    BuildContext context,
    t.AnimatedContainer node,
    TramaBuildScope s,
  ) {
    final values = tokens.values(context);
    return AnimatedContainer(
      alignment: TramaStyle.alignment(s.raw(node.alignment)),
      padding: TramaStyle.insets(s.raw(node.padding)),
      color: values.color(s.raw(node.color)),
      decoration: values.decoration(s.raw(node.decoration)),
      foregroundDecoration: values.decoration(s.raw(node.foregroundDecoration)),
      width: s.watch(node.width),
      height: s.watch(node.height),
      constraints: TramaStyle.constraints(s.raw(node.constraints)),
      margin: TramaStyle.insets(s.raw(node.margin)),
      transform: TramaStyle.matrix4(s.raw(node.transform)),
      transformAlignment: TramaStyle.alignment(s.raw(node.transformAlignment)),
      clipBehavior: s.enumOf(node.clipBehavior, Clip.values) ?? Clip.none,
      curve: _curve(s, node.curve),
      duration: node.duration,
      onEnd: s.handler(node.onEnd),
      child: s.child(node.child),
    );
  }
}

/// The builder of `animatedCrossFade`: Flutter's `AnimatedCrossFade`.
final class AnimatedCrossFadeBuilder extends TramaBuilder<t.AnimatedCrossFade> {
  /// The builder.
  const AnimatedCrossFadeBuilder();

  @override
  Widget build(
    BuildContext context,
    t.AnimatedCrossFade node,
    TramaBuildScope s,
  ) => AnimatedCrossFade(
    firstChild: s.child(node.firstChild) ?? const SizedBox.shrink(),
    secondChild: s.child(node.secondChild) ?? const SizedBox.shrink(),
    firstCurve: _curve(s, node.firstCurve),
    secondCurve: _curve(s, node.secondCurve),
    sizeCurve: _curve(s, node.sizeCurve),
    alignment:
        TramaStyle.alignment(s.raw(node.alignment)) ?? Alignment.topCenter,
    crossFadeState:
        s.enumOfValue(node.crossFadeState, CrossFadeState.values) ??
        CrossFadeState.showFirst,
    duration: node.duration,
    reverseDuration: node.reverseDuration,
    excludeBottomFocus: node.excludeBottomFocus ?? true,
    clipBehavior: s.enumOf(node.clipBehavior, Clip.values) ?? Clip.hardEdge,
    onEnd: s.handler(node.onEnd),
  );
}

/// The builder of `animatedOpacity`: Flutter's `AnimatedOpacity`, with the
/// opacity kept between 0 and 1.
final class AnimatedOpacityBuilder extends TramaBuilder<t.AnimatedOpacity> {
  /// The builder.
  const AnimatedOpacityBuilder();

  @override
  Widget build(
    BuildContext context,
    t.AnimatedOpacity node,
    TramaBuildScope s,
  ) => AnimatedOpacity(
    opacity: (s.watch(node.opacity) ?? 1).clamp(0, 1).toDouble(),
    curve: _curve(s, node.curve),
    duration: node.duration,
    onEnd: s.handler(node.onEnd),
    alwaysIncludeSemantics: node.alwaysIncludeSemantics ?? false,
    child: s.child(node.child),
  );
}

/// The builder of `animatedSize`: Flutter's `AnimatedSize`.
final class AnimatedSizeBuilder extends TramaBuilder<t.AnimatedSize> {
  /// The builder.
  const AnimatedSizeBuilder();

  @override
  Widget build(BuildContext context, t.AnimatedSize node, TramaBuildScope s) =>
      AnimatedSize(
        alignment:
            TramaStyle.alignment(s.raw(node.alignment)) ?? Alignment.center,
        curve: _curve(s, node.curve),
        duration: node.duration,
        reverseDuration: node.reverseDuration,
        clipBehavior: s.enumOf(node.clipBehavior, Clip.values) ?? Clip.hardEdge,
        onEnd: s.handler(node.onEnd),
        child: s.child(node.child),
      );
}

/// The builder of `animatedSwitcher`: shows the first visible of its
/// children and fades when it becomes another node (another branch of `if`,
/// or the item of a `for` with a new key).
final class AnimatedSwitcherBuilder extends TramaBuilder<t.AnimatedSwitcher> {
  /// The builder.
  const AnimatedSwitcherBuilder();

  @override
  Widget build(
    BuildContext context,
    t.AnimatedSwitcher node,
    TramaBuildScope s,
  ) {
    final children = s.lazyChildren(node.children);
    return AnimatedSwitcher(
      duration: node.duration,
      reverseDuration: node.reverseDuration,
      switchInCurve: _curve(s, node.switchInCurve),
      switchOutCurve: _curve(s, node.switchOutCurve),
      child: children.length == 0 ? null : children[0],
    );
  }
}

/// The builder of `hero`: Flutter's `Hero`; without `tag`, the `id` of the
/// node is the tag.
final class HeroBuilder extends TramaBuilder<t.Hero> {
  /// The builder.
  const HeroBuilder();

  @override
  Widget build(BuildContext context, t.Hero node, TramaBuildScope s) => Hero(
    tag: s.raw(node.tag) ?? s.id,
    transitionOnUserGestures: node.transitionOnUserGestures ?? false,
    curve: _curve(s, node.curve, Curves.fastOutSlowIn),
    reverseCurve: TramaStyle.curve(s.raw(node.reverseCurve)),
    child: s.child(node.child) ?? const SizedBox.shrink(),
  );
}

/// A callback that fires [event] with the details of the gesture
/// ([gestureDetails]) as `event`, or `null` without steps.
ValueChanged<T>? _details<T extends Object>(
  TramaBuildScope s,
  t.Action? event,
) {
  final handler = s.handlerWith(event);
  return handler == null ? null : (details) => handler(gestureDetails(details));
}

/// The builder of `gestureDetector`: Flutter's `GestureDetector`; every
/// callback of Flutter is an event, with the details of the gesture in
/// `event` ([gestureDetails]).
final class GestureDetectorBuilder extends TramaBuilder<t.GestureDetector> {
  /// The builder.
  const GestureDetectorBuilder();

  @override
  Widget build(
    BuildContext context,
    t.GestureDetector node,
    TramaBuildScope s,
  ) {
    final devices = node.supportedDevices;
    return GestureDetector(
      onTapDown: _details(s, node.onTapDown),
      onTapUp: _details(s, node.onTapUp),
      onTap: s.handler(node.onTap),
      onTapMove: _details(s, node.onTapMove),
      onTapCancel: s.handler(node.onTapCancel),
      onSecondaryTap: s.handler(node.onSecondaryTap),
      onSecondaryTapDown: _details(s, node.onSecondaryTapDown),
      onSecondaryTapUp: _details(s, node.onSecondaryTapUp),
      onSecondaryTapCancel: s.handler(node.onSecondaryTapCancel),
      onTertiaryTapDown: _details(s, node.onTertiaryTapDown),
      onTertiaryTapUp: _details(s, node.onTertiaryTapUp),
      onTertiaryTapCancel: s.handler(node.onTertiaryTapCancel),
      onDoubleTapDown: _details(s, node.onDoubleTapDown),
      onDoubleTap: s.handler(node.onDoubleTap),
      onDoubleTapCancel: s.handler(node.onDoubleTapCancel),
      onLongPressDown: _details(s, node.onLongPressDown),
      onLongPressCancel: s.handler(node.onLongPressCancel),
      onLongPress: s.handler(node.onLongPress),
      onLongPressStart: _details(s, node.onLongPressStart),
      onLongPressMoveUpdate: _details(s, node.onLongPressMoveUpdate),
      onLongPressUp: s.handler(node.onLongPressUp),
      onLongPressEnd: _details(s, node.onLongPressEnd),
      onSecondaryLongPressDown: _details(s, node.onSecondaryLongPressDown),
      onSecondaryLongPressCancel: s.handler(node.onSecondaryLongPressCancel),
      onSecondaryLongPress: s.handler(node.onSecondaryLongPress),
      onSecondaryLongPressStart: _details(s, node.onSecondaryLongPressStart),
      onSecondaryLongPressMoveUpdate: _details(
        s,
        node.onSecondaryLongPressMoveUpdate,
      ),
      onSecondaryLongPressUp: s.handler(node.onSecondaryLongPressUp),
      onSecondaryLongPressEnd: _details(s, node.onSecondaryLongPressEnd),
      onTertiaryLongPressDown: _details(s, node.onTertiaryLongPressDown),
      onTertiaryLongPressCancel: s.handler(node.onTertiaryLongPressCancel),
      onTertiaryLongPress: s.handler(node.onTertiaryLongPress),
      onTertiaryLongPressStart: _details(s, node.onTertiaryLongPressStart),
      onTertiaryLongPressMoveUpdate: _details(
        s,
        node.onTertiaryLongPressMoveUpdate,
      ),
      onTertiaryLongPressUp: s.handler(node.onTertiaryLongPressUp),
      onTertiaryLongPressEnd: _details(s, node.onTertiaryLongPressEnd),
      onVerticalDragDown: _details(s, node.onVerticalDragDown),
      onVerticalDragStart: _details(s, node.onVerticalDragStart),
      onVerticalDragUpdate: _details(s, node.onVerticalDragUpdate),
      onVerticalDragEnd: _details(s, node.onVerticalDragEnd),
      onVerticalDragCancel: s.handler(node.onVerticalDragCancel),
      onHorizontalDragDown: _details(s, node.onHorizontalDragDown),
      onHorizontalDragStart: _details(s, node.onHorizontalDragStart),
      onHorizontalDragUpdate: _details(s, node.onHorizontalDragUpdate),
      onHorizontalDragEnd: _details(s, node.onHorizontalDragEnd),
      onHorizontalDragCancel: s.handler(node.onHorizontalDragCancel),
      onForcePressStart: _details(s, node.onForcePressStart),
      onForcePressPeak: _details(s, node.onForcePressPeak),
      onForcePressUpdate: _details(s, node.onForcePressUpdate),
      onForcePressEnd: _details(s, node.onForcePressEnd),
      onPanDown: _details(s, node.onPanDown),
      onPanStart: _details(s, node.onPanStart),
      onPanUpdate: _details(s, node.onPanUpdate),
      onPanEnd: _details(s, node.onPanEnd),
      onPanCancel: s.handler(node.onPanCancel),
      onScaleStart: _details(s, node.onScaleStart),
      onScaleUpdate: _details(s, node.onScaleUpdate),
      onScaleEnd: _details(s, node.onScaleEnd),
      behavior: s.enumOf(node.behavior, HitTestBehavior.values),
      excludeFromSemantics: node.excludeFromSemantics ?? false,
      dragStartBehavior:
          s.enumOf(node.dragStartBehavior, DragStartBehavior.values) ??
          DragStartBehavior.start,
      trackpadScrollCausesScale: node.trackpadScrollCausesScale ?? false,
      trackpadScrollToScaleFactor:
          TramaStyle.offset(node.trackpadScrollToScaleFactor) ??
          kDefaultTrackpadScrollToScaleFactor,
      supportedDevices: devices == null
          ? null
          : {
              for (final kind in devices)
                ?TramaStyle.enumValue(PointerDeviceKind.values, kind.name),
            },
      child: s.child(node.child),
    );
  }
}

/// The builder of `popScope`: Flutter's `PopScope`;
/// `popInvokedWithResult` gets `{"didPop": ..., "result": ...}`.
final class PopScopeBuilder extends TramaBuilder<t.PopScope> {
  /// The builder.
  const PopScopeBuilder();

  @override
  Widget build(BuildContext context, t.PopScope node, TramaBuildScope s) {
    final invoked = s.handlerWith(node.onPopInvokedWithResult);
    return PopScope<Object?>(
      canPop: s.watch(node.canPop) ?? true,
      onPopInvokedWithResult: invoked == null
          ? null
          : (didPop, result) => invoked({'didPop': didPop, 'result': result}),
      child: s.child(node.child) ?? const SizedBox.shrink(),
    );
  }
}

/// The builder of `semantics`: Flutter's `Semantics`. The flags left out
/// stay unset (`null`), as in Flutter; `setSelection` gets
/// `{"baseOffset": ..., "extentOffset": ...}`, `setText` the text and the
/// cursor moves whether they extend the selection.
final class SemanticsBuilder extends TramaBuilder<t.Semantics> {
  /// The builder.
  const SemanticsBuilder();

  @override
  Widget build(BuildContext context, t.Semantics node, TramaBuildScope s) {
    final setSelection = s.handlerWith(node.onSetSelection);
    final setText = s.handlerWith(node.onSetText);
    final sortKey = node.sortKey;
    final linkUrl = node.linkUrl;
    final controls = node.controlsNodes;
    return Semantics(
      container: node.container ?? false,
      explicitChildNodes: node.explicitChildNodes ?? false,
      excludeSemantics: node.excludeSemantics ?? false,
      blockUserActions: node.blockUserActions ?? false,
      enabled: s.watch(node.enabled),
      checked: s.watch(node.checked),
      mixed: node.mixed,
      selected: s.watch(node.selected),
      toggled: node.toggled,
      button: node.button,
      slider: node.slider,
      keyboardKey: node.keyboardKey,
      link: node.link,
      linkUrl: linkUrl == null ? null : Uri.tryParse(linkUrl),
      header: node.header,
      headingLevel: node.headingLevel,
      textField: node.textField,
      readOnly: s.watch(node.readOnly),
      focusable: node.focusable,
      focused: node.focused,
      accessibilityFocusBlockType: s.enumOf(
        node.accessibilityFocusBlockType,
        AccessibilityFocusBlockType.values,
      ),
      inMutuallyExclusiveGroup: node.inMutuallyExclusiveGroup,
      obscured: node.obscured,
      multiline: node.multiline,
      scopesRoute: node.scopesRoute,
      namesRoute: node.namesRoute,
      hidden: node.hidden,
      image: node.image,
      liveRegion: node.liveRegion,
      expanded: node.expanded,
      isRequired: node.isRequired,
      maxValueLength: node.maxValueLength,
      currentValueLength: node.currentValueLength,
      identifier: node.identifier,
      traversalParentIdentifier: node.traversalParentIdentifier,
      traversalChildIdentifier: node.traversalChildIdentifier,
      label: s.text(node.label),
      value: s.watch(node.value),
      increasedValue: s.text(node.increasedValue),
      decreasedValue: s.text(node.decreasedValue),
      hint: s.text(node.hint),
      tooltip: s.text(node.tooltip),
      onTapHint: s.text(node.onTapHint),
      onLongPressHint: s.text(node.onLongPressHint),
      textDirection: s.enumOf(node.textDirection, TextDirection.values),
      sortKey: sortKey == null ? null : OrdinalSortKey(sortKey),
      onTap: s.handler(node.onTap),
      onLongPress: s.handler(node.onLongPress),
      onScrollLeft: s.handler(node.onScrollLeft),
      onScrollRight: s.handler(node.onScrollRight),
      onScrollUp: s.handler(node.onScrollUp),
      onScrollDown: s.handler(node.onScrollDown),
      onIncrease: s.handler(node.onIncrease),
      onDecrease: s.handler(node.onDecrease),
      onCopy: s.handler(node.onCopy),
      onCut: s.handler(node.onCut),
      onPaste: s.handler(node.onPaste),
      onDismiss: s.handler(node.onDismiss),
      onMoveCursorForwardByCharacter: s.handlerWith(
        node.onMoveCursorForwardByCharacter,
      ),
      onMoveCursorBackwardByCharacter: s.handlerWith(
        node.onMoveCursorBackwardByCharacter,
      ),
      onSetSelection: setSelection == null
          ? null
          : (selection) => setSelection({
              'baseOffset': selection.baseOffset,
              'extentOffset': selection.extentOffset,
            }),
      onSetText: setText,
      onDidGainAccessibilityFocus: s.handler(node.onDidGainAccessibilityFocus),
      onDidLoseAccessibilityFocus: s.handler(node.onDidLoseAccessibilityFocus),
      onFocus: s.handler(node.onFocus),
      onExpand: s.handler(node.onExpand),
      onCollapse: s.handler(node.onCollapse),
      role: s.enumOf(node.role, SemanticsRole.values),
      controlsNodes: controls,
      validationResult:
          s.enumOf(node.validationResult, SemanticsValidationResult.values) ??
          SemanticsValidationResult.none,
      hitTestBehavior: s.enumOf(
        node.hitTestBehavior,
        SemanticsHitTestBehavior.values,
      ),
      inputType: s.enumOf(node.inputType, SemanticsInputType.values),
      localeForSubtree: localeOf(node.localeForSubtree),
      minValue: node.minValue,
      maxValue: node.maxValue,
      child: s.child(node.child),
    );
  }
}

/// The builder of `inkWell`: Flutter's `InkWell`; every callback of Flutter
/// is an event, with the details of the gesture in `event`, and
/// `requestFocus` and `unfocus` are its methods.
final class InkWellBuilder extends TramaBuilder<t.InkWell> {
  /// The builder.
  const InkWellBuilder();

  @override
  Widget build(BuildContext context, t.InkWell node, TramaBuildScope s) {
    final values = materialValuesOf(context);
    return InkWell(
      onTap: s.handler(node.onTap),
      onDoubleTap: s.handler(node.onDoubleTap),
      onLongPress: s.handler(node.onLongPress),
      onLongPressUp: s.handler(node.onLongPressUp),
      onTapDown: _details<TapDownDetails>(s, node.onTapDown),
      onTapUp: _details<TapUpDetails>(s, node.onTapUp),
      onTapCancel: s.handler(node.onTapCancel),
      onSecondaryTap: s.handler(node.onSecondaryTap),
      onSecondaryTapUp: _details<TapUpDetails>(s, node.onSecondaryTapUp),
      onSecondaryTapDown: _details<TapDownDetails>(s, node.onSecondaryTapDown),
      onSecondaryTapCancel: s.handler(node.onSecondaryTapCancel),
      onTertiaryTapUp: _details<TapUpDetails>(s, node.onTertiaryTapUp),
      onTertiaryTapDown: _details<TapDownDetails>(s, node.onTertiaryTapDown),
      onTertiaryTapCancel: s.handler(node.onTertiaryTapCancel),
      onHighlightChanged: s.handlerWith(node.onHighlightChanged),
      onHover: s.handlerWith(node.onHover),
      focusColor: values.color(s.raw(node.focusColor)),
      hoverColor: values.color(s.raw(node.hoverColor)),
      highlightColor: values.color(s.raw(node.highlightColor)),
      overlayColor: _statesOf(s.raw(node.overlayColor), values.color),
      splashColor: values.color(s.raw(node.splashColor)),
      radius: node.radius,
      borderRadius: switch (TramaStyle.borderRadius(s.raw(node.borderRadius))) {
        final BorderRadius radius => radius,
        _ => null,
      },
      customBorder: values.shape(s.raw(node.customBorder)),
      enableFeedback: node.enableFeedback ?? true,
      excludeFromSemantics: node.excludeFromSemantics ?? false,
      focusNode: focusNodeOf(s),
      canRequestFocus: node.canRequestFocus ?? true,
      onFocusChange: s.handlerWith(node.onFocusChange),
      autofocus: node.autofocus ?? false,
      hoverDuration: node.hoverDuration,
      child: s.child(node.child),
    );
  }
}

/// The builder of `tooltip`: Flutter's `Tooltip`, with `message` or the
/// `textSpan` node of the slot `richMessage`.
final class TooltipBuilder extends TramaBuilder<t.Tooltip> {
  /// The builder.
  const TooltipBuilder();

  @override
  Widget build(BuildContext context, t.Tooltip node, TramaBuildScope s) {
    final values = materialValuesOf(context);
    final rich = node.richMessage;
    final spans = rich == null
        ? const <TramaItem<t.TextSpan>>[]
        : s.items<t.TextSpan>([rich]);
    return Tooltip(
      message: spans.isEmpty ? s.text(node.message) : null,
      richMessage: spans.isEmpty
          ? null
          : _spanOf(
              spans.first.node,
              spans.first.scope,
              values,
              _recognizersOf(s),
              '0',
            ),
      constraints: TramaStyle.constraints(s.raw(node.constraints)),
      padding: TramaStyle.insets(s.raw(node.padding)),
      margin: TramaStyle.insets(s.raw(node.margin)),
      verticalOffset: node.verticalOffset,
      preferBelow: node.preferBelow,
      excludeFromSemantics: node.excludeFromSemantics,
      decoration: values.decoration(s.raw(node.decoration)),
      textStyle: values.textStyle(s.raw(node.textStyle)),
      textAlign: s.enumOfValue(node.textAlign, TextAlign.values),
      waitDuration: node.waitDuration,
      showDuration: node.showDuration,
      exitDuration: node.exitDuration,
      enableTapToDismiss: node.enableTapToDismiss ?? true,
      triggerMode: s.enumOf(node.triggerMode, TooltipTriggerMode.values),
      enableFeedback: node.enableFeedback,
      onTriggered: s.handler(node.onTriggered),
      ignorePointer: node.ignorePointer,
      child: s.child(node.child),
    );
  }
}

/// A `WidgetStateProperty` written as one value for every state, or as a
/// map by state (`default`, `pressed`, `hovered`, `focused`, `disabled`,
/// `selected`, `error`), each value read with [read].
WidgetStateProperty<T?>? _statesOf<T>(Object? raw, T? Function(Object?) read) {
  if (raw == null) return null;
  if (!StatesType.isStateMap(raw)) {
    final value = read(raw);
    return value == null ? null : WidgetStatePropertyAll<T?>(value);
  }
  final map = raw as Map;
  final fallback = read(map['default']);
  return WidgetStateProperty.resolveWith((current) {
    for (final (state, name) in const [
      (WidgetState.disabled, 'disabled'),
      (WidgetState.error, 'error'),
      (WidgetState.pressed, 'pressed'),
      (WidgetState.hovered, 'hovered'),
      (WidgetState.focused, 'focused'),
      (WidgetState.selected, 'selected'),
    ]) {
      if (current.contains(state) && map.containsKey(name)) {
        return read(map[name]);
      }
    }
    return fallback;
  });
}

/// The `TextSpan` of [node] read in [s], with its children and their taps:
/// the `richMessage` of a `tooltip`.
TextSpan _spanOf(
  t.TextSpan node,
  TramaBuildScope s,
  TramaValues values,
  _Recognizers recognizers,
  String path,
) {
  final children = s.items<t.TextSpan>(node.children);
  final tap = s.handler(node.onTap);
  final enter = s.handlerWith(node.onEnter);
  final exit = s.handlerWith(node.onExit);
  return TextSpan(
    text: s.text(node.text),
    style: values.textStyle(s.raw(node.style)),
    semanticsLabel: s.text(node.semanticsLabel),
    semanticsIdentifier: node.semanticsIdentifier,
    locale: localeOf(node.locale),
    spellOut: node.spellOut,
    recognizer: tap == null ? null : recognizers.tap(path, tap),
    onEnter: enter == null ? null : (event) => enter(_pointer(event)),
    onExit: exit == null ? null : (event) => exit(_pointer(event)),
    children: [
      for (var i = 0; i < children.length; i++)
        _spanOf(
          children[i].node,
          children[i].scope,
          values,
          recognizers,
          '$path/$i',
        ),
    ],
  );
}

Map<String, Object?> _pointer(PointerEvent event) => {
  'position': [event.position.dx, event.position.dy],
  'localPosition': [event.localPosition.dx, event.localPosition.dy],
  'kind': event.kind.name,
};

_Recognizers _recognizersOf(TramaBuildScope s) {
  final recognizers = s.keep(
    'recognizers',
    _Recognizers.new,
    dispose: (recognizers) => recognizers.dispose(),
  );
  recognizers.start();
  return recognizers;
}

/// The `TapGestureRecognizer`s of the spans of a message, kept by the path
/// of each span; those no span uses anymore are disposed after the frame.
final class _Recognizers {
  Map<String, TapGestureRecognizer> _current = {};
  Map<String, TapGestureRecognizer> _previous = {};
  bool _scheduled = false;

  void start() {
    _previous = {..._previous, ..._current};
    _current = {};
    if (_scheduled) return;
    _scheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      for (final recognizer in _previous.values) {
        recognizer.dispose();
      }
      _previous = {};
    });
  }

  TapGestureRecognizer tap(String path, VoidCallback onTap) {
    final recognizer =
        _current[path] ?? _previous.remove(path) ?? TapGestureRecognizer();
    _current[path] = recognizer..onTap = onTap;
    return recognizer;
  }

  void dispose() {
    for (final recognizer in [..._current.values, ..._previous.values]) {
      recognizer.dispose();
    }
    _current = {};
    _previous = {};
  }
}
