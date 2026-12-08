import 'package:test/test.dart';
import 'package:trama_core/trama.dart';

import 'support/legacy_catalog.dart';

Map<String, Object?> _json({
  Map<String, Object?> params = const {
    'id': {'type': 'string', 'required': true},
    'page': {'type': 'integer'},
  },
  Map<String, Object?> extra = const {},
}) => {
  'sdui': 1,
  'id': 'cards/invoice',
  'params': params,
  'root': {
    'type': 'text',
    'text': {r'$': r"'${params.id} p${params.page ?? 1}'"},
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
  group('document', () {
    test('reads the declaration with type and required flag', () {
      final doc = TramaDocument.parse(_json());
      expect(doc.params.keys, ['id', 'page']);
      expect(doc.params['id']!.required, true);
      expect(doc.params['id']!.type, PropType.string);
      expect(doc.params['page']!.required, false);
      expect(doc.params['page']!.type, PropType.integer);
    });

    test('accepts oneOf and rejects an unknown type or a stray key', () {
      final doc = TramaDocument.parse(
        _json(
          params: {
            'tab': {
              'type': {
                'oneOf': ['a', 'b'],
              },
            },
          },
        ),
      );
      expect(doc.params['tab']!.type.accepts('a'), true);
      expect(doc.params['tab']!.type.accepts('c'), false);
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
              'x': {'type': 'string', 'bogus': 'a'},
            },
          ),
        ),
        throwsA(
          isA<TramaFormatException>().having(
            (e) => e.path,
            'path',
            'params.x.bogus',
          ),
        ),
      );
    });

    test('"params" is a reserved name in the state', () {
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

  group('session', () {
    test('opens with params and expressions read params.x', () {
      final session = _open({'id': '42', 'page': 3});
      expect(session.read('params.id'), '42');
      expect(session.params, {'id': '42', 'page': 3});
      expect(
        session.resolve(
          session.document.root.props['text']!,
          TramaSession.rootScope,
        ),
        '42 p3',
      );
    });

    test('a missing optional is null; an undeclared one is dropped', () {
      final session = _open({'id': '42', 'extra': true});
      expect(session.read('params.page'), isNull);
      expect(session.params, {'id': '42'});
    });

    test('a missing required one fails with a clear error', () {
      expect(
        () => _open({'page': 1}),
        _argumentError('screen "cards/invoice" requires the parameter "id"'),
      );
    });

    test('a wrong type fails with a clear error', () {
      expect(
        () => _open({'id': '1', 'page': 'two'}),
        _argumentError(
          'parameter "page" of screen "cards/invoice" expects "integer" '
          'and got text',
        ),
      );
    });

    test('params is read-only', () async {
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

    test('a local variable named params hides the root', () {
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

    test('a child opens with its own params', () {
      final parent = _open({'id': '1'});
      final child = parent.child(
        TramaDocument.parse(_json()),
        params: {'id': 'child'},
      );
      expect(child.read('params.id'), 'child');
      expect(
        () => parent.child(TramaDocument.parse(_json())),
        throwsArgumentError,
      );
    });
  });

  group('validation', () {
    final catalog = legacyCatalog;

    List<TramaIssue> validate(Map<String, Object?> json) =>
        tramaValidate(TramaDocument.parse(json), catalog);

    test('a declared params.x passes; an undeclared one is flagged', () {
      expect(validate(_json()), isEmpty);
      final issues = validate(
        _json(
          extra: {
            'root': {
              'type': 'text',
              'text': {r'$': 'params.name'},
            },
          },
        ),
      );
      expect(issues.single.code, 'unknown-param');
      expect(issues.single.path, 'root.text');
      expect(issues.single.message, contains('declared: id, page'));
    });

    test('writing to params or env is flagged', () {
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

    test('a local named params is not checked against the declaration', () {
      final issues = validate(
        _json(
          extra: {
            'actions': {
              'a': {
                'do': 'set',
                'path': 'x',
                'value': {r'$': 'params.anything'},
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

  group('manifest', () {
    ManifestEntry entry(Map<String, Prop> params) => ManifestEntry(
      id: 'cards/invoice',
      source: 'lib/invoice.dart',
      params: params,
      candidates: [
        ManifestCandidate(
          file: 'files/invoice.abc.json',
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

    test('the entry exposes params and round-trips', () {
      final manifest = Manifest(
        namespace: 'cards',
        package: 'cards',
        screens: [entry(TramaDocument.parse(_json()).params)],
      );
      final json = manifest.toJson();
      final screen = (json['screens']! as List).single as Map;
      expect(screen['params'], {
        'id': {'required': true, 'type': 'string'},
        'page': {'type': 'integer'},
      });
      final again = Manifest.parse(json).entry('cards/invoice')!;
      expect(again.params['id']!.required, true);
      expect(again.params['page']!.type, PropType.integer);
    });

    test('without params the key is absent and reading gives empty', () {
      final manifest = Manifest(
        namespace: 'cards',
        package: 'cards',
        screens: [entry(const {})],
      );
      final screen = (manifest.toJson()['screens']! as List).single as Map;
      expect(screen.containsKey('params'), false);
      expect(Manifest.parse(manifest.toJson()).screens.single.params, isEmpty);
    });

    test('merge keeps the params of the newer version', () {
      Manifest of(Map<String, Prop> params) => Manifest(
        namespace: 'cards',
        package: 'cards',
        screens: [entry(params)],
      );
      final merged = of(const {'id': Prop(PropType.string, required: true)})
          .merge(of(const {}));
      expect(merged.screens.single.params.keys, ['id']);
    });
  });
}
