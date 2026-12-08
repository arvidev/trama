import 'package:trama/widgets.dart';

final class DetailScreen extends Screen {
  DetailScreen() : super('bad/detail');

  late final itemId = param<String>('id');

  @override
  List<ParamRef<Object?>> get params => [itemId];

  @override
  Widget build() => Column(
    key: const Key('detail'),
    children: [
      Text('Item $itemId'),
      FilledButton(onPressed: Do.pop(itemId), child: const Text('Back')),
    ],
  );
}
