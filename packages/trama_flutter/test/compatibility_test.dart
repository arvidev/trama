import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trama/export.dart' show ExportPlan, ExportPlanner;
import 'package:trama/testing.dart' show TestModule;
import 'package:trama/trama.dart' show basicCatalog;
import 'package:trama/widgets.dart' as dsl;
import 'package:trama_flutter/trama_flutter.dart';
import 'package:trama_core/renderer.dart'
    show ComponentDefinition, RegistryDefinitions;
import 'package:trama_flutter/src/component.dart' show TramaContext;

import 'support/plain_widgets.dart';

const _rating = ComponentSpec(
  'shop.rating',
  props: {'rating': Prop(PropType.integer, required: true)},
);

final class _Rating extends dsl.TramaWidget {
  const _Rating();

  @override
  String get type => _rating.name;

  @override
  void encode(dsl.NodeWriter w) => w.config('rating', 4);
}

/// A screen whose root [build] gives.
final class _Inline extends dsl.Screen {
  _Inline(super.id, this._build);

  final dsl.Widget Function() _build;

  @override
  dsl.Widget build() => _build();
}

Widget _stars(TramaContext c) => Text('★' * (c.integer('rating') ?? 0));

/// Exports [screen] as `shop/<name>`, keeping the candidates of
/// [previous].
ExportPlan _export(
  String name,
  dsl.Widget Function() screen, {
  ExportPlan? previous,
}) {
  final plan = ExportPlanner(
    TestModule('shop', [
      _Inline('shop/$name', screen),
    ], catalog: TramaCatalog(components: const [_rating])),
    base: basicCatalog,
    package: 'shop_screens',
  ).plan(previous: previous?.manifest);
  if (plan.errors.isNotEmpty) throw StateError('${plan.errors}');
  return plan;
}

/// One CDN with every file of [plans]; the manifest is the one of the last
/// plan of each screen.
MapSource _cdn(Map<String, List<ExportPlan>> plans) {
  final files = <String, List<int>>{};
  final screens = <ManifestEntry>[];
  for (final history in plans.values) {
    for (final plan in history) {
      for (final MapEntry(:key, :value) in plan.files.entries) {
        if (key != 'manifest.json') files['shop/$key'] = value;
      }
    }
    screens.add(history.last.manifest!.screens.single);
  }
  final manifest = Manifest(
    namespace: 'shop',
    package: 'shop_screens',
    screens: screens,
  );
  return MapSource({
    ...files,
    'shop/manifest.json': const JsonTramaCodec().encode(manifest.toJson()),
  });
}

/// An app released before the rating ([withRating] false) or with it.
final class _App {
  _App(MapSource cdn, {required bool withRating}) {
    final registry = TramaWidgets()..use(plainWidgets);
    if (withRating) {
      registry.component(const ComponentDefinition(_rating, _stars));
    }
    trama = TramaFlutter(
      registry: registry.freeze(),
      remote: cdn,
      onError: errors.add,
      errorBuilder: (context, error) => Text(
        error is TramaLoadError && error.kind == ErrorKind.version
            ? 'update the app'
            : 'error',
      ),
    );
  }

  late final TramaFlutter trama;
  final errors = <TramaError>[];

  Future<void> open(WidgetTester tester, String id) async {
    await tester.pumpWidget(
      TramaScope(
        trama: trama,
        child: plainApp(home: TramaScreen(id)),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await tester.pump();
    }
  }
}

void main() {
  final textOnly = _export('product', () => const dsl.Text('Rated 4 of 5'));
  final rated = _export('product', _Rating.new, previous: textOnly);
  final summary = _export(
    'summary',
    () => const dsl.Fallback(
      child: _Rating(),
      fallback: dsl.Text('Rated 4 of 5'),
    ),
  );
  final blocked = _export('ratings', _Rating.new);
  final cdn = _cdn({
    'product': [textOnly, rated],
    'summary': [summary],
    'ratings': [blocked],
  });

  group('two apps, different capabilities', () {
    testWidgets('each one opens the newest candidate it supports', (
      tester,
    ) async {
      await _App(cdn, withRating: false).open(tester, 'shop/product');
      expect(find.text('Rated 4 of 5'), findsOneWidget);

      await _App(cdn, withRating: true).open(tester, 'shop/product');
      expect(find.text('★★★★'), findsOneWidget);
      expect(find.text('Rated 4 of 5'), findsNothing);
    });

    testWidgets('with Fallback, the old app shows the replacement', (
      tester,
    ) async {
      final old = _App(cdn, withRating: false);
      await old.open(tester, 'shop/summary');
      expect(find.text('Rated 4 of 5'), findsOneWidget);
      expect(
        old.errors.map((error) => error.kind),
        [ErrorKind.unknownComponent],
      );

      final current = _App(cdn, withRating: true);
      await current.open(tester, 'shop/summary');
      expect(find.text('★★★★'), findsOneWidget);
      expect(current.errors, isEmpty);
    });

    testWidgets(
      'with no candidate that opens, the app decides to ask for an update',
      (
        tester,
      ) async {
        final old = _App(cdn, withRating: false);
        await old.open(tester, 'shop/ratings');
        expect(find.text('update the app'), findsOneWidget);
        final error = old.errors.single as TramaLoadError;
        expect(error.missing, ['component shop.rating v1']);
      },
    );
  });
}
