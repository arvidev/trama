import 'package:test/test.dart';
import 'package:trama_core/trama.dart';

import 'support/legacy_catalog.dart';

final _catalog = TramaCatalog.merge([
  legacyCatalog,
  TramaCatalog(
    components: const [
      ComponentSpec(
        'app.cartao',
        props: {
          'titulo': Prop(PropType.string, required: true),
          'descricao': Prop(PropType.string),
        },
        events: {'tap'},
      ),
    ],
    actions: const [
      ActionSpec(
        'app.toast',
        args: {'message': Prop(PropType.string, required: true)},
      ),
      ActionSpec('app.busca'),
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

const _tarefas = r'''
{
  "actions": {
    "adicionar": [
      {
        "do": "if",
        "else": [{"do": "app.toast", "message": "Digite um título"}],
        "then": [
          {"do": "set", "path": "tarefas", "value": {"$": "append(tarefas, {'id': proximoId, 'titulo': trim(nova), 'feita': false})"}},
          {"do": "set", "path": "proximoId", "value": {"$": "proximoId + 1"}},
          {"do": "set", "path": "nova", "value": ""}
        ],
        "when": "isNotEmpty(trim(nova))"
      }
    ]
  },
  "id": "exemplo/tarefas",
  "root": {
    "children": [
      {
        "children": [
          {
            "id": "resumo",
            "size": 24,
            "text": {"$": "isEmpty(tarefas) ? 'Nenhuma tarefa' : len(filter(tarefas, _1 => !_1.feita)) == 0 ? 'Tudo feito' : '${len(filter(tarefas, _1 => !_1.feita))} pendente(s)'"},
            "type": "text",
            "weight": "bold"
          },
          {
            "children": [
              {
                "children": [
                  {"bind": "nova", "id": "nova", "label": "Nova tarefa", "on": {"submit": [{"do": "run", "name": "adicionar"}]}, "type": "input"}
                ],
                "type": "expanded"
              },
              {
                "children": [{"text": "Adicionar", "type": "text"}],
                "id": "adicionar",
                "on": {"tap": [{"do": "run", "name": "adicionar"}]},
                "type": "button"
              }
            ],
            "gap": 12,
            "type": "row"
          },
          {
            "for": {"as": "_1", "each": "tarefas", "key": "_1.id"},
            "use": "linha",
            "with": {"tarefa": {"$": "_1"}}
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
    "nova": "",
    "proximoId": 4,
    "tarefas": [{"feita": true, "id": 1, "titulo": "Ler o design"}]
  },
  "templates": {
    "linha": {
      "children": [
        {"bind": "tarefa.feita", "type": "checkbox"},
        {
          "children": [
            {"color": {"$": "tarefa.feita ? '#9E9E9E' : '#212121'"}, "text": {"$": "tarefa.titulo"}, "type": "text"}
          ],
          "type": "expanded"
        },
        {
          "children": [
            {"children": [{"color": "#9E9E9E", "name": "delete", "type": "icon"}], "padding": 8, "type": "box"}
          ],
          "on": {"tap": [{"do": "set", "path": "tarefas", "value": {"$": "filter(tarefas, _1 => _1.id != tarefa.id)"}}]},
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
  test('documento completo e correto não tem problemas', () {
    expect(tramaValidate(TramaDocument.parse(_tarefas), _catalog), isEmpty);
  });

  group('códigos', () {
    test('unknown-component: erro, ou aviso quando há fallback', () {
      final issues = _validate({
        'root': {
          'type': 'column',
          'children': [
            {'type': 'grafico'},
            {
              'type': 'mapa',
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

    test('unknown-prop é aviso', () {
      expect(
        _validate({
          'root': {'type': 'text', 'text': 'a', 'cor': '#FFFFFF'},
        }),
        [_issue('unknown-prop', 'root.cor', severity: Severity.warning)],
      );
    });

    test('prop-type confere só constantes', () {
      final issues = _validate({
        'state': {'x': 1},
        'root': {
          'type': 'column',
          'children': [
            {'type': 'text', 'size': 'grande', 'color': 'vermelho'},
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
            {'type': 'app.cartao', 'titulo': null},
            {'type': 'app.cartao', 'titulo': 'ok'},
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
        'state': {'itens': <Object?>[]},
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
                {'type': 'text', 'for': 'itens'},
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
        'functions': {'aplica': '(f) => f(1)', 'propria': '() => upper("a")'},
        'root': _text(
          'desconhecida(1) + propria() + aplica(x => x) + app.nada()',
        ),
      });
      expect(issues, [
        _issue('unknown-function', 'root.text'),
        _issue('unknown-function', 'root.text'),
      ]);
      expect(issues[0].message, contains('"desconhecida"'));
      expect(issues[1].message, contains('"app.nada"'));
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

    test('unknown-action, inclusive aninhada; embutidas não contam', () {
      final issues = _validate({
        'actions': {
          'a': [
            {'do': 'app.navegar', 'to': '/x'},
            {'do': 'app.busca'},
            {
              'do': 'if',
              'when': true,
              'then': {'do': 'abrir'},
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

    test('unknown-arg é aviso', () {
      expect(
        _validate({
          'actions': {
            'a': {'do': 'app.toast', 'message': 'oi', 'cor': 'azul'},
          },
        }),
        [_issue('unknown-arg', 'actions.a.cor', severity: Severity.warning)],
      );
    });

    test('unknown-identifier', () {
      final issues = _validate({
        'state': {'nome': 'Ana'},
        'root': _text('nmoe + nmoe + nome + state.nome + env.locale'),
      });
      expect(issues, [_issue('unknown-identifier', 'root.text')]);
      expect(
        issues.single.message,
        '"nmoe" is neither state nor a local variable',
      );
    });

    test('shadowed-function é aviso', () {
      expect(
        _validate({
          'functions': {'upper': '(x) => x', 'minha': '() => 1'},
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

    test(r'reserved-key em documento, nó e ação', () {
      final issues = _validate({
        r'$meta': 1,
        'root': {'type': 'text', r'$a11y': 'x'},
        'actions': {
          'a': {'do': 'emit', 'name': 'e', r'$novo': true},
        },
      });
      expect(issues, [
        _issue('reserved-key', r'$meta', severity: Severity.warning),
        _issue('reserved-key', r'root.$a11y', severity: Severity.warning),
        _issue('reserved-key', r'actions.a.$novo', severity: Severity.warning),
      ]);
    });

    test('componente sem spec no catálogo é desconhecido', () {
      expect(
        _validate({
          'root': {'type': 'app.livre', 'qualquer': 1},
        }),
        [_issue('unknown-component', 'root')],
      );
    });
  });

  group('escopo', () {
    test('variável de for só vale na subárvore do nó', () {
      final issues = _scoped({
        'state': {'itens': <Object?>[]},
        'root': {
          'type': 'column',
          'children': [
            {
              'type': 'column',
              'for': {'each': 'itens', 'as': 'p', 'index': 'i', 'key': 'p.id'},
              'if': 'i > 0',
              'children': [_text('p.nome + str(i)')],
            },
            _text('p.nome'),
            {
              'type': 'text',
              'for': 'itens',
              'text': 'x',
              'if': 'item.ok && index > 0',
            },
          ],
        },
      });
      expect(issues, [_issue('unknown-identifier', 'root.children[1].text')]);
    });

    test('for.each é avaliado fora do escopo do próprio item', () {
      final issues = _scoped({
        'root': {
          'type': 'column',
          'children': [
            {
              'type': 'text',
              'for': {'each': 'p.filhos', 'as': 'p'},
            },
          ],
        },
      });
      expect(issues, [_issue('unknown-identifier', 'root.children[0].for')]);
    });

    test('as só vale nas ações seguintes da mesma lista', () {
      final issues = _scoped({
        'actions': {
          'a': [
            {
              'do': 'set',
              'path': 'x',
              'value': {r'$': 'r'},
            },
            {'do': 'app.busca', 'as': 'r'},
            {
              'do': 'if',
              'when': 'r.ok',
              'then': [
                {'do': 'app.busca', 'as': 's'},
              ],
            },
            {
              'do': 'set',
              'path': 'y',
              'value': {r'$': 'r.valor + s'},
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

    test('parâmetro de lambda só vale no corpo', () {
      final issues = _scoped({
        'state': {'l': <Object?>[]},
        'root': _text('len(map(l, x => x + 1)) + x'),
      });
      expect(issues, [_issue('unknown-identifier', 'root.text')]);
      expect(issues.single.message, contains('"x"'));
    });

    test('event só vale nos handlers do nó', () {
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
              'path': 'texto',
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

    test('error só vale em onError', () {
      final issues = _scoped({
        'actions': {
          'a': [
            {
              'do': 'app.busca',
              'onError': {
                'do': 'set',
                'path': 'erro',
                'value': {r'$': 'error.message'},
              },
            },
            {
              'do': 'set',
              'path': 'depois',
              'value': {r'$': 'error.message'},
            },
          ],
        },
      });
      expect(issues, [_issue('unknown-identifier', 'actions.a[1].value')]);
    });

    test('args de run valem só no corpo da ação nomeada', () {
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

    test('args dinâmicos de run não deixam conferir o corpo', () {
      expect(
        _scoped({
          'state': {'m': <String, Object?>{}},
          'actions': {
            'soma': {
              'do': 'set',
              'path': 'total',
              'value': {r'$': 'qualquer'},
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

    test('item de for capturado dentro de ação nomeada é erro', () {
      final issues = _scoped({
        'state': {'tarefas': <Object?>[]},
        'actions': {
          'remover': {
            'do': 'set',
            'path': 'tarefas',
            'value': {r'$': 'filter(tarefas, x => x.id != _1.id)'},
          },
        },
        'root': {
          'type': 'column',
          'children': [
            {
              'type': 'button',
              'for': {'each': 'tarefas', 'as': '_1'},
              'on': {
                'tap': {'do': 'run', 'name': 'remover'},
              },
            },
          ],
        },
      });
      expect(issues, [_issue('unknown-identifier', 'actions.remover.value')]);
    });

    test('chaves de with valem só no corpo do template', () {
      final issues = _scoped({
        'state': {'itens': <Object?>[]},
        'templates': {
          'linha': {
            'type': 'row',
            'children': [
              _text('produto.nome'),
              _text('p.nome'),
              _text('outro'),
            ],
          },
        },
        'root': {
          'type': 'column',
          'children': [
            {
              'for': {'each': 'itens', 'as': 'p'},
              'use': 'linha',
              'with': {
                'produto': {r'$': 'p'},
              },
            },
            _text('produto'),
          ],
        },
      });
      expect(issues, [
        _issue('unknown-identifier', 'root.children[1].text'),
        _issue('unknown-identifier', 'templates.linha.children[1].text'),
        _issue('unknown-identifier', 'templates.linha.children[2].text'),
      ]);
    });

    test('estado criado por set ou bind conta como estado, com aviso', () {
      expect(
        _validate({
          'actions': {
            'a': {'do': 'set', 'path': 'novo.campo', 'value': 1},
          },
          'root': {
            'type': 'column',
            'children': [
              _text('novo.campo + texto'),
              {'type': 'input', 'bind': 'texto'},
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
            'a': {'do': 'set', 'path': 'novo.campo', 'value': 1},
          },
          'root': {
            'type': 'column',
            'children': [
              _text('novo.campo + texto'),
              {'type': 'input', 'bind': 'texto'},
            ],
          },
        }),
        isEmpty,
      );
    });

    test('caminho de set com variável local não cria estado', () {
      final issues = _scoped({
        'state': {'itens': <Object?>[]},
        'root': {
          'type': 'column',
          'children': [
            {
              'type': 'button',
              'for': {'each': 'itens', 'as': 'p'},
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

    test('função do documento não enxerga variáveis locais', () {
      final issues = _scoped({
        'functions': {'f': '(a) => a + item'},
      });
      expect(issues, [_issue('unknown-identifier', 'functions.f')]);
    });

    test(
      'chamar variável local com nome sem ponto não é função desconhecida',
      () {
        expect(
          _scoped({
            'actions': {
              'usa': {
                'do': 'set',
                'path': 'r',
                'value': {r'$': 'fn(1)'},
              },
              'chama': {
                'do': 'run',
                'name': 'usa',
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

  test('argumento constante com tipo errado é erro; expressão passa', () {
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
  });

  group('return e run as', () {
    test('return vale só dentro de ação nomeada', () {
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

    test('return confere o escopo do valor', () {
      final issues = _validate({
        'actions': {
          'dobro': {
            'do': 'return',
            'value': {r'$': 'n * fator'},
          },
          'usa': {
            'do': 'run',
            'name': 'dobro',
            'args': {'n': 2},
          },
        },
      });
      expect(issues, [_issue('unknown-identifier', 'actions.dobro.value')]);
      expect(issues.single.message, contains('"fator"'));
    });

    test('o as de run vale nas ações seguintes', () {
      final issues = _validate({
        'state': {'total': 0},
        'actions': {
          'dobro': {
            'do': 'return',
            'value': {r'$': 'n * 2'},
          },
          'usa': [
            {
              'do': 'run',
              'name': 'dobro',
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

  group('eventos do documento e finally', () {
    test('handler de dispatch vê event; init e dispose não', () {
      expect(
        _validate({
          'on': {
            'saldo.atualizado': {
              'do': 'set',
              'path': 'saldo',
              'value': {r'$': 'event.valor'},
            },
          },
          'state': {'saldo': 0},
        }),
        isEmpty,
      );
      expect(
        _validate({
          'on': {
            'init': {
              'do': 'set',
              'path': 'saldo',
              'value': {r'$': 'event'},
            },
          },
          'state': {'saldo': 0},
        }),
        [_issue('unknown-identifier', 'on.init.value')],
      );
    });

    test('forma objeto do handler é validada como lista', () {
      expect(
        _validate({
          'root': {
            'type': 'button',
            'on': {
              'tap': {
                'do': [
                  {'do': 'app.nada'},
                ],
                'policy': 'drop',
              },
            },
          },
        }),
        [_issue('unknown-action', 'root.on.tap.do[0]')],
      );
    });

    test('finally não vê o resultado nem error', () {
      expect(
        _validate({
          'actions': {
            'a': {
              'do': 'app.busca',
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
