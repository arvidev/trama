// Group (h) of the component split: surfaces, dialogs and progress. The
// builders of the group live here; their nodes in
// packages/trama/lib/src/nodes/surfaces.dart.

import 'dart:ui' show SemanticsRole;

import 'package:material_ui/material_ui.dart';
import 'package:trama/widgets.dart' as t;
import 'package:trama_flutter/trama_flutter.dart';

import '../material/material_components.dart' show materialValuesOf;
import '../material/material_presenters.dart' show SnackBarRequest;
import 'support.dart';

/// The components of this group drawn without Material, with the
/// fallbacks of [tokens].
List<TramaComponent> surfaceWidgets(TokenFallbacks tokens) => const [];

/// The components of this group drawn with Material.
List<TramaComponent> surfaceMaterial() => const [
  TramaComponent(t.Card.fromJson, CardBuilder()),
  TramaComponent(t.Divider.fromJson, DividerBuilder()),
  TramaComponent(t.ExpansionTile.fromJson, ExpansionTileBuilder()),
  TramaComponent(t.ListTile.fromJson, ListTileBuilder()),
  TramaComponent(t.VerticalDivider.fromJson, VerticalDividerBuilder()),
  TramaComponent(t.AlertDialog.fromJson, AlertDialogBuilder()),
  TramaComponent(t.Dialog.fromJson, DialogBuilder()),
  TramaComponent(t.SimpleDialog.fromJson, SimpleDialogBuilder()),
  TramaComponent(t.SimpleDialogOption.fromJson, SimpleDialogOptionBuilder()),
  TramaComponent(t.SnackBar.fromJson, SnackBarBuilder()),
  TramaComponent(t.SnackBarAction.fromJson, SnackBarActionBuilder()),
  TramaComponent(
    t.CircularProgressIndicator.fromJson,
    CircularProgressIndicatorBuilder(),
  ),
  TramaComponent(
    t.LinearProgressIndicator.fromJson,
    LinearProgressIndicatorBuilder(),
  ),
];

/// The `VisualDensity` named by [value].
VisualDensity? _visualDensity(String? value) => switch (value) {
  'standard' => VisualDensity.standard,
  'comfortable' => VisualDensity.comfortable,
  'compact' => VisualDensity.compact,
  'adaptivePlatformDensity' => VisualDensity.adaptivePlatformDensity,
  _ => null,
};

/// The builder of `card`, with the variants `filled` and `outlined`.
final class CardBuilder extends TramaBuilder<t.Card> {
  /// The builder.
  const CardBuilder();

  @override
  Widget build(BuildContext context, t.Card node, TramaBuildScope s) {
    final values = materialValuesOf(context);
    final create = switch (node.variant) {
      'filled' => Card.filled,
      'outlined' => Card.outlined,
      _ => Card.new,
    };
    return create(
      color: values.color(s.raw(node.color)),
      shadowColor: values.color(s.raw(node.shadowColor)),
      surfaceTintColor: values.color(s.raw(node.surfaceTintColor)),
      elevation: node.elevation,
      shape: values.shape(s.raw(node.shape)),
      borderOnForeground: node.borderOnForeground ?? true,
      margin: TramaStyle.insets(s.raw(node.margin)),
      clipBehavior: s.enumOf(node.clipBehavior, Clip.values),
      semanticContainer: node.semanticContainer ?? true,
      child: s.child(node.child),
    );
  }
}

/// The builder of `divider`.
final class DividerBuilder extends TramaBuilder<t.Divider> {
  /// The builder.
  const DividerBuilder();

  @override
  Widget build(BuildContext context, t.Divider node, TramaBuildScope s) =>
      Divider(
        height: node.height,
        thickness: node.thickness,
        indent: node.indent,
        endIndent: node.endIndent,
        color: materialValuesOf(context).color(s.raw(node.color)),
        radius: TramaStyle.borderRadius(s.raw(node.radius)),
      );
}

