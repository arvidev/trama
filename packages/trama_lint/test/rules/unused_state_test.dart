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

final class HomeScreen extends Screen {
  HomeScreen() : super('shop/home');

  late final draft = state('draft', '');
  late final open = state('open', false);

  @override
  Widget build() => Text('$open');
}
''';
    final path = inPackage('lib/home/home_screen.dart');
    newFile(path, code);
    await assertDiagnosticsInFile(path, [lintAt(code, 'draft')]);
  }

  Future<void> test_top_level_state_of_a_screen_file() async {
    const code = r'''
import 'package:trama/widgets.dart';

final draft = state('draft', '');

final class HomeScreen extends Screen {
  HomeScreen() : super('shop/home');

  @override
  Widget build() => const Text('home');
}
''';
    final path = inPackage('lib/home.dart');
    newFile(path, code);
    await assertDiagnosticsInFile(path, [lintAt(code, 'draft')]);
  }

  Future<void> test_state_read_written_or_listed() async {
    const code = r'''
import 'package:trama/widgets.dart';

final class HomeScreen extends Screen {
  HomeScreen() : super('shop/home');

  late final count = state('count', 0);
  late final saving = state('saving', false);
  late final kept = state('kept', 0);

  @override
  List<StateRef<Object?>> get extraState => [kept];

  @override
  Widget build() => Column(children: [
    Text('$count'),
    FilledButton(onPressed: Do.set(saving, .literal(true))),
  ]);
}
''';
    final path = inPackage('lib/home.dart');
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
    // A file without a screen class holds the state its importing screens
    // share.
    const code = r'''
import 'package:trama/widgets.dart';

final user = state<Map<String, Object?>?>('user', null);
''';
    final path = inPackage('lib/session.dart');
    newFile(path, code);
    await assertNoDiagnosticsInFile(path);
  }

  Future<void> test_fix_removes_the_state() async {
    await assertFix(
      r'''
import 'package:trama/widgets.dart';

final class HomeScreen extends Screen {
  HomeScreen() : super('shop/home');

  /// Not used.
  late final draft = state('draft', '');

  @override
  Widget build() => const Text('home');
}
''',
      r'''
import 'package:trama/widgets.dart';

final class HomeScreen extends Screen {
  HomeScreen() : super('shop/home');


  @override
  Widget build() => const Text('home');
}
''',
      RemoveUnusedDeclaration.new,
      path: inPackage('lib/home.dart'),
    );
  }
}
