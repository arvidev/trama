import 'package:trama/widgets.dart';

final class _Badge extends StatelessWidget {
  const _Badge();

  @override
  Widget build(BuildContext context) => const Text('new', key: Key('badge'));
}

final class OtherScreen extends Screen {
  OtherScreen() : super('semantic/other');

  @override
  Widget build() => const Column(children: [_Badge(), _Badge()]);
}