/// The builder of `verticalDivider`.
final class VerticalDividerBuilder extends TramaBuilder<t.VerticalDivider> {
  /// The builder.
  const VerticalDividerBuilder();

  @override
  Widget build(
    BuildContext context,
    t.VerticalDivider node,
    TramaBuildScope s,
  ) => VerticalDivider(
    width: node.width,
    thickness: node.thickness,
    indent: node.indent,
    endIndent: node.endIndent,
    color: materialValuesOf(context).color(s.raw(node.color)),
    radius: TramaStyle.borderRadius(s.raw(node.radius)),
  );
}

/// The builder of `expansionTile`: with `bind`, the tile opens and closes
/// with the state and writes whether it is open; `expand` and `collapse`
/// are its methods.
final class ExpansionTileBuilder extends TramaBuilder<t.ExpansionTile> {
  /// The builder.
  const ExpansionTileBuilder();

  @override
  Widget build(BuildContext context, t.ExpansionTile node, TramaBuildScope s) {
    final values = materialValuesOf(context);
    final binding = s.binding(node.bind);
    final changed = s.handlerWith(node.onExpansionChanged);
    final expansion = s.keep(
      'expansion',
      _Expansion.new,
      dispose: (expansion) => expansion.dispose(),
    );
    final controller = expansion.controller;
    s.expose({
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
      leading: s.child(node.leading),
      title: s.child(node.title) ?? const SizedBox.shrink(),
      subtitle: s.child(node.subtitle),
      onExpansionChanged: (value) {
        binding?.set(value);
        changed?.call(value);
      },
      trailing: s.child(node.trailing),
      showTrailingIcon: node.showTrailingIcon ?? true,
      initiallyExpanded: expanded ?? node.initiallyExpanded ?? false,
      maintainState: node.maintainState ?? false,
      tilePadding: TramaStyle.insets(s.raw(node.tilePadding)),
      expandedCrossAxisAlignment: s.enumOfValue(
        node.expandedCrossAxisAlignment,
        CrossAxisAlignment.values,
      ),
      expandedAlignment: TramaStyle.alignment(s.raw(node.expandedAlignment)),
      childrenPadding: TramaStyle.insets(s.raw(node.childrenPadding)),
      backgroundColor: values.color(s.raw(node.backgroundColor)),
      collapsedBackgroundColor: values.color(
        s.raw(node.collapsedBackgroundColor),
      ),
      textColor: values.color(s.raw(node.textColor)),
      collapsedTextColor: values.color(s.raw(node.collapsedTextColor)),
      iconColor: values.color(s.raw(node.iconColor)),
      collapsedIconColor: values.color(s.raw(node.collapsedIconColor)),
      shape: values.shape(s.raw(node.shape)),
      collapsedShape: values.shape(s.raw(node.collapsedShape)),
      clipBehavior: s.enumOf(node.clipBehavior, Clip.values),
      controlAffinity: s.enumOf(
        node.controlAffinity,
        ListTileControlAffinity.values,
      ),
      dense: node.dense,
      splashColor: values.color(s.raw(node.splashColor)),
      visualDensity: _visualDensity(node.visualDensity?.name),
      minTileHeight: node.minTileHeight,
      enableFeedback: node.enableFeedback ?? true,
      enabled: s.watch(node.enabled) ?? true,
      expansionAnimationStyle: TramaStyle.animationStyle(
        s.raw(node.expansionAnimationStyle),
      ),
      internalAddSemanticForOnTap: node.internalAddSemanticForOnTap ?? false,
      children: s.children(node.children),
    );
  }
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

/// The builder of `listTile`; `requestFocus` and `unfocus` are its
/// methods.
final class ListTileBuilder extends TramaBuilder<t.ListTile> {
  /// The builder.
  const ListTileBuilder();

  @override
  Widget build(BuildContext context, t.ListTile node, TramaBuildScope s) {
    final values = materialValuesOf(context);
    return ListTile(
      leading: s.child(node.leading),
      title: s.child(node.title),
      subtitle: s.child(node.subtitle),
      trailing: s.child(node.trailing),
      isThreeLine: node.isThreeLine,
      dense: node.dense,
      visualDensity: _visualDensity(node.visualDensity?.name),
      shape: values.shape(s.raw(node.shape)),
      style: s.enumOfValue(node.style, ListTileStyle.values),
      selectedColor: values.color(s.raw(node.selectedColor)),
      iconColor: values.color(s.raw(node.iconColor)),
      textColor: values.color(s.raw(node.textColor)),
      titleTextStyle: values.textStyle(s.raw(node.titleTextStyle)),
      subtitleTextStyle: values.textStyle(s.raw(node.subtitleTextStyle)),
      leadingAndTrailingTextStyle: values.textStyle(
        s.raw(node.leadingAndTrailingTextStyle),
      ),
      contentPadding: TramaStyle.insets(s.raw(node.contentPadding)),
      enabled: s.watch(node.enabled) ?? true,
      onTap: s.handler(node.onTap),
      onLongPress: s.handler(node.onLongPress),
      onFocusChange: s.handlerWith(node.onFocusChange),
      selected: s.watch(node.selected) ?? false,
      focusColor: values.color(s.raw(node.focusColor)),
      hoverColor: values.color(s.raw(node.hoverColor)),
      splashColor: values.color(s.raw(node.splashColor)),
      focusNode: focusNodeOf(s),
      autofocus: node.autofocus ?? false,
      tileColor: values.color(s.raw(node.tileColor)),
      selectedTileColor: values.color(s.raw(node.selectedTileColor)),
      enableFeedback: node.enableFeedback,
      horizontalTitleGap: node.horizontalTitleGap,
      minVerticalPadding: node.minVerticalPadding,
      minLeadingWidth: node.minLeadingWidth,
      minTileHeight: node.minTileHeight,
      titleAlignment: s.enumOf(
        node.titleAlignment,
        ListTileTitleAlignment.values,
      ),
      internalAddSemanticForOnTap: node.internalAddSemanticForOnTap ?? true,
    );
  }
}

/// The builder of `dialog`, drawn in place or as the content of
/// `showDialog`, with the variant `fullscreen`.
final class DialogBuilder extends TramaBuilder<t.Dialog> {
  /// The builder.
  const DialogBuilder();

  @override
  Widget build(BuildContext context, t.Dialog node, TramaBuildScope s) {
    final values = materialValuesOf(context);
    final backgroundColor = values.color(s.raw(node.backgroundColor));
    final duration = node.insetAnimationDuration;
    final curve = TramaStyle.curve(s.raw(node.insetAnimationCurve));
    final role =
        s.enumOf(node.semanticsRole, SemanticsRole.values) ??
        SemanticsRole.dialog;
    final child = s.child(node.child);
    if (node.variant == 'fullscreen') {
      return Dialog.fullscreen(
        backgroundColor: backgroundColor,
        insetAnimationDuration: duration ?? Duration.zero,
        insetAnimationCurve: curve ?? Curves.decelerate,
        semanticsRole: role,
        child: child,
      );
    }
    return Dialog(
      backgroundColor: backgroundColor,
      elevation: node.elevation,
      shadowColor: values.color(s.raw(node.shadowColor)),
      surfaceTintColor: values.color(s.raw(node.surfaceTintColor)),
      insetAnimationDuration: duration ?? const Duration(milliseconds: 100),
      insetAnimationCurve: curve ?? Curves.decelerate,
      insetPadding: TramaStyle.insets(s.raw(node.insetPadding)),
      clipBehavior: s.enumOf(node.clipBehavior, Clip.values),
      shape: values.shape(s.raw(node.shape)),
      alignment: TramaStyle.alignment(s.raw(node.alignment)),
      semanticsRole: role,
      constraints: TramaStyle.constraints(s.raw(node.constraints)),
      child: child,
    );
  }
}

/// The builder of `simpleDialog`, drawn in place or as the content of
/// `showDialog`.
final class SimpleDialogBuilder extends TramaBuilder<t.SimpleDialog> {
  /// The builder.
  const SimpleDialogBuilder();

  @override
  Widget build(BuildContext context, t.SimpleDialog node, TramaBuildScope s) {
    final values = materialValuesOf(context);
    return SimpleDialog(
      title: s.child(node.title),
      titlePadding:
          TramaStyle.insets(s.raw(node.titlePadding)) ??
          const EdgeInsets.fromLTRB(24, 24, 24, 0),
      titleTextStyle: values.textStyle(s.raw(node.titleTextStyle)),
      contentPadding:
          TramaStyle.insets(s.raw(node.contentPadding)) ??
          const EdgeInsets.fromLTRB(0, 12, 0, 16),
      contentTextStyle: values.textStyle(s.raw(node.contentTextStyle)),
      backgroundColor: values.color(s.raw(node.backgroundColor)),
      elevation: node.elevation,
      shadowColor: values.color(s.raw(node.shadowColor)),
      surfaceTintColor: values.color(s.raw(node.surfaceTintColor)),
      semanticLabel: s.text(node.semanticLabel),
      insetPadding: TramaStyle.insets(s.raw(node.insetPadding)),
      clipBehavior: s.enumOf(node.clipBehavior, Clip.values),
      shape: values.shape(s.raw(node.shape)),
      alignment: TramaStyle.alignment(s.raw(node.alignment)),
      constraints: TramaStyle.constraints(s.raw(node.constraints)),
      children: s.children(node.children),
    );
  }
}

/// The builder of `simpleDialogOption`.
final class SimpleDialogOptionBuilder
    extends TramaBuilder<t.SimpleDialogOption> {
  /// The builder.
  const SimpleDialogOptionBuilder();

  @override
  Widget build(
    BuildContext context,
    t.SimpleDialogOption node,
    TramaBuildScope s,
  ) => SimpleDialogOption(
    onPressed: s.handler(node.onPressed),
    padding: TramaStyle.insets(s.raw(node.padding)),
    child: s.child(node.child),
  );
}

/// The builder of `snackBar`: the `snackBarAction` node of the slot
/// `action` is read as data. Shown by `showSnackBar`, it hands the
/// `SnackBar` to the `ScaffoldMessenger`; anywhere else it draws it in
/// place, fully shown.
final class SnackBarBuilder extends TramaBuilder<t.SnackBar> {
  /// The builder.
  const SnackBarBuilder();

  @override
  Widget build(BuildContext context, t.SnackBar node, TramaBuildScope s) {
    final values = materialValuesOf(context);
    final actions = s.items<t.SnackBarAction>([?node.action]);
    final request = SnackBarRequest.maybeOf(context);
    final bar = SnackBar(
      content: s.child(node.content) ?? const SizedBox.shrink(),
      backgroundColor: values.color(s.raw(node.backgroundColor)),
      elevation: node.elevation,
      margin: TramaStyle.insets(s.raw(node.margin)),
      padding: TramaStyle.insets(s.raw(node.padding)),
      width: node.width,
      shape: values.shape(s.raw(node.shape)),
      hitTestBehavior: s.enumOf(node.hitTestBehavior, HitTestBehavior.values),
      behavior: s.enumOf(node.behavior, SnackBarBehavior.values),
      action: actions.isEmpty ? null : _snackBarActionOf(actions.first, values),
      actionOverflowThreshold: node.actionOverflowThreshold,
      showCloseIcon: node.showCloseIcon,
      closeIconColor: values.color(s.raw(node.closeIconColor)),
      duration: node.duration ?? const Duration(milliseconds: 4000),
      persist: node.persist,
      onVisible: s.handler(node.onVisible),
      animation: request == null ? kAlwaysCompleteAnimation : null,
      dismissDirection: s.enumOf(
        node.dismissDirection,
        DismissDirection.values,
      ),
      clipBehavior: s.enumOf(node.clipBehavior, Clip.values) ?? Clip.hardEdge,
    );
    if (request == null) return bar;
    request.deliver(bar);
    return const SizedBox.shrink();
  }
}

/// The `SnackBarAction` of the `snackBarAction` node [item], read as the
/// data of its `snackBar`.
SnackBarAction _snackBarActionOf(
  TramaItem<t.SnackBarAction> item,
  TramaValues values,
) {
  final s = item.scope;
  final node = item.node;
  return SnackBarAction(
    textColor: values.color(s.raw(node.textColor)),
    disabledTextColor: values.color(s.raw(node.disabledTextColor)),
    backgroundColor: values.color(s.raw(node.backgroundColor)),
    disabledBackgroundColor: values.color(
      s.raw(node.disabledBackgroundColor),
    ),
    label: s.text(node.label) ?? '',
    onPressed: s.handler(node.onPressed) ?? () {},
  );
}

/// The builder of `snackBarAction` drawn on its own: pressing it closes the
/// snack bar that holds it, as in Flutter.
final class SnackBarActionBuilder extends TramaBuilder<t.SnackBarAction> {
  /// The builder.
  const SnackBarActionBuilder();

  @override
  Widget build(
    BuildContext context,
    t.SnackBarAction node,
    TramaBuildScope s,
  ) {
    final values = materialValuesOf(context);
    return SnackBarAction(
      textColor: values.color(s.raw(node.textColor)),
      disabledTextColor: values.color(s.raw(node.disabledTextColor)),
      backgroundColor: values.color(s.raw(node.backgroundColor)),
      disabledBackgroundColor: values.color(
        s.raw(node.disabledBackgroundColor),
      ),
      label: s.text(node.label) ?? '',
      onPressed: s.handler(node.onPressed) ?? () {},
    );
  }
}

/// The builder of `circularProgressIndicator`, with the variant
/// `adaptive` (`CircularProgressIndicator.adaptive`, without `color`: the
/// `CupertinoActivityIndicator` on iOS and macOS).
final class CircularProgressIndicatorBuilder
    extends TramaBuilder<t.CircularProgressIndicator> {
  /// The builder.
  const CircularProgressIndicatorBuilder();

  @override
  Widget build(
    BuildContext context,
    t.CircularProgressIndicator node,
    TramaBuildScope s,
  ) {
    final values = materialValuesOf(context);
    final value = s.watch(node.value);
    final backgroundColor = values.color(s.raw(node.backgroundColor));
    final strokeWidth = node.strokeWidth;
    final strokeAlign = node.strokeAlign;
    final semanticsLabel = s.text(node.semanticsLabel);
    final semanticsValue = s.text(node.semanticsValue);
    final strokeCap = s.enumOf(node.strokeCap, StrokeCap.values);
    final constraints = TramaStyle.constraints(s.raw(node.constraints));
    final trackGap = node.trackGap;
    final padding = TramaStyle.insets(s.raw(node.padding));
    if (node.variant == 'adaptive') {
      return CircularProgressIndicator.adaptive(
        value: value,
        backgroundColor: backgroundColor,
        strokeWidth: strokeWidth,
        strokeAlign: strokeAlign,
        semanticsLabel: semanticsLabel,
        semanticsValue: semanticsValue,
        strokeCap: strokeCap,
        constraints: constraints,
        trackGap: trackGap,
        padding: padding,
      );
    }
    return CircularProgressIndicator(
      value: value,
      backgroundColor: backgroundColor,
      color: values.color(s.raw(node.color)),
      strokeWidth: strokeWidth,
      strokeAlign: strokeAlign,
      semanticsLabel: semanticsLabel,
      semanticsValue: semanticsValue,
      strokeCap: strokeCap,
      constraints: constraints,
      trackGap: trackGap,
      padding: padding,
    );
  }
}

/// The builder of `linearProgressIndicator`.
final class LinearProgressIndicatorBuilder
    extends TramaBuilder<t.LinearProgressIndicator> {
  /// The builder.
  const LinearProgressIndicatorBuilder();

  @override
  Widget build(
    BuildContext context,
    t.LinearProgressIndicator node,
    TramaBuildScope s,
  ) {
    final values = materialValuesOf(context);
    return LinearProgressIndicator(
      value: s.watch(node.value),
      backgroundColor: values.color(s.raw(node.backgroundColor)),
      color: values.color(s.raw(node.color)),
      minHeight: node.minHeight,
      semanticsLabel: s.text(node.semanticsLabel),
      semanticsValue: s.text(node.semanticsValue),
      borderRadius: TramaStyle.borderRadius(s.raw(node.borderRadius)),
      stopIndicatorColor: values.color(s.raw(node.stopIndicatorColor)),
      stopIndicatorRadius: node.stopIndicatorRadius,
      trackGap: node.trackGap,
    );
  }
}

/// The builder of `alertDialog`, drawn in place or as the content of
/// `showDialog`, with the variant `adaptive` (`AlertDialog.adaptive`: the
/// `CupertinoAlertDialog` on iOS and macOS, which shows only the title,
/// the content and the actions, with `insetAnimationDuration` and
/// `insetAnimationCurve`).
final class AlertDialogBuilder extends TramaBuilder<t.AlertDialog> {
  /// The builder.
  const AlertDialogBuilder();

  @override
  Widget build(BuildContext context, t.AlertDialog node, TramaBuildScope s) {
    final values = materialValuesOf(context);
    final icon = s.child(node.icon);
    final iconPadding = TramaStyle.insets(s.raw(node.iconPadding));
    final iconColor = values.color(s.raw(node.iconColor));
    final title = s.child(node.title);
    final titlePadding = TramaStyle.insets(s.raw(node.titlePadding));
    final titleTextStyle = values.textStyle(s.raw(node.titleTextStyle));
    final content = s.child(node.content);
    final contentPadding = TramaStyle.insets(s.raw(node.contentPadding));
    final contentTextStyle = values.textStyle(s.raw(node.contentTextStyle));
    final actions = nonEmpty(s.children(node.actions ?? const []));
    final actionsPadding = TramaStyle.insets(s.raw(node.actionsPadding));
    final actionsAlignment = s.enumOfValue(
      node.actionsAlignment,
      MainAxisAlignment.values,
    );
    final actionsOverflowAlignment = s.enumOf(
      node.actionsOverflowAlignment,
      OverflowBarAlignment.values,
    );
    final actionsOverflowDirection = s.enumOf(
      node.actionsOverflowDirection,
      VerticalDirection.values,
    );
    final actionsOverflowButtonSpacing = node.actionsOverflowButtonSpacing;
    final buttonPadding = TramaStyle.insets(s.raw(node.buttonPadding));
    final backgroundColor = values.color(s.raw(node.backgroundColor));
    final elevation = node.elevation;
    final shadowColor = values.color(s.raw(node.shadowColor));
    final surfaceTintColor = values.color(s.raw(node.surfaceTintColor));
    final semanticLabel = s.text(node.semanticLabel);
    final insetPadding = TramaStyle.insets(s.raw(node.insetPadding));
    final clipBehavior = s.enumOf(node.clipBehavior, Clip.values);
    final shape = values.shape(s.raw(node.shape));
    final alignment = TramaStyle.alignment(s.raw(node.alignment));
    final constraints = TramaStyle.constraints(s.raw(node.constraints));
    final scrollable = node.scrollable ?? false;
    if (node.variant == 'adaptive') {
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
        clipBehavior: clipBehavior,
        shape: shape,
        alignment: alignment,
        constraints: constraints,
        insetPadding:
            insetPadding ??
            DialogTheme.of(context).insetPadding ??
            const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
        scrollable: scrollable,
        insetAnimationDuration:
            node.insetAnimationDuration ?? const Duration(milliseconds: 100),
        insetAnimationCurve:
            TramaStyle.curve(s.raw(node.insetAnimationCurve)) ??
            Curves.decelerate,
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
}
