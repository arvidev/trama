// Group (e) of the component split: buttons and chips. The builders of the
// group live here; their nodes in packages/trama/lib/src/nodes/buttons.dart.

import 'package:material_ui/material_ui.dart';
import 'package:trama/widgets.dart' as t;
import 'package:trama_flutter/trama_flutter.dart';

import '../material/material_components.dart'
    show buttonStyleOf, materialValuesOf;
import 'support.dart';

/// The components of this group drawn without Material, with the
/// fallbacks of [tokens].
List<TramaComponent> buttonWidgets(TokenFallbacks tokens) => const [];

/// The components of this group drawn with Material.
List<TramaComponent> buttonMaterial() => const [
  TramaComponent(t.ElevatedButton.fromJson, ElevatedButtonBuilder()),
  TramaComponent(t.FilledButton.fromJson, FilledButtonBuilder()),
  TramaComponent(
    t.FloatingActionButton.fromJson,
    FloatingActionButtonBuilder(),
  ),
  TramaComponent(t.IconButton.fromJson, IconButtonBuilder()),
  TramaComponent(t.OutlinedButton.fromJson, OutlinedButtonBuilder()),
  TramaComponent(t.PopupMenuButton.fromJson, PopupMenuButtonBuilder()),
  TramaComponent(t.PopupMenuDivider.fromJson, PopupMenuDividerBuilder()),
  TramaComponent(t.PopupMenuItem.fromJson, PopupMenuItemBuilder()),
  TramaComponent(t.SegmentedButton.fromJson, SegmentedButtonBuilder()),
  TramaComponent(t.ButtonSegment.fromJson, ButtonSegmentBuilder()),
  TramaComponent(t.TextButton.fromJson, TextButtonBuilder()),
  TramaComponent(t.ActionChip.fromJson, ActionChipBuilder()),
  TramaComponent(t.Chip.fromJson, ChipBuilder()),
  TramaComponent(t.ChoiceChip.fromJson, ChoiceChipBuilder()),
  TramaComponent(t.FilterChip.fromJson, FilterChipBuilder()),
  TramaComponent(t.InputChip.fromJson, InputChipBuilder()),
];

/// What the buttons of Material share: the callbacks (`null` with
/// `enabled: false`, as Flutter disables a button without `onPressed`),
/// the style, the focus and the parts of the `icon` variants.
typedef _ButtonParts = ({
  VoidCallback? onPressed,
  VoidCallback? onLongPress,
  ValueChanged<Object?>? onHover,
  ValueChanged<Object?>? onFocusChange,
  ButtonStyle? style,
  FocusNode focusNode,
  bool autofocus,
  Clip? clipBehavior,
  IconAlignment? iconAlignment,
  Widget? icon,
  Widget label,
  Widget? child,
});

_ButtonParts _buttonParts(
  BuildContext context,
  TramaBuildScope s, {
  required t.Value<bool>? enabled,
  required t.Action? onPressed,
  required t.Action? onLongPress,
  required t.Action? onHover,
  required t.Action? onFocusChange,
  required t.ButtonStyle? style,
  required bool? autofocus,
  required t.Clip? clipBehavior,
  required t.IconAlignment? iconAlignment,
  required t.Widget? icon,
  required t.Widget? label,
  required t.Widget? child,
}) {
  final isEnabled = s.watch(enabled) ?? true;
  return (
    onPressed: isEnabled ? s.handler(onPressed) : null,
    onLongPress: isEnabled ? s.handler(onLongPress) : null,
    onHover: s.handlerWith(onHover),
    onFocusChange: s.handlerWith(onFocusChange),
    style: buttonStyleOf(materialValuesOf(context), s.raw(style)),
    focusNode: focusNodeOf(s),
    autofocus: autofocus ?? false,
    clipBehavior: s.enumOf(clipBehavior, Clip.values),
    iconAlignment: s.enumOf(iconAlignment, IconAlignment.values),
    icon: s.child(icon),
    label: s.child(label) ?? const SizedBox.shrink(),
    child: s.child(child),
  );
}

/// The builder of `elevatedButton`, with the variant `icon`.
/// `enabled: false` gives Flutter `null` callbacks, which draws the button
/// disabled; `requestFocus` and `unfocus` are its methods.
final class ElevatedButtonBuilder extends TramaBuilder<t.ElevatedButton> {
  /// The builder.
  const ElevatedButtonBuilder();

