import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trama/export.dart' show sha256;
import 'package:trama_components/material.dart';
import 'package:trama_flutter/trama_flutter.dart';

List<int> _bytes(Object? json) => utf8.encode(jsonEncode(json));

/// The files of the namespace `hy` with [docs] by name, as an export
/// writes them.
Map<String, List<int>> _publish(Map<String, Map<String, Object?>> docs) => {
  for (final MapEntry(:key, :value) in docs.entries)
    'hy/files/$key.json': _bytes(value),
  'hy/manifest.json': _bytes({
    'manifest': 1,
    'namespace': 'hy',
    'package': 'hy_screens',
    'screens': [
      for (final MapEntry(:key, :value) in docs.entries)
        {
          'candidates': [
            {
              'bytes': _bytes(value).length,
              'file': 'files/$key.json',
              'hash': sha256(_bytes(value)),
              'requires': {
                'actions': <String, Object?>{},
                'components': <String, Object?>{},
                'expr': 1,
                'functions': <String, Object?>{},
                'sdui': 1,
              },
            },
          ],
          'id': 'hy/$key',
          'source': 'lib/$key.dart',
        },
    ],
  }),
};

final _files = _publish({
  'pick': {
    'sdui': 1,
    'id': 'hy/pick',
    'params': {
      'zip': {'type': 'string'},
    },
    'state': {
      'cart': {'zip': '-'},
    },
    'shared': ['cart'],
    'root': {
      'type': 'column',
      'mainAxisSize': 'min',
      'children': [
        {
          'type': 'text',
          'data': {r'$': r"'zip ${params.zip}, cart ${cart.zip}'"},
        },
        {
          'type': 'textButton',
          'on': {
            'pressed': [
              {'do': 'set', 'path': 'cart.zip', 'value': '01000'},
              {'do': 'pop', 'result': 'picked'},
            ],
          },
          'children': [
            {'type': 'text', 'data': 'pick'},
          ],
        },
      ],
    },
  },
});

TramaFlutter _trama() => TramaFlutter(
  registry: (TramaWidgets()..use(materialComponents)).freeze(),
  remote: MapSource(_files),
);

Future<BuildContext> _page(
  WidgetTester tester, {
  TramaSharedState? shared,
}) async {
  late BuildContext page;
  Widget body = Builder(
    builder: (context) {
      page = context;
      return const Text('native page');
    },
  );
  if (shared != null) body = TramaSharedScope(state: shared, child: body);
  await tester.pumpWidget(
    TramaScope(
      trama: _trama(),
      child: MaterialApp(home: Scaffold(body: body)),
    ),
  );
  return page;
}

void main() {
  test('materialComponents registers the Material presenters', () {
    final snapshot = (TramaWidgets()..use(materialComponents)).freeze();
    expect(
      snapshot.presenters.keys,
      containsAll(['generalDialog', 'dialog', 'modalBottomSheet']),
    );
  });

  testWidgets('showTramaDialog opens a screen in a Material dialog and '
      'gives back the value of pop', (tester) async {
    final page = await _page(tester);
    final result = showTramaDialog(page, 'hy/pick', params: {'zip': '123'});
    await tester.pumpAndSettle();
    expect(find.text('zip 123, cart -'), findsOneWidget);
    expect(
      ModalRoute.of(tester.element(find.text('zip 123, cart -'))),
      isA<DialogRoute<Object?>>().having(
        (route) => route.settings.name,
        'name',
        'hy/pick',
      ),
    );
    await tester.tap(find.text('pick'));
    await tester.pumpAndSettle();
    expect(await result, 'picked');
    expect(find.text('zip 123, cart -'), findsNothing);
  });

  testWidgets('showTramaDialog is dismissed by the barrier with null', (
    tester,
  ) async {
    final page = await _page(tester);
    final result = showTramaDialog(page, 'hy/pick');
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();
    expect(await result, isNull);
  });

  testWidgets('showTramaModalBottomSheet opens a screen in a sheet that '
      'writes the state the page shares', (tester) async {
    final checkout = TramaSharedState({
      'cart': {'zip': 'old'},
    });
    final page = await _page(tester, shared: checkout);
    final result = showTramaModalBottomSheet(
      page,
      'hy/pick',
      params: {'zip': '9'},
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: const Color(0xFFFFFFFF),
    );
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.text('zip 9, cart old'), findsOneWidget);
    await tester.tap(find.text('pick'));
    await tester.pumpAndSettle();
    expect(await result, 'picked');
    expect(checkout.read('cart.zip'), '01000');
    expect(find.byType(BottomSheet), findsNothing);
  });

  testWidgets('isDismissible false keeps the sheet when the barrier is '
      'tapped', (tester) async {
    final page = await _page(tester);
    unawaited(
      showTramaModalBottomSheet(page, 'hy/pick', isDismissible: false),
    );
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
  });
}
