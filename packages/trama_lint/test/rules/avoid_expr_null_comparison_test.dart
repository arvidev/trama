import 'package:test_reflective_loader/test_reflective_loader.dart';
import 'package:trama_lint/src/rules/avoid_expr_null_comparison.dart';

import '../support.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AvoidExprNullComparisonTest);
  });
}

@reflectiveTest
class AvoidExprNullComparisonTest extends TramaRuleTest {
  @override
  void setUp() {
    rule = AvoidExprNullComparison();
    super.setUp();
  }

  Future<void> test_null_comparison_on_an_expression() async {
    const code = r'''
import 'package:trama/widgets.dart';

final failure = state<String?>('failure', null);
final id = param<String>('id');
final picked = local<String?>('picked');
// ignore: unnecessary_null_comparison
final bool shown = failure != null;
// ignore: unnecessary_null_comparison
final bool missing = null == id;
// ignore: unnecessary_null_comparison
final bool none = picked['value'] == null;
''';
    await assertDiagnostics(code, [
      lintAt(code, 'failure != null'),
      lintAt(code, 'null == id'),
      lintAt(code, "picked['value'] == null"),
    ]);
  }

  Future<void> test_eq_null_and_dart_null_checks() async {
    await assertNoDiagnostics(r'''
import 'package:trama/widgets.dart';

final failure = state<String?>('failure', null);
final shown = failure.neq(null);
final gone = failure.eq(null);
Expr<int>? maybe() => null;
final bool declared = maybe() != null;
final String? text = null;
// ignore: unnecessary_null_comparison
final bool plain = text == null;
''');
  }

  Future<void> test_fix_uses_neq_null() async {
    await assertFix(
      r'''
import 'package:trama/widgets.dart';

final failure = state<String?>('failure', null);
// ignore: unnecessary_null_comparison
final bool shown = failure != null;
''',
      r'''
import 'package:trama/widgets.dart';

final failure = state<String?>('failure', null);
// ignore: unnecessary_null_comparison
final bool shown = failure.neq(null);
''',
      UseExprNullComparison.new,
    );
  }

  Future<void> test_fix_uses_eq_null_with_null_on_the_left() async {
    await assertFix(
      r'''
import 'package:trama/widgets.dart';

final id = param<String>('id');
// ignore: unnecessary_null_comparison
final bool missing = null == id;
''',
      r'''
import 'package:trama/widgets.dart';

final id = param<String>('id');
// ignore: unnecessary_null_comparison
final bool missing = id.eq(null);
''',
      UseExprNullComparison.new,
    );
  }
}
