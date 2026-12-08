import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trama/trama.dart' show basicCatalog;
import 'package:trama/widgets.dart' as t;
import 'package:trama_flutter/src/dev/hub.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'support/plain_widgets.dart';

/// What the "code" of the base_sdui says; a hot reload reads it again.
String _label = 'one';
bool _broken = false;
bool _withWallet = true;

final class _Home extends t.Screen {
  _Home() : super('demo/home');

  late final count = t.state('count', 0);

  @override
  t.Widget build() => t.Column(
    children: [
      t.Text('$_label $count'),
      t.FilledButton(
        onPressed: count.set(count + const .literal(1)),
        child: const t.Text('Add'),
      ),
    ],
  );
}

final class _Broken extends t.Screen {
  _Broken() : super('elsewhere/broken');

  @override
  t.Widget build() => const t.Text('never');
}

final class _Balance extends t.Screen {
  _Balance() : super('wallet/balance');

  @override
  t.Widget build() => const t.Text('balance');
}

final class _DemoModule extends t.TramaModule {
  @override
  String get namespace => 'demo';

  @override
  List<t.Screen> get screens => [_Home(), if (_broken) _Broken()];
}

final class _WalletModule extends t.TramaModule {
  @override
  String get namespace => 'wallet';

  @override
  List<t.Screen> get screens => [_Balance()];
}

final class _Screens extends t.TramaScreens {
  @override
  List<t.TramaModule> get modules => [
    _DemoModule(),
    if (_withWallet) _WalletModule(),
  ];
}

Widget _app(TramaFlutter trama, Widget child) => TramaScope(
  trama: trama,
  child: plainApp(home: child),
);

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump();
  }
}

Future<void> _hotReload(WidgetTester tester) async {
  unawaited(tester.binding.reassembleApplication());
  await _settle(tester);
}

void main() {
  setUp(() {
    _label = 'one';
    _broken = false;
    _withWallet = true;
  });

  tearDown(() {
    TramaDev.unlink();
    DevHub.instance.reset();
  });

  test('without a link the fallback itself comes back', () {
    const fallback = AssetSource('assets/trama');
    expect(identical(TramaDev.sourceOr(fallback), fallback), isTrue);
  });

  test('a linked base_sdui serves its planned files, and the fallback the '
      'rest', () async {
    TramaDev.link(_Screens.new, base: basicCatalog);
    final source = TramaDev.sourceOr(
      MapSource({
        'other/manifest.json': [1, 2, 3],
      }),
    );
    expect(DevHub.instance.active, isTrue);
    final manifest = await source.read(
      const SourceRequest('demo/manifest.json'),
    );
    expect(manifest.metadata['trama-dev'], 'linked');
    expect(
      (await source.read(const SourceRequest('other/manifest.json'))).bytes,
      [1, 2, 3],
    );
  });

  testWidgets('a hot reload plans the screens again: the open screen shows '
      'the new code and keeps its state', (tester) async {
    TramaDev.link(_Screens.new, base: basicCatalog);
    final trama = TramaFlutter(
      registry: (TramaWidgets()..use(plainWidgets)).freeze(),
      remote: TramaDev.sourceOr(MapSource(const {})),
    );
    await tester.pumpWidget(_app(trama, const TramaScreen('demo/home')));
    await _settle(tester);
    expect(find.text('one 0'), findsOneWidget);

    await tester.tap(find.text('Add'));
    await _settle(tester);
    expect(find.text('one 1'), findsOneWidget);

    _label = 'two';
    await _hotReload(tester);
    expect(find.text('two 1'), findsOneWidget);
  });

  testWidgets('a plan that fails keeps the last good version under a '
      'warning until the code is fixed', (tester) async {
    TramaDev.link(_Screens.new, base: basicCatalog);
    final trama = TramaFlutter(
      registry: (TramaWidgets()..use(plainWidgets)).freeze(),
      remote: TramaDev.sourceOr(MapSource(const {})),
    );
    await tester.pumpWidget(_app(trama, const TramaScreen('demo/home')));
    await _settle(tester);

    _broken = true;
    _label = 'two';
    await _hotReload(tester);
    expect(find.text('one 0'), findsOneWidget);
    expect(DevHub.instance.problemOf('demo'), isNotNull);
    expect(find.byKey(const ValueKey('trama-dev-banner')), findsOneWidget);

    _broken = false;
    await _hotReload(tester);
    expect(find.text('two 0'), findsOneWidget);
    expect(DevHub.instance.problemOf('demo'), isNull);
    expect(find.byKey(const ValueKey('trama-dev-banner')), findsNothing);
  });

  test('a module the TramaScreens no longer lists is announced as '
      'removed', () async {
    TramaDev.link(_Screens.new, base: basicCatalog);
    final source = TramaDev.sourceOr(MapSource(const {}));
    final changes = <DevChange>[];
    final subscription = DevHub.instance.changes.listen(changes.add);
    _withWallet = false;
    DevHub.instance.reassembled();
    await Future<void>.delayed(Duration.zero);
    await subscription.cancel();
    expect(changes.single.namespace, 'wallet');
    expect(changes.single.removed, {'wallet/balance'});
    await expectLater(
      source.read(const SourceRequest('wallet/manifest.json')),
      throwsA(isA<SourceNotFound>()),
    );
  });
}
