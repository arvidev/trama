import 'package:test_reflective_loader/test_reflective_loader.dart';
import 'package:trama_lint/src/rules/app_imports_sdui.dart';

import '../support.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AppImportsSduiTest);
  });
}

@reflectiveTest
class AppImportsSduiTest extends TramaRuleTest {
  static const _flutterPubspec = '''
name: test
dependencies:
  flutter:
    sdk: flutter
''';

  @override
  void setUp() {
    rule = AppImportsSdui();
    newPackage('acme_sdui').addFile('lib/acme_sdui.dart', r'''
import 'package:trama/widgets.dart';

final class AcmeScreens extends TramaScreens {
  @override
  List<TramaModule> get modules => [];
}
''');
    newPackage('acme_contracts').addFile(
      'lib/acme_contracts.dart',
      "const walletEntry = 'wallet/balance';",
    );
    super.setUp();
  }

  Future<void> test_app_importing_a_base_sdui() async {
    newFile(inPackage('pubspec.yaml'), _flutterPubspec);
    const code = r'''
import 'package:acme_contracts/acme_contracts.dart';
import 'package:acme_sdui/acme_sdui.dart';

final entry = walletEntry;
final screens = AcmeScreens();
''';
    final path = inPackage('lib/trama/host.dart');
    newFile(path, code);
    await assertDiagnosticsInFile(path, [
      lintAt(code, "'package:acme_sdui/acme_sdui.dart'"),
    ]);
  }

  Future<void> test_main_dev_ignores_the_rule() async {
    newFile(inPackage('pubspec.yaml'), _flutterPubspec);
    const code = r'''
// ignore_for_file: app_imports_sdui
import 'package:acme_sdui/acme_sdui.dart';

final screens = AcmeScreens.new;
''';
    final path = inPackage('lib/main_dev.dart');
    newFile(path, code);
    await assertNoDiagnosticsInFile(path);
  }

  Future<void> test_a_base_sdui_importing_a_micro_sdui() async {
    newFile(inPackage('pubspec.yaml'), 'name: test\n');
    const code = r'''
import 'package:acme_sdui/acme_sdui.dart';

final screens = AcmeScreens();
''';
    final path = inPackage('lib/base_screens.dart');
    newFile(path, code);
    await assertNoDiagnosticsInFile(path);
  }
}
