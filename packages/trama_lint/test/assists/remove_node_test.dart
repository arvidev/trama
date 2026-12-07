import 'package:test_reflective_loader/test_reflective_loader.dart';
import 'package:trama_lint/src/assists/remove_node.dart';
import 'package:trama_lint/src/rules/component_outside_contract.dart';

import '../support.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(RemoveNodeTest);
  });
}

@reflectiveTest
class RemoveNodeTest extends TramaAssistTest {
  @override
  void setUp() {
    rule = ComponentOutsideContract();
    super.setUp();
  }

  Future<void> test_keeps_the_only_child() async {
    await assertAssist(
      r'''
import 'package:trama/widgets.dart';

final a = Center(
  child: Padding(padding: EdgeInsets.all(8), child: Text('a')),
);
''',
      r'''
import 'package:trama/widgets.dart';

final a = Center(
  child: Text('a'),
);
''',
      RemoveNodeKeepChild.new,
      at: 'Padding',
    );
  }

  Future<void> test_keeps_the_only_item() async {
    await assertAssist(
      r'''
import 'package:trama/widgets.dart';

final a = Center(child: Column(children: [const Text('a')]));
''',
      r'''
import 'package:trama/widgets.dart';

final a = Center(child: const Text('a'));
''',
      RemoveNodeKeepChild.new,
      at: 'Column',
    );
  }

  Future<void> test_not_offered() async {
    const code = r'''
import 'package:trama/widgets.dart';

final a = Column(children: [
  Row(children: [Text('a'), Text('b')]),
  ListTile(title: Text('c'), subtitle: Text('d')),
  Text('e'),
]);
''';
    // Two children, two slots, none.
    await assertAssist(code, null, RemoveNodeKeepChild.new, at: 'Row');
    await assertAssist(code, null, RemoveNodeKeepChild.new, at: 'ListTile');
    await assertAssist(code, null, RemoveNodeKeepChild.new, at: "Text('e')");
  }
}
