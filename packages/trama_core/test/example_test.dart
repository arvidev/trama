import 'package:test/test.dart';
import 'package:trama_core/renderer.dart';

import '../example/main.dart' as example;
import '../example/screens/order_details.dart' as order_details;

void main() {
  test('example: the page goes through every step', () async {
    final out = StringBuffer();
    final run = await example.runWalkthrough(out);
    final text = '$out';

    expect(run.plan.hasErrors, isFalse);
    expect(run.plan.manifest!.screens.map((s) => s.id), [
      'shop/confirm',
      'shop/order_details',
    ]);
    expect(text, contains('shop/order_details: no issues'));
    expect(text, contains('error unknown-identifier at root.children[0].data'));
    expect(text, contains('error missing-arg at root.on.pressed[0]'));
    expect(text, contains('app 1.0: no candidate; missing component'));
    expect(text, contains('a server that picks the screens answers app 1.0'));
    expect(text, contains('loaded shop/order_details from remote'));
    expect(text, contains('text#total data=Total: \$41.50'));
    expect(text, contains('failure="The server answered 503"'));
    expect(text, contains('text#status data=On the way'));

    final app = run.app;
    expect(app.errors, isEmpty);
    expect(app.events.map((event) => event.name), [
      'order_viewed',
      'order_viewed',
    ]);
    expect(app.events.first.data, {'id': 'A-1001', 'fromPush': true});
    expect(app.events.last.data, {'id': 'A-1001', 'fromPush': false});
    expect(app.toasts, [
      r'Coffee beans: $12.50 each',
      'Order A-1001 cancelled',
    ]);
    expect(app.api.requestsTo('GET', '/orders/A-1001'), hasLength(4));
    expect(app.api.requestsTo('PUT', '/orders/A-1001/note').single.body, {
      'note': 'Ring the bell',
    });
    expect(
      app.api.requestsTo('POST', '/orders/A-1001/cancel').single.body,
      {'reason': 'Ring the bell'},
    );
    expect(
      app.api.requests.every(
        (request) => request.headers['authorization'] == 'Bearer demo',
      ),
      isTrue,
    );
    expect(app.navigator.pushed, [
      'shop/confirm',
      '/support',
      'shop/confirm',
      'shop/confirm',
    ]);
    expect(app.navigator.popped, [
      {'cancelled': true, 'orderId': 'A-1001'},
    ]);

    expect(run.state['note'], 'Ring the bell');
    expect(run.state['cancelling'], isFalse);
    expect(run.state['loading'], isFalse);
    expect(run.state['failure'], isNull);
    expect((run.state['order']! as Map)['status'], 'shipped');
    expect(run.reopenedNote, 'Ring the bell');
  });

  test('example: the page JSON validates and declares params', () {
    final document = TramaDocument.parse(
      order_details.OrderDetailsScreen().toJson(),
    );
    expect(document.params.keys, ['orderId', 'fromPush']);
    expect(document.params['orderId']!.required, isTrue);
    expect(document.functions.keys, containsAll(['lineTotal', 'statusLabel']));
    expect(document.actions.keys, containsAll(['loadOrder', 'reload']));
    expect(document.on['refresh']!.policy, EventPolicy.restart);
    expect(document.guardsPop, isTrue);
  });
}
