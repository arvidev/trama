import 'package:test/test.dart';
import 'package:trama/trama.dart';

void main() {
  group('PropType', () {
    test('primitive types accept only their own value', () {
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

    test('color accepts #RRGGBB and #AARRGGBB', () {
      expect(PropType.color.accepts('#9E9E9E'), true);
      expect(PropType.color.accepts('#ff9e9e9e'), true);
      expect(PropType.color.accepts('#9E9'), false);
      expect(PropType.color.accepts('9E9E9E'), false);
      expect(PropType.color.accepts('#GGGGGG'), false);
      expect(PropType.color.accepts(0xFF9E9E9E), false);
    });

    test('insets accepts a number, [h, v] and [l, t, r, b]', () {
      expect(PropType.insets.accepts(8), true);
      expect(PropType.insets.accepts([8, 4]), true);
      expect(PropType.insets.accepts([1, 2, 3, 4.5]), true);
      expect(PropType.insets.accepts([1, 2, 3]), false);
      expect(PropType.insets.accepts([1, '2']), false);
      expect(PropType.insets.accepts('8'), false);
    });

    test('oneOf accepts only the listed values', () {
      const type = PropType.oneOf(['bold', 700]);
      expect(type.accepts('bold'), true);
      expect(type.accepts(700), true);
      expect(type.accepts('normal'), false);
      expect(type.accepts(701), false);
    });

    test('each type is a sealed subtype', () {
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

    test('null means absent and every type accepts it', () {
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
    test('default values', () {
      const spec = ComponentSpec('app.card');
      expect(spec.props, isEmpty);
      expect(spec.events, isEmpty);
      expect(spec.slots, isEmpty);
      expect(spec.children, ChildPolicy.none);
      expect(spec.bind, isNull);
      expect(spec.version, 1);
      expect(const ActionSpec('app.toast').version, 1);
      expect(const FunctionSpec('app.price').version, 1);
    });

    test('ServiceSpec has a name and a version', () {
      const spec = ServiceSpec('cards', version: 2);
      expect(spec.name, 'cards');
      expect(spec.version, 2);
      expect(const ServiceSpec('x').version, 1);
    });

    test('function arity', () {
      const fixed = FunctionSpec('f', minArgs: 1, maxArgs: 2);
      expect(fixed.acceptsArity(0), false);
      expect(fixed.acceptsArity(1), true);
      expect(fixed.acceptsArity(2), true);
      expect(fixed.acceptsArity(3), false);
      const free = FunctionSpec('g');
      expect(free.acceptsArity(0), true);
      expect(free.acceptsArity(10), true);
    });
  });

  group('TramaCatalog', () {
    test('indexes by name', () {
      final catalog = TramaCatalog(
        components: const [ComponentSpec('app.card')],
        actions: const [ActionSpec('app.toast')],
        functions: const [FunctionSpec('app.price')],
      );
      expect(catalog.components.keys, ['app.card']);
      expect(catalog.actions.keys, ['app.toast']);
      expect(catalog.functions.keys, ['app.price']);
    });

    test('a repeated name throws ArgumentError', () {
      expect(
        () => TramaCatalog(
          components: const [
            ComponentSpec('app.card'),
            ComponentSpec('app.card'),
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

    test('merge joins the parts', () {
      final merged = TramaCatalog.merge([
        basicCatalog,
        TramaCatalog(
          components: const [ComponentSpec('app.card')],
          actions: const [ActionSpec('app.toast')],
          functions: const [FunctionSpec('app.price')],
        ),
      ]);
      expect(merged.components, contains('text'));
      expect(merged.components, contains('app.card'));
      expect(merged.actions.keys, [
        'fetch',
        ...SdkActionSpecs.navigation.map((spec) => spec.name),
        ...SdkActionSpecs.feeds.map((spec) => spec.name),
        ...materialActionSpecs.map((spec) => spec.name),
        'app.toast',
      ]);
      expect(merged.functions, contains('app.price'));
      expect(merged.functions, contains('len'));
    });

    test('merge with a repeated name throws ArgumentError', () {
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

    test('the maps cannot be changed', () {
      expect(
        () => basicCatalog.components['x'] = const ComponentSpec('x'),
        throwsUnsupportedError,
      );
    });
  });
}
