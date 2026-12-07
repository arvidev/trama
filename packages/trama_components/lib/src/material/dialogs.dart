part of 'material_components.dart';

/// The builder of `alertDialog`, with the variant `adaptive`
/// (`AlertDialog.adaptive`: the `CupertinoAlertDialog` on iOS and macOS,
/// which shows only the title, the content and the actions, with
/// `insetAnimationDuration` and `insetAnimationCurve`).
Widget _alertDialog(TramaContext c) {
  final values = _values(c);
  if (c.variant == 'adaptive') {
    return AlertDialog.adaptive(
      icon: c.slot('icon'),
      iconPadding: TramaStyle.insets(c.value('iconPadding')),
      iconColor: values.color(c.value('iconColor')),
      title: c.slot('title'),
      titlePadding: TramaStyle.insets(c.value('titlePadding')),
      titleTextStyle: values.textStyle(c.value('titleTextStyle')),
      content: c.slot('content'),
      contentPadding: TramaStyle.insets(c.value('contentPadding')),
      contentTextStyle: values.textStyle(c.value('contentTextStyle')),
      actions: _actions(c),
      actionsPadding: TramaStyle.insets(c.value('actionsPadding')),
      actionsAlignment: _enum(c, 'actionsAlignment', MainAxisAlignment.values),
      actionsOverflowAlignment: _enum(
        c,
        'actionsOverflowAlignment',
        OverflowBarAlignment.values,
      ),
      actionsOverflowDirection: _enum(
        c,
        'actionsOverflowDirection',
        VerticalDirection.values,
      ),
      actionsOverflowButtonSpacing: c.number('actionsOverflowButtonSpacing'),
      buttonPadding: TramaStyle.insets(c.value('buttonPadding')),
      backgroundColor: values.color(c.value('backgroundColor')),
      elevation: c.number('elevation'),
      shadowColor: values.color(c.value('shadowColor')),
      surfaceTintColor: values.color(c.value('surfaceTintColor')),
      semanticLabel: c.string('semanticLabel'),
      clipBehavior: _enum(c, 'clipBehavior', Clip.values),
      shape: values.shape(c.value('shape')),
      alignment: TramaStyle.alignment(c.value('alignment')),
      constraints: TramaStyle.constraints(c.value('constraints')),
      insetPadding:
          TramaStyle.insets(c.value('insetPadding')) ??
          DialogTheme.of(c.context).insetPadding ??
          const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      scrollable: c.flag('scrollable') ?? false,
      insetAnimationDuration:
          TramaStyle.duration(c.value('insetAnimationDuration')) ??
          const Duration(milliseconds: 100),
      insetAnimationCurve:
          TramaStyle.curve(c.value('insetAnimationCurve')) ?? Curves.decelerate,
    );
  }
  return AlertDialog(
    icon: c.slot('icon'),
    iconPadding: TramaStyle.insets(c.value('iconPadding')),
    iconColor: values.color(c.value('iconColor')),
    title: c.slot('title'),
    titlePadding: TramaStyle.insets(c.value('titlePadding')),
    titleTextStyle: values.textStyle(c.value('titleTextStyle')),
    content: c.slot('content'),
    contentPadding: TramaStyle.insets(c.value('contentPadding')),
    contentTextStyle: values.textStyle(c.value('contentTextStyle')),
    actions: _actions(c),
    actionsPadding: TramaStyle.insets(c.value('actionsPadding')),
    actionsAlignment: _enum(c, 'actionsAlignment', MainAxisAlignment.values),
    actionsOverflowAlignment: _enum(
      c,
      'actionsOverflowAlignment',
      OverflowBarAlignment.values,
    ),
    actionsOverflowDirection: _enum(
      c,
      'actionsOverflowDirection',
      VerticalDirection.values,
    ),
    actionsOverflowButtonSpacing: c.number('actionsOverflowButtonSpacing'),
    buttonPadding: TramaStyle.insets(c.value('buttonPadding')),
    backgroundColor: values.color(c.value('backgroundColor')),
    elevation: c.number('elevation'),
    shadowColor: values.color(c.value('shadowColor')),
    surfaceTintColor: values.color(c.value('surfaceTintColor')),
    semanticLabel: c.string('semanticLabel'),
    insetPadding: TramaStyle.insets(c.value('insetPadding')),
    clipBehavior: _enum(c, 'clipBehavior', Clip.values),
    shape: values.shape(c.value('shape')),
    alignment: TramaStyle.alignment(c.value('alignment')),
    constraints: TramaStyle.constraints(c.value('constraints')),
    scrollable: c.flag('scrollable') ?? false,
  );
}

