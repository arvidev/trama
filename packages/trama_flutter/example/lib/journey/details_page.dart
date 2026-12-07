import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'local_form_screen.dart';
import 'step_frame.dart';

/// Step 3 of the journey: a native Flutter page opened by the server
/// screen with `Do.pushNamed('/flutter-details', arguments: {...})`.
///
/// It shows the [args] the screen sent, opens the local trama form of
/// step 4 and, when the form closes with a value, pops back to the server
/// screen with `Navigator.pop(context, value)`. That value arrives in the
/// `as` of the `push` that brought the user here.
class DetailsPage extends StatelessWidget {
  /// The page for the [args] of the `push`.
  const DetailsPage({super.key, required this.args});

  /// The path of this page in `Do.pushNamed(...)`.
  static const path = '/flutter-details';

  /// The route of [settings], for `TramaFlutter.onRoute`.
  ///
  /// `arguments` can be any JSON value; this page expects a map and shows
  /// an empty one otherwise, instead of failing.
  static Route<Object?> route(RouteSettings settings) =>
      MaterialPageRoute<Object?>(
        settings: settings,
        builder: (_) => DetailsPage(
          args: switch (settings.arguments) {
            final Map<Object?, Object?> map => map,
            _ => const {},
          },
        ),
      );

  /// What the server screen sent: `customer`, `seats` and `total`.
  final Map<Object?, Object?> args;

  /// Opens the local form and hands its value back to the server screen.
  ///
  /// The form closes with `local form: <email>`; this page adds its own
  /// step to the trail, so the Start page can show the whole way back.
  /// Going back without confirming returns `null` and the user stays here.
  Future<void> _openLocalForm(BuildContext context) async {
    final result = await Navigator.of(context)
        .push(localFormRoute(customer: '${args['customer'] ?? 'guest'}'));
    if (result == null || !context.mounted) return;
    Navigator.of(context).pop('details ← $result');
  }

  @override
  Widget build(BuildContext context) => StepFrame(
    title: StepTitles.details,
    child: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Text(
          'This page is native Flutter. The server screen opened it and '
          'sent these arguments:',
        ),
        const SizedBox(height: 8),
        for (final MapEntry(:key, :value) in args.entries)
          ListTile(
            key: Key('arg-$key'),
            title: Text('$key'),
            trailing: Text('$value'),
          ),
        const SizedBox(height: 16),
        FilledButton(
          key: const Key('open-local-form'),
          onPressed: () => _openLocalForm(context),
          child: const Text('Fill the local trama form'),
        ),
      ],
    ),
  );
}

/// The route with the local form of step 4 for [customer].
///
/// The document is built here, once per push, and not inside `builder`:
/// a route rebuilds its page (when the keyboard opens, for one), and
/// `TramaScreen.document` restarts the screen whenever it gets a different
/// document, which would wipe what the user typed.
///
/// `Do.pop(value)` in the form pops this route; the `Future` of the push
/// completes with that value.
Route<Object?> localFormRoute({required String customer}) {
  final document = buildLocalForm(customer: customer);
  return MaterialPageRoute<Object?>(
    settings: const RouteSettings(name: localFormId),
    builder: (_) => StepFrame(
      title: StepTitles.local,
      child: TramaScreen.document(document),
    ),
  );
}
