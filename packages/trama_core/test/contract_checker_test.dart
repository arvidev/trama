import 'package:test/test.dart';
import 'package:trama_core/trama.dart';

const _cartao = ComponentSpec(
  'app.cartao',
  props: {
    'titulo': Prop(PropType.string, required: true),
    'tamanho': Prop(PropType.number),
  },
  events: {'tap'},
  slots: {'rodape'},
  children: ChildPolicy.one,
);

const _toast = ActionSpec(
  'app.toast',
  args: {'message': Prop(PropType.string, required: true)},
);

final _checker = ContractChecker(
  TramaCatalog(
    components: const [_cartao],
    actions: const [_toast],
    functions: const [FunctionSpec('app.brl', minArgs: 1, maxArgs: 2)],
  ),
);

List<(String, String, Severity)> _codes(List<TramaIssue> issues) => [
  for (final issue in issues) (issue.code, issue.path, issue.severity),
];

void main() {
  group('node', () {
    test('forma válida não tem problemas', () {
      expect(
        _checker.node(
          'app.cartao',
          const NodeShape(
            props: {'titulo': 'x', 'tamanho': ContractChecker.computed},
            events: ['tap'],
            slots: ['rodape'],
            children: 1,
          ),
          'root',
        ),
        isEmpty,
      );
    });

    test('aponta cada regra com código, caminho e severidade', () {
      expect(
        _codes(
          _checker.node(
            'app.cartao',
            const NodeShape(
              props: {'tamanho': 'grande', 'cor': '#fff'},
              events: ['press'],
              slots: ['topo'],
              children: 2,
              bind: true,
            ),
            'root',
          ),
        ),
        [
          ('prop-type', 'root.tamanho', Severity.error),
          ('unknown-prop', 'root.cor', Severity.warning),
          ('missing-prop', 'root', Severity.error),
          ('unknown-event', 'root.on.press', Severity.error),
          ('unknown-slot', 'root.slots.topo', Severity.error),
          ('children', 'root.children', Severity.error),
          ('bind-unsupported', 'root.bind', Severity.error),
        ],
      );
    });

    test('valor calculado não confere tipo; null equivale a ausente', () {
      expect(
        _codes(
          _checker.node(
            'app.cartao',
            const NodeShape(props: {'titulo': null}),
            'root',
          ),
        ),
        [('missing-prop', 'root', Severity.error)],
      );
    });

    test('filho único com for', () {
      final issues = _checker.node(
        'app.cartao',
        const NodeShape(
          props: {'titulo': 'x'},
          children: 1,
          repeatedChild: true,
        ),
        'root',
      );
      expect(issues.single.code, 'children');
      expect(issues.single.message, contains('without "for"'));
    });

    test('componente desconhecido é aviso quando há fallback', () {
      expect(_codes(_checker.node('app.x', const NodeShape(), 'root')), [
        ('unknown-component', 'root', Severity.error),
      ]);
      expect(
        _codes(_checker.node('app.x', const NodeShape(fallback: true), 'root')),
        [('unknown-component', 'root', Severity.warning)],
      );
    });

    test('a mensagem lista o que o spec declara', () {
      final issues = ContractChecker.component(
        _cartao,
        const NodeShape(props: {'titulo': 'x', 'cor': 1}),
        'n',
      );
      expect(issues.single.message, contains('declared: titulo, tamanho'));
    });
  });

  group('call', () {
    test('argumentos: tipo, obrigatório e desconhecido', () {
      expect(
        _codes(_checker.call('app.toast', {'message': 1, 'cor': 'x'}, 'a')),
        [
          ('arg-type', 'a.message', Severity.error),
          ('unknown-arg', 'a.cor', Severity.warning),
        ],
      );
      expect(_codes(_checker.call('app.toast', const {}, 'a')), [
        ('missing-arg', 'a', Severity.error),
      ]);
      expect(
        _checker.call('app.toast', {'message': ContractChecker.computed}, 'a'),
        isEmpty,
      );
    });

    test('ação desconhecida', () {
      expect(_codes(_checker.call('app.x', const {}, 'a')), [
        ('unknown-action', 'a', Severity.error),
      ]);
    });
  });

  test('arity', () {
    expect(_checker.arity('app.brl', 1, 'f'), isEmpty);
    expect(_codes(_checker.arity('app.brl', 3, 'f')), [
      ('function-arity', 'f', Severity.error),
    ]);
    expect(
      _checker.arity('app.brl', 3, 'f').single.message,
      contains('from 1 to 2'),
    );
    expect(_codes(_checker.arity('app.nada', 0, 'f')), [
      ('unknown-function', 'f', Severity.error),
    ]);
  });

  test('TramaError.withDocumentId preenche só quando falta', () {
    const sem = TramaError(kind: ErrorKind.action, message: 'x', nodeId: 'n');
    final com = sem.withDocumentId('exemplo/home');
    expect(com.documentId, 'exemplo/home');
    expect(com.nodeId, 'n');
    expect(com.withDocumentId('outra'), same(com));
    expect(sem.withDocumentId(null), same(sem));
  });
}