  @override
  Widget build(BuildContext context, t.ElevatedButton node, TramaBuildScope s) {
    final b = _buttonParts(
      context,
      s,
      enabled: node.enabled,
      onPressed: node.onPressed,
      onLongPress: node.onLongPress,
      onHover: node.onHover,
      onFocusChange: node.onFocusChange,
      style: node.style,
      autofocus: node.autofocus,
      clipBehavior: node.clipBehavior,
      iconAlignment: node.iconAlignment,
      icon: node.icon,
      label: node.label,
      child: node.child,
    );
    final selected = s.watch(node.isSelected);
    return node.variant == 'icon'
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
}

/// The builder of `filledButton`, with the variants `icon`, `tonal` and
/// `tonalIcon`. `enabled: false` gives Flutter `null` callbacks, which
/// draws the button disabled; `requestFocus` and `unfocus` are its
/// methods.
final class FilledButtonBuilder extends TramaBuilder<t.FilledButton> {
  /// The builder.
  const FilledButtonBuilder();

  @override
  Widget build(BuildContext context, t.FilledButton node, TramaBuildScope s) {
    final enabled = s.watch(node.enabled) ?? true;
    final onPressed = enabled ? s.handler(node.onPressed) : null;
    final onLongPress = enabled ? s.handler(node.onLongPress) : null;
    final hover = s.handlerWith(node.onHover);
    final focus = s.handlerWith(node.onFocusChange);
    final style = buttonStyleOf(materialValuesOf(context), s.raw(node.style));
    final focusNode = focusNodeOf(s);
    final autofocus = node.autofocus ?? false;
    final clipBehavior = s.enumOf(node.clipBehavior, Clip.values);
    final iconAlignment = s.enumOf(node.iconAlignment, IconAlignment.values);
    final label = s.child(node.label) ?? const SizedBox.shrink();
    final child = s.child(node.child);
    return switch (node.variant) {
      'icon' || 'tonalIcon' => _iconVariant(
        tonal: node.variant == 'tonalIcon',
        onPressed: onPressed,
        onLongPress: onLongPress,
        onHover: hover,
        onFocusChange: focus,
        style: style,
        focusNode: focusNode,
        autofocus: autofocus,
        clipBehavior: clipBehavior,
        iconAlignment: iconAlignment,
        icon: s.child(node.icon),
        label: label,
      ),
      'tonal' => FilledButton.tonal(
        onPressed: onPressed,
        onLongPress: onLongPress,
        onHover: hover,
        onFocusChange: focus,
        style: style,
        focusNode: focusNode,
        autofocus: autofocus,
        clipBehavior: clipBehavior ?? Clip.none,
        child: child,
      ),
      _ => FilledButton(
        onPressed: onPressed,
        onLongPress: onLongPress,
        onHover: hover,
        onFocusChange: focus,
        style: style,
        focusNode: focusNode,
        autofocus: autofocus,
        clipBehavior: clipBehavior ?? Clip.none,
        child: child,
      ),
    };
  }
}

Widget _iconVariant({
  required bool tonal,
  required VoidCallback? onPressed,
  required VoidCallback? onLongPress,
  required ValueChanged<Object?>? onHover,
  required ValueChanged<Object?>? onFocusChange,
  required ButtonStyle? style,
  required FocusNode focusNode,
  required bool autofocus,
  required Clip? clipBehavior,
  required IconAlignment? iconAlignment,
  required Widget? icon,
  required Widget label,
}) => tonal
    ? FilledButton.tonalIcon(
        onPressed: onPressed,
        onLongPress: onLongPress,
        onHover: onHover,
        onFocusChange: onFocusChange,
        style: style,
        focusNode: focusNode,
        autofocus: autofocus,
        clipBehavior: clipBehavior,
        iconAlignment: iconAlignment,
        icon: icon,
        label: label,
      )
    : FilledButton.icon(
        onPressed: onPressed,
        onLongPress: onLongPress,
        onHover: onHover,
        onFocusChange: onFocusChange,
        style: style,
        focusNode: focusNode,
        autofocus: autofocus,
        clipBehavior: clipBehavior,
        iconAlignment: iconAlignment,
        icon: icon,
        label: label,
      );

/// The builder of `outlinedButton`, with the variant `icon`.
/// `enabled: false` gives Flutter `null` callbacks, which draws the button
/// disabled; `requestFocus` and `unfocus` are its methods.
final class OutlinedButtonBuilder extends TramaBuilder<t.OutlinedButton> {
  /// The builder.
  const OutlinedButtonBuilder();

  @override
  Widget build(BuildContext context, t.OutlinedButton node, TramaBuildScope s) {
    final b = _buttonParts(
      context,
      s,
      enabled: node.enabled,
      onPressed: node.onPressed,
      onLongPress: node.onLongPress,
      onHover: node.onHover,
      onFocusChange: node.onFocusChange,
      style: node.style,
      autofocus: node.autofocus,
      clipBehavior: node.clipBehavior,
      iconAlignment: node.iconAlignment,
      icon: node.icon,
      label: node.label,
      child: node.child,
    );
    return node.variant == 'icon'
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
}

/// The builder of `textButton`, with the variant `icon`. `enabled: false`
/// gives Flutter `null` callbacks, which draws the button disabled;
/// `requestFocus` and `unfocus` are its methods.
final class TextButtonBuilder extends TramaBuilder<t.TextButton> {
  /// The builder.
  const TextButtonBuilder();

