import 'package:test_reflective_loader/test_reflective_loader.dart';
import 'package:trama_lint/src/rules/duplicate_node_key.dart';

import '../support.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(DuplicateNodeKeyTest);
  });
}

@reflectiveTest
class DuplicateNodeKeyTest extends TramaRuleTest {
  @override
  void setUp() {
    rule = DuplicateNodeKey();
    super.setUp();
  }

  Future<void> test_same_key_twice_in_a_build() async {
    const code = r'''
import 'package:trama/widgets.dart';

final screen = Screen(
  id: 'shop/home',
  build: () => Column(children: [
    const Text('a', key: Key('title')),
    const Text('b', key: Key('title')),
  ]),
);
''';
    await assertDiagnostics(code, [
      lintAt(code, "Key('title')", occurrence: 2),
    ]);
  }

  Future<void> test_keys_unique_per_build() async {
    await assertNoDiagnostics(r'''
import 'package:trama/widgets.dart';

final home = Screen(
  id: 'shop/home',
  build: () => Column(children: [
    const Text('a', key: Key('title')),
    FilledButton(
      key: const Key('go'),
      onPressed: Do.method(const Key('title'), 'unfocus'),
    ),
  ]),
);
final other = Screen(
  id: 'shop/other',
  build: () => const Text('b', key: Key('title')),
);
''');
  }
}