/// The builder of `dialog`, with the variant `fullscreen`.
Widget _dialog(TramaContext c) {
  final values = _values(c);
  final backgroundColor = values.color(c.value('backgroundColor'));
  final curve = TramaStyle.curve(c.value('insetAnimationCurve'));
  final role =
      _enum(c, 'semanticsRole', SemanticsRole.values) ?? SemanticsRole.dialog;
  if (c.variant == 'fullscreen') {
    return Dialog.fullscreen(
      backgroundColor: backgroundColor,
      insetAnimationDuration:
          TramaStyle.duration(c.value('insetAnimationDuration')) ??
          Duration.zero,
      insetAnimationCurve: curve ?? Curves.decelerate,
      semanticsRole: role,
      child: c.child,
    );
  }
  return Dialog(
    backgroundColor: backgroundColor,
    elevation: c.number('elevation'),
    shadowColor: values.color(c.value('shadowColor')),
    surfaceTintColor: values.color(c.value('surfaceTintColor')),
    insetAnimationDuration:
        TramaStyle.duration(c.value('insetAnimationDuration')) ??
        const Duration(milliseconds: 100),
    insetAnimationCurve: curve ?? Curves.decelerate,
    insetPadding: TramaStyle.insets(c.value('insetPadding')),
    clipBehavior: _enum(c, 'clipBehavior', Clip.values),
    shape: values.shape(c.value('shape')),
    alignment: TramaStyle.alignment(c.value('alignment')),
    semanticsRole: role,
    constraints: TramaStyle.constraints(c.value('constraints')),
    child: c.child,
  );
}

/// The builder of `simpleDialog`.
Widget _simpleDialog(TramaContext c) {
  final values = _values(c);
  return SimpleDialog(
    title: c.slot('title'),
    titlePadding:
        TramaStyle.insets(c.value('titlePadding')) ??
        const EdgeInsets.fromLTRB(24, 24, 24, 0),
    titleTextStyle: values.textStyle(c.value('titleTextStyle')),
    contentPadding:
        TramaStyle.insets(c.value('contentPadding')) ??
        const EdgeInsets.fromLTRB(0, 12, 0, 16),
    contentTextStyle: values.textStyle(c.value('contentTextStyle')),
    backgroundColor: values.color(c.value('backgroundColor')),
    elevation: c.number('elevation'),
    shadowColor: values.color(c.value('shadowColor')),
    surfaceTintColor: values.color(c.value('surfaceTintColor')),
    semanticLabel: c.string('semanticLabel'),
    insetPadding: TramaStyle.insets(c.value('insetPadding')),
    clipBehavior: _enum(c, 'clipBehavior', Clip.values),
    shape: values.shape(c.value('shape')),
    alignment: TramaStyle.alignment(c.value('alignment')),
    constraints: TramaStyle.constraints(c.value('constraints')),
    children: c.children,
  );
}

Widget _simpleDialogOption(TramaContext c) => SimpleDialogOption(
  onPressed: c.handler('pressed'),
  padding: TramaStyle.insets(c.value('padding')),
  child: c.child,
);

/// The builder of `snackBar`: the `snackBarAction` node of the slot
/// `action` is read as data. Shown by `showSnackBar`, it hands the
/// `SnackBar` to the `ScaffoldMessenger`; anywhere else it draws it in
/// place, fully shown.
Widget _snackBar(TramaContext c) {
  final values = _values(c);
  final actions = c.configs('action');
  final action = actions.isEmpty || actions.first.type != 'snackBarAction'
      ? null
      : _snackBarActionOf(actions.first, values);
  final request = SnackBarRequest.maybeOf(c.context);
  final bar = SnackBar(
    content: c.slot('content') ?? const SizedBox.shrink(),
    backgroundColor: values.color(c.value('backgroundColor')),
    elevation: c.number('elevation'),
    margin: TramaStyle.insets(c.value('margin')),
    padding: TramaStyle.insets(c.value('padding')),
    width: c.number('width'),
    shape: values.shape(c.value('shape')),
    hitTestBehavior: _enum(c, 'hitTestBehavior', HitTestBehavior.values),
    behavior: _enum(c, 'behavior', SnackBarBehavior.values),
    action: action,
    actionOverflowThreshold: c.number('actionOverflowThreshold'),
    showCloseIcon: c.flag('showCloseIcon'),
    closeIconColor: values.color(c.value('closeIconColor')),
    duration:
        TramaStyle.duration(c.value('duration')) ??
        const Duration(milliseconds: 4000),
    persist: c.flag('persist'),
    onVisible: c.handler('visible'),
    animation: request == null ? kAlwaysCompleteAnimation : null,
    dismissDirection: _enum(c, 'dismissDirection', DismissDirection.values),
    clipBehavior: _enum(c, 'clipBehavior', Clip.values) ?? Clip.hardEdge,
  );
  if (request == null) return bar;
  request.deliver(bar);
  return const SizedBox.shrink();
}

SnackBarAction _snackBarActionOf(TramaConfig config, TramaValues values) =>
    SnackBarAction(
      textColor: values.color(config.value('textColor')),
      disabledTextColor: values.color(config.value('disabledTextColor')),
      backgroundColor: values.color(config.value('backgroundColor')),
      disabledBackgroundColor: values.color(
        config.value('disabledBackgroundColor'),
      ),
      label: config.string('label') ?? '',
      onPressed: config.handler('pressed') ?? () {},
    );

/// The builder of `snackBarAction`: pressing it closes the snack bar that
/// holds it, as in Flutter.
Widget _snackBarAction(TramaContext c) {
  final values = _values(c);
  return SnackBarAction(
    textColor: values.color(c.value('textColor')),
    disabledTextColor: values.color(c.value('disabledTextColor')),
    backgroundColor: values.color(c.value('backgroundColor')),
    disabledBackgroundColor: values.color(c.value('disabledBackgroundColor')),
    label: c.string('label') ?? '',
    onPressed: c.handler('pressed') ?? () {},
  );
}
