import 'package:test_reflective_loader/test_reflective_loader.dart';
import 'package:trama_lint/src/rules/unused_declarations.dart';

import '../support.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(UnusedStateTest);
  });
}

@reflectiveTest
class UnusedStateTest extends TramaRuleTest {
  @override
  void setUp() {
    rule = UnusedState();
    super.setUp();
  }

  Future<void> test_state_never_used() async {
    const code = r'''
import 'package:trama/widgets.dart';

final draft = state('draft', '');
final open = state('open', false);

final screen = Screen(id: 'shop/home', build: () => Text('$open'));
''';
    final path = inPackage('lib/screens/home.dart');
    newFile(path, code);
    await assertDiagnosticsInFile(path, [lintAt(code, 'draft')]);
  }

  Future<void> test_state_read_written_or_listed() async {
    const code = r'''
import 'package:trama/widgets.dart';

final count = state('count', 0);
final saving = state('saving', false);
final kept = state('kept', 0);

final screen = Screen(
  id: 'shop/home',
  state: [kept],
  build: () => Column(children: [
    Text('$count'),
    FilledButton(onPressed: Do.set(saving, true)),
  ]),
);
''';
    final path = inPackage('lib/screens/home.dart');
    newFile(path, code);
    await assertNoDiagnosticsInFile(path);
  }

  Future<void> test_states_outside_screen_files() async {
    // Other libraries may use a public state; the analyzer reports the
    // private and local ones.
    await assertNoDiagnostics(r'''
import 'package:trama/widgets.dart';

final shared = state('shared', 0);
final _draft = state('draft', '');

void build() {
  final open = state('open', false);
}
''');
  }

  Future<void> test_state_of_a_helper_file_read_by_the_screens() async {
    // A `_*.dart` helper holds the state its importing screens share.
    const code = r'''
import 'package:trama/widgets.dart';

final user = state<Map<String, Object?>?>('user', null);
''';
    final path = inPackage('lib/screens/_session.dart');
    newFile(path, code);
    await assertNoDiagnosticsInFile(path);
  }

  Future<void> test_fix_removes_the_state() async {
    await assertFix(
      r'''
import 'package:trama/widgets.dart';

/// Not used.
final draft = state('draft', '');

final screen = Screen(id: 'shop/home', build: () => const Text('home'));
''',
      r'''
import 'package:trama/widgets.dart';


final screen = Screen(id: 'shop/home', build: () => const Text('home'));
''',
      RemoveUnusedDeclaration.new,
      path: inPackage('lib/screens/home.dart'),
    );
  }
}