  @override
  Widget build(BuildContext context, t.TextButton node, TramaBuildScope s) {
    final b = _buttonParts(
      context,
      s,
      enabled: node.enabled,
      onPressed: node.onPressed,
      onLongPress: node.onLongPress,
      onHover: node.onHover,
      onFocusChange: node.onFocusChange,
      style: node.style,
      autofocus: node.autofocus,
      clipBehavior: node.clipBehavior,
      iconAlignment: node.iconAlignment,
      icon: node.icon,
      label: node.label,
      child: node.child,
    );
    return node.variant == 'icon'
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
            isSemanticButton: node.isSemanticButton ?? true,
            child: b.child ?? const SizedBox.shrink(),
          );
  }
}

/// The builder of `floatingActionButton`, with the variants `small`,
/// `large` and `extended`. `heroTag` is `null` unless the node sets it, so
/// several buttons on the screen do not clash in the transitions;
/// `enabled: false` draws it disabled; `requestFocus` and `unfocus` are
/// its methods.
final class FloatingActionButtonBuilder
    extends TramaBuilder<t.FloatingActionButton> {
  /// The builder.
  const FloatingActionButtonBuilder();

  @override
  Widget build(
    BuildContext context,
    t.FloatingActionButton node,
    TramaBuildScope s,
  ) {
    final values = materialValuesOf(context);
    final enabled = s.watch(node.enabled) ?? true;
    final onPressed = enabled ? s.handler(node.onPressed) : null;
    final tooltip = s.text(node.tooltip);
    final foreground = values.color(s.raw(node.foregroundColor));
    final background = values.color(s.raw(node.backgroundColor));
    final focusColor = values.color(s.raw(node.focusColor));
    final hoverColor = values.color(s.raw(node.hoverColor));
    final splashColor = values.color(s.raw(node.splashColor));
    final heroTag = node.heroTag;
    final elevation = node.elevation;
    final focusElevation = node.focusElevation;
    final hoverElevation = node.hoverElevation;
    final highlightElevation = node.highlightElevation;
    final disabledElevation = node.disabledElevation;
    final shape = values.shape(s.raw(node.shape));
    final clip = s.enumOf(node.clipBehavior, Clip.values) ?? Clip.none;
    final focusNode = focusNodeOf(s);
    final autofocus = node.autofocus ?? false;
    final tapTarget = s.enumOf(
      node.materialTapTargetSize,
      MaterialTapTargetSize.values,
    );
    final feedback = node.enableFeedback;
    switch (node.variant) {
      case 'small' || 'large':
        final create = node.variant == 'small'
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
          child: s.child(node.child),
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
          isExtended: node.isExtended ?? true,
          materialTapTargetSize: tapTarget,
          clipBehavior: clip,
          focusNode: focusNode,
          autofocus: autofocus,
          extendedIconLabelSpacing: node.extendedIconLabelSpacing,
          extendedPadding: TramaStyle.insets(s.raw(node.extendedPadding)),
          extendedTextStyle: values.textStyle(s.raw(node.extendedTextStyle)),
          icon: s.child(node.icon),
          label: s.child(node.label) ?? const SizedBox.shrink(),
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
          mini: node.mini ?? false,
          shape: shape,
          clipBehavior: clip,
          focusNode: focusNode,
          autofocus: autofocus,
          materialTapTargetSize: tapTarget,
          isExtended: node.isExtended ?? false,
          enableFeedback: feedback,
          child: s.child(node.child),
        );
    }
  }
}

/// The builder of `iconButton`, with the variants `filled`, `filledTonal`
/// and `outlined`. `enabled: false` draws it disabled; `requestFocus` and
/// `unfocus` are its methods.
final class IconButtonBuilder extends TramaBuilder<t.IconButton> {
  /// The builder.
  const IconButtonBuilder();

  @override
  Widget build(BuildContext context, t.IconButton node, TramaBuildScope s) {
    final values = materialValuesOf(context);
    final enabled = s.watch(node.enabled) ?? true;
    final create = switch (node.variant) {
      'filled' => IconButton.filled,
      'filledTonal' => IconButton.filledTonal,
      'outlined' => IconButton.outlined,
      _ => IconButton.new,
    };
    return create(
      iconSize: node.iconSize,
      visualDensity: _visualDensity(node.visualDensity?.name),
      padding: TramaStyle.insets(s.raw(node.padding)),
      alignment: TramaStyle.alignment(s.raw(node.alignment)),
      splashRadius: node.splashRadius,
      color: values.color(s.raw(node.color)),
      focusColor: values.color(s.raw(node.focusColor)),
      hoverColor: values.color(s.raw(node.hoverColor)),
      highlightColor: values.color(s.raw(node.highlightColor)),
      splashColor: values.color(s.raw(node.splashColor)),
      disabledColor: values.color(s.raw(node.disabledColor)),
      onPressed: enabled ? s.handler(node.onPressed) : null,
      onHover: s.handlerWith(node.onHover),
      onLongPress: enabled ? s.handler(node.onLongPress) : null,
      focusNode: focusNodeOf(s),
      autofocus: node.autofocus ?? false,
      tooltip: s.text(node.tooltip),
      enableFeedback: node.enableFeedback,
      constraints: TramaStyle.constraints(s.raw(node.constraints)),
      style: buttonStyleOf(values, s.raw(node.style)),
      isSelected: s.watch(node.isSelected),
      selectedIcon: s.child(node.selectedIcon),
      icon: s.child(node.icon) ?? const SizedBox.shrink(),
    );
  }
}

