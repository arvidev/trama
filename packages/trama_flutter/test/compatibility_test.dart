import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trama/export.dart' show ExportPlan, ExportPlanner, ScreenEntry;
import 'package:trama/trama.dart' show basicCatalog;
import 'package:trama/widgets.dart' as dsl;
import 'package:trama_flutter/trama_flutter.dart';

import 'support/plain_widgets.dart';

const _rating = ComponentSpec(
  'loja.avaliacao',
  props: {'nota': Prop(PropType.integer, required: true)},
);

final class _Rating extends dsl.StatelessWidget {
  const _Rating();

  @override
  dsl.Widget build(dsl.BuildContext context) =>
      const dsl.Node(_rating, props: {'nota': 4});
}

Widget _stars(TramaContext c) => Text('★' * (c.integer('nota') ?? 0));

/// Exports [screen] as `loja/<name>`, keeping the candidates of
/// [previous].
ExportPlan _export(
  String name,
  dsl.Widget Function() screen, {
  ExportPlan? previous,
}) {
  final plan =
      ExportPlanner(
        catalog: TramaCatalog(components: const [_rating]),
        base: basicCatalog,
        package: 'loja_screens',
      ).plan([
        ScreenEntry(
          'lib/screens/$name.dart',
          () => dsl.Screen(id: 'loja/$name', build: screen),
        ),
      ], previous: previous?.manifest);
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
        if (key != 'manifest.json') files['loja/$key'] = value;
      }
    }
    screens.add(history.last.manifest!.screens.single);
  }
  final manifest = Manifest(
    namespace: 'loja',
    package: 'loja_screens',
    screens: screens,
  );
  return MapSource({
    ...files,
    'loja/manifest.json': const JsonTramaCodec().encode(manifest.toJson()),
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
            ? 'atualize o app'
            : 'erro',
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
  final textOnly = _export('produto', () => const dsl.Text('Nota 4 de 5'));
  final rated = _export('produto', _Rating.new, previous: textOnly);
  final summary = _export(
    'resumo',
    () => const dsl.Fallback(
      child: _Rating(),
      fallback: dsl.Text('Nota 4 de 5'),
    ),
  );
  final blocked = _export('avaliacoes', _Rating.new);
  final cdn = _cdn({
    'produto': [textOnly, rated],
    'resumo': [summary],
    'avaliacoes': [blocked],
  });

  group('dois apps, capacidades diferentes', () {
    testWidgets('cada um abre o candidato mais novo que suporta', (
      tester,
    ) async {
      await _App(cdn, withRating: false).open(tester, 'loja/produto');
      expect(find.text('Nota 4 de 5'), findsOneWidget);

      await _App(cdn, withRating: true).open(tester, 'loja/produto');
      expect(find.text('★★★★'), findsOneWidget);
      expect(find.text('Nota 4 de 5'), findsNothing);
    });

    testWidgets('com Fallback, o app antigo mostra o substituto', (
      tester,
    ) async {
      final old = _App(cdn, withRating: false);
      await old.open(tester, 'loja/resumo');
      expect(find.text('Nota 4 de 5'), findsOneWidget);
      expect(
        old.errors.map((error) => error.kind),
        [ErrorKind.unknownComponent],
      );

      final current = _App(cdn, withRating: true);
      await current.open(tester, 'loja/resumo');
      expect(find.text('★★★★'), findsOneWidget);
      expect(current.errors, isEmpty);
    });

    testWidgets('sem candidato que abre, o app decide pedir a atualização', (
      tester,
    ) async {
      final old = _App(cdn, withRating: false);
      await old.open(tester, 'loja/avaliacoes');
      expect(find.text('atualize o app'), findsOneWidget);
      final error = old.errors.single as TramaLoadError;
      expect(error.missing, ['component loja.avaliacao v1']);
    });
  });
}
