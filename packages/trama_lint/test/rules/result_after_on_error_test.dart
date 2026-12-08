import 'package:test_reflective_loader/test_reflective_loader.dart';
import 'package:trama_lint/src/rules/result_after_on_error.dart';

import '../support.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ResultAfterOnErrorTest);
  });
}

@reflectiveTest
class ResultAfterOnErrorTest extends TramaRuleTest {
  @override
  void setUp() {
    rule = ResultAfterOnError();
    super.setUp();
  }

  Future<void> test_reads_into_after_on_error() async {
    const code = r'''
import 'package:trama/widgets.dart';

const api = ServiceSpec('shop.api');
final orders = state<Object?>('orders', null);
final failure = state<String?>('failure', null);
final loading = state('loading', false);
final response = local<HttpResult?>('response');

final a = FilledButton(
  onPressed: Do.get(api, '/orders', into: response)
      .onError((e) => Do.set(failure, e.message))
      .whenComplete(Do.set(loading, .literal(false)))
      .then(Do.set(orders, response['body'])),
);
final b = FilledButton(
  onPressed: Do.set(loading, .literal(true))
      .then(Do.post(api, '/orders').into(response))
      .onErrorDo(Do.nothing)
      .then(Do.set(orders, response)),
);
final c = FilledButton(
  onPressed: fetch(api, path: '/a', result: response, onError: Do.nothing)
      .then(Do.set(orders, response)),
);
''';
    await assertDiagnostics(code, [
      lintAt(code, 'then', occurrence: 1),
      lintAt(code, 'then', occurrence: 3),
      lintAt(code, 'then', occurrence: 4),
    ]);
  }

  Future<void> test_guarded_or_not_after_a_failure() async {
    await assertNoDiagnostics(r'''
import 'package:trama/widgets.dart';

const api = ServiceSpec('shop.api');
final orders = state<Object?>('orders', null);
final failure = state<String?>('failure', null);
final response = local<HttpResult?>('response');

// Guarded.
final a = FilledButton(
  onPressed: Do.get(api, '/orders', into: response)
      .onError((e) => Do.set(failure, e.message))
      .then(Do.when(response.isNotNull, then: Do.set(orders, response))),
);
final b = FilledButton(
  onPressed: Do.get(api, '/orders', into: response)
      .onErrorDo(Do.nothing)
      .then(If(response.isNotNull, then: Do.set(orders, response)))
      .then(Do.set(orders, when(response.isNotNull, response.cast(), const .literal(null))))
      .then(Do.set(orders, response['body'].orElse(const .literal([])))),
);
// Without onError the failure stops the sequence.
final c = FilledButton(
  onPressed: Do.get(api, '/orders', into: response)
      .then(Do.set(orders, response)),
);
// onError applies to the last step: the request has none.
final d = FilledButton(
  onPressed: Do.get(api, '/orders', into: response)
      .then(Do.set(failure, .literal(null)))
      .onErrorDo(Do.nothing)
      .then(Do.set(orders, response)),
);
// The handler gives the local a value; the next step reads another one.
final e = FilledButton(
  onPressed: Do.get(api, '/orders', into: response)
      .onError((e) => Do.set(response, .literal(null)))
      .then(Do.set(orders, response)),
);
final f = FilledButton(
  onPressed: Do.get(api, '/orders', into: response)
      .onErrorDo(Do.nothing)
      .then(Do.set(failure, .literal(null))),
);
''');
  }

  Future<void> test_fix_wraps_in_when() async {
    await assertFix(
      r'''
import 'package:trama/widgets.dart' as dsl;

const api = dsl.ServiceSpec('shop.api');
final orders = dsl.state<Object?>('orders', null);
final response = dsl.local<dsl.HttpResult?>('response');
final a = dsl.Do.get(api, '/orders', into: response)
    .onErrorDo(dsl.Do.nothing)
    .then(dsl.Do.set(orders, response));
''',
      r'''
import 'package:trama/widgets.dart' as dsl;

const api = dsl.ServiceSpec('shop.api');
final orders = dsl.state<Object?>('orders', null);
final response = dsl.local<dsl.HttpResult?>('response');
final a = dsl.Do.get(api, '/orders', into: response)
    .onErrorDo(dsl.Do.nothing)
    .then(dsl.Do.when(response.isNotNull, then: dsl.Do.set(orders, response)));
''',
      GuardResult.new,
    );
  }
}
