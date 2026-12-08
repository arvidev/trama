import 'package:test/test.dart';
import 'package:trama_core/trama.dart';

import 'support/legacy_catalog.dart';

final _catalog = TramaCatalog.merge([
  legacyCatalog,
  TramaCatalog(
    components: const [
      ComponentSpec(
        'app.card',
        props: {
          'title': Prop(PropType.string, required: true),
          'description': Prop(PropType.string),
        },
        events: {'tap'},
      ),
    ],
    actions: const [
      ActionSpec(
        'app.toast',
        args: {'message': Prop(PropType.string, required: true)},
      ),
      ActionSpec('app.search'),
    ],
    functions: const [FunctionSpec('app.brl', minArgs: 1, maxArgs: 1)],
  ),
]);

List<TramaIssue> _validate(Map<String, Object?> json) => tramaValidate(
  TramaDocument.parse(<String, Object?>{
    'sdui': 1,
    'root': <String, Object?>{'type': 'box'},
    ...json,
  }),
  _catalog,
);

List<TramaIssue> _scoped(Map<String, Object?> json) => [
  for (final issue in _validate(json))
    if (issue.code != 'undeclared-state') issue,
];

Matcher _issue(
  String code,
  String path, {
  Severity severity = Severity.error,
}) => isA<TramaIssue>()
    .having((i) => i.code, 'code', code)
    .having((i) => i.path, 'path', path)
    .having((i) => i.severity, 'severity', severity);

Map<String, Object?> _text(Object? text) => {
  'type': 'text',
  'text': {r'$': text},
};

const _tasks = r'''
{
  "actions": {
    "addTask": [
      {
        "do": "if",
        "else": [{"do": "app.toast", "message": "Enter a title"}],
        "then": [
          {"do": "set", "path": "tasks", "value": {"$": "append(tasks, {'id': nextId, 'title': trim(draft), 'done': false})"}},
          {"do": "set", "path": "nextId", "value": {"$": "nextId + 1"}},
          {"do": "set", "path": "draft", "value": ""}
        ],
        "when": "isNotEmpty(trim(draft))"
      }
    ]
  },
  "id": "example/tasks",
  "root": {
    "children": [
      {
        "children": [
          {
            "id": "summary",
            "size": 24,
            "text": {"$": "isEmpty(tasks) ? 'No tasks' : len(filter(tasks, _1 => !_1.done)) == 0 ? 'All done' : '${len(filter(tasks, _1 => !_1.done))} pending'"},
            "type": "text",
            "weight": "bold"
          },
          {
            "children": [
              {
                "children": [
                  {"bind": "draft", "id": "draft", "label": "New task", "on": {"submit": [{"do": "run", "name": "addTask"}]}, "type": "input"}
                ],
                "type": "expanded"
              },
              {
                "children": [{"text": "Add", "type": "text"}],
                "id": "addTask",
                "on": {"tap": [{"do": "run", "name": "addTask"}]},
                "type": "button"
              }
            ],
            "gap": 12,
            "type": "row"
          },
          {
            "for": {"as": "_1", "each": "tasks", "key": "_1.id"},
            "use": "taskRow",
            "with": {"task": {"$": "_1"}}
          }
        ],
        "cross": "stretch",
        "gap": 12,
        "type": "column"
      }
    ],
    "padding": 24,
    "type": "scroll"
  },
  "sdui": 1,
  "state": {
    "draft": "",
    "nextId": 4,
    "tasks": [{"done": true, "id": 1, "title": "Read the design"}]
  },
  "templates": {
    "taskRow": {
      "children": [
        {"bind": "task.done", "type": "checkbox"},
        {
          "children": [
            {"color": {"$": "task.done ? '#9E9E9E' : '#212121'"}, "text": {"$": "task.title"}, "type": "text"}
          ],
          "type": "expanded"
        },
        {
          "children": [
            {"children": [{"color": "#9E9E9E", "name": "delete", "type": "icon"}], "padding": 8, "type": "box"}
          ],
          "on": {"tap": [{"do": "set", "path": "tasks", "value": {"$": "filter(tasks, _1 => _1.id != task.id)"}}]},
          "type": "tap"
        }
      ],
      "gap": 8,
      "type": "row"
    }
  }
}
''';

