import 'package:test_reflective_loader/test_reflective_loader.dart';
import 'package:trama_lint/src/rules/avoid_expr_equality.dart';

import '../support.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AvoidExprEqualityTest);
  });
}

@reflectiveTest
class AvoidExprEqualityTest extends TramaRuleTest {
  @override
  void setUp() {
    rule = AvoidExprEquality();
    super.setUp();
  }

  Future<void> test_equality_on_an_expression() async {
    const code = r'''
import 'package:trama/widgets.dart';

final count = state('count', 0);
final bool same = count == 3;
final bool other = 3 != count;
''';
    await assertDiagnostics(code, [
      lintAt(code, 'count == 3'),
      lintAt(code, '3 != count'),
    ]);
  }

  Future<void> test_eq_and_null_checks() async {
    await assertNoDiagnostics(r'''
import 'package:trama/widgets.dart';

final count = state('count', 0);
final same = count.eq(.literal(3));
Expr<int>? maybe() => null;
final bool declared = maybe() != null;
final bool numbers = 1 == 2;
''');
  }

  Future<void> test_fix_uses_eq() async {
    await assertFix(
      r'''
import 'package:trama/widgets.dart';

final count = state('count', 0);
final bool same = count == 3;
''',
      r'''
import 'package:trama/widgets.dart';

final count = state('count', 0);
final bool same = count.eq(.literal(3));
''',
      UseExprEquality.new,
    );
  }

  Future<void> test_fix_keeps_an_expression_on_the_other_side() async {
    await assertFix(
      r'''
import 'package:trama/widgets.dart';

final count = state('count', 0);
final limit = state('limit', 3);
final bool same = count == limit;
''',
      r'''
import 'package:trama/widgets.dart';

final count = state('count', 0);
final limit = state('limit', 3);
final bool same = count.eq(limit);
''',
      UseExprEquality.new,
    );
  }

  Future<void> test_fix_wraps_and_uses_neq() async {
    await assertFix(
      r'''
import 'package:trama/widgets.dart';

final count = state('count', 0);
final bool other = 3 != count;
''',
      r'''
import 'package:trama/widgets.dart';

final count = state('count', 0);
final bool other = count.neq(.literal(3));
''',
      UseExprEquality.new,
    );
  }
}
