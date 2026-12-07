import 'package:test_reflective_loader/test_reflective_loader.dart';
import 'package:trama_lint/src/rules/screen_not_exported.dart';

import '../support.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ScreenNotExportedTest);
  });
}

@reflectiveTest
class ScreenNotExportedTest extends TramaRuleTest {
  @override
  void setUp() {
    rule = ScreenNotExported();
    super.setUp();
  }

  static const _screen = r'''
import 'package:trama/widgets.dart';

final screen = Screen(id: 'shop/home', build: () => const Text('home'));
''';

  Future<void> test_outside_screens_folder() async {
    final path = inPackage('lib/home.dart');
    newFile(path, _screen);
    await assertDiagnosticsInFile(path, [
      lintAt(_screen, 'screen =', length: 6),
    ]);
  }

  Future<void> test_helper_file() async {
    final path = inPackage('lib/screens/_home.dart');
    newFile(path, _screen);
    await assertDiagnosticsInFile(path, [
      lintAt(_screen, 'screen =', length: 6),
    ]);
  }

  Future<void> test_exported_or_local_screens() async {
    final exported = inPackage('lib/screens/home.dart');
    newFile(exported, _screen);
    await assertNoDiagnosticsInFile(exported);
    // A screen built in an app, under another name, is never exported.
    const local = r'''
import 'package:trama/widgets.dart';

final summary = Screen(id: 'local/summary', build: () => const Text('s'));
''';
    final app = inPackage('lib/hybrid/summary.dart');
    newFile(app, local);
    await assertNoDiagnosticsInFile(app);
    final test = inPackage('test/home_test.dart');
    newFile(test, _screen);
    await assertNoDiagnosticsInFile(test);
  }

  Future<void> test_screens_of_an_app_in_lib_trama() async {
    // Without lib/screens/, the export reads lib/trama/screens/.
    final exported = inPackage('lib/trama/screens/home.dart');
    newFile(exported, _screen);
    await assertNoDiagnosticsInFile(exported);
    final outside = inPackage('lib/trama/home.dart');
    newFile(outside, _screen);
    await assertDiagnosticsInFile(outside, [
      lintAt(_screen, 'screen =', length: 6),
    ]);
  }

  Future<void> test_lib_screens_wins_over_lib_trama() async {
    newFile(inPackage('lib/screens/home.dart'), _screen);
    final path = inPackage('lib/trama/screens/other.dart');
    newFile(path, _screen);
    await assertDiagnosticsInFile(path, [
      lintAt(_screen, 'screen =', length: 6),
    ]);
  }
}
