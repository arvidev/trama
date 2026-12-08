import 'package:trama/widgets.dart';

/// A screen no module lists: the export fails until a module lists it.
final class DraftScreen extends Screen {
  DraftScreen() : super('missing/draft');

  @override
  Widget build() => const Text('Draft');
}
