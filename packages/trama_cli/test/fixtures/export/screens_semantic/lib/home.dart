import 'package:trama/widgets.dart';

final class HomeScreen extends Screen {
  HomeScreen() : super('semantic/home');

  late final items = state<List<Object?>>('items', []);

  @override
  Widget build() => Column(
    children: [
      ForEach(
        items,
        (item) => Text('${item['name']}', key: const Key('row')),
        key: (_) => const .literal('fixed'),
      ),
      FilledButton(
        onPressed: Do.push(.id('semantic/gone')),
        child: const Text('Open'),
      ),
      FilledButton(
        onPressed: Do.push(.id('semantic/other')),
        child: const Text('Go'),
      ),
    ],
  );
}
