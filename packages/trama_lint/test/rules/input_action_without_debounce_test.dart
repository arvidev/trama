import 'package:test_reflective_loader/test_reflective_loader.dart';
import 'package:trama_lint/src/rules/input_action_without_debounce.dart';

import '../support.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(InputActionWithoutDebounceTest);
  });
}

@reflectiveTest
class InputActionWithoutDebounceTest extends TramaRuleTest {
  @override
  void setUp() {
    rule = InputActionWithoutDebounce();
    super.setUp();
  }

  static const _header = r'''
import 'package:trama/widgets.dart';

const api = ServiceSpec('shop.api');
final query = state('query', '');
final search = NamedAction<void>(
  'search',
  build: (_) => Do.get(api, '/search').onErrorDo(Do.nothing),
);
''';

  Future<void> test_request_on_every_change() async {
    const code =
        '''
$_header
final direct = TextField(onChanged: Do.get(api, '/s').onErrorDo(Do.nothing));
final named = TextField(onChanged: Do.run(search).policy(EventPolicy.restart));
''';
    await assertDiagnostics(code, [
      lintAt(code, "Do.get(api, '/s').onErrorDo(Do.nothing)"),
      lintAt(code, 'Do.run(search).policy(EventPolicy.restart)'),
    ]);
  }

  Future<void> test_debounced_or_no_request() async {
    await assertNoDiagnostics('''
$_header
final a = TextField(
  onChanged: Do.run(search).debounce(const Duration(milliseconds: 300)),
);
final b = TextField(
  onChanged: Do.run(search).policy(
    EventPolicy.restart,
    debounce: const Duration(milliseconds: 300),
  ),
);
final c = TextField(onChanged: Do.set(query, .literal('x')));
final d = TextField(onSubmitted: Do.run(search));
''');
  }

  Future<void> test_fix_adds_debounce() async {
    await assertFix(
      '''
$_header
final field = TextField(onChanged: Do.run(search));
''',
      '''
$_header
final field = TextField(onChanged: Do.run(search).debounce(const Duration(milliseconds: 300)));
''',
      AddDebounce.new,
    );
  }

  Future<void> test_fix_adds_debounce_to_policy() async {
    await assertFix(
      '''
$_header
final field = TextField(onChanged: Do.run(search).policy(EventPolicy.restart));
''',
      '''
$_header
final field = TextField(onChanged: Do.run(search).policy(EventPolicy.restart, debounce: const Duration(milliseconds: 300)));
''',
      AddDebounce.new,
    );
  }
}
