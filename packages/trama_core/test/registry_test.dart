import 'package:test/test.dart';
import 'package:trama/trama.dart';
import 'package:trama_core/renderer.dart' show TramaTools;

typedef _Builder = String Function();

String _vazio() => '';

Object? _nada(ActionCall call) => null;

Object? _dobro(List<Object?> args) => args.first;

const _cartao = ComponentSpec(
  'app.cartao',
  props: {'titulo': Prop(PropType.string, required: true)},
  version: 2,
);

const _toast = ActionSpec('app.toast', version: 3);

const _brl = FunctionSpec('app.brl');

const _cartoes = ServiceSpec('cartoes', version: 2);

final class _Servico implements TramaService {
  @override
  Future<TramaResponse> send(TramaRequest request) async =>
      const TramaResponse(200);
}

ComponentDefinition<_Builder> _component(ComponentSpec spec) =>
    ComponentDefinition(spec, _vazio);

void main() {
  group('NamePolicy', () {
    test('componente sem ponto fora do catálogo básico é recusado', () {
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

    test('nome do trama só com o spec do trama', () {
      final registry = TramaRegistry<_Builder>()
        ..reserve(basicCatalog)
        ..component(_component(basicCatalog.components['text']!));
      expect(registry.catalog.components['text'], same(textSpec));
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

    test('reserve libera os nomes do catálogo, uma vez ou mais', () {
      final registry = TramaRegistry<_Builder>();
      expect(
        () => registry.component(_component(textSpec)),
        throwsArgumentError,
      );
      registry
        ..reserve(basicCatalog)
        ..reserve(basicCatalog)
        ..component(_component(textSpec))
        ..component(_component(deferSpec));
      expect(registry.catalog.components['text'], same(textSpec));
      expect(
        () => registry.reserve(
          TramaCatalog(components: const [ComponentSpec('text')]),
        ),
        throwsArgumentError,
      );
    });

    test('ações de controle e ações sem ponto nunca são registráveis', () {
      final registry = TramaRegistry<_Builder>();
      for (final name in ['set', 'if', 'run', 'return', 'emit', 'toast']) {
        expect(
          () => registry.action(ActionDefinition(ActionSpec(name), _nada)),
          throwsArgumentError,
          reason: name,
        );
      }
    });

    test('função sem ponto só se for embutida', () {
      final registry = TramaRegistry<_Builder>();
      expect(
        () => registry.function(
          const FunctionDefinition(FunctionSpec('dobro'), _dobro),
        ),
        throwsArgumentError,
      );
      registry.function(
        const FunctionDefinition(CoreFunctionSpecs.len, _dobro),
      );
      expect(registry.capabilities.functions, {'len': 1});
    });

    test('nome do host precisa do formato namespace.nome', () {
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
        ..component(_component(const ComponentSpec('app.cartao')))
        ..component(_component(const ComponentSpec('cartoes.saldo_v2')))
        ..component(_component(const ComponentSpec('meuApp.lista.item')));
    });

    test('nome de serviço', () {
      final registry = TramaRegistry<_Builder>();
      for (final name in ['Cartoes', 'car-toes', '', '1x']) {
        expect(
          () => registry.service(ServiceSpec(name), _Servico()),
          throwsArgumentError,
          reason: name,
        );
      }
      registry
        ..service(_cartoes, _Servico())
        ..service(const ServiceSpec('banco.pix'), _Servico());
    });

    test('política com outro catálogo reservado', () {
      const proprio = ComponentSpec('painel');
      final registry = TramaRegistry<_Builder>(
        policy: NamePolicy(reserved: TramaCatalog(components: const [proprio])),
      )..component(_component(proprio));
      expect(
        () => registry.component(_component(textSpec)),
        throwsArgumentError,
      );
    });
  });

  test('colisão lança StateError', () {
    final registry = TramaRegistry<_Builder>()
      ..component(_component(_cartao))
      ..action(const ActionDefinition(_toast, _nada))
      ..service(_cartoes, _Servico());
    expect(
      () => registry.component(_component(_cartao)),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          'component "app.cartao" already registered; '
              'use override: true to replace it on purpose',
        ),
      ),
    );
    expect(
      () => registry.action(const ActionDefinition(_toast, _nada)),
      throwsStateError,
    );
    expect(() => registry.service(_cartoes, _Servico()), throwsStateError);
    registry.use(coreFunctions);
    expect(() => registry.use(coreFunctions), throwsStateError);
  });

  test('override substitui uma única vez por nome', () {
    String outro() => 'outro';
    final registry = TramaRegistry<_Builder>()
      ..reserve(basicCatalog)
      ..component(const ComponentDefinition(filledButtonSpec, _vazio))
      ..use(coreFunctions);
    registry.component(
      ComponentDefinition(filledButtonSpec, outro),
      override: true,
    );
    expect(registry.freeze().components['filledButton']!.build, same(outro));
    expect(
      () => registry.component(
        const ComponentDefinition(filledButtonSpec, _vazio),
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
      const FunctionDefinition(CoreFunctionSpecs.len, _dobro),
      override: true,
    );
    expect(
      () => registry.function(
        const FunctionDefinition(CoreFunctionSpecs.len, _dobro),
        override: true,
      ),
      throwsStateError,
    );
  });

  group('freeze', () {
    test('snapshot com mapas imutáveis, catálogo e capacidades', () {
      final servico = _Servico();
      final registry = TramaRegistry<_Builder>()
        ..component(_component(_cartao))
        ..action(const ActionDefinition(_toast, _nada))
        ..function(const FunctionDefinition(_brl, _dobro))
        ..service(_cartoes, servico);
      final snapshot = registry.freeze();
      expect(snapshot.components['app.cartao']!.spec, same(_cartao));
      expect(snapshot.actions['app.toast']!.handler, same(_nada));
      expect(snapshot.functions['app.brl'], same(_dobro));
      // In debug and profile the tools observe every service.
      expect(
        snapshot.services['cartoes'],
        TramaTools.available ? isNotNull : same(servico),
      );
      expect(snapshot.catalog.components['app.cartao'], same(_cartao));
      expect(snapshot.catalog.services['cartoes'], same(_cartoes));
      expect(snapshot.capabilities.toJson(), {
        'actions': {'app.toast': 3},
        'components': {'app.cartao': 2},
        'expr': 1,
        'functions': {'app.brl': 1},
        'sdui': [1, 1],
        'services': {'cartoes': 2},
      });
      expect(
        () => snapshot.components['x.y'] = _component(_cartao),
        throwsUnsupportedError,
      );
      expect(snapshot.functions.clear, throwsUnsupportedError);
    });

    test('é calculado uma vez e refeito depois de um registro', () {
      final registry = TramaRegistry<_Builder>()..use(coreFunctions);
      final primeiro = registry.freeze();
      expect(registry.freeze(), same(primeiro));
      expect(registry.capabilities, same(primeiro.capabilities));
      registry.component(_component(_cartao));
      final segundo = registry.freeze();
      expect(segundo, isNot(same(primeiro)));
      expect(primeiro.components, isEmpty);
      expect(segundo.components.keys, ['app.cartao']);
    });

    test('coreFunctions registra exatamente as funções do basicCatalog', () {
      final snapshot = (TramaRegistry<_Builder>()..use(coreFunctions)).freeze();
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
    });
  });

  test('módulo é uma função sobre o registro', () {
    void designSystem(TramaRegistry<_Builder> registry) => registry
      ..component(_component(_cartao))
      ..action(const ActionDefinition(_toast, _nada));
    final registry = TramaRegistry<_Builder>()..use(designSystem);
    expect(registry.catalog.components.keys, ['app.cartao']);
    expect(registry.catalog.actions.keys, ['app.toast']);
  });
}
