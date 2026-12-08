import 'package:trama/widgets.dart';

/// The count a screen shares with the app.
///
/// It is declared like any state, with its initial value, and listed in
/// `shared`: under the `TramaSharedScope` of the app, every screen with
/// this mixin reads and writes the one count of the app; alone (in a
/// test), the screen keeps a count of its own.
mixin SharedCount on Screen {
  /// The shared count.
  late final count = state('count', 0);

  @override
  List<StateRef<Object?>> get shared => [count];
}
