import 'dart:convert';

import 'package:test/test.dart';
import 'package:trama_core/renderer.dart';

Map<String, Object?> _doc({
  Object? root,
  Map<String, Object?>? templates,
  Map<String, Object?>? actions,
  Map<String, Object?>? functions,
  Map<String, Object?>? state,
  Object? version = 1,
}) => {
  'sdui': ?version,
  'state': ?state,
  'functions': ?functions,
  'actions': ?actions,
  'templates': ?templates,
  'root': root ?? <String, Object?>{'type': 'box'},
};

Matcher _formatError(String path, {ErrorKind kind = ErrorKind.format}) =>
    throwsA(
      isA<TramaFormatException>()
          .having((e) => e.path, 'path', path)
          .having((e) => e.kind, 'kind', kind),
    );

const _full = '''
{
  "sdui": 1,
  "id": "cart",
  "state": { "items": [], "coupon": "" },
  "functions": {
    "total": "() => sum(map(items, i => i.price * i.qty))"
  },
  "actions": {
    "clear": [ { "do": "set", "path": "items", "value": [] } ],
    "one": { "do": "emit", "name": "x" }
  },
  "templates": {
    "row": { "type": "text", "text": { "\$": "product.name" } }
  },
  "on": { "init": [ { "do": "emit", "name": "screen_opened" } ] },
  "root": {
    "type": "column",
    "children": [
      {
        "type": "text",
        "id": "title",
        "if": "len(items) > 0",
        "bind": "coupon",
        "on": { "tap": [ { "do": "run", "name": "clear" } ] },
        "slots": { "leading": { "type": "icon", "name": "close" } },
        "fallback": { "type": "text", "text": "unavailable" },
        "text": { "\$": "'Total: \${total()}'" },
        "size": 16
      },
      { "for": { "each": "items", "as": "p", "index": "i", "key": "p.id" }, "use": "row", "with": { "product": { "\$": "p" } } },
      { "for": "items", "type": "text" }
    ]
  }
}
''';

