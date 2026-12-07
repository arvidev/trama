import 'package:trama/widgets.dart';

import 'catalog.dart';

extension type Tarefa(Ref<Map<String, Object?>> ref) {
  Ref<int> get id => ref.field('id');
  Ref<String> get titulo => ref.field('titulo');
  Ref<bool> get feita => ref.field('feita');
}

final nova = state('nova', '');
final proximoId = state('proximoId', 4);
final tarefas = state<List<Map<String, Object?>>>('tarefas', [
  {'id': 1, 'titulo': 'Ler o design', 'feita': true},
  {'id': 2, 'titulo': 'Rodar o exemplo', 'feita': false},
  {'id': 3, 'titulo': 'Registrar um componente', 'feita': false},
]);

Expr<int> pendentes() => tarefas.where((t) => Tarefa(t).feita.not()).length;

Expr<String> resumo() => when(
  tarefas.isEmpty,
  'Nenhuma tarefa',
  when(pendentes().eq(0), 'Tudo feito', '${pendentes()} pendente(s)'),
);

final adicionar = NamedAction(
  'adicionar',
  build: (_) => If(
    nova.trim().isNotEmpty,
    then: Do.all([
      tarefas.set(
        tarefas.append({
          'id': proximoId,
          'titulo': nova.trim(),
          'feita': false,
        }),
      ),
      proximoId.set(proximoId + 1),
      nova.set(''),
    ]),
    orElse: toast('Digite um título'),
  ),
);

final class Linha extends StatelessWidget {
  const Linha(this.tarefa, {super.key});

  final Tarefa tarefa;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 8,
    children: [
      Checkbox(bind: tarefa.feita),
      Expanded(
        child: Text(
          tarefa.titulo,
          style: TextStyle(
            color: .dynamic(
              when(
                tarefa.feita,
                const Color(0xFF9E9E9E),
                const Color(0xFF212121),
              ),
            ),
          ),
        ),
      ),
      GestureDetector(
        onTap: tarefas.set(tarefas.where((x) => Tarefa(x).id.neq(tarefa.id))),
        child: const Padding(
          padding: .all(8),
          child: Icon(Icons.delete, color: Color(0xFF9E9E9E)),
        ),
      ),
    ],
  );
}

final screen = Screen(
  id: 'exemplo/tarefas',
  build: () => SingleChildScrollView(
    padding: const .all(24),
    child: Column(
      crossAxisAlignment: .stretch,
      spacing: 12,
      children: [
        Text(
          resumo(),
          key: const Key('resumo'),
          style: const TextStyle(fontSize: 24, fontWeight: .bold),
        ),
        Row(
          spacing: 12,
          children: [
            Expanded(
              child: TextField(
                key: const Key('nova'),
                bind: nova,
                decoration: const InputDecoration(labelText: 'Nova tarefa'),
                onSubmitted: adicionar,
              ),
            ),
            FilledButton(
              key: const Key('adicionar'),
              onPressed: adicionar,
              child: const Text('Adicionar'),
            ),
          ],
        ),
        ForEach(tarefas, (t) => Linha(Tarefa(t)), key: (t) => Tarefa(t).id),
      ],
    ),
  ),
);
