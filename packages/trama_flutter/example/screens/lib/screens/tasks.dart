import 'package:example_contracts/widgets.dart';
import 'package:trama/widgets.dart';

extension type Task(Ref<Map<String, Object?>> ref) {
  Ref<int> get id => ref.field('id');
  Ref<String> get title => ref.field('title');
  Ref<bool> get done => ref.field('done');
}

final draft = state('draft', '');
final nextId = state('nextId', 4);
final tasks = state<List<Map<String, Object?>>>('tasks', [
  {'id': 1, 'title': 'Read the design', 'done': true},
  {'id': 2, 'title': 'Run the example', 'done': false},
  {'id': 3, 'title': 'Register a component', 'done': false},
]);

final pending = DocFunction<int>(
  'pending',
  (Expr<List<Map<String, Object?>>> list) =>
      list.where((t) => Task(t).done.not()).length,
);

final summary = DocFunction<String>(
  'summary',
  (Expr<List<Map<String, Object?>>> list) => when(
    list.isEmpty,
    'No tasks',
    when(pending(list).eq(0), 'All done', '${pending(list)} pending'),
  ),
);

final addTask = NamedAction(
  'addTask',
  build: (_) => Do.when(
    draft.trim().isNotEmpty,
    then: Do.all([
      Do.set(
        tasks,
        tasks.append({'id': nextId, 'title': draft.trim(), 'done': false}),
      ),
      Do.set(nextId, nextId + 1),
      Do.set(draft, ''),
    ]),
    orElse: toast('Type a title first'),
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
          task.title,
          style: TextStyle(
            color: .dynamic(
              when(task.done, const Color(0xFF9E9E9E), const Color(0xFF212121)),
            ),
          ),
        ),
      ),
      GestureDetector(
        onTap: Do.set(tasks, tasks.where((x) => Task(x).id.neq(task.id))),
        child: const Padding(
          padding: .all(8),
          child: Icon(Icons.delete, color: Color(0xFF9E9E9E)),
        ),
      ),
    ],
  );
}

final screen = Screen(
  id: 'shop/tasks',
  build: () => SingleChildScrollView(
    padding: const .all(24),
    child: Column(
      crossAxisAlignment: .stretch,
      spacing: 12,
      children: [
        Text(
          summary(tasks),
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
                onSubmitted: Do.run(addTask),
              ),
            ),
            FilledButton(
              key: const Key('add'),
              onPressed: Do.run(addTask),
              child: const Text('Add'),
            ),
          ],
        ),
        ForEach(tasks, (t) => TaskRow(Task(t)), key: (t) => Task(t).id),
        TextButton(
          key: const Key('help'),
          onPressed: Do.pushNamed('/help'),
          child: const Text('How does this work?'),
        ),
      ],
    ),
  ),
);
