import 'package:test/test.dart';
import 'package:trama_core/trama.dart';

import 'support/legacy_catalog.dart';

Map<String, Object?> _json({
  Map<String, Object?> params = const {
    'id': {'type': 'string', 'required': true},
    'pagina': {'type': 'integer'},
  },
  Map<String, Object?> extra = const {},
}) => {
  'sdui': 1,
  'id': 'cartoes/fatura',
  'params': params,
  'root': {
    'type': 'text',
    'text': {r'$': r"'${params.id} p${params.pagina ?? 1}'"},
  },
  ...extra,
};

TramaSession _open(
  Map<String, Object?> params, {
  Map<String, Object?>? json,
  List<TramaError>? errors,
}) => TramaSession(
  document: TramaDocument.parse(json ?? _json()),
  params: params,
  onError: errors?.add,
);

Matcher _argumentError(String text) => throwsA(
  isA<ArgumentError>().having((e) => '${e.message}', 'message', contains(text)),
);

void main() {
  group('documento', () {
    test('lê a declaração com tipo e obrigatoriedade', () {
      final doc = TramaDocument.parse(_json());
      expect(doc.params.keys, ['id', 'pagina']);
      expect(doc.params['id']!.required, true);
      expect(doc.params['id']!.type, PropType.string);
      expect(doc.params['pagina']!.required, false);
      expect(doc.params['pagina']!.type, PropType.integer);
    });

    test('aceita oneOf e recusa tipo desconhecido ou chave estranha', () {
      final doc = TramaDocument.parse(
        _json(
          params: {
            'aba': {
              'type': {
                'oneOf': ['a', 'b'],
              },
            },
          },
        ),
      );
      expect(doc.params['aba']!.type.accepts('a'), true);
      expect(doc.params['aba']!.type.accepts('c'), false);
      expect(
        () => TramaDocument.parse(
          _json(
            params: {
              'x': {'type': 'data'},
            },
          ),
        ),
        throwsA(
          isA<TramaFormatException>().having(
            (e) => e.path,
            'path',
            'params.x.type',
          ),
        ),
      );
      expect(
        () => TramaDocument.parse(
          _json(
            params: {
              'x': {'type': 'string', 'padrao': 'a'},
            },
          ),
        ),
        throwsA(
          isA<TramaFormatException>().having(
            (e) => e.path,
            'path',
            'params.x.padrao',
          ),
        ),
      );
    });

    test('"params" é nome reservado no estado', () {
      expect(
        () => TramaDocument.parse(
          _json(
            extra: {
              'state': {'params': 1},
            },
          ),
        ),
        throwsA(
          isA<TramaFormatException>().having(
            (e) => e.path,
            'path',
            'state.params',
          ),
        ),
      );
    });
  });

  group('sessão', () {
    test('abre com params e as expressões leem params.x', () {
      final session = _open({'id': '42', 'pagina': 3});
      expect(session.read('params.id'), '42');
      expect(session.params, {'id': '42', 'pagina': 3});
      expect(
        session.resolve(
          session.document.root.props['text']!,
          TramaSession.rootScope,
        ),
        '42 p3',
      );
    });

    test('opcional ausente fica nulo; não declarado é descartado', () {
      final session = _open({'id': '42', 'extra': true});
      expect(session.read('params.pagina'), isNull);
      expect(session.params, {'id': '42'});
    });

    test('obrigatório ausente falha com erro claro', () {
      expect(
        () => _open({'pagina': 1}),
        _argumentError('screen "cartoes/fatura" requires the parameter "id"'),
      );
    });

    test('tipo errado falha com erro claro', () {
      expect(
        () => _open({'id': '1', 'pagina': 'dois'}),
        _argumentError(
          'parameter "pagina" of screen "cartoes/fatura" expects "integer" '
          'and got text',
        ),
      );
    });

    test('params é somente leitura', () async {
      final errors = <TramaError>[];
      final session = _open(
        {'id': '1'},
        json: _json(
          extra: {
            'actions': {
              'a': {'do': 'set', 'path': 'params.id', 'value': '2'},
            },
          },
        ),
        errors: errors,
      );
      expect(
        () => session.write('params.id', '2'),
        throwsA(isA<ExpressionException>()),
      );
      await session.run('a');
      expect(session.read('params.id'), '1');
      expect(errors.single.message, contains('"params" is read-only'));
    });

    test('variável local chamada params esconde a raiz', () {
      final session = _open({'id': '1'});
      expect(
        session.evaluate(
          TramaExpr.parse('params.id'),
          TramaSession.rootScope.child({
            'params': {'id': 'local'},
          }),
        ),
        'local',
      );
    });

    test('filho abre com os próprios params', () {
      final pai = _open({'id': '1'});
      final filho = pai.child(
        TramaDocument.parse(_json()),
        params: {'id': 'filho'},
      );
      expect(filho.read('params.id'), 'filho');
      expect(
        () => pai.child(TramaDocument.parse(_json())),
        throwsArgumentError,
      );
    });
  });

  group('validação', () {
    final catalog = legacyCatalog;

    List<TramaIssue> validate(Map<String, Object?> json) =>
        tramaValidate(TramaDocument.parse(json), catalog);

    test('params.x declarado passa; não declarado é acusado', () {
      expect(validate(_json()), isEmpty);
      final issues = validate(
        _json(
          extra: {
            'root': {
              'type': 'text',
              'text': {r'$': 'params.nome'},
            },
          },
        ),
      );
      expect(issues.single.code, 'unknown-param');
      expect(issues.single.path, 'root.text');
      expect(issues.single.message, contains('declared: id, pagina'));
    });

    test('escrever em params ou env é acusado', () {
      final issues = validate(
        _json(
          extra: {
            'actions': {
              'a': [
                {'do': 'set', 'path': 'params.id', 'value': '2'},
                {'do': 'set', 'path': 'env.x', 'value': '2'},
              ],
            },
          },
        ),
      );
      expect(
        [for (final i in issues) (i.code, i.path)],
        [
          ('read-only', 'actions.a[0].path'),
          ('read-only', 'actions.a[1].path'),
        ],
      );
    });

    test('local chamada params não é conferida contra a declaração', () {
      final issues = validate(
        _json(
          extra: {
            'actions': {
              'a': {
                'do': 'set',
                'path': 'x',
                'value': {r'$': 'params.qualquer'},
              },
              'b': {
                'do': 'run',
                'name': 'a',
                'args': {'params': 1},
              },
            },
          },
        ),
      );
      expect([
        for (final i in issues)
          if (i.code != 'undeclared-state') i,
      ], isEmpty);
    });
  });

  group('manifesto', () {
    ManifestEntry entry(Map<String, Prop> params) => ManifestEntry(
      id: 'cartoes/fatura',
      source: 'lib/screens/fatura.dart',
      params: params,
      candidates: [
        ManifestCandidate(
          file: 'files/fatura.abc.json',
          hash: 'abc',
          bytes: 10,
          requires: Requirements.fromJson(const {
            'sdui': 1,
            'expr': 1,
            'components': <String, Object?>{},
            'actions': <String, Object?>{},
            'functions': <String, Object?>{},
          }),
        ),
      ],
    );

    test('a entrada expõe params e faz o caminho de ida e volta', () {
      final manifest = Manifest(
        namespace: 'cartoes',
        package: 'cartoes',
        screens: [entry(TramaDocument.parse(_json()).params)],
      );
      final json = manifest.toJson();
      final screen = (json['screens']! as List).single as Map;
      expect(screen['params'], {
        'id': {'required': true, 'type': 'string'},
        'pagina': {'type': 'integer'},
      });
      final again = Manifest.parse(json).entry('cartoes/fatura')!;
      expect(again.params['id']!.required, true);
      expect(again.params['pagina']!.type, PropType.integer);
    });

    test('sem params a chave não aparece e a leitura dá vazio', () {
      final manifest = Manifest(
        namespace: 'cartoes',
        package: 'cartoes',
        screens: [entry(const {})],
      );
      final screen = (manifest.toJson()['screens']! as List).single as Map;
      expect(screen.containsKey('params'), false);
      expect(Manifest.parse(manifest.toJson()).screens.single.params, isEmpty);
    });

    test('merge fica com os params da versão nova', () {
      Manifest of(Map<String, Prop> params) => Manifest(
        namespace: 'cartoes',
        package: 'cartoes',
        screens: [entry(params)],
      );
      final merged = of(const {'id': Prop(PropType.string, required: true)})
          .merge(of(const {}));
      expect(merged.screens.single.params.keys, ['id']);
    });
  });
}
