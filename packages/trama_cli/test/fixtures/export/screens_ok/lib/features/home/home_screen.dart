import 'package:trama/widgets.dart';

import '../../contracts.dart';

final class HomeScreen extends Screen {
  HomeScreen() : super('ok/home');

  @override
  Widget build() => Column(
    children: [
      const Text('Welcome'),
      FilledButton(onPressed: toast('hi'), child: const Text('Notify')),
    ],
  );
}
