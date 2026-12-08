import 'package:test/test.dart';
import 'package:trama_core/trama.dart';

const _card = ComponentSpec(
  'app.card',
  props: {
    'title': Prop(PropType.string, required: true),
    'size': Prop(PropType.number),
  },
  events: {'tap'},
  slots: {'footer'},
  children: ChildPolicy.one,
);

const _toast = ActionSpec(
  'app.toast',
  args: {'message': Prop(PropType.string, required: true)},
);

final _checker = ContractChecker(
  TramaCatalog(
    components: const [_card],
    actions: const [_toast],
    functions: const [FunctionSpec('app.brl', minArgs: 1, maxArgs: 2)],
  ),
);

List<(String, String, Severity)> _codes(List<TramaIssue> issues) => [
  for (final issue in issues) (issue.code, issue.path, issue.severity),
];

void main() {
  group('node', () {
    test('a valid shape has no issues', () {
      expect(
        _checker.node(
          'app.card',
          const NodeShape(
            props: {'title': 'x', 'size': ContractChecker.computed},
            events: ['tap'],
            slots: ['footer'],
            children: 1,
          ),
          'root',
        ),
        isEmpty,
      );
    });

    test('reports each rule with code, path and severity', () {
      expect(
        _codes(
          _checker.node(
            'app.card',
            const NodeShape(
              props: {'size': 'large', 'color': '#fff'},
              events: ['press'],
              slots: ['top'],
              children: 2,
              bind: true,
            ),
            'root',
          ),
        ),
        [
          ('prop-type', 'root.size', Severity.error),
          ('unknown-prop', 'root.color', Severity.warning),
          ('missing-prop', 'root', Severity.error),
          ('unknown-event', 'root.on.press', Severity.error),
          ('unknown-slot', 'root.slots.top', Severity.error),
          ('children', 'root.children', Severity.error),
          ('bind-unsupported', 'root.bind', Severity.error),
        ],
      );
    });

    test(
      'a computed value skips the type check; null is the same as absent',
      () {
        expect(
          _codes(
            _checker.node(
              'app.card',
              const NodeShape(props: {'title': null}),
              'root',
            ),
          ),
          [('missing-prop', 'root', Severity.error)],
        );
      },
    );

    test('single child with for', () {
      final issues = _checker.node(
        'app.card',
        const NodeShape(
          props: {'title': 'x'},
          children: 1,
          repeatedChild: true,
        ),
        'root',
      );
      expect(issues.single.code, 'children');
      expect(issues.single.message, contains('without "for"'));
    });

    test('an unknown component is a warning when there is a fallback', () {
      expect(_codes(_checker.node('app.x', const NodeShape(), 'root')), [
        ('unknown-component', 'root', Severity.error),
      ]);
      expect(
        _codes(_checker.node('app.x', const NodeShape(fallback: true), 'root')),
        [('unknown-component', 'root', Severity.warning)],
      );
    });

    test('the message lists what the spec declares', () {
      final issues = ContractChecker.component(
        _card,
        const NodeShape(props: {'title': 'x', 'color': 1}),
        'n',
      );
      expect(issues.single.message, contains('declared: title, size'));
    });
  });

  group('configuration', () {
    const lines = ComponentSpec(
      'app.lines',
      props: {
        'maxLines': Prop(PropType.integer, config: true),
        'text': Prop(PropType.string),
      },
    );
    const notice = ActionSpec(
      'app.notice',
      args: {'seconds': Prop(PropType.integer, config: true)},
    );

    test('an expression in a configuration prop is a prop-type error', () {
      final issues = ContractChecker.component(
        lines,
        const NodeShape(
          props: {
            'maxLines': ContractChecker.computed,
            'text': ContractChecker.computed,
          },
        ),
        'n',
      );
      expect(_codes(issues), [('prop-type', 'n.maxLines', Severity.error)]);
      expect(issues.single.message, contains('is configuration'));
      expect(
        ContractChecker.component(
          lines,
          const NodeShape(props: {'maxLines': 3}),
          'n',
        ),
        isEmpty,
      );
    });

    test('an expression in a configuration argument is an arg-type error', () {
      expect(
        _codes(
          ContractChecker.action(notice, {
            'seconds': ContractChecker.computed,
          }, 'a'),
        ),
        [('arg-type', 'a.seconds', Severity.error)],
      );
      expect(ContractChecker.action(notice, {'seconds': 3}, 'a'), isEmpty);
    });

    test('the flag comes from r.config and stays out of the JSON form', () {
      expect(const Prop(PropType.integer, config: true).toJson(), {
        'type': 'integer',
      });
    });
  });

  group('call', () {
    test('arguments: type, required and unknown', () {
      expect(
        _codes(_checker.call('app.toast', {'message': 1, 'color': 'x'}, 'a')),
        [
          ('arg-type', 'a.message', Severity.error),
          ('unknown-arg', 'a.color', Severity.warning),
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

    test('unknown action', () {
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
    expect(_codes(_checker.arity('app.nothing', 0, 'f')), [
      ('unknown-function', 'f', Severity.error),
    ]);
  });

  test('TramaError.withDocumentId fills in only when missing', () {
    const bare = TramaError(kind: ErrorKind.action, message: 'x', nodeId: 'n');
    final filled = bare.withDocumentId('example/home');
    expect(filled.documentId, 'example/home');
    expect(filled.nodeId, 'n');
    expect(filled.withDocumentId('other'), same(filled));
    expect(bare.withDocumentId(null), same(bare));
  });
}
