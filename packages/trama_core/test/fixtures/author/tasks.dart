import 'package:trama/widgets.dart';

import 'catalog.dart';

extension type Task(Ref<Map<String, Object?>> ref) {
  Ref<int> get id => ref.field('id');
  Ref<String> get title => ref.field('title');
  Ref<bool> get done => ref.field('done');
}

final tasks = state<List<Map<String, Object?>>>('tasks', [
  {'id': 1, 'title': 'Read the design', 'done': true},
  {'id': 2, 'title': 'Run the example', 'done': false},
  {'id': 3, 'title': 'Register a component', 'done': false},
]);

Expr<int> pending() => tasks.where((t) => Task(t).done.not()).length;

Expr<String> summary() => when(
  tasks.isEmpty,
  const .literal('No tasks'),
  when(
    pending().eq(const .literal(0)),
    const .literal('All done'),
    .literal('${pending()} pending'),
  ),
);

final class TaskRow extends StatelessWidget {
  const TaskRow(this.task, {super.key});

  final Task task;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 8,
    children: [
      Checkbox(bind: task.done),
      Expanded(
        child: Text(
          task.title.asText,
          style: TextStyle(
            color: .of(
              when(
                task.done,
                const Color(0xFF9E9E9E),
                const Color(0xFF212121),
              ),
            ),
          ),
        ),
      ),
      GestureDetector(
        onTap: tasks.set(tasks.where((x) => Task(x).id.neq(task.id))),
        child: const Padding(
          padding: .all(8),
          child: Icon(Icons.delete, color: Color(0xFF9E9E9E)),
        ),
      ),
    ],
  );
}

final class TasksScreen extends Screen {
  TasksScreen() : super('example/tasks');

  late final draft = state('draft', '');
  late final nextId = state('nextId', 4);
  late final add = NamedAction(
    'add',
    build: (_) => If(
      draft.trim().isNotEmpty,
      then: Do.all([
        tasks.set(
          tasks.append(
            .literal({
              'id': nextId,
              'title': draft.trim(),
              'done': false,
            }),
          ),
        ),
        nextId.set(nextId + const .literal(1)),
        draft.set(const .literal('')),
      ]),
      orElse: toast('Enter a title'),
    ),
  );

  @override
  Widget build() => SingleChildScrollView(
    padding: const .all(24),
    child: Column(
      crossAxisAlignment: .stretch,
      spacing: 12,
      children: [
        Text(
          summary().asText,
          key: const Key('summary'),
          style: const TextStyle(fontSize: 24, fontWeight: .bold),
        ),
        Row(
          spacing: 12,
          children: [
            Expanded(
              child: TextField(
                key: const Key('draft'),
                bind: draft,
                decoration: const InputDecoration(labelText: 'New task'),
                onSubmitted: add,
              ),
            ),
            FilledButton(
              key: const Key('add'),
              onPressed: add,
              child: const Text('Add'),
            ),
          ],
        ),
        ForEach(tasks, (t) => TaskRow(Task(t)), key: (t) => Task(t).id),
      ],
    ),
  );
}
