import 'package:flutter/widgets.dart';

import 'style.dart';

/// Shows a [TramaPresentation] (a dialog, a sheet) and completes with the
/// value it pops with. Register one per type with
/// `registry.presenter(type, presenter)`: `coreWidgets` registers
/// `generalDialog` ([presentGeneralDialog]); a design system registers its
/// own (`dialog`, `modalBottomSheet`...), or swaps one with
/// `override: true`, without touching the navigation.
///
/// [context] is the one of the node that fired the action (or of its
/// screen). Call the `show*` function of Flutter with
/// [TramaPresentation.content]:
///
/// ```dart
/// Future<Object?> presentCupertinoSheet(
///   BuildContext context,
///   TramaPresentation presentation,
/// ) => showCupertinoSheet<Object?>(
///   context: context,
///   pageBuilder: (_) => presentation.content,
/// );
///
/// registry
///   ..handler(ShowCupertinoSheet.fromJson, const PresentHandler('cupertinoSheet'))
///   ..presenter('cupertinoSheet', presentCupertinoSheet);
/// ```
typedef TramaPresenter = Future<Object?> Function(
  BuildContext context,
  TramaPresentation presentation,
);

/// What a [TramaPresenter] shows: the [content] already built (a node of
/// the calling screen with its state, a trama screen or a page of
/// `TramaFlutter.pages`), the [options] of the call and the [settings] of
/// the route.
final class TramaPresentation {
  /// A presentation of [type] showing [content].
  const TramaPresentation({
    required this.type,
    required this.content,
    this.options = const {},
    this.settings = const RouteSettings(),
    this.cancelled,
  });

  /// The type, as `generalDialog`.
  final String type;

  /// The widget to show inside the dialog or sheet.
  final Widget content;

  /// The other arguments of the action, already evaluated, as JSON values
  /// (`barrierDismissible: true`, `barrierColor: '#80000000'`). Read them
  /// with [flag], [string], [number], [duration] and [color].
  final Map<String, Object?> options;

  /// The settings of the route: the screen id or the route name as `name`.
  final RouteSettings settings;

  /// Completes when the sequence that asked for the presentation is
  /// cancelled (the `restart` of its event, the screen going away), or
  /// `null` when nothing cancels it. A route is closed by the navigation;
  /// a presenter that shows something else, such as a snack bar, closes it
  /// here.
  final Future<void>? cancelled;

  /// The option [key] when it is a bool, otherwise `null`.
  bool? flag(String key) => switch (options[key]) {
    final bool value => value,
    _ => null,
  };

  /// The option [key] when it is a text, otherwise `null`.
  String? string(String key) => switch (options[key]) {
    final String value => value,
    _ => null,
  };

  /// The option [key] when it is a number, otherwise `null`.
  double? number(String key) => switch (options[key]) {
    final num value => value.toDouble(),
    _ => null,
  };

  /// The option [key] as a `Duration`, from milliseconds.
  Duration? duration(String key) => TramaStyle.duration(options[key]);

  /// The option [key] as a `Color` (`#AARRGGBB` or a token `@name` of the
  /// theme of [context]).
  Color? color(BuildContext context, String key) =>
      TramaValues(context).color(options[key]);
}

/// The presenter of `generalDialog`: `showGeneralDialog` of Flutter with
/// the options `barrierDismissible`, `barrierLabel` (`Dismiss` when the
/// barrier dismisses and no label was given), `barrierColor` and
/// `transitionDuration`.
Future<Object?> presentGeneralDialog(
  BuildContext context,
  TramaPresentation presentation,
) {
  final dismissible = presentation.flag('barrierDismissible') ?? false;
  return showGeneralDialog<Object?>(
    context: context,
    barrierDismissible: dismissible,
    barrierLabel:
        presentation.string('barrierLabel') ?? (dismissible ? 'Dismiss' : null),
    barrierColor:
        presentation.color(context, 'barrierColor') ?? const Color(0x80000000),
    transitionDuration:
        presentation.duration('transitionDuration') ??
        const Duration(milliseconds: 200),
    routeSettings: presentation.settings,
    pageBuilder: (context, animation, secondaryAnimation) =>
        presentation.content,
  );
}
