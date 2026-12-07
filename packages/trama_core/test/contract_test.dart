import 'package:test/test.dart';
import 'package:trama/trama.dart';

void main() {
  group('PropType', () {
    test('tipos primitivos aceitam só o próprio valor', () {
      expect(PropType.string.accepts('a'), true);
      expect(PropType.string.accepts(1), false);
      expect(PropType.number.accepts(1), true);
      expect(PropType.number.accepts(1.5), true);
      expect(PropType.number.accepts('1'), false);
      expect(PropType.integer.accepts(2), true);
      expect(PropType.integer.accepts(2.0), true);
      expect(PropType.integer.accepts(2.5), false);
      expect(PropType.boolean.accepts(false), true);
      expect(PropType.boolean.accepts(0), false);
      expect(PropType.list.accepts(<Object?>[]), true);
      expect(PropType.list.accepts(<String, Object?>{}), false);
      expect(PropType.map.accepts(<String, Object?>{}), true);
      expect(PropType.map.accepts(<Object?>[]), false);
      expect(PropType.any.accepts(Object()), true);
    });

    test('color aceita #RRGGBB e #AARRGGBB', () {
      expect(PropType.color.accepts('#9E9E9E'), true);
      expect(PropType.color.accepts('#ff9e9e9e'), true);
      expect(PropType.color.accepts('#9E9'), false);
      expect(PropType.color.accepts('9E9E9E'), false);
      expect(PropType.color.accepts('#GGGGGG'), false);
      expect(PropType.color.accepts(0xFF9E9E9E), false);
    });

    test('insets aceita número, [h, v] e [l, t, r, b]', () {
      expect(PropType.insets.accepts(8), true);
      expect(PropType.insets.accepts([8, 4]), true);
      expect(PropType.insets.accepts([1, 2, 3, 4.5]), true);
      expect(PropType.insets.accepts([1, 2, 3]), false);
      expect(PropType.insets.accepts([1, '2']), false);
      expect(PropType.insets.accepts('8'), false);
    });

    test('oneOf aceita só os valores listados', () {
      const type = PropType.oneOf(['bold', 700]);
      expect(type.accepts('bold'), true);
      expect(type.accepts(700), true);
      expect(type.accepts('normal'), false);
      expect(type.accepts(701), false);
    });

    test('cada tipo é um subtipo sealed', () {
      String kind(PropType type) => switch (type) {
        StringType() => 'string',
        NumberType() => 'number',
        IntegerType() => 'integer',
        BooleanType() => 'boolean',
        ColorType() => 'color',
        InsetsType() => 'insets',
        ListType() => 'list',
        MapType() => 'map',
        AnyType() => 'any',
        OneOfType(:final values) => 'oneOf $values',
        ValueType(:final name) => name,
        StatesType(:final value) => 'states ${value.toJson()}',
        NodeType() => 'node',
      };
      expect(kind(PropType.color), 'color');
      expect(kind(const PropType.oneOf(['a'])), 'oneOf [a]');
      for (final type in [
        PropType.string,
        PropType.number,
        PropType.integer,
        PropType.boolean,
        PropType.color,
        PropType.insets,
        PropType.list,
        PropType.map,
        PropType.any,
      ]) {
        expect(kind(type), type.toJson());
      }
    });

    test('null equivale a ausente e é aceito por todo tipo', () {
      expect(PropType.string.accepts(null), true);
      expect(PropType.color.accepts(null), true);
      expect(const PropType.oneOf(['a']).accepts(null), true);
    });

    test('toJson', () {
      expect(PropType.string.toJson(), 'string');
      expect(PropType.insets.toJson(), 'insets');
      expect(const PropType.oneOf(['a', 1]).toJson(), {
        'oneOf': ['a', 1],
      });
    });
  });

  group('specs', () {
    test('valores padrão', () {
      const spec = ComponentSpec('app.cartao');
      expect(spec.props, isEmpty);
      expect(spec.events, isEmpty);
      expect(spec.slots, isEmpty);
      expect(spec.children, ChildPolicy.none);
      expect(spec.bind, isNull);
      expect(spec.version, 1);
      expect(const ActionSpec('app.toast').version, 1);
      expect(const FunctionSpec('app.brl').version, 1);
    });

    test('ServiceSpec tem nome e versão', () {
      const spec = ServiceSpec('cartoes', version: 2);
      expect(spec.name, 'cartoes');
      expect(spec.version, 2);
      expect(const ServiceSpec('x').version, 1);
    });

    test('aridade da função', () {
      const fixa = FunctionSpec('f', minArgs: 1, maxArgs: 2);
      expect(fixa.acceptsArity(0), false);
      expect(fixa.acceptsArity(1), true);
      expect(fixa.acceptsArity(2), true);
      expect(fixa.acceptsArity(3), false);
      const livre = FunctionSpec('g');
      expect(livre.acceptsArity(0), true);
      expect(livre.acceptsArity(10), true);
    });
  });

  group('TramaCatalog', () {
    test('indexa por nome', () {
      final catalog = TramaCatalog(
        components: const [ComponentSpec('app.cartao')],
        actions: const [ActionSpec('app.toast')],
        functions: const [FunctionSpec('app.brl')],
      );
      expect(catalog.components.keys, ['app.cartao']);
      expect(catalog.actions.keys, ['app.toast']);
      expect(catalog.functions.keys, ['app.brl']);
    });

    test('nome repetido lança ArgumentError', () {
      expect(
        () => TramaCatalog(
          components: const [
            ComponentSpec('app.cartao'),
            ComponentSpec('app.cartao'),
          ],
        ),
        throwsArgumentError,
      );
      expect(
        () =>
            TramaCatalog(actions: const [ActionSpec('a.b'), ActionSpec('a.b')]),
        throwsArgumentError,
      );
      expect(
        () => TramaCatalog(
          functions: const [FunctionSpec('f'), FunctionSpec('f')],
        ),
        throwsArgumentError,
      );
    });

    test('merge junta as partes', () {
      final merged = TramaCatalog.merge([
        basicCatalog,
        TramaCatalog(
          components: const [ComponentSpec('app.cartao')],
          actions: const [ActionSpec('app.toast')],
          functions: const [FunctionSpec('app.brl')],
        ),
      ]);
      expect(merged.components, contains('text'));
      expect(merged.components, contains('app.cartao'));
      expect(merged.actions.keys, [
        'fetch',
        ...SdkActionSpecs.navigation.map((spec) => spec.name),
        ...SdkActionSpecs.feeds.map((spec) => spec.name),
        ...materialActionSpecs.map((spec) => spec.name),
        'app.toast',
      ]);
      expect(merged.functions, contains('app.brl'));
      expect(merged.functions, contains('len'));
    });

    test('merge com nome repetido lança ArgumentError', () {
      expect(
        () => TramaCatalog.merge([
          basicCatalog,
          TramaCatalog(components: const [ComponentSpec('text')]),
        ]),
        throwsArgumentError,
      );
      expect(
        () => TramaCatalog.merge([
          basicCatalog,
          TramaCatalog(functions: const [FunctionSpec('len')]),
        ]),
        throwsArgumentError,
      );
    });

    test('mapas não podem ser alterados', () {
      expect(
        () => basicCatalog.components['x'] = const ComponentSpec('x'),
        throwsUnsupportedError,
      );
    });
  });
}
