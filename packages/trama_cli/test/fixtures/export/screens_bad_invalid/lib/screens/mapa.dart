import 'package:trama/widgets.dart';

const mapa = ComponentSpec('invalido.mapa');

final screen = Screen(
  id: 'invalido/mapa',
  build: () => Column(children: [const Text('Mapa'), Node(mapa)]),
);