/// The builder of `popupMenuButton`: the `popupMenuItem` and
/// `popupMenuDivider` nodes of the list slot `items` are the menu; with
/// `bind`, the menu marks the value of the state and the chosen value goes
/// there; `showButtonMenu` opens it.
final class PopupMenuButtonBuilder extends TramaBuilder<t.PopupMenuButton> {
  /// The builder.
  const PopupMenuButtonBuilder();

  @override
  Widget build(
    BuildContext context,
    t.PopupMenuButton node,
    TramaBuildScope s,
  ) {
    final values = materialValuesOf(context);
    final binding = s.binding(node.bind);
    final selected = s.handlerWith(node.onSelected);
    final key = s.keep('menu', GlobalKey<PopupMenuButtonState<Object?>>.new);
    s.expose({
      'showButtonMenu': (_) {
        key.currentState?.showButtonMenu();
        return null;
      },
    });
    final entries = _menuEntries(s, node.items ?? const []);
    return PopupMenuButton<Object?>(
      key: key,
      itemBuilder: (_) => entries,
      initialValue: binding != null
          ? binding.value
          : s.watch<Object?>(node.initialValue),
      onOpened: s.handler(node.onOpened),
      onSelected: (value) {
        binding?.set(value);
        selected?.call(value);
      },
      onCanceled: s.handler(node.onCanceled),
      tooltip: s.text(node.tooltip),
      elevation: node.elevation,
      shadowColor: values.color(s.raw(node.shadowColor)),
      surfaceTintColor: values.color(s.raw(node.surfaceTintColor)),
      padding:
          TramaStyle.insets(s.raw(node.padding)) ?? const EdgeInsets.all(8),
      menuPadding: TramaStyle.insets(s.raw(node.menuPadding)),
      borderRadius: switch (TramaStyle.borderRadius(s.raw(node.borderRadius))) {
        final BorderRadius radius => radius,
        _ => null,
      },
      splashRadius: node.splashRadius,
      icon: s.child(node.icon),
      iconSize: node.iconSize,
      offset: TramaStyle.offset(node.offset) ?? Offset.zero,
      enabled: s.watch(node.enabled) ?? true,
      shape: values.shape(s.raw(node.shape)),
      color: values.color(s.raw(node.color)),
      iconColor: values.color(s.raw(node.iconColor)),
      enableFeedback: node.enableFeedback,
      constraints: TramaStyle.constraints(s.raw(node.constraints)),
      position: s.enumOf(node.position, PopupMenuPosition.values),
      clipBehavior: s.enumOf(node.clipBehavior, Clip.values) ?? Clip.none,
      useRootNavigator: node.useRootNavigator ?? false,
      popUpAnimationStyle: TramaStyle.animationStyle(
        s.raw(node.popUpAnimationStyle),
      ),
      style: buttonStyleOf(values, s.raw(node.style)),
      requestFocus: node.requestFocus,
      child: s.child(node.child),
    );
  }
}

