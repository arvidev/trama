import 'package:trama/widgets.dart';

import 'catalog.dart';

final telas = state('telas', [
  {
    'id': 'exemplo/contador',
    'titulo': 'Contador',
    'descricao': 'Estado, ação nomeada e condição',
  },
  {
    'id': 'exemplo/tarefas',
    'titulo': 'Tarefas',
    'descricao': 'Lista, binding e ações',
  },
]);

final screen = Screen(
  id: 'exemplo/home',
  build: () => SingleChildScrollView(
    padding: const .all(24),
    child: Column(
      crossAxisAlignment: .stretch,
      spacing: 16,
      children: [
        Text(
          'Olá, ${env['usuario']['nome'].orElse('visitante')}',
          key: const Key('saudacao'),
          style: const TextStyle(fontSize: 28, fontWeight: .bold),
        ),
        const Text(
          'Telas',
          style: TextStyle(fontWeight: .w500, color: Color(0xFF616161)),
        ),
        ForEach(
          telas,
          (t) => Cartao(
            titulo: t['titulo'],
            descricao: t['descricao'],
            onTap: navigate(t['id']),
          ),
          key: (t) => t['id'],
        ),
        const Text(
          'Ofertas (parte adiada)',
          style: TextStyle(fontWeight: .w500, color: Color(0xFF616161)),
        ),
        const Defer(
          key: Key('ofertas'),
          source: 'ofertas/destaque',
          placeholder: Container(
            height: 132,
            alignment: .center,
            decoration: BoxDecoration(
              color: Color(0xFFEEEEEE),
              borderRadius: const .circular(12),
            ),
            child: CircularProgressIndicator(),
          ),
          error: Text(
            'Não foi possível carregar as ofertas.',
            style: TextStyle(color: Color(0xFFB00020)),
          ),
        ),
      ],
    ),
  ),
);
