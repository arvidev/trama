import 'package:trama/widgets.dart';

final class HomeScreen extends Screen {
  HomeScreen() : super('bad/home');

  @override
  Widget build() => FilledButton(
    onPressed: Do.push(
      .id('bad/detail'),
      params: {'code': const .literal(1)},
    ),
    child: const Text('Open'),
  );
}
