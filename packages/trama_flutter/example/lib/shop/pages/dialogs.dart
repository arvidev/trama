import 'package:material_ui/material_ui.dart';

/// The `arguments` of [settings] as a map, or an empty map.
Map<Object?, Object?> _args(RouteSettings settings) =>
    switch (settings.arguments) {
      final Map<Object?, Object?> map => map,
      _ => const {},
    };

/// The native confirmation of
/// `Do.pushNamed('/confirm', arguments: {...})`: pops `true` (confirm),
/// `false` (cancel) or `null` (tap outside).
///
/// Arguments: `title`, `message`, `confirm` and `cancel` labels.
Route<Object?> confirmRoute(RouteSettings settings) {
  final args = _args(settings);
  return RawDialogRoute<Object?>(
    settings: settings,
    barrierDismissible: true,
    barrierLabel: 'Dismiss',
    barrierColor: const Color(0x8A000000),
    pageBuilder: (context, animation, secondary) => AlertDialog(
      title: Text('${args['title'] ?? 'Are you sure?'}'),
      content: args['message'] == null ? null : Text('${args['message']}'),
      actions: [
        TextButton(
          key: const Key('confirm-cancel'),
          onPressed: () => Navigator.of(context).pop(false),
          child: Text('${args['cancel'] ?? 'Cancel'}'),
        ),
        FilledButton(
          key: const Key('confirm-ok'),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text('${args['confirm'] ?? 'OK'}'),
        ),
      ],
    ),
  );
}

/// The native step picker of
/// `Do.pushNamed('/step', arguments: {'current': n})`: pops the chosen
/// step.
Route<Object?> stepRoute(RouteSettings settings) {
  final current = _args(settings)['current'];
  return RawDialogRoute<Object?>(
    settings: settings,
    barrierDismissible: true,
    barrierLabel: 'Dismiss',
    barrierColor: const Color(0x8A000000),
    pageBuilder: (context, animation, secondary) => SimpleDialog(
      title: const Text('Step'),
      children: [
        for (final step in const [1, 2, 5, 10])
          SimpleDialogOption(
            key: Key('step-$step'),
            onPressed: () => Navigator.of(context).pop(step),
            child: Text(step == current ? '$step (current)' : '$step'),
          ),
      ],
    ),
  );
}
