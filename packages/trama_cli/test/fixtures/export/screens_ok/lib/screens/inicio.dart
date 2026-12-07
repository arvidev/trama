import 'package:trama/widgets.dart';

import '../catalog.dart';

final screen = Screen(
  id: 'ok/inicio',
  build: () => Column(
    children: [
      const Text('Início'),
      FilledButton(onPressed: toast('oi'), child: const Text('Avisar')),
    ],
  ),
);
