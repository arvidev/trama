import 'package:test_reflective_loader/test_reflective_loader.dart';
import 'package:trama_lint/src/rules/unused_declarations.dart';

import '../support.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(UnusedParamTest);
  });
}

@reflectiveTest
class UnusedParamTest extends TramaRuleTest {
  @override
  void setUp() {
    rule = UnusedParam();
    super.setUp();
  }

  Future<void> test_param_only_declared() async {
    const code = r'''
import 'package:trama/widgets.dart';

final _id = param<String>('id');

final screen = Screen(
  id: 'shop/product',
  params: [_id],
  build: () => const Text('product'),
);
''';
    await assertDiagnostics(code, [lintAt(code, '_id')]);
  }

  Future<void> test_param_read() async {
    await assertNoDiagnostics(r'''
import 'package:trama/widgets.dart';

final _id = param<String>('id');

final screen = Screen(
  id: 'shop/product',
  params: [_id],
  build: () => Text('$_id'),
);
''');
  }

  Future<void> test_fix_removes_the_param_and_its_entry() async {
    await assertFix(
      r'''
import 'package:trama/widgets.dart';

final _id = param<String>('id');
final _tab = param<int?>('tab');

final screen = Screen(
  id: 'shop/product',
  params: [_id, _tab],
  build: () => Text('$_tab'),
);
''',
      r'''
import 'package:trama/widgets.dart';

final _tab = param<int?>('tab');

final screen = Screen(
  id: 'shop/product',
  params: [_tab],
  build: () => Text('$_tab'),
);
''',
      RemoveUnusedDeclaration.new,
    );
  }
}
