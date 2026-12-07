import 'package:trama/widgets.dart';

final class _Selo extends StatelessWidget {
  const _Selo();

  @override
  Widget build(BuildContext context) => const Text('novo', key: Key('selo'));
}

final screen = Screen(
  id: 'sem/outra',
  build: () => const Column(children: [_Selo(), _Selo()]),
);
