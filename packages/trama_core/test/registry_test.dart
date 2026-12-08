import 'package:test/test.dart';
import 'package:trama/trama.dart';
import 'package:trama_core/renderer.dart'
    show ActionDefinition, ComponentDefinition, RegistryDefinitions, TramaTools;

typedef _Builder = String Function();

String _empty() => '';

Object? _noop(ActionCall call) => null;

Object? _identity(List<Object?> args) => args.first;

const _card = ComponentSpec(
  'app.card',
  props: {'title': Prop(PropType.string, required: true)},
  version: 2,
);

const _toast = ActionSpec('app.toast', version: 3);

const _brl = FunctionSpec('app.brl');

const _cards = ServiceSpec('cards', version: 2);

final class _Service implements TramaService {
  @override
  Future<TramaResponse> send(TramaRequest request) async =>
      const TramaResponse(200);
}

ComponentDefinition<_Builder> _component(ComponentSpec spec) =>
    ComponentDefinition(spec, _empty);

void main() {
  group('NamePolicy', () {
    test('a component without a dot outside the basic catalog is refused', () {
      final registry = TramaRegistry<_Builder>();
      expect(
        () => registry.component(_component(const ComponentSpec('card'))),
        throwsA(
          isA<ArgumentError>().having(
            (e) => e.message,
            'message',
            contains('use a namespace, such as "app.card"'),
          ),
        ),
      );
    });

    test('a trama name only with the trama spec', () {
      final registry = TramaRegistry<_Builder>()
        ..reserve(basicCatalog)
        ..component(_component(basicCatalog.components['text']!));
      expect(
        registry.catalog.components['text'],
        same(basicCatalog.components['text']!),
      );
      expect(
        () => registry.component(
          _component(const ComponentSpec('filledButton')),
          override: true,
        ),
        throwsA(
          isA<ArgumentError>().having(
            (e) => e.message,
            'message',
            contains('basicCatalog'),
          ),
        ),
      );
    });

    test('reserve frees the catalog names, once or more', () {
      final registry = TramaRegistry<_Builder>();
      expect(
        () => registry.component(_component(basicCatalog.components['text']!)),
        throwsArgumentError,
      );
      registry
        ..reserve(basicCatalog)
        ..reserve(basicCatalog)
        ..component(_component(basicCatalog.components['text']!))
        ..component(_component(deferSpec));
      expect(
        registry.catalog.components['text'],
        same(basicCatalog.components['text']!),
      );
      expect(
        () => registry.reserve(
          TramaCatalog(components: const [ComponentSpec('text')]),
        ),
        throwsArgumentError,
      );
    });

    test('control actions and actions without a dot are never registrable', () {
      final registry = TramaRegistry<_Builder>();
      for (final name in ['set', 'if', 'run', 'return', 'emit', 'toast']) {
        expect(
          () => registry.action(ActionDefinition(ActionSpec(name), _noop)),
          throwsArgumentError,
          reason: name,
        );
      }
    });

    test('a function without a dot only if it is built in', () {
      final registry = TramaRegistry<_Builder>();
      expect(
        () => registry.function(
          const FunctionDefinition(FunctionSpec('identity'), _identity),
        ),
        throwsArgumentError,
      );
      registry.function(
        const FunctionDefinition(CoreFunctionSpecs.len, _identity),
      );
      expect(registry.capabilities.functions, {'len': 1});
    });

    test('a host name needs the namespace.name format', () {
      final registry = TramaRegistry<_Builder>();
      for (final name in [
        'App.x',
        'app.',
        'app..x',
        'app-x.y',
        '1a.b',
        'a.B',
      ]) {
        expect(
          () => registry.component(_component(ComponentSpec(name))),
          throwsArgumentError,
          reason: name,
        );
      }
      registry
        ..component(_component(const ComponentSpec('app.card')))
        ..component(_component(const ComponentSpec('cards.balance_v2')))
        ..component(_component(const ComponentSpec('myApp.list.item')));
    });

    test('service name', () {
      final registry = TramaRegistry<_Builder>();
      for (final name in ['Cards', 'car-ds', '', '1x']) {
        expect(
          () => registry.service(ServiceSpec(name), _Service()),
          throwsArgumentError,
          reason: name,
        );
      }
      registry
        ..service(_cards, _Service())
        ..service(const ServiceSpec('bank.pix'), _Service());
    });

    test('a policy with another reserved catalog', () {
      const own = ComponentSpec('panel');
      final registry = TramaRegistry<_Builder>(
        policy: NamePolicy(reserved: TramaCatalog(components: const [own])),
      )..component(_component(own));
      expect(
        () => registry.component(_component(basicCatalog.components['text']!)),
        throwsArgumentError,
      );
    });
  });

  test('a collision throws StateError', () {
    final registry = TramaRegistry<_Builder>()
      ..component(_component(_card))
      ..action(const ActionDefinition(_toast, _noop))
      ..service(_cards, _Service());
    expect(
      () => registry.component(_component(_card)),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          'component "app.card" already registered; '
              'use override: true to replace it on purpose',
        ),
      ),
    );
    expect(
      () => registry.action(const ActionDefinition(_toast, _noop)),
      throwsStateError,
    );
    expect(() => registry.service(_cards, _Service()), throwsStateError);
    registry.use(coreFunctions);
    expect(() => registry.use(coreFunctions), throwsStateError);
  });

  test('override replaces once per name', () {
    String other() => 'other';
    final registry = TramaRegistry<_Builder>()
      ..reserve(basicCatalog)
      ..component(
        ComponentDefinition(basicCatalog.components['filledButton']!, _empty),
      )
      ..use(coreFunctions);
    registry.component(
      ComponentDefinition(basicCatalog.components['filledButton']!, other),
      override: true,
    );
    expect(registry.freeze().components['filledButton']!.build, same(other));
    expect(
      () => registry.component(
        ComponentDefinition(basicCatalog.components['filledButton']!, _empty),
        override: true,
      ),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          contains('only one override per name'),
        ),
      ),
    );
    registry.function(
      const FunctionDefinition(CoreFunctionSpecs.len, _identity),
      override: true,
    );
    expect(
      () => registry.function(
        const FunctionDefinition(CoreFunctionSpecs.len, _identity),
        override: true,
      ),
      throwsStateError,
    );
  });

  group('freeze', () {
    test('snapshot with immutable maps, catalog and capabilities', () {
      final cardService = _Service();
      final registry = TramaRegistry<_Builder>()
        ..component(_component(_card))
        ..action(const ActionDefinition(_toast, _noop))
        ..function(const FunctionDefinition(_brl, _identity))
        ..service(_cards, cardService);
      final snapshot = registry.freeze();
      expect(snapshot.components['app.card']!.spec, same(_card));
      expect(snapshot.actions.spec('app.toast'), same(_toast));
      expect(snapshot.actions.names, ['app.toast']);
      expect(snapshot.functions['app.brl'], same(_identity));
      // In debug and profile the tools observe every service.
      expect(
        snapshot.services['cards'],
        TramaTools.available ? isNotNull : same(cardService),
      );
      expect(snapshot.catalog.components['app.card'], same(_card));
      expect(snapshot.catalog.services['cards'], same(_cards));
      expect(snapshot.capabilities.toJson(), {
        'actions': {'app.toast': 3},
        'components': {'app.card': 2},
        'expr': 1,
        'functions': {'app.brl': 1},
        'sdui': [1, 1],
        'services': {'cards': 2},
      });
      expect(
        () => snapshot.components['x.y'] = _component(_card),
        throwsUnsupportedError,
      );
      expect(snapshot.functions.clear, throwsUnsupportedError);
    });

    test('it is computed once and redone after a registration', () {
      final registry = TramaRegistry<_Builder>()..use(coreFunctions);
      final firstSnapshot = registry.freeze();
      expect(registry.freeze(), same(firstSnapshot));
      expect(registry.capabilities, same(firstSnapshot.capabilities));
      registry.component(_component(_card));
      final second = registry.freeze();
      expect(second, isNot(same(firstSnapshot)));
      expect(firstSnapshot.components, isEmpty);
      expect(second.components.keys, ['app.card']);
    });

    test(
      'coreFunctions registers exactly the functions of the basicCatalog',
      () {
        final snapshot = (TramaRegistry<_Builder>()..use(coreFunctions))
            .freeze();
        expect(
          snapshot.functions.keys,
          unorderedEquals(basicCatalog.functions.keys),
        );
        for (final name in basicCatalog.functions.keys) {
          expect(
            snapshot.catalog.functions[name],
            same(basicCatalog.functions[name]),
          );
        }
      },
    );
  });

  test('a module is a function over the registry', () {
    void designSystem(TramaRegistry<_Builder> registry) => registry
      ..component(_component(_card))
      ..action(const ActionDefinition(_toast, _noop));
    final registry = TramaRegistry<_Builder>()..use(designSystem);
    expect(registry.catalog.components.keys, ['app.card']);
    expect(registry.catalog.actions.keys, ['app.toast']);
  });
}
