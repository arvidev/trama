import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:trama/export.dart';
import 'package:trama/trama.dart';
import 'package:trama/widgets.dart' as dsl;

import 'package:trama_core/testing.dart' show TestModule;

import 'support/inline_screen.dart';

void main() {
  group('generateCatalogSchema', () {
    test('builds valid Draft 2020-12 schema for basicCatalog', () {
      final schema = generateCatalogSchema(
        basicCatalog,
        title: 'Basic Trama',
        id: 'https://example.com/trama.schema.json',
      );

      expect(
        schema[r'$schema'],
        'https://json-schema.org/draft/2020-12/schema',
      );
      expect(schema[r'$id'], 'https://example.com/trama.schema.json');
      expect(schema['title'], 'Basic Trama');
      expect(schema['required'], ['sdui', 'root']);

      final props = schema['properties']! as Map<String, Object?>;
      expect(props['sdui'], {'const': 1});
      expect(
        props.keys,
        containsAll([
          'sdui',
          'id',
          'state',
          'params',
          'functions',
          'actions',
          'templates',
          'canPop',
          'on',
          'root',
        ]),
      );

      final defs = schema[r'$defs']! as Map<String, Object?>;
      expect(
        defs.keys,
        containsAll([
          'expr',
          'forLoop',
          'propType',
          'propDeclaration',
          'eventHandler',
          'actionStep',
          'node',
        ]),
      );

      final nodes =
          (defs['node']! as Map<String, Object?>)['oneOf']! as List<Object?>;
      // Template usage node + all basicCatalog components.
      expect(nodes.length, basicCatalog.components.length + 1);

      final textNode = nodes.cast<Map<String, Object?>>().firstWhere(
        (n) => ((n['properties']! as Map)['type'] as Map?)?['const'] == 'text',
      );
      final textProps = textNode['properties']! as Map<String, Object?>;
      expect(
        textProps.keys,
        containsAll(['data', 'style', 'textAlign', 'maxLines']),
      );
    });

    test('includes custom components, actions and service enums', () {
      const badge = ComponentSpec(
        'shop.badge',
        props: {
          'label': Prop(PropType.string, required: true),
          'tone': Prop(PropType.oneOf(['info', 'warn'])),
          'tint': Prop(PropType.color),
          'padding': Prop(PropType.insets),
        },
        events: {'tap'},
        slots: {'icon'},
        children: ChildPolicy.one,
        bind: PropType.string,
      );
      const track = ActionSpec(
        'shop.track',
        args: {'event': Prop(PropType.string, required: true)},
      );
      const ordersApi = ServiceSpec('shop.orders');
      final catalog = TramaCatalog(
        components: const [badge],
        actions: const [track],
        services: const [ordersApi],
      );
      final merged = TramaCatalog.merge([basicCatalog, catalog]);
      final schema = generateCatalogSchema(merged);
      final defs = schema[r'$defs']! as Map<String, Object?>;

      final nodes = (defs['node']! as Map)['oneOf']! as List;
      final badgeNode = nodes.cast<Map<String, Object?>>().firstWhere(
        (n) =>
            ((n['properties']! as Map)['type'] as Map?)?['const'] ==
            'shop.badge',
      );
      expect(badgeNode['required'], ['type', 'label']);
      final badgeProps = badgeNode['properties']! as Map<String, Object?>;
      expect(badgeProps.keys, containsAll(['on', 'slots', 'children', 'bind']));
      expect((badgeProps['children']! as Map)['maxItems'], 1);

      final steps = (defs['actionStep']! as Map)['oneOf']! as List;
      final fetchStep = steps.cast<Map<String, Object?>>().firstWhere(
        (s) => ((s['properties']! as Map)['do'] as Map?)?['const'] == 'fetch',
      );
      final serviceProp =
          (fetchStep['properties']! as Map)['service']! as Map<String, Object?>;
      final serviceOneOf = serviceProp['oneOf']! as List;
      expect(serviceOneOf.first, {
        'enum': ['shop.orders'],
      });

      final trackStep = steps.cast<Map<String, Object?>>().firstWhere(
        (s) =>
            ((s['properties']! as Map)['do'] as Map?)?['const'] == 'shop.track',
      );
      expect(trackStep['required'], ['do', 'event']);
    });

    test('formatCatalogSchema outputs valid JSON with trailing newline', () {
      final text = formatCatalogSchema(basicCatalog);
      expect(text.endsWith('\n'), isTrue);
      final decoded = jsonDecode(text) as Map<String, Object?>;
      expect(decoded['type'], 'object');
    });
  });

  group('runExport --schema', () {
    late Directory temp;

    setUp(() async {
      temp = await Directory.systemTemp.createTemp('trama_schema_export_');
    });

    tearDown(() async {
      if (temp.existsSync()) await temp.delete(recursive: true);
    });

    test('writes JSON Schema file alongside export output', () async {
      final outDir = '${temp.path}/out';
      final schemaFile = '${temp.path}/schemas/shop.schema.json';
      final stdoutBuf = StringBuffer();
      final stderrBuf = StringBuffer();

      final code = await runExport(
        ['--out', outDir, '--schema', schemaFile],
        [
          TestModule('shop', [
            InlineScreen(id: 'shop/home', build: () => const dsl.Text('Hello')),
          ]),
        ],
        package: 'shop_screens',
        output: stdoutBuf,
        diagnostics: stderrBuf,
      );

      expect(code, 0, reason: '$stderrBuf');
      expect(stdoutBuf.toString(), contains('wrote JSON Schema'));
      final file = File(schemaFile);
      expect(file.existsSync(), isTrue);
      final parsed =
          jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
      expect(parsed['title'], 'shop_screens SDUI document');
    });

    test('parseExportOptions parses --schema and rejects missing value', () {
      final options = parseExportOptions(['--schema', 'docs/trama.json']);
      expect(options.schema, 'docs/trama.json');
      expect(
        () => parseExportOptions(['--schema']),
        throwsA(isA<ExportUsageException>()),
      );
    });
  });
}