/// The entries of the menu of [items]: the widget of each node (with `for`
/// and `if` expanded) with the height and the value Flutter asks of a
/// `PopupMenuEntry`, read from the decoded node when it is a
/// `popupMenuItem` or a `popupMenuDivider`.
List<PopupMenuEntry<Object?>> _menuEntries(
  TramaBuildScope s,
  List<t.Widget> items,
) {
  final entries = <PopupMenuEntry<Object?>>[];
  for (final item in items) {
    final widgets = s.children([item]);
    final decoded = s.items<t.TramaWidget>([item]);
    for (var i = 0; i < widgets.length; i++) {
      final data = decoded.length == widgets.length ? decoded[i] : null;
      entries.add(switch (data) {
        TramaItem(:final t.PopupMenuItem node, :final scope) => _MenuEntry(
          divider: false,
          height: node.height ?? kMinInteractiveDimension,
          value: scope.watch<Object?>(node.value),
          child: widgets[i],
        ),
        TramaItem(:final t.PopupMenuDivider node) => _MenuEntry(
          divider: true,
          height: node.height ?? kMinInteractiveDimension,
          value: null,
          child: widgets[i],
        ),
        _ => _MenuEntry(
          divider: false,
          height: kMinInteractiveDimension,
          value: null,
          child: widgets[i],
        ),
      });
    }
  }
  return entries;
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
final class PopupMenuItemBuilder extends TramaBuilder<t.PopupMenuItem> {
  /// The builder.
  const PopupMenuItemBuilder();

  @override
  Widget build(BuildContext context, t.PopupMenuItem node, TramaBuildScope s) {
    final values = materialValuesOf(context);
    return PopupMenuItem<Object?>(
      value: s.watch<Object?>(node.value),
      onTap: s.handler(node.onTap),
      enabled: s.watch(node.enabled) ?? true,
      height: node.height ?? kMinInteractiveDimension,
      padding: TramaStyle.insets(s.raw(node.padding)),
      textStyle: values.textStyle(s.raw(node.textStyle)),
      labelTextStyle: _statesOf(
        s.raw(node.labelTextStyle),
        values.textStyle,
      ),
      child: s.child(node.child),
    );
  }
}

/// The builder of `popupMenuDivider`: a line between the items of the
/// menu.
final class PopupMenuDividerBuilder extends TramaBuilder<t.PopupMenuDivider> {
  /// The builder.
  const PopupMenuDividerBuilder();

  @override
  Widget build(
    BuildContext context,
    t.PopupMenuDivider node,
    TramaBuildScope s,
  ) => PopupMenuDivider(
    height: node.height ?? 16,
    thickness: node.thickness,
    indent: node.indent,
    endIndent: node.endIndent,
    radius: switch (TramaStyle.borderRadius(s.raw(node.radius))) {
      final BorderRadius radius => radius,
      _ => null,
    },
    color: materialValuesOf(context).color(s.raw(node.color)),
  );
}

/// The builder of `segmentedButton`: the `buttonSegment` nodes of the list
/// slot `segments` are read as data; with `bind`, the list of the
/// selected values comes from the state and goes back there.
/// `enabled: false` draws it disabled.
final class SegmentedButtonBuilder extends TramaBuilder<t.SegmentedButton> {
  /// The builder.
  const SegmentedButtonBuilder();

  @override
  Widget build(
    BuildContext context,
    t.SegmentedButton node,
    TramaBuildScope s,
  ) {
    final binding = s.binding(node.bind);
    final changed = s.handlerWith(node.onSelectionChanged);
    final enabled = s.watch(node.enabled) ?? true;
    final raw = binding != null ? binding.value : s.watch(node.selected);
    final segments = [
      for (final segment in s.items<t.ButtonSegment>(node.segments ?? const []))
        ButtonSegment<Object?>(
          value: segment.scope.watch<Object?>(segment.node.value),
          icon: segment.scope.child(segment.node.icon),
          label: segment.scope.child(segment.node.label),
          tooltip: segment.scope.text(segment.node.tooltip),
          enabled: segment.scope.watch(segment.node.enabled) ?? true,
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
      multiSelectionEnabled: node.multiSelectionEnabled ?? false,
      emptySelectionAllowed: node.emptySelectionAllowed ?? false,
      expandedInsets: TramaStyle.insets(s.raw(node.expandedInsets)),
      style: buttonStyleOf(materialValuesOf(context), s.raw(node.style)),
      showSelectedIcon: node.showSelectedIcon ?? true,
      selectedIcon: s.child(node.selectedIcon),
      direction: s.enumOfValue(node.direction, Axis.values) ?? Axis.horizontal,
    );
  }
}

/// The builder of a `buttonSegment` out of a `segmentedButton`, which
/// reads it as data: its label, or its icon.
final class ButtonSegmentBuilder extends TramaBuilder<t.ButtonSegment> {
  /// The builder.
  const ButtonSegmentBuilder();

  @override
  Widget build(BuildContext context, t.ButtonSegment node, TramaBuildScope s) =>
      s.child(node.label) ?? s.child(node.icon) ?? const SizedBox.shrink();
}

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

_ChipParts _chipParts(
  TramaBuildScope s,
  TramaValues values, {
  required t.Widget? avatar,
  required t.Widget label,
  required t.TextStyle? labelStyle,
  required t.EdgeInsets? labelPadding,
  required Object? shape,
  required t.BorderSide? side,
  required t.Clip? clipBehavior,
  required bool? autofocus,
  required t.Value<t.Color>? color,
  required t.Color? backgroundColor,
  required t.EdgeInsets? padding,
  required String? visualDensity,
  required t.MaterialTapTargetSize? materialTapTargetSize,
  required double? elevation,
  required t.Color? shadowColor,
  required t.Color? surfaceTintColor,
  required Object? iconTheme,
  required Object? avatarBoxConstraints,
  required Object? chipAnimationStyle,
}) => (
  avatar: s.child(avatar),
  label: s.child(label) ?? const SizedBox.shrink(),
  labelStyle: values.textStyle(s.raw(labelStyle)),
  labelPadding: TramaStyle.insets(s.raw(labelPadding)),
  shape: values.shape(shape),
  side: values.borderSide(s.raw(side)),
  clipBehavior: s.enumOf(clipBehavior, Clip.values) ?? Clip.none,
  focusNode: focusNodeOf(s),
  autofocus: autofocus ?? false,
  color: _statesOf(s.raw(color), values.color),
  backgroundColor: values.color(s.raw(backgroundColor)),
  padding: TramaStyle.insets(s.raw(padding)),
  visualDensity: _visualDensity(visualDensity),
  materialTapTargetSize: s.enumOf(
    materialTapTargetSize,
    MaterialTapTargetSize.values,
  ),
  elevation: elevation,
  shadowColor: values.color(s.raw(shadowColor)),
  surfaceTintColor: values.color(s.raw(surfaceTintColor)),
  iconTheme: values.iconTheme(iconTheme),
  avatarBoxConstraints: TramaStyle.constraints(avatarBoxConstraints),
  chipAnimationStyle: _chipAnimationStyle(chipAnimationStyle),
);

/// Whether the chip is selected: the `bind`, or the prop `selected`.
bool _chipSelected(
  TramaBuildScope s,
  TramaBinding? binding,
  t.Value<bool>? selected,
) => binding != null ? tramaTruthy(binding.value) : s.watch(selected) ?? false;

/// The `onSelected` of a selectable chip: writes the `bind` and fires
/// `selected`; `null` when nothing would happen or with `enabled: false`.
ValueChanged<bool>? _chipOnSelected(
  TramaBuildScope s,
  TramaBinding? binding,
  t.Action? onSelected, {
  required bool enabled,
}) {
  final selected = s.handlerWith(onSelected);
  if (!enabled || (binding == null && selected == null)) return null;
  return (value) {
    binding?.set(value);
    selected?.call(value);
  };
}

/// The builder of `actionChip`, with the variant `elevated`.
/// `enabled: false` draws it disabled; `requestFocus` and `unfocus` are its
/// methods.
final class ActionChipBuilder extends TramaBuilder<t.ActionChip> {
  /// The builder.
  const ActionChipBuilder();

  @override
  Widget build(BuildContext context, t.ActionChip node, TramaBuildScope s) {
    final values = materialValuesOf(context);
    final p = _chipParts(
      s,
      values,
      avatar: node.avatar,
      label: node.label,
      labelStyle: node.labelStyle,
      labelPadding: node.labelPadding,
      shape: s.raw(node.shape),
      side: node.side,
      clipBehavior: node.clipBehavior,
      autofocus: node.autofocus,
      color: node.color,
      backgroundColor: node.backgroundColor,
      padding: node.padding,
      visualDensity: node.visualDensity?.name,
      materialTapTargetSize: node.materialTapTargetSize,
      elevation: node.elevation,
      shadowColor: node.shadowColor,
      surfaceTintColor: node.surfaceTintColor,
      iconTheme: s.raw(node.iconTheme),
      avatarBoxConstraints: s.raw(node.avatarBoxConstraints),
      chipAnimationStyle: s.raw(node.chipAnimationStyle),
    );
    final enabled = s.watch(node.enabled) ?? true;
    final create = node.variant == 'elevated'
        ? ActionChip.elevated
        : ActionChip.new;
    return create(
      avatar: p.avatar,
      label: p.label,
      labelStyle: p.labelStyle,
      labelPadding: p.labelPadding,
      onPressed: enabled ? s.handler(node.onPressed) : null,
      pressElevation: node.pressElevation,
      tooltip: s.text(node.tooltip),
      side: p.side,
      shape: p.shape,
      clipBehavior: p.clipBehavior,
      focusNode: p.focusNode,
      autofocus: p.autofocus,
      color: p.color,
      backgroundColor: p.backgroundColor,
      disabledColor: values.color(s.raw(node.disabledColor)),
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
}

/// The builder of `chip`: with steps in `deleted`, it shows the delete
/// button; `requestFocus` and `unfocus` are its methods.
final class ChipBuilder extends TramaBuilder<t.Chip> {
  /// The builder.
  const ChipBuilder();

  @override
  Widget build(BuildContext context, t.Chip node, TramaBuildScope s) {
    final values = materialValuesOf(context);
    final p = _chipParts(
      s,
      values,
      avatar: node.avatar,
      label: node.label,
      labelStyle: node.labelStyle,
      labelPadding: node.labelPadding,
      shape: s.raw(node.shape),
      side: node.side,
      clipBehavior: node.clipBehavior,
      autofocus: node.autofocus,
      color: node.color,
      backgroundColor: node.backgroundColor,
      padding: node.padding,
      visualDensity: node.visualDensity?.name,
      materialTapTargetSize: node.materialTapTargetSize,
      elevation: node.elevation,
      shadowColor: node.shadowColor,
      surfaceTintColor: node.surfaceTintColor,
      iconTheme: s.raw(node.iconTheme),
      avatarBoxConstraints: s.raw(node.avatarBoxConstraints),
      chipAnimationStyle: s.raw(node.chipAnimationStyle),
    );
    return Chip(
      avatar: p.avatar,
      label: p.label,
      labelStyle: p.labelStyle,
      labelPadding: p.labelPadding,
      deleteIcon: s.child(node.deleteIcon),
      onDeleted: s.handler(node.onDeleted),
      deleteIconColor: values.color(s.raw(node.deleteIconColor)),
      deleteButtonTooltipMessage: s.text(node.deleteButtonTooltipMessage),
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
        s.raw(node.deleteIconBoxConstraints),
      ),
      chipAnimationStyle: p.chipAnimationStyle,
    );
  }
}

/// The builder of `choiceChip`, with the variant `elevated`: bound to
/// whether it is selected with `bind`. `enabled: false` draws it disabled;
/// `requestFocus` and `unfocus` are its methods.
final class ChoiceChipBuilder extends TramaBuilder<t.ChoiceChip> {
  /// The builder.
  const ChoiceChipBuilder();

  @override
  Widget build(BuildContext context, t.ChoiceChip node, TramaBuildScope s) {
    final values = materialValuesOf(context);
    final p = _chipParts(
      s,
      values,
      avatar: node.avatar,
      label: node.label,
      labelStyle: node.labelStyle,
      labelPadding: node.labelPadding,
      shape: s.raw(node.shape),
      side: node.side,
      clipBehavior: node.clipBehavior,
      autofocus: node.autofocus,
      color: node.color,
      backgroundColor: node.backgroundColor,
      padding: node.padding,
      visualDensity: node.visualDensity?.name,
      materialTapTargetSize: node.materialTapTargetSize,
      elevation: node.elevation,
      shadowColor: node.shadowColor,
      surfaceTintColor: node.surfaceTintColor,
      iconTheme: s.raw(node.iconTheme),
      avatarBoxConstraints: s.raw(node.avatarBoxConstraints),
      chipAnimationStyle: s.raw(node.chipAnimationStyle),
    );
    final binding = s.binding(node.bind);
    final enabled = s.watch(node.enabled) ?? true;
    final create = node.variant == 'elevated'
        ? ChoiceChip.elevated
        : ChoiceChip.new;
    return create(
      avatar: p.avatar,
      label: p.label,
      labelStyle: p.labelStyle,
      labelPadding: p.labelPadding,
      onSelected: _chipOnSelected(
        s,
        binding,
        node.onSelected,
        enabled: enabled,
      ),
      pressElevation: node.pressElevation,
      selected: _chipSelected(s, binding, node.selected),
      selectedColor: values.color(s.raw(node.selectedColor)),
      disabledColor: values.color(s.raw(node.disabledColor)),
      tooltip: s.text(node.tooltip),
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
      selectedShadowColor: values.color(s.raw(node.selectedShadowColor)),
      showCheckmark: node.showCheckmark,
      checkmarkColor: values.color(s.raw(node.checkmarkColor)),
      avatarBorder:
          values.shape(s.raw(node.avatarBorder)) ?? const CircleBorder(),
      avatarBoxConstraints: p.avatarBoxConstraints,
      chipAnimationStyle: p.chipAnimationStyle,
    );
  }
}

/// The builder of `filterChip`, with the variant `elevated`: bound to
/// whether it is selected with `bind`; with steps in `deleted`, it shows
/// the delete button. `enabled: false` draws it disabled; `requestFocus`
/// and `unfocus` are its methods.
final class FilterChipBuilder extends TramaBuilder<t.FilterChip> {
  /// The builder.
  const FilterChipBuilder();

  @override
  Widget build(BuildContext context, t.FilterChip node, TramaBuildScope s) {
    final values = materialValuesOf(context);
    final p = _chipParts(
      s,
      values,
      avatar: node.avatar,
      label: node.label,
      labelStyle: node.labelStyle,
      labelPadding: node.labelPadding,
      shape: s.raw(node.shape),
      side: node.side,
      clipBehavior: node.clipBehavior,
      autofocus: node.autofocus,
      color: node.color,
      backgroundColor: node.backgroundColor,
      padding: node.padding,
      visualDensity: node.visualDensity?.name,
      materialTapTargetSize: node.materialTapTargetSize,
      elevation: node.elevation,
      shadowColor: node.shadowColor,
      surfaceTintColor: node.surfaceTintColor,
      iconTheme: s.raw(node.iconTheme),
      avatarBoxConstraints: s.raw(node.avatarBoxConstraints),
      chipAnimationStyle: s.raw(node.chipAnimationStyle),
    );
    final binding = s.binding(node.bind);
    final enabled = s.watch(node.enabled) ?? true;
    final create = node.variant == 'elevated'
        ? FilterChip.elevated
        : FilterChip.new;
    return create(
      avatar: p.avatar,
      label: p.label,
      labelStyle: p.labelStyle,
      labelPadding: p.labelPadding,
      selected: _chipSelected(s, binding, node.selected),
      onSelected: _chipOnSelected(
        s,
        binding,
        node.onSelected,
        enabled: enabled,
      ),
      deleteIcon: s.child(node.deleteIcon),
      onDeleted: s.handler(node.onDeleted),
      deleteIconColor: values.color(s.raw(node.deleteIconColor)),
      deleteButtonTooltipMessage: s.text(node.deleteButtonTooltipMessage),
      pressElevation: node.pressElevation,
      disabledColor: values.color(s.raw(node.disabledColor)),
      selectedColor: values.color(s.raw(node.selectedColor)),
      tooltip: s.text(node.tooltip),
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
      selectedShadowColor: values.color(s.raw(node.selectedShadowColor)),
      showCheckmark: node.showCheckmark,
      checkmarkColor: values.color(s.raw(node.checkmarkColor)),
      avatarBorder:
          values.shape(s.raw(node.avatarBorder)) ?? const CircleBorder(),
      avatarBoxConstraints: p.avatarBoxConstraints,
      deleteIconBoxConstraints: TramaStyle.constraints(
        s.raw(node.deleteIconBoxConstraints),
      ),
      chipAnimationStyle: p.chipAnimationStyle,
    );
  }
}

/// The builder of `inputChip`: selectable with `bind` or steps in
/// `selected`, pressable with `pressed` and deletable with `deleted`;
/// `isEnabled: false` draws it disabled; `requestFocus` and `unfocus` are
/// its methods.
final class InputChipBuilder extends TramaBuilder<t.InputChip> {
  /// The builder.
  const InputChipBuilder();

  @override
  Widget build(BuildContext context, t.InputChip node, TramaBuildScope s) {
    final values = materialValuesOf(context);
    final p = _chipParts(
      s,
      values,
      avatar: node.avatar,
      label: node.label,
      labelStyle: node.labelStyle,
      labelPadding: node.labelPadding,
      shape: s.raw(node.shape),
      side: node.side,
      clipBehavior: node.clipBehavior,
      autofocus: node.autofocus,
      color: node.color,
      backgroundColor: node.backgroundColor,
      padding: node.padding,
      visualDensity: node.visualDensity?.name,
      materialTapTargetSize: node.materialTapTargetSize,
      elevation: node.elevation,
      shadowColor: node.shadowColor,
      surfaceTintColor: node.surfaceTintColor,
      iconTheme: s.raw(node.iconTheme),
      avatarBoxConstraints: s.raw(node.avatarBoxConstraints),
      chipAnimationStyle: s.raw(node.chipAnimationStyle),
    );
    final binding = s.binding(node.bind);
    return InputChip(
      avatar: p.avatar,
      label: p.label,
      labelStyle: p.labelStyle,
      labelPadding: p.labelPadding,
      selected: _chipSelected(s, binding, node.selected),
      isEnabled: s.watch(node.isEnabled) ?? true,
      onSelected: _chipOnSelected(s, binding, node.onSelected, enabled: true),
      deleteIcon: s.child(node.deleteIcon),
      onDeleted: s.handler(node.onDeleted),
      deleteIconColor: values.color(s.raw(node.deleteIconColor)),
      deleteButtonTooltipMessage: s.text(node.deleteButtonTooltipMessage),
      onPressed: s.handler(node.onPressed),
      pressElevation: node.pressElevation,
      disabledColor: values.color(s.raw(node.disabledColor)),
      selectedColor: values.color(s.raw(node.selectedColor)),
      tooltip: s.text(node.tooltip),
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
      selectedShadowColor: values.color(s.raw(node.selectedShadowColor)),
      showCheckmark: node.showCheckmark,
      checkmarkColor: values.color(s.raw(node.checkmarkColor)),
      avatarBorder:
          values.shape(s.raw(node.avatarBorder)) ?? const CircleBorder(),
      avatarBoxConstraints: p.avatarBoxConstraints,
      deleteIconBoxConstraints: TramaStyle.constraints(
        s.raw(node.deleteIconBoxConstraints),
      ),
      chipAnimationStyle: p.chipAnimationStyle,
    );
  }
}

/// A `WidgetStateProperty` written as one value for every state, or as a
/// map by state (`default`, `pressed`, `hovered`, `focused`, `disabled`,
/// `selected`, `error`), each value read with [read]. A private copy of the
/// helper of `material_components.dart`.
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

/// The `VisualDensity` named by [value]. A private copy of the helper of
/// `material_components.dart`.
VisualDensity? _visualDensity(String? value) => switch (value) {
  'standard' => VisualDensity.standard,
  'comfortable' => VisualDensity.comfortable,
  'compact' => VisualDensity.compact,
  'adaptivePlatformDensity' => VisualDensity.adaptivePlatformDensity,
  _ => null,
};
