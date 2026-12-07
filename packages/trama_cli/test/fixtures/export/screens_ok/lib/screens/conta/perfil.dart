import 'package:trama/widgets.dart';

import '_auxiliar.dart';

part 'perfil_partes.dart';

final nome = state('nome', 'Ana');

final screen = Screen(
  id: 'ok/conta/perfil',
  build: () => Column(children: [titulo('Perfil'), linha()]),
);
