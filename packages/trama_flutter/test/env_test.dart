import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'support/plain_widgets.dart';

Map<String, Object?> _expr(String source) => {r'$': source};

Map<String, Object?> _text(Object? text) => {'type': 'text', 'data': text};

Map<String, Object?> _button(String label, List<Object?> tap) => {
  'type': 'filledButton',
  'on': {'pressed': tap},
  'children': [_text(label)],
};

final _files = publishScreens('app', {
  'home': {
    'sdui': 1,
    'id': 'app/home',
    'state': <String, Object?>{},
    'root': {
      'type': 'column',
      'children': [
        _text(_expr("'home ' + (env.user.name ?? 'guest')")),
        _button('open', [
          {'do': 'push', 'screen': 'app/detail'},
        ]),
        _button('dialog', [
          {'do': 'showGeneralDialog', 'screen': 'app/detail'},
        ]),
      ],
    },
  },
  'detail': {
    'sdui': 1,
    'id': 'app/detail',
    'state': <String, Object?>{},
    'root': _text(
      _expr("'detail ' + (env.user.name ?? 'guest') + ' ' + (env.tab ?? '-')"),
    ),
  },
});

void main() {
  late ValueNotifier<Map<String, Object?>> session;
  late TramaFlutter trama;
  late List<TramaController?> controllers;
  late List<TramaError> errors;

  setUp(() {
    session = ValueNotifier({'user': null});
    errors = [];
    controllers = [];
    trama = TramaFlutter(
      registry: (TramaWidgets()..use(plainWidgets)).freeze(),
      remote: MapSource(_files),
      env: const {'locale': 'en'},
      envListenable: session,
      onError: errors.add,
    );
  });

  Widget app() => TramaScope(
    trama: trama,
    child: plainApp(
      home: TramaScreen(
        'app/home',
        env: const {'tab': 'offers'},
        onController: controllers.add,
      ),
    ),
  );

  testWidgets('a new root env reaches the open screen without loading it '
      'again', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(find.text('home guest'), findsOneWidget);
    expect(trama.env, {'locale': 'en', 'user': null});

    session.value = {
      'user': {'name': 'Ada'},
    };
    await tester.pumpAndSettle();

    expect(find.text('home Ada'), findsOneWidget);
    expect(controllers, hasLength(1));
    expect(controllers.single!.envSnapshot['locale'], 'en');
    expect(errors, isEmpty);
  });

  testWidgets('a pushed screen starts with the env of the screen that '
      'opened it and still follows the root', (tester) async {
    session.value = {
      'user': {'name': 'Ada'},
    };
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('detail Ada offers'), findsOneWidget);

    session.value = {
      'user': {'name': 'Grace'},
    };
    await tester.pumpAndSettle();
    expect(find.text('detail Grace offers'), findsOneWidget);
    expect(errors, isEmpty);
  });

  testWidgets('a screen in a dialog starts with the env of its opener', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tester.tap(find.text('dialog'));
    await tester.pumpAndSettle();
    expect(find.text('detail guest offers'), findsOneWidget);
    expect(errors, isEmpty);
  });

  testWidgets('openTramaScreen from native code gets the root env only', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    final context = tester.element(find.text('home guest'));
    final done = openTramaScreen(context, 'app/detail');
    await tester.pumpAndSettle();
    expect(find.text('detail guest -'), findsOneWidget);
    Navigator.of(tester.element(find.text('detail guest -'))).pop();
    await tester.pumpAndSettle();
    expect(await done, isNull);
  });
}
