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

final class HomeScreen extends Screen {
  HomeScreen() : super('shop/home');

  @override
  Widget build() => Column(children: [
    const Text('a', key: Key('title')),
    const Text('b', key: Key('title')),
  ]);
}
''';
    await assertDiagnostics(code, [
      lintAt(code, "Key('title')", occurrence: 2),
    ]);
  }

  Future<void> test_keys_unique_per_build() async {
    await assertNoDiagnostics(r'''
import 'package:trama/widgets.dart';

final class HomeScreen extends Screen {
  HomeScreen() : super('shop/home');

  @override
  Widget build() => Column(children: [
    const Text('a', key: Key('title')),
    FilledButton(
      key: const Key('go'),
      onPressed: Do.method(const Key('title'), 'unfocus'),
    ),
  ]);
}
final class OtherScreen extends Screen {
  OtherScreen() : super('shop/other');

  @override
  Widget build() => const Text('b', key: Key('title'));
}
''');
  }
}