void main() {
  test('a complete and correct document has no issues', () {
    expect(tramaValidate(TramaDocument.parse(_tasks), _catalog), isEmpty);
  });

  group('codes', () {
    test('unknown-component: error, or warning when there is a fallback', () {
      final issues = _validate({
        'root': {
          'type': 'column',
          'children': [
            {'type': 'chart'},
            {
              'type': 'map',
              'fallback': {'type': 'text'},
            },
          ],
        },
      });
      expect(issues, [
        _issue('unknown-component', 'root.children[0]'),
        _issue(
          'unknown-component',
          'root.children[1]',
          severity: Severity.warning,
        ),
      ]);
    });

    test('unknown-prop is a warning', () {
      expect(
        _validate({
          'root': {'type': 'text', 'text': 'a', 'tint': '#FFFFFF'},
        }),
        [_issue('unknown-prop', 'root.tint', severity: Severity.warning)],
      );
    });

    test('prop-type checks constants only', () {
      final issues = _validate({
        'state': {'x': 1},
        'root': {
          'type': 'column',
          'children': [
            {'type': 'text', 'size': 'large', 'color': 'red'},
            {
              'type': 'text',
              'size': {r'$': 'x'},
            },
            {
              'type': 'box',
              'padding': [
                {r'$': 'x'},
                2,
              ],
            },
          ],
        },
      });
      expect(issues, [
        _issue('prop-type', 'root.children[0].size'),
        _issue('prop-type', 'root.children[0].color'),
      ]);
      expect(issues.first.message, contains('"number"'));
    });

    test('missing-prop', () {
      final issues = _validate({
        'root': {
          'type': 'column',
          'children': [
            {'type': 'defer'},
            {'type': 'app.card', 'title': null},
            {'type': 'app.card', 'title': 'ok'},
          ],
        },
      });
      expect(issues, [
        _issue('missing-prop', 'root.children[0]'),
        _issue('missing-prop', 'root.children[1]'),
      ]);
    });

    test('unknown-event', () {
      expect(
        _validate({
          'root': {
            'type': 'text',
            'on': {
              'tap': {'do': 'emit', 'name': 'x'},
            },
          },
        }),
        [_issue('unknown-event', 'root.on.tap')],
      );
    });

    test('unknown-slot', () {
      expect(
        _validate({
          'root': {
            'type': 'text',
            'slots': {
              'leading': {'type': 'icon', 'name': 'close'},
            },
          },
        }),
        [_issue('unknown-slot', 'root.slots.leading')],
      );
    });

    test('children', () {
      final issues = _validate({
        'state': {'items': <Object?>[]},
        'root': {
          'type': 'column',
          'children': [
            {
              'type': 'text',
              'children': [
                {'type': 'text'},
              ],
            },
            {
              'type': 'box',
              'children': [
                {'type': 'text'},
                {'type': 'text'},
              ],
            },
            {
              'type': 'box',
              'children': [
                {'type': 'text', 'for': 'items'},
              ],
            },
            {
              'type': 'box',
              'children': [
                {'type': 'text'},
              ],
            },
          ],
        },
      });
      expect(issues, [
        _issue('children', 'root.children[0].children'),
        _issue('children', 'root.children[1].children'),
        _issue('children', 'root.children[2].children'),
      ]);
    });

    test('bind-unsupported', () {
      expect(
        _validate({
          'state': {'x': ''},
          'root': {'type': 'text', 'bind': 'x'},
        }),
        [_issue('bind-unsupported', 'root.bind')],
      );
    });

    test('unknown-function', () {
      final issues = _validate({
        'functions': {'apply': '(f) => f(1)', 'own': '() => upper("a")'},
        'root': _text(
          'unknown(1) + own() + apply(x => x) + app.nothing()',
        ),
      });
      expect(issues, [
        _issue('unknown-function', 'root.text'),
        _issue('unknown-function', 'root.text'),
      ]);
      expect(issues[0].message, contains('"unknown"'));
      expect(issues[1].message, contains('"app.nothing"'));
    });

    test('function-arity', () {
      final issues = _validate({
        'state': {'a': 1},
        'root': _text('len(a, a) + max(1, 2, 3) + app.brl() + round(a, 1)'),
      });
      expect(issues, [
        _issue('function-arity', 'root.text'),
        _issue('function-arity', 'root.text'),
      ]);
      expect(issues[0].message, contains('"len"'));
      expect(issues[1].message, contains('"app.brl"'));
    });

    test('unknown-action, including nested; built-ins do not count', () {
      final issues = _validate({
        'actions': {
          'a': [
            {'do': 'app.navigate', 'to': '/x'},
            {'do': 'app.search'},
            {
              'do': 'if',
              'when': true,
              'then': {'do': 'open'},
            },
            {'do': 'set', 'path': 'x', 'value': 1},
            {'do': 'emit', 'name': 'e'},
            {'do': 'run', 'name': 'a'},
          ],
        },
      });
      expect(issues, [
        _issue('recursive-action', 'actions.a'),
        _issue('unknown-action', 'actions.a[0]'),
        _issue('unknown-action', 'actions.a[2].then'),
        _issue(
          'undeclared-state',
          'actions.a[3].path',
          severity: Severity.warning,
        ),
      ]);
    });

    test('missing-arg', () {
      expect(
        _validate({
          'actions': {
            'a': {'do': 'app.toast'},
          },
        }),
        [_issue('missing-arg', 'actions.a')],
      );
    });

    test('unknown-arg is a warning', () {
      expect(
        _validate({
          'actions': {
            'a': {'do': 'app.toast', 'message': 'hi', 'color': 'blue'},
          },
        }),
        [_issue('unknown-arg', 'actions.a.color', severity: Severity.warning)],
      );
    });

    test('unknown-identifier', () {
      final issues = _validate({
        'state': {'name': 'Ana'},
        'root': _text('nmae + nmae + name + state.name + env.locale'),
      });
      expect(issues, [_issue('unknown-identifier', 'root.text')]);
      expect(
        issues.single.message,
        '"nmae" is neither state nor a local variable',
      );
    });

    test('shadowed-function is a warning', () {
      expect(
        _validate({
          'functions': {'upper': '(x) => x', 'mine': '() => 1'},
        }),
        [
          _issue(
            'shadowed-function',
            'functions.upper',
            severity: Severity.warning,
          ),
        ],
      );
    });

    test(r'reserved-key in document, node and action', () {
      final issues = _validate({
        r'$meta': 1,
        'root': {'type': 'text', r'$a11y': 'x'},
        'actions': {
          'a': {'do': 'emit', 'name': 'e', r'$fresh': true},
        },
      });
      expect(issues, [
        _issue('reserved-key', r'$meta', severity: Severity.warning),
        _issue('reserved-key', r'root.$a11y', severity: Severity.warning),
        _issue('reserved-key', r'actions.a.$fresh', severity: Severity.warning),
      ]);
    });

    test('a component with no spec in the catalog is unknown', () {
      expect(
        _validate({
          'root': {'type': 'app.free', 'anything': 1},
        }),
        [_issue('unknown-component', 'root')],
      );
    });
  });

  group('scope', () {
    test('a for variable is valid only in the subtree of the node', () {
      final issues = _scoped({
        'state': {'items': <Object?>[]},
        'root': {
          'type': 'column',
          'children': [
            {
              'type': 'column',
              'for': {'each': 'items', 'as': 'p', 'index': 'i', 'key': 'p.id'},
              'if': 'i > 0',
              'children': [_text('p.name + str(i)')],
            },
            _text('p.name'),
            {
              'type': 'text',
              'for': 'items',
              'text': 'x',
              'if': 'item.ok && index > 0',
            },
          ],
        },
      });
      expect(issues, [_issue('unknown-identifier', 'root.children[1].text')]);
    });

    test('for.each is evaluated outside the scope of its own item', () {
      final issues = _scoped({
        'root': {
          'type': 'column',
          'children': [
            {
              'type': 'text',
              'for': {'each': 'p.children', 'as': 'p'},
            },
          ],
        },
      });
      expect(issues, [_issue('unknown-identifier', 'root.children[0].for')]);
    });

    test('as is valid only in the following actions of the same list', () {
      final issues = _scoped({
        'actions': {
          'a': [
            {
              'do': 'set',
              'path': 'x',
              'value': {r'$': 'r'},
            },
            {'do': 'app.search', 'as': 'r'},
            {
              'do': 'if',
              'when': 'r.ok',
              'then': [
                {'do': 'app.search', 'as': 's'},
              ],
            },
            {
              'do': 'set',
              'path': 'y',
              'value': {r'$': 'r.value + s'},
            },
          ],
        },
      });
      expect(issues, [
        _issue('unknown-identifier', 'actions.a[0].value'),
        _issue('unknown-identifier', 'actions.a[3].value'),
      ]);
      expect(issues[1].message, contains('"s"'));
    });

    test('a lambda parameter is valid only in the body', () {
      final issues = _scoped({
        'state': {'l': <Object?>[]},
        'root': _text('len(map(l, x => x + 1)) + x'),
      });
      expect(issues, [_issue('unknown-identifier', 'root.text')]);
      expect(issues.single.message, contains('"x"'));
    });

    test('event is valid only in the handlers of the node', () {
      final issues = _scoped({
        'on': {
          'init': {
            'do': 'set',
            'path': 'a',
            'value': {r'$': 'event'},
          },
        },
        'root': {
          'type': 'input',
          'label': {r'$': 'event'},
          'on': {
            'change': {
              'do': 'set',
              'path': 'text',
              'value': {r'$': 'event'},
            },
          },
        },
      });
      expect(issues, [
        _issue('unknown-identifier', 'root.label'),
        _issue('unknown-identifier', 'on.init.value'),
      ]);
    });

    test('error is valid only in onError', () {
      final issues = _scoped({
        'actions': {
          'a': [
            {
              'do': 'app.search',
              'onError': {
                'do': 'set',
                'path': 'failure',
                'value': {r'$': 'error.message'},
              },
            },
            {
              'do': 'set',
              'path': 'after',
              'value': {r'$': 'error.message'},
            },
          ],
        },
      });
      expect(issues, [_issue('unknown-identifier', 'actions.a[1].value')]);
    });

    test('run args are valid only in the body of the named action', () {
      final issues = _scoped({
        'state': {'x': 1},
        'actions': {
          'soma': {
            'do': 'set',
            'path': 'total',
            'value': {r'$': 'a + b'},
          },
          'chama': [
            {
              'do': 'run',
              'name': 'soma',
              'args': {
                'a': {r'$': 'x'},
              },
            },
            {
              'do': 'set',
              'path': 'y',
              'value': {r'$': 'a'},
            },
          ],
        },
      });
      expect(issues, [
        _issue('unknown-identifier', 'actions.soma.value'),
        _issue('unknown-identifier', 'actions.chama[1].value'),
      ]);
      expect(issues[0].message, contains('"b"'));
      expect(issues[1].message, contains('"a"'));
    });

    test('dynamic run args prevent checking the body', () {
      expect(
        _scoped({
          'state': {'m': <String, Object?>{}},
          'actions': {
            'soma': {
              'do': 'set',
              'path': 'total',
              'value': {r'$': 'anything'},
            },
            'chama': {
              'do': 'run',
              'name': 'soma',
              'args': {r'$': 'm'},
            },
          },
        }),
        isEmpty,
      );
    });

    test('a for item captured inside a named action is an error', () {
      final issues = _scoped({
        'state': {'tasks': <Object?>[]},
        'actions': {
          'remove': {
            'do': 'set',
            'path': 'tasks',
            'value': {r'$': 'filter(tasks, x => x.id != _1.id)'},
          },
        },
        'root': {
          'type': 'column',
          'children': [
            {
              'type': 'button',
              'for': {'each': 'tasks', 'as': '_1'},
              'on': {
                'tap': {'do': 'run', 'name': 'remove'},
              },
            },
          ],
        },
      });
      expect(issues, [_issue('unknown-identifier', 'actions.remove.value')]);
    });

    test('with keys are valid only in the body of the template', () {
      final issues = _scoped({
        'state': {'items': <Object?>[]},
        'templates': {
          'taskRow': {
            'type': 'row',
            'children': [
              _text('product.name'),
              _text('p.name'),
              _text('other'),
            ],
          },
        },
        'root': {
          'type': 'column',
          'children': [
            {
              'for': {'each': 'items', 'as': 'p'},
              'use': 'taskRow',
              'with': {
                'product': {r'$': 'p'},
              },
            },
            _text('product'),
          ],
        },
      });
      expect(issues, [
        _issue('unknown-identifier', 'root.children[1].text'),
        _issue('unknown-identifier', 'templates.taskRow.children[1].text'),
        _issue('unknown-identifier', 'templates.taskRow.children[2].text'),
      ]);
    });

    test('state created by set or bind counts as state, with a warning', () {
      expect(
        _validate({
          'actions': {
            'a': {'do': 'set', 'path': 'fresh.field', 'value': 1},
          },
          'root': {
            'type': 'column',
            'children': [
              _text('fresh.field + text'),
              {'type': 'input', 'bind': 'text'},
            ],
          },
        }),
        [
          _issue(
            'undeclared-state',
            'root.children[1].bind',
            severity: Severity.warning,
          ),
          _issue(
            'undeclared-state',
            'actions.a.path',
            severity: Severity.warning,
          ),
        ],
      );
      expect(
        _scoped({
          'actions': {
            'a': {'do': 'set', 'path': 'fresh.field', 'value': 1},
          },
          'root': {
            'type': 'column',
            'children': [
              _text('fresh.field + text'),
              {'type': 'input', 'bind': 'text'},
            ],
          },
        }),
        isEmpty,
      );
    });

    test('a set path with a local variable does not create state', () {
      final issues = _scoped({
        'state': {'items': <Object?>[]},
        'root': {
          'type': 'column',
          'children': [
            {
              'type': 'button',
              'for': {'each': 'items', 'as': 'p'},
              'on': {
                'tap': {'do': 'set', 'path': 'p.ok', 'value': true},
              },
            },
            _text('p'),
          ],
        },
      });
      expect(issues, [_issue('unknown-identifier', 'root.children[1].text')]);
    });

    test('a document function does not see local variables', () {
      final issues = _scoped({
        'functions': {'f': '(a) => a + item'},
      });
      expect(issues, [_issue('unknown-identifier', 'functions.f')]);
    });

    test(
      'calling a local variable with an undotted name is not an unknown function',
      () {
        expect(
          _scoped({
            'actions': {
              'useDouble': {
                'do': 'set',
                'path': 'r',
                'value': {r'$': 'fn(1)'},
              },
              'chama': {
                'do': 'run',
                'name': 'useDouble',
                'args': {
                  'fn': {r'$': 'x => x'},
                },
              },
            },
          }),
          isEmpty,
        );
      },
    );
  });

  test('TramaIssue.toString', () {
    expect(
      '${const TramaIssue('unknown-action', 'actions.a', 'action "x" is not in the catalog')}',
      'error unknown-action at actions.a: action "x" is not in the catalog',
    );
  });

  test(
    'a constant argument with the wrong type is an error; an expression passes',
    () {
      final issues = _scoped({
        'state': {'n': 1},
        'actions': {
          'a': [
            {'do': 'app.toast', 'message': 1},
            {
              'do': 'app.toast',
              'message': {r'$': 'n'},
            },
          ],
        },
      });
      expect(issues, [_issue('arg-type', 'actions.a[0].message')]);
      expect(issues.single.message, contains('expects "string"'));
    },
  );

  group('return and run as', () {
    test('return is valid only inside a named action', () {
      final issues = _validate({
        'actions': {
          'a': {'do': 'return', 'value': 1},
        },
        'on': {
          'init': {'do': 'return'},
        },
        'root': {
          'type': 'button',
          'on': {
            'tap': {
              'do': 'if',
              'when': true,
              'then': {'do': 'return'},
            },
          },
        },
      });
      expect(
        issues,
        unorderedEquals([
          _issue('return-outside-action', 'on.init'),
          _issue('return-outside-action', 'root.on.tap.then'),
        ]),
      );
    });

    test('return checks the scope of the value', () {
      final issues = _validate({
        'actions': {
          'double': {
            'do': 'return',
            'value': {r'$': 'n * factor'},
          },
          'useDouble': {
            'do': 'run',
            'name': 'double',
            'args': {'n': 2},
          },
        },
      });
      expect(issues, [_issue('unknown-identifier', 'actions.double.value')]);
      expect(issues.single.message, contains('"factor"'));
    });

    test('the as of run is valid in the following actions', () {
      final issues = _validate({
        'state': {'total': 0},
        'actions': {
          'double': {
            'do': 'return',
            'value': {r'$': 'n * 2'},
          },
          'useDouble': [
            {
              'do': 'run',
              'name': 'double',
              'args': {'n': 2},
              'as': 'r',
            },
            {
              'do': 'set',
              'path': 'total',
              'value': {r'$': 'r'},
            },
          ],
        },
      });
      expect(issues, isEmpty);
    });
  });

  group('document events and finally', () {
    test('a dispatch handler sees event; init and dispose do not', () {
      expect(
        _validate({
          'on': {
            'balance.updated': {
              'do': 'set',
              'path': 'balance',
              'value': {r'$': 'event.value'},
            },
          },
          'state': {'balance': 0},
        }),
        isEmpty,
      );
      expect(
        _validate({
          'on': {
            'init': {
              'do': 'set',
              'path': 'balance',
              'value': {r'$': 'event'},
            },
          },
          'state': {'balance': 0},
        }),
        [_issue('unknown-identifier', 'on.init.value')],
      );
    });

    test('the object form of the handler is validated as a list', () {
      expect(
        _validate({
          'root': {
            'type': 'button',
            'on': {
              'tap': {
                'do': [
                  {'do': 'app.nothing'},
                ],
                'policy': 'drop',
              },
            },
          },
        }),
        [_issue('unknown-action', 'root.on.tap.do[0]')],
      );
    });

    test('finally sees neither the result nor error', () {
      expect(
        _validate({
          'actions': {
            'a': {
              'do': 'app.search',
              'as': 'r',
              'finally': {
                'do': 'set',
                'path': 'x',
                'value': {r'$': 'r ?? error'},
              },
            },
          },
          'state': {'x': 0},
        }),
        [
          _issue('unknown-identifier', 'actions.a.finally.value'),
          _issue('unknown-identifier', 'actions.a.finally.value'),
        ],
      );
    });
  });
}
