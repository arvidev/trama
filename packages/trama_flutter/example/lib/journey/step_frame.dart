import 'package:material_ui/material_ui.dart';

/// The app bar titles of the four steps, so every page says what it is.
abstract final class StepTitles {
  /// Step 1: a native Flutter page.
  static const start = '1 · Native Flutter: Start';

  /// Step 2: a trama screen downloaded from the server.
  static const server = '2 · SDUI from the server';

  /// Step 3: a native Flutter page opened by the server screen.
  static const details = '3 · Native Flutter: details';

  /// Step 4: a trama screen built in code on the device.
  static const local = '4 · SDUI built on the device';
}

/// The page frame shared by the four steps: a Material `Scaffold` with the
/// step title in the app bar.
///
/// Native pages and trama screens use the same frame on purpose: the user
/// cannot tell them apart, which is the point of server-driven UI.
class StepFrame extends StatelessWidget {
  /// A page titled [title] showing [child].
  const StepFrame({super.key, required this.title, required this.child});

  /// One of [StepTitles].
  final String title;

  /// The page content: native widgets or a trama screen.
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: SafeArea(child: child),
  );
}
