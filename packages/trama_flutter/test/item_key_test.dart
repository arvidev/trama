import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'support/plain_widgets.dart';

void main() {
  testWidgets('each item of a keyed ForEach is a widget keyed <id>/<key>', (
    tester,
  ) async {
    final trama = TramaFlutter(
      registry: (TramaWidgets()..use(plainWidgets)).freeze(),
    );
    await tester.pumpWidget(
      TramaScope(
        trama: trama,
        child: plainApp(
          home: const TramaScreen.json({
            'sdui': 1,
            'state': {
              'items': [
                {'id': 'p01', 'name': 'Bananas'},
                {'id': 'p02', 'name': 'Pears'},
              ],
            },
            'root': {
              'type': 'column',
              'children': [
                {
                  'type': 'text',
                  'id': 'product',
                  'for': {'each': 'items', 'key': 'item.id'},
                  'data': {r'$': 'item.name'},
                },
              ],
            },
          }),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('product/p02')),
        matching: find.text('Pears'),
      ),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('product/p01')), findsOneWidget);
  });
}
