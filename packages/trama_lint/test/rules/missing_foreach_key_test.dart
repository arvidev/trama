import 'package:test_reflective_loader/test_reflective_loader.dart';
import 'package:trama_lint/src/rules/missing_foreach_key.dart';

import '../support.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(MissingForEachKeyTest);
  });
}

@reflectiveTest
class MissingForEachKeyTest extends TramaRuleTest {
  @override
  void setUp() {
    rule = MissingForEachKey();
    super.setUp();
  }

  Future<void> test_without_key() async {
    const code = r'''
import 'package:trama/widgets.dart';

final tasks = state<List<Object?>>('tasks', []);
final list = Column(children: [
  ForEach(tasks, (task) => Text('$task')),
  ForEach.indexed(tasks, (task, i) => Text('$i')),
]);
''';
    await assertDiagnostics(code, [
      lintAt(code, 'ForEach', occurrence: 1),
      lintAt(code, 'ForEach.indexed'),
    ]);
  }

  Future<void> test_with_key() async {
    await assertNoDiagnostics(r'''
import 'package:trama/widgets.dart';

final tasks = state<List<Object?>>('tasks', []);
final list = Column(children: [
  ForEach(tasks, (task) => Text('$task'), key: (task) => task['id']),
]);
''');
  }

  Future<void> test_fix_adds_key() async {
    await assertFix(
      r'''
import 'package:trama/widgets.dart';

final tasks = state<List<Object?>>('tasks', []);
final list = Column(children: [ForEach(tasks, (task) => Text('$task'))]);
''',
      r'''
import 'package:trama/widgets.dart';

final tasks = state<List<Object?>>('tasks', []);
final list = Column(children: [ForEach(tasks, (task) => Text('$task'), key: (task) => task['id'])]);
''',
      AddForEachKey.new,
    );
  }
}
