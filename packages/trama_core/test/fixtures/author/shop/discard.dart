import 'package:trama/widgets.dart';

final class DiscardScreen extends Screen {
  DiscardScreen() : super('shop/discard');

  @override
  Widget build() => Row(
    children: [
      TextButton(
        onPressed: Do.pop(const .literal(false)),
        child: const Text('Continue'),
      ),
      FilledButton(
        onPressed: Do.pop(const .literal(true)),
        child: const Text('Discard'),
      ),
    ],
  );
}