void main() {
  group('valid document', () {
    test('from JSON text', () {
      final doc = TramaDocument.parse(_full);
      expect(doc.version, 1);
      expect(doc.id, 'cart');
      expect(doc.initialState, {'items': <Object?>[], 'coupon': ''});
      expect(doc.functions.keys, ['total']);
      expect(doc.functions['total']!.isLambda, true);
      expect(doc.actions.keys, ['clear', 'one']);
      expect(doc.actions['clear']!.single.name, 'set');
      expect(doc.actions['one']!.single.name, 'emit');
      expect(doc.templates['row']!.type, 'text');
      expect(doc.on['init']!.steps.single.name, 'emit');
      expect(doc.root.type, 'column');
      expect(doc.root.children, hasLength(3));

      final title = doc.root.children[0];
      expect(title.id, 'title');
      expect(title.condition!.source, 'len(items) > 0');
      expect(title.bind!.source, 'coupon');
      expect(title.on['tap']!.steps.single.name, 'run');
      expect(title.slots['leading']!.type, 'icon');
      expect(title.fallback!.type, 'text');
      expect(title.props.keys, unorderedEquals(['text', 'size']));
      expect(title.props['text'], isA<TramaExprValue>());
      expect(title.props['size'], isA<TramaConstant>());
      expect((title.props['size']! as TramaConstant).value, 16);

      final repeated = doc.root.children[1];
      expect(repeated.template, 'row');
      expect(repeated.type, isNull);
      expect(repeated.repeat!.each.source, 'items');
      expect(repeated.repeat!.item, 'p');
      expect(repeated.repeat!.index, 'i');
      expect(repeated.repeat!.key!.source, 'p.id');
      expect(repeated.withArgs['product'], isA<TramaExprValue>());

      final simple = doc.root.children[2];
      expect(simple.repeat!.item, 'item');
      expect(simple.repeat!.index, 'index');
      expect(simple.repeat!.key, isNull);
    });

    test('from a Map', () {
      final doc = TramaDocument.parse(jsonDecode(_full) as Object);
      expect(doc.root.children, hasLength(3));
      expect(doc.id, 'cart');
    });

    test('a Map with untyped keys', () {
      final doc = TramaDocument.parse(<Object?, Object?>{
        'sdui': 1,
        'root': <Object?, Object?>{'type': 'box', 'color': '#fff'},
      });
      expect(doc.root.props.keys, ['color']);
    });

    test('missing optional fields', () {
      final doc = TramaDocument.parse(_doc());
      expect(doc.id, isNull);
      expect(doc.initialState, isEmpty);
      expect(doc.functions, isEmpty);
      expect(doc.actions, isEmpty);
      expect(doc.templates, isEmpty);
      expect(doc.on, isEmpty);
    });

    test(
      'an unknown top-level key is rejected (the SDK reads only the current protocol)',
      () {
        expect(
          () => TramaDocument.parse({..._doc(), 'extra': 1}),
          _formatError('extra'),
        );
        expect(
          () => TramaDocument.parse({..._doc(), 'themes': <String, Object?>{}}),
          throwsA(
            isA<TramaFormatException>().having(
              (e) => e.message,
              'message',
              contains('unknown key "themes"'),
            ),
          ),
        );
      },
    );

    test('invalid JSON', () {
      expect(
        () => TramaDocument.parse('{ nothing'),
        throwsA(isA<TramaFormatException>()),
      );
      expect(
        () => TramaDocument.parse('[1]'),
        throwsA(isA<TramaFormatException>()),
      );
    });
  });

  group('ids', () {
    test('automatic ones by position', () {
      final doc = TramaDocument.parse(
        _doc(
          root: {
            'type': 'column',
            'children': [
              {'type': 'text'},
              {
                'type': 'row',
                'children': [
                  {'type': 'text'},
                ],
                'slots': {
                  'leading': {'type': 'icon'},
                },
                'fallback': {'type': 'text'},
              },
            ],
          },
          templates: {
            'row': {
              'type': 'row',
              'children': [
                {'type': 'text'},
              ],
            },
          },
        ),
      );
      final ids = <String>[];
      doc.visitNodes((node) => ids.add(node.id));
      expect(ids.toSet(), hasLength(ids.length));
      expect(doc.root.id, isNotEmpty);
      expect(doc.root.children[0].id, isNot(doc.root.children[1].id));
      expect(doc.templates['row']!.id, isNot(doc.root.id));
    });

    test(
      'explicit ones are kept and automatic ones come from the position',
      () {
        final doc = TramaDocument.parse(
          _doc(
            root: {
              'type': 'column',
              'id': 'screen',
              'children': [
                {'type': 'text', 'id': 'title'},
                {'type': 'text'},
              ],
            },
          ),
        );
        expect(doc.root.id, 'screen');
        expect(doc.root.children[0].id, 'title');
        expect(doc.root.children[1].id, '@root/1');
      },
    );

    test('a repeated id is an error', () {
      expect(
        () => TramaDocument.parse(
          _doc(
            root: {
              'type': 'column',
              'children': [
                {'type': 'text', 'id': 'a'},
                {'type': 'text', 'id': 'a'},
              ],
            },
          ),
        ),
        _formatError('root.children[1].id'),
      );
    });

    test('a repeated id between root and template is an error', () {
      expect(
        () => TramaDocument.parse(
          _doc(
            root: {'type': 'text', 'id': 'a'},
            templates: {
              't': {'type': 'text', 'id': 'a'},
            },
          ),
        ),
        throwsA(isA<TramaFormatException>()),
      );
    });

    test('an empty id or a non-string id is an error', () {
      expect(
        () => TramaDocument.parse(_doc(root: {'type': 'text', 'id': ''})),
        _formatError('root.id'),
      );
      expect(
        () => TramaDocument.parse(_doc(root: {'type': 'text', 'id': 3})),
        _formatError('root.id'),
      );
    });

    test('automatic ids do not collide with valid explicit ids', () {
      expect(
        () => TramaDocument.parse(
          _doc(
            root: {
              'type': 'column',
              'children': [
                {
                  'type': 'column',
                  'id': 'list',
                  'children': [
                    {
                      'type': 'column',
                      'children': [
                        {'type': 'text'},
                      ],
                    },
                  ],
                },
                {
                  'type': 'column',
                  'id': 'list/0',
                  'children': [
                    {'type': 'text'},
                  ],
                },
              ],
            },
          ),
        ),
        returnsNormally,
      );
    });
  });

  group('type and use', () {
    test('both together is an error', () {
      expect(
        () => TramaDocument.parse(
          _doc(
            root: {'type': 'text', 'use': 'row'},
            templates: {
              'row': {'type': 'text'},
            },
          ),
        ),
        _formatError('root'),
      );
    });

    test('neither is an error', () {
      expect(
        () => TramaDocument.parse(
          _doc(
            root: {
              'type': 'column',
              'children': [
                {'text': 'hi'},
              ],
            },
          ),
        ),
        _formatError('root.children[0]'),
      );
    });

    test('with without use is an error', () {
      expect(
        () => TramaDocument.parse(
          _doc(root: {'type': 'text', 'with': <String, Object?>{}}),
        ),
        _formatError('root.with'),
      );
    });

    test('a missing template is an error', () {
      expect(
        () => TramaDocument.parse(
          _doc(
            root: {
              'type': 'column',
              'children': [
                {'use': 'none'},
              ],
            },
          ),
        ),
        _formatError('root.children[0].use'),
      );
    });

    test('a template cycle is an error', () {
      expect(
        () => TramaDocument.parse(
          _doc(
            templates: {
              'a': {
                'type': 'column',
                'children': [
                  {'use': 'b'},
                ],
              },
              'b': {
                'type': 'column',
                'children': [
                  {'use': 'a'},
                ],
              },
            },
          ),
        ),
        throwsA(isA<TramaFormatException>()),
      );
    });

    test('a template that uses itself is an error', () {
      expect(
        () => TramaDocument.parse(
          _doc(
            templates: {
              'a': {
                'type': 'column',
                'slots': {
                  's': {'use': 'a'},
                },
              },
            },
          ),
        ),
        _formatError('templates.a'),
      );
    });

    test('chained templates without a cycle are valid', () {
      final doc = TramaDocument.parse(
        _doc(
          root: {'use': 'a'},
          templates: {
            'a': {
              'type': 'column',
              'children': [
                {'use': 'b'},
                {'use': 'b'},
              ],
            },
            'b': {'type': 'text'},
          },
        ),
      );
      expect(doc.root.template, 'a');
    });
  });

  group('for and bind', () {
    test('for on the root is an error', () {
      expect(
        () => TramaDocument.parse(_doc(root: {'type': 'text', 'for': 'items'})),
        _formatError('root.for'),
      );
    });

    test('for without each is an error', () {
      expect(
        () => TramaDocument.parse(
          _doc(
            root: {
              'type': 'column',
              'children': [
                {
                  'type': 'text',
                  'for': {'as': 'x'},
                },
              ],
            },
          ),
        ),
        _formatError('root.children[0].for.each'),
      );
    });

    test('a bind that is not a path is an error', () {
      expect(
        () => TramaDocument.parse(
          _doc(
            root: {
              'type': 'column',
              'children': [
                {'type': 'input', 'bind': 'a + b'},
              ],
            },
          ),
        ),
        _formatError('root.children[0].bind'),
      );
    });

    test('a bind with a compound path is accepted', () {
      final doc = TramaDocument.parse(
        _doc(root: {'type': 'input', 'bind': 'form.items[i].name'}),
      );
      expect(doc.root.bind!.isPath, true);
    });
  });

  group('invalid expressions', () {
    test('in a prop reports the JSON path', () {
      expect(
        () => TramaDocument.parse(
          _doc(
            root: {
              'type': 'column',
              'children': [
                {
                  'type': 'list',
                  'items': [
                    1,
                    {
                      'label': {r'$': '1 +'},
                    },
                  ],
                },
              ],
            },
          ),
        ),
        _formatError('root.children[0].items[1].label'),
      );
    });

    test('in if, for and key', () {
      expect(
        () => TramaDocument.parse(_doc(root: {'type': 'text', 'if': '(('})),
        _formatError('root.if'),
      );
      expect(
        () => TramaDocument.parse(
          _doc(
            root: {
              'type': 'column',
              'children': [
                {
                  'type': 'text',
                  'for': {'each': 'items', 'key': 'a ='},
                },
              ],
            },
          ),
        ),
        _formatError('root.children[0].for.key'),
      );
    });

    test('in an action argument', () {
      expect(
        () => TramaDocument.parse(
          _doc(
            root: {
              'type': 'button',
              'on': {
                'tap': [
                  {
                    'do': 'set',
                    'path': 'x',
                    'value': {r'$': "'open"},
                  },
                ],
              },
            },
          ),
        ),
        _formatError('root.on.tap[0].value'),
      );
    });

    test('in a function', () {
      expect(
        () => TramaDocument.parse(_doc(functions: {'f': '() =>'})),
        _formatError('functions.f'),
      );
    });

    test('a marker with a non-string value', () {
      expect(
        () => TramaDocument.parse(
          _doc(
            root: {
              'type': 'text',
              'text': {r'$': 1},
            },
          ),
        ),
        _formatError('root.text'),
      );
    });
  });

  group('version', () {
    test('missing is a format error', () {
      expect(
        () => TramaDocument.parse(_doc(version: null)),
        throwsA(
          isA<TramaFormatException>().having((e) => e.path, 'path', 'sdui'),
        ),
      );
    });

    test('a non-integer is an error', () {
      expect(
        () => TramaDocument.parse(_doc(version: '1')),
        throwsA(isA<TramaFormatException>()),
      );
    });

    test('greater than the supported one has kind version', () {
      expect(
        () => TramaDocument.parse(_doc(version: Protocol.maxVersion + 1)),
        _formatError('sdui', kind: ErrorKind.version),
      );
      expect(
        () => TramaDocument.parse('{"sdui": 99, "root": {"type": "box"}}'),
        _formatError('sdui', kind: ErrorKind.version),
      );
    });
  });

  group('actions', () {
    test('run for a missing action is an error', () {
      expect(
        () => TramaDocument.parse(
          _doc(
            root: {
              'type': 'button',
              'on': {
                'tap': {'do': 'run', 'name': 'none'},
              },
            },
          ),
        ),
        _formatError('root.on.tap.name'),
      );
      expect(
        () => TramaDocument.parse(
          _doc(
            actions: {
              'a': [
                {
                  'do': 'if',
                  'when': true,
                  'then': [
                    {'do': 'run', 'name': 'none'},
                  ],
                },
              ],
            },
          ),
        ),
        _formatError('actions.a[0].then[0].name'),
      );
    });

    test('run for an existing action is accepted', () {
      final doc = TramaDocument.parse(
        _doc(
          actions: {
            'a': [
              {'do': 'run', 'name': 'b'},
            ],
            'b': <Object?>[],
          },
        ),
      );
      final run = doc.actions['a']!.single as RunStep;
      expect(run.action, 'b');
      expect(run.args, isNull);
      expect(run.name, 'run');
    });

    test('an action without do is an error', () {
      expect(
        () => TramaDocument.parse(
          _doc(
            actions: {
              'a': [
                {'path': 'x'},
              ],
            },
          ),
        ),
        _formatError('actions.a[0].do'),
      );
    });

    test('set requires a path and a value', () {
      expect(
        () => TramaDocument.parse(
          _doc(
            actions: {
              'a': {'do': 'set', 'path': 'f(x)', 'value': 1},
            },
          ),
        ),
        _formatError('actions.a.path'),
      );
      expect(
        () => TramaDocument.parse(
          _doc(
            actions: {
              'a': {'do': 'set', 'path': 'x'},
            },
          ),
        ),
        _formatError('actions.a.value'),
      );
    });

    test('common fields as and onError', () {
      final doc = TramaDocument.parse(
        _doc(
          actions: {
            'a': {
              'do': 'http',
              'url': '/x',
              'as': 'r',
              'onError': {'do': 'emit', 'name': 'error'},
            },
          },
        ),
      );
      final action = doc.actions['a']!.single as CallStep;
      expect(action.resultName, 'r');
      expect(action.onError!.single, isA<EmitStep>());
      expect(action.args.keys, ['url']);
    });

    test('if splits then and else', () {
      final doc = TramaDocument.parse(
        _doc(
          actions: {
            'a': {
              'do': 'if',
              'when': {r'$': 'x > 1'},
              'then': {'do': 'emit', 'name': 'yes'},
              'else': [
                {'do': 'emit', 'name': 'no'},
                {'do': 'emit', 'name': 'never'},
              ],
            },
          },
        ),
      );
      final action = doc.actions['a']!.single as IfStep;
      expect(action.then, hasLength(1));
      expect(action.otherwise, hasLength(2));
      expect(action.condition.source, 'x > 1');
    });

    test('return with and without a value; run with as', () {
      final doc = TramaDocument.parse(
        _doc(
          actions: {
            'double': [
              {
                'do': 'return',
                'value': {r'$': 'n * 2'},
              },
            ],
            'none': {'do': 'return'},
            'uses': {
              'do': 'run',
              'name': 'double',
              'args': {'n': 2},
              'as': 'r',
            },
          },
        ),
      );
      final value = (doc.actions['double']!.single as ReturnStep).value;
      expect((value! as TramaExprValue).expr.source, 'n * 2');
      expect((doc.actions['none']!.single as ReturnStep).value, isNull);
      final run = doc.actions['uses']!.single as RunStep;
      expect(run.resultName, 'r');
      expect(run.args, isA<TramaConstant>());
    });

    test('emit splits name and data', () {
      final doc = TramaDocument.parse(
        _doc(
          actions: {
            'a': {
              'do': 'emit',
              'name': 'saved',
              'data': {r'$': 'x'},
            },
          },
        ),
      );
      final emit = doc.actions['a']!.single as EmitStep;
      expect((emit.event as TramaConstant).value, 'saved');
      expect(emit.data, isA<TramaExprValue>());
    });

    test('an unknown key in a control action is an error', () {
      for (final (step, key) in [
        ({'do': 'set', 'path': 'x', 'value': 1, 'val': 2}, 'val'),
        ({'do': 'if', 'when': true, 'otherwise': <Object?>[]}, 'otherwise'),
        ({'do': 'return', 'val': 1}, 'val'),
        ({'do': 'emit', 'name': 'e', 'payload': 1}, 'payload'),
      ]) {
        expect(
          () => TramaDocument.parse(_doc(actions: {'a': step})),
          _formatError('actions.a.$key'),
          reason: '$step',
        );
      }
    });

    test('as is valid only in run and in registered actions', () {
      for (final step in [
        {'do': 'set', 'path': 'x', 'value': 1, 'as': 'r'},
        {'do': 'emit', 'name': 'e', 'as': 'r'},
        {'do': 'return', 'as': 'r'},
      ]) {
        expect(
          () => TramaDocument.parse(_doc(actions: {'a': step})),
          _formatError('actions.a.as'),
          reason: '$step',
        );
      }
    });

    test('visit walks then, else and onError', () {
      final doc = TramaDocument.parse(
        _doc(
          actions: {
            'a': {
              'do': 'if',
              'when': true,
              'then': {
                'do': 'app.x',
                'onError': {'do': 'emit', 'name': 'error'},
              },
              'else': {'do': 'return'},
            },
          },
        ),
      );
      final names = <String>[];
      doc.visitActions((step) => names.add(step.name));
      expect(names, ['if', 'app.x', 'emit', 'return']);
    });
  });

  group('functions', () {
    test('a function that is not a lambda is an error', () {
      expect(
        () => TramaDocument.parse(_doc(functions: {'f': '1 + 1'})),
        _formatError('functions.f'),
      );
      expect(
        () => TramaDocument.parse(_doc(functions: {'f': 3})),
        _formatError('functions.f'),
      );
    });

    test('lambdas in every form', () {
      final doc = TramaDocument.parse(
        _doc(
          functions: {'a': '() => 1', 'b': 'x => x', 'c': '(x, y) => x + y'},
        ),
      );
      expect(doc.functions.values.every((f) => f.isLambda), true);
    });
  });

  group('state', () {
    test('state and env are reserved names', () {
      expect(
        () => TramaDocument.parse(_doc(state: {'env': 1})),
        _formatError('state.env'),
      );
      expect(
        () => TramaDocument.parse(_doc(state: {'state': 1})),
        _formatError('state.state'),
      );
    });
  });

  group('prop values', () {
    test(r'{"$": ...} in depth inside lists and maps', () {
      final doc = TramaDocument.parse(
        _doc(
          root: {
            'type': 'box',
            'style': {
              'colors': [
                '#fff',
                {r'$': 'color'},
              ],
              'border': {
                'width': {r'$': 'w * 2'},
                'radius': 4,
              },
              'fixed': 1,
            },
          },
        ),
      );
      final style = doc.root.props['style'];
      expect(style, isA<TramaMapValue>());
      final entries = (style! as TramaMapValue).entries;
      expect(entries['fixed'], isA<TramaConstant>());
      final colors = entries['colors'];
      expect(colors, isA<TramaListValue>());
      final items = (colors! as TramaListValue).items;
      expect(items[0], isA<TramaConstant>());
      expect(items[1], isA<TramaExprValue>());
      expect((items[1] as TramaExprValue).expr.source, 'color');
      final border = entries['border']! as TramaMapValue;
      expect(border.entries['width'], isA<TramaExprValue>());
      expect(border.entries['radius'], isA<TramaConstant>());

      final sources = <String>[];
      style.visitExpressions((e) => sources.add(e.source));
      expect(sources, unorderedEquals(['color', 'w * 2']));
    });

    test(
      'a map and a list of props without an expression become TramaConstant',
      () {
        final doc = TramaDocument.parse(
          _doc(
            root: {
              'type': 'box',
              'padding': [1, 2, 3, 4],
              'style': {
                'color': '#fff',
                'shadow': {
                  'x': 1,
                  'list': [1, 2],
                },
              },
              'nil': null,
            },
          ),
        );
        final style = doc.root.props['style'];
        expect(style, isA<TramaConstant>());
        expect((style! as TramaConstant).value, {
          'color': '#fff',
          'shadow': {
            'x': 1,
            'list': [1, 2],
          },
        });
        expect(doc.root.props['padding'], isA<TramaConstant>());
        expect((doc.root.props['padding']! as TramaConstant).value, [
          1,
          2,
          3,
          4,
        ]);
        expect(doc.root.props['nil'], isA<TramaConstant>());
      },
    );

    test(r'a map with "$" and other keys is not an expression', () {
      final doc = TramaDocument.parse(
        _doc(
          root: {
            'type': 'box',
            'x': {r'$': 'a', 'b': 1},
          },
        ),
      );
      expect(doc.root.props['x'], isA<TramaConstant>());
    });

    test(r'{"$": ...} in depth in the action arguments', () {
      final doc = TramaDocument.parse(
        _doc(
          actions: {
            'a': {
              'do': 'http',
              'body': {
                'code': {r'$': 'coupon'},
                'items': [
                  {r'$': 'x'},
                ],
              },
            },
          },
        ),
      );
      final body = (doc.actions['a']!.single as CallStep).args['body'];
      expect(body, isA<TramaMapValue>());
      expect((body! as TramaMapValue).entries['items'], isA<TramaListValue>());
    });

    test('visitExpressions walks the whole document', () {
      final doc = TramaDocument.parse(_full);
      final sources = <String>{};
      doc.visitExpressions((e) => sources.add(e.source));
      expect(
        sources,
        containsAll([
          'len(items) > 0',
          'coupon',
          'items',
          'p.id',
          'p',
          'product.name',
          r"'Total: ${total()}'",
        ]),
      );
      expect(sources, contains('() => sum(map(items, i => i.price * i.qty))'));
    });
  });

  group('when of the if action', () {
    IfStep ifWith(Object? when) =>
        TramaDocument.parse(
              _doc(
                actions: {
                  'a': {'do': 'if', 'when': when},
                },
              ),
            ).actions['a']!.single
            as IfStep;

    test('a string is an expression', () {
      expect(ifWith('x > 1').condition.source, 'x > 1');
    });

    test(r'{"$": ...} is an expression', () {
      expect(ifWith({r'$': 'x > 1'}).condition.source, 'x > 1');
    });

    test('true and false are constants', () {
      expect(ifWith(true).condition.source, 'true');
      expect(ifWith(false).condition.source, 'false');
    });

    test('any other value is a format error', () {
      for (final when in <Object?>[
        0,
        1.5,
        null,
        <Object?>[],
        {'a': 1},
        {r'$': 'x', 'b': 1},
      ]) {
        expect(
          () => ifWith(when),
          _formatError('actions.a.when'),
          reason: '$when',
        );
      }
    });

    test('missing is an error', () {
      expect(
        () => TramaDocument.parse(
          _doc(
            actions: {
              'a': {'do': 'if'},
            },
          ),
        ),
        _formatError('actions.a.when'),
      );
    });

    test('an invalid expression is an error with the path', () {
      expect(() => ifWith('x >'), _formatError('actions.a.when'));
    });
  });

  group(r'reserved keys with $', () {
    test('on a node: they are ignored and do not become props', () {
      final doc = TramaDocument.parse(
        _doc(
          root: {
            'type': 'text',
            'text': 'Hi',
            r'$a11y': {'label': 'greeting'},
            r'$': 1,
          },
        ),
      );
      expect(doc.root.props.keys, ['text']);
      expect(doc.root.ignoredKeys, [r'$a11y', r'$']);
    });

    test('on an action: they are ignored and do not become arguments', () {
      final doc = TramaDocument.parse(
        _doc(
          actions: {
            'a': {'do': 'app.x', 'v': 1, r'$new': true},
          },
        ),
      );
      final action = doc.actions['a']!.single as CallStep;
      expect(action.args.keys, ['v']);
      expect(action.ignoredKeys, [r'$new']);
    });

    test('on the document: they are ignored and recorded', () {
      final doc = TramaDocument.parse({..._doc(), r'$meta': 1});
      expect(doc.ignoredKeys, [r'$meta']);
    });

    test(r'{"$": expr} as a value is still an expression', () {
      final doc = TramaDocument.parse(
        _doc(
          root: {
            'type': 'text',
            'text': {r'$': 'name'},
          },
        ),
      );
      expect(doc.root.props['text'], isA<TramaExprValue>());
      expect(doc.root.ignoredKeys, isEmpty);
    });
  });

  group('node location', () {
    test('is the JSON path of each node', () {
      final doc = TramaDocument.parse(_full);
      expect(doc.root.location, 'root');
      final title = doc.root.children[0];
      expect(title.location, 'root.children[0]');
      expect(
        title.slots['leading']!.location,
        'root.children[0].slots.leading',
      );
      expect(title.fallback!.location, 'root.children[0].fallback');
      expect(doc.root.children[2].location, 'root.children[2]');
      expect(doc.templates['row']!.location, 'templates.row');
    });
  });

  group('document functions', () {
    test('a name with a dot is an error', () {
      expect(
        () => TramaDocument.parse(_doc(functions: {'app.f': '() => 1'})),
        _formatError('functions.app.f'),
      );
    });
  });

  group('event handlers', () {
    TramaDocument parse(Object? handler, {String where = 'node'}) =>
        TramaDocument.parse(<String, Object?>{
          'sdui': 1,
          if (where == 'doc') 'on': {'x': handler},
          'root': <String, Object?>{
            'type': 'button',
            if (where == 'node') 'on': {'tap': handler},
          },
        });

    test('object form with do, policy and debounce', () {
      final handler = parse({
        'do': [
          {'do': 'emit', 'name': 'a'},
          {'do': 'emit', 'name': 'b'},
        ],
        'policy': 'restart',
        'debounce': 300,
      }).root.on['tap']!;
      expect(handler.steps.map((s) => s.name), ['emit', 'emit']);
      expect(handler.steps.first.location, 'root.on.tap.do[0]');
      expect(handler.policy, EventPolicy.restart);
      expect(handler.debounce, const Duration(milliseconds: 300));
    });

    test('object form also works in the document on', () {
      final handler = parse({
        'do': <Object?>[],
        'policy': 'queue',
      }, where: 'doc').on['x']!;
      expect(handler.policy, EventPolicy.queue);
      expect(handler.steps, isEmpty);
      expect(handler.debounce, isNull);
    });

    test('a list and a single step still work, with drop', () {
      for (final handler in [
        {'do': 'emit', 'name': 'a'},
        [
          {'do': 'emit', 'name': 'a'},
        ],
      ]) {
        final parsed = parse(handler).root.on['tap']!;
        expect(parsed.steps.single.name, 'emit');
        expect(parsed.policy, EventPolicy.drop);
      }
    });

    test('debounce 0 is the same as no debounce', () {
      expect(
        parse({'do': <Object?>[], 'debounce': 0}).root.on['tap']!.debounce,
        isNull,
      );
    });

    test('an invalid policy, debounce or key is a format error', () {
      expect(
        () => parse({'do': <Object?>[], 'policy': 'last'}),
        _formatError('root.on.tap.policy'),
      );
      expect(
        () => parse({'do': <Object?>[], 'debounce': -1}),
        _formatError('root.on.tap.debounce'),
      );
      expect(
        () => parse({'do': <Object?>[], 'debounce': '300'}),
        _formatError('root.on.tap.debounce'),
      );
      expect(
        () => parse({'do': <Object?>[], 'actions': <Object?>[]}),
        _formatError('root.on.tap.actions'),
      );
    });
  });

  group('finally', () {
    test('is a common field of any step', () {
      final doc = TramaDocument.parse(<String, Object?>{
        'sdui': 1,
        'actions': {
          'a': [
            {
              'do': 'set',
              'path': 'x',
              'value': 1,
              'finally': {'do': 'emit', 'name': 'f'},
            },
            {
              'do': 'app.search',
              'as': 'r',
              'finally': [
                {'do': 'set', 'path': 'loading', 'value': false},
              ],
            },
          ],
        },
        'root': <String, Object?>{'type': 'box'},
      });
      final steps = doc.actions['a']!;
      expect(steps[0].finallySteps!.single.name, 'emit');
      expect(steps[0].finallySteps!.single.location, 'actions.a[0].finally');
      final call = steps[1] as CallStep;
      expect(call.args.keys, isEmpty);
      expect(call.finallySteps!.single.location, 'actions.a[1].finally[0]');
      final visited = <String>[];
      doc.visitActions((step) => visited.add(step.location));
      expect(visited, contains('actions.a[1].finally[0]'));
    });
  });
}
