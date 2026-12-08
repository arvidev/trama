import 'package:trama/widgets.dart';

/// The counter drawn by trama: the count and a button that adds one. The
/// app draws the same thing with Flutter (`CounterView`), with the same
/// keys, so the four screens look and test alike.
final class CounterBody extends StatelessWidget {
  /// The counter of [count].
  const CounterBody({super.key, required this.count});

  /// The count to show and change.
  final Ref<int> count;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: .min,
    spacing: 16,
    children: [
      Text(
        count.asText,
        key: const Key('count'),
        style: const TextStyle.token('displayLarge'),
      ),
      FilledButton(
        key: const Key('increment'),
        onPressed: count.set(count + const .literal(1)),
        child: const Text('Increment'),
      ),
    ],
  );
}
