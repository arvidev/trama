import 'dart:convert';

import 'package:test/test.dart';
import 'package:trama/trama.dart';

final _catalog = TramaCatalog.merge([
  basicCatalog,
  TramaCatalog(
    components: const [ComponentSpec('exemplo.cartao', version: 2)],
    actions: const [ActionSpec('app.toast')],
    functions: const [FunctionSpec('app.brl', version: 3)],
  ),
]);

Capabilities _caps({
  List<int> sdui = const [1, 1],
  int expr = 1,
  Map<String, int> components = const {},
  Map<String, int> actions = const {},
  Map<String, int> functions = const {},
  Map<String, int> services = const {},
}) => Capabilities(
  protocol: (min: sdui[0], max: sdui[1]),
  grammar: expr,
  components: components,
  actions: actions,
  functions: functions,
  services: services,
);

Requirements _requires({
  int sdui = 1,
  int expr = 1,
  Map<String, int> components = const {},
}) => Requirements(sdui: sdui, expr: expr, components: components);

ManifestCandidate _candidate(
  String hash, {
  Map<String, int> components = const {'text': 1},
}) => ManifestCandidate(
  file: 'files/home.${hash.substring(0, 4)}.json',
  hash: hash,
  bytes: 100,
  requires: _requires(components: components),
);

Manifest _manifest(Map<String, List<ManifestCandidate>> screens) => Manifest(
  namespace: 'exemplo',
  package: 'example_screens',
  screens: [
    for (final MapEntry(:key, :value) in screens.entries)
      ManifestEntry(
        id: key,
        source: 'lib/screens/${key.split('/').last}.dart',
        candidates: value,
      ),
  ],
);

const _exemplo = '''
{
  "manifest": 1,
  "namespace": "exemplo",
  "package": "example_screens",
  "screens": [
    {
      "id": "exemplo/contador",
      "source": "lib/screens/contador.dart",
      "candidates": [
        {
          "file": "files/contador.3222e5f451b2.json",
          "hash": "3222e5f451b2f62a5ec44ad8ec40392e9658970643e89fffcdf20a579ec8a561",
          "bytes": 2620,
          "requires": {
            "sdui": 1,
            "expr": 1,
            "components": { "box": 1, "button": 1, "column": 1, "row": 1, "text": 1 },
            "actions": {},
            "functions": { "app.brl": 1, "max": 1 }
          }
        }
      ]
    }
  ]
}
''';

void main() {
  group('requirementsOf', () {
    test(
      'lista componentes, ações do host e funções com a versão do catálogo',
      () {
        final document = TramaDocument.parse(<String, Object?>{
          'sdui': 1,
          'state': {'x': 1, 'itens': <Object?>[]},
          'functions': {'dobro': '(v) => max(v, 0) * 2'},
          'actions': {
            'a': [
              {'do': 'set', 'path': 'x', 'value': 1},
              {
                'do': 'if',
                'when': 'x > 0',
                'then': {'do': 'app.toast', 'message': 'oi'},
              },
              {'do': 'run', 'name': 'a'},
              {'do': 'emit', 'name': 'e'},
              {'do': 'app.desconhecida'},
            ],
          },
          'root': {
            'type': 'column',
            'children': [
              {
                'type': 'exemplo.cartao',
                'titulo': {r'$': 'app.brl(dobro(x))'},
              },
              {
                'type': 'grafico',
                'fallback': {
                  'type': 'text',
                  'text': {r'$': 'str(len(itens))'},
                },
              },
              {'type': 'defer', 'source': 'ofertas/destaque'},
            ],
          },
        });
        final requires = requirementsOf(document, _catalog);
        expect(requires.sdui, 1);
        expect(requires.expr, Protocol.grammarVersion);
        expect(requires.components, {
          'column': 1,
          'defer': 1,
          'exemplo.cartao': 2,
          'text': 1,
        });
        expect(requires.actions, {'app.desconhecida': 1, 'app.toast': 1});
        expect(requires.functions, {
          'app.brl': 3,
          'len': 1,
          'max': 1,
          'str': 1,
        });
        expect(requires.components.keys.toList(), [
          'column',
          'defer',
          'exemplo.cartao',
          'text',
        ]);
      },
    );

    test('documento de tarefas', () {
      final document = TramaDocument.parse(<String, Object?>{
        'sdui': 1,
        'state': {'nova': '', 'tarefas': <Object?>[]},
        'actions': {
          'adicionar': {
            'do': 'if',
            'when': 'isNotEmpty(trim(nova))',
            'then': {
              'do': 'set',
              'path': 'tarefas',
              'value': {r'$': 'append(tarefas, trim(nova))'},
            },
            'else': {'do': 'app.toast', 'message': 'Digite um título'},
          },
        },
        'root': {
          'type': 'scroll',
          'children': [
            {
              'type': 'column',
              'children': [
                {
                  'type': 'text',
                  'text': {
                    r'$': 'isEmpty(tarefas) ? "Nada" : str(len(filter(tarefas, t => !t.feita)))',
                  },
                },
                {'type': 'input', 'bind': 'nova'},
              ],
            },
          ],
        },
      });
      expect(requirementsOf(document, _catalog).toJson(), {
        'actions': {'app.toast': 1},
        'components': {'column': 1, 'input': 1, 'scroll': 1, 'text': 1},
        'expr': 1,
        'functions': {
          'append': 1,
          'filter': 1,
          'isEmpty': 1,
          'isNotEmpty': 1,
          'len': 1,
          'str': 1,
          'trim': 1,
        },
        'sdui': 1,
        'services': <String, Object?>{},
      });
    });
  });

  group('Requirements', () {
    final requires = Requirements(
      sdui: 1,
      expr: 1,
      components: {'text': 1, 'exemplo.cartao': 2},
      actions: {'app.toast': 1},
      functions: {'app.brl': 1},
    );

    test('missingFrom vazio quando o app tem tudo', () {
      expect(
        requires.missingFrom(
          _caps(
            sdui: [1, 2],
            expr: 2,
            components: {'text': 1, 'exemplo.cartao': 3, 'box': 1},
            actions: {'app.toast': 1},
            functions: {'app.brl': 1},
          ),
        ),
        isEmpty,
      );
    });

    test('missingFrom aponta o que falta, inclusive por versão', () {
      expect(
        requires.missingFrom(
          _caps(
            sdui: [2, 3],
            expr: 0,
            components: {'text': 1, 'exemplo.cartao': 1},
          ),
        ),
        [
          'sdui 1',
          'expr 1',
          'component exemplo.cartao v2',
          'action app.toast v1',
          'function app.brl v1',
        ],
      );
    });

    test('missingFrom com capabilities vazias aponta tudo', () {
      expect(requires.missingFrom(_caps(sdui: [0, 0], expr: 0)), hasLength(6));
    });

    test('missingFrom confere serviços', () {
      final comServico = Requirements(
        sdui: 1,
        expr: 1,
        services: {'cartoes': 2},
      );
      expect(comServico.missingFrom(_caps()), ['service cartoes v2']);
      expect(comServico.missingFrom(_caps(services: {'cartoes': 1})), [
        'service cartoes v2',
      ]);
      expect(comServico.missingFrom(_caps(services: {'cartoes': 2})), isEmpty);
    });

    test('fromJson sem services vale vazio', () {
      final antigo = Requirements.fromJson({
        'sdui': 1,
        'expr': 1,
        'components': <String, Object?>{},
        'actions': <String, Object?>{},
        'functions': <String, Object?>{},
      });
      expect(antigo.services, isEmpty);
      expect(antigo.toJson()['services'], isEmpty);
    });

    test('toJson e fromJson fazem ida e volta', () {
      final json =
          jsonDecode(jsonEncode(requires.toJson())) as Map<String, Object?>;
      expect(Requirements.fromJson(json).toJson(), requires.toJson());
      expect(json.keys.toList(), [
        'actions',
        'components',
        'expr',
        'functions',
        'sdui',
        'services',
      ]);
      expect((json['components']! as Map).keys.toList(), [
        'exemplo.cartao',
        'text',
      ]);
    });

    group('categoria desconhecida (falha fechada)', () {
      final json = <String, Object?>{
        'actions': <String, Object?>{},
        'components': {'text': 1},
        'expr': 1,
        'functions': <String, Object?>{},
        'sdui': 1,
        'services': <String, Object?>{},
        'templates': {'loja.card': 1},
      };

      test('fromJson guarda a chave em unknown', () {
        final lido = Requirements.fromJson(json);
        expect(lido.unknown, {
          'templates': {'loja.card': 1},
        });
        expect(lido.components, {'text': 1});
      });

      test('missingFrom não abre, mesmo com o app tendo todo o resto', () {
        final lido = Requirements.fromJson(json);
        expect(
          lido.missingFrom(
            _caps(sdui: [1, 9], expr: 9, components: {'text': 9}),
          ),
          ['unknown requirement templates'],
        );
        final semChave = Requirements.fromJson({...json}..remove('templates'));
        expect(semChave.missingFrom(_caps(components: {'text': 1})), isEmpty);
      });

      test('várias chaves desconhecidas aparecem em ordem', () {
        final lido = Requirements.fromJson({
          ...json,
          'zeta': true,
          'alpha': <Object?>[],
        });
        expect(lido.missingFrom(_caps(components: {'text': 1})), [
          'unknown requirement alpha',
          'unknown requirement templates',
          'unknown requirement zeta',
        ]);
      });

      test('toJson devolve a chave como veio, em ordem', () {
        final volta = Requirements.fromJson(json).toJson();
        expect(volta, json);
        expect(volta.keys.toList(), [
          'actions',
          'components',
          'expr',
          'functions',
          'sdui',
          'services',
          'templates',
        ]);
      });

      test('o construtor recusa categoria conhecida em unknown', () {
        expect(
          () => Requirements(sdui: 1, expr: 1, unknown: {'components': {}}),
          throwsArgumentError,
        );
      });

      test('select pula o candidato e abre o anterior', () {
        final entry = ManifestEntry(
          id: 'exemplo/home',
          source: 'lib/screens/home.dart',
          candidates: [
            ManifestCandidate(
              file: 'files/home.novo.json',
              hash: 'b' * 64,
              bytes: 10,
              requires: Requirements.fromJson(json),
            ),
            _candidate('a' * 64),
          ],
        );
        expect(entry.select(_caps(components: {'text': 1}))?.hash, 'a' * 64);
      });

      test('merge mantém a chave desconhecida do manifesto anterior', () {
        final anterior = Manifest.parse(
          jsonEncode(
            _manifest({
              'exemplo/home': [
                ManifestCandidate(
                  file: 'files/home.novo.json',
                  hash: 'b' * 64,
                  bytes: 10,
                  requires: Requirements.fromJson(json),
                ),
              ],
            }).toJson(),
          ),
        );
        final junto = _manifest({
          'exemplo/home': [_candidate('a' * 64)],
        }).merge(anterior);
        final candidatos = junto.entry('exemplo/home')!.candidates;
        expect(candidatos, hasLength(2));
        expect(candidatos.last.requires.unknown, contains('templates'));
        expect(
          (junto.toJson()['screens']! as List).single,
          containsPair(
            'candidates',
            contains(
              containsPair('requires', containsPair('templates', isNotNull)),
            ),
          ),
        );
      });
    });

    test('fromJson inválido é TramaFormatException', () {
      expect(
        () => Requirements.fromJson({'sdui': 1, 'expr': 1}),
        throwsA(
          isA<TramaFormatException>().having(
            (e) => e.path,
            'path',
            'requires.components',
          ),
        ),
      );
      expect(
        () => Requirements.fromJson({
          'sdui': 1,
          'expr': 1,
          'components': {'text': '1'},
          'actions': <String, Object?>{},
          'functions': <String, Object?>{},
        }),
        throwsA(isA<TramaFormatException>()),
      );
    });
  });

  group('Manifest', () {
    test('parse do formato publicado', () {
      final manifest = Manifest.parse(_exemplo);
      expect(manifest.namespace, 'exemplo');
      expect(manifest.package, 'example_screens');
      final entry = manifest.entry('exemplo/contador')!;
      expect(entry.source, 'lib/screens/contador.dart');
      final candidate = entry.candidates.single;
      expect(candidate.file, 'files/contador.3222e5f451b2.json');
      expect(candidate.bytes, 2620);
      expect(candidate.requires.functions, {'app.brl': 1, 'max': 1});
      expect(manifest.entry('exemplo/nada'), isNull);
    });

    test('toJson faz ida e volta com parse', () {
      final manifest = Manifest.parse(_exemplo);
      final again = Manifest.parse(jsonEncode(manifest.toJson()));
      expect(again.toJson(), manifest.toJson());
      expect(
        Manifest.parse(jsonDecode(_exemplo) as Object).toJson(),
        manifest.toJson(),
      );
    });

    test('telas ordenadas por id', () {
      final manifest = _manifest({
        'exemplo/tarefas': [_candidate('bbbb')],
        'exemplo/contador': [_candidate('aaaa')],
      });
      expect(manifest.screens.map((s) => s.id), [
        'exemplo/contador',
        'exemplo/tarefas',
      ]);
    });

    test('tela de outro namespace ou repetida é erro', () {
      expect(
        () => _manifest({
          'ofertas/destaque': [_candidate('aaaa')],
        }),
        throwsArgumentError,
      );
      expect(
        () => Manifest(
          namespace: 'exemplo',
          package: 'p',
          screens: [
            for (var i = 0; i < 2; i++)
              ManifestEntry(
                id: 'exemplo/home',
                source: 'lib/screens/home.dart',
                candidates: [_candidate('aaaa')],
              ),
          ],
        ),
        throwsArgumentError,
      );
    });

    test('parse inválido', () {
      final json = jsonDecode(_exemplo) as Map<String, Object?>;
      expect(
        () => Manifest.parse({...json, 'manifest': 2}),
        throwsA(
          isA<TramaFormatException>().having(
            (e) => e.kind,
            'kind',
            ErrorKind.version,
          ),
        ),
      );
      expect(
        () => Manifest.parse({...json, 'namespace': 'ofertas'}),
        throwsA(isA<TramaFormatException>()),
      );
      expect(() => Manifest.parse('{'), throwsA(isA<TramaFormatException>()));
      expect(
        () => Manifest.parse({
          ...json,
          'screens': [
            {
              'id': 'exemplo/x',
              'source': 'lib/screens/x.dart',
              'candidates': <Object?>[],
            },
          ],
        }),
        throwsA(
          isA<TramaFormatException>().having(
            (e) => e.path,
            'path',
            'screens[0].candidates',
          ),
        ),
      );
    });

    test('namespaceOf', () {
      expect(Manifest.namespaceOf('exemplo/home'), 'exemplo');
      expect(Manifest.namespaceOf('exemplo/cartoes/fatura'), 'exemplo');
      expect(Manifest.namespaceOf('ofertas/destaque-1'), 'ofertas');
      for (final id in [
        'home',
        'Exemplo/home',
        'exemplo/',
        '/home',
        'exemplo//x',
      ]) {
        expect(() => Manifest.namespaceOf(id), throwsArgumentError, reason: id);
      }
    });
  });

  group('merge', () {
    test('candidato novo primeiro e os antigos com assinatura nova depois', () {
      final previous = _manifest({
        'exemplo/home': [
          _candidate('b000', components: {'text': 2}),
          _candidate('a000', components: {'text': 1}),
        ],
      });
      final current = _manifest({
        'exemplo/home': [
          _candidate('c000', components: {'text': 3}),
        ],
      });
      final merged = current.merge(previous);
      expect(merged.entry('exemplo/home')!.candidates.map((c) => c.hash), [
        'c000',
        'b000',
        'a000',
      ]);
    });

    test('keep limita o número de candidatos', () {
      final previous = _manifest({
        'exemplo/home': [
          for (var v = 4; v >= 1; v--)
            _candidate('${v}000', components: {'text': v}),
        ],
      });
      final current = _manifest({
        'exemplo/home': [
          _candidate('9000', components: {'text': 9}),
        ],
      });
      expect(
        current
            .merge(previous, keep: 3)
            .entry('exemplo/home')!
            .candidates
            .map((c) => c.hash),
        ['9000', '4000', '3000'],
      );
      expect(
        current.merge(previous, keep: 1).entry('exemplo/home')!.candidates,
        hasLength(1),
      );
      expect(
        current.merge(previous).entry('exemplo/home')!.candidates,
        hasLength(5),
      );
      expect(() => current.merge(previous, keep: 0), throwsRangeError);
    });

    test('keepFor guarda o mais novo e o de cada versão, sem keep', () {
      final previous = _manifest({
        'exemplo/home': [
          for (var v = 4; v >= 1; v--)
            _candidate('${v}000', components: {'text': v}),
        ],
      });
      final current = _manifest({
        'exemplo/home': [
          _candidate('9000', components: {'text': 9}),
        ],
      });
      List<String> hashes(List<Capabilities> apps) => [
        for (final candidate
            in current
                .merge(previous, keep: 1, keepFor: apps)
                .entry('exemplo/home')!
                .candidates)
          candidate.hash,
      ];
      expect(
        hashes([
          _caps(components: {'text': 3}),
          _caps(components: {'text': 1}),
        ]),
        ['9000', '3000', '1000'],
      );
      expect(
        hashes([
          _caps(components: {'text': 9}),
        ]),
        ['9000'],
      );
      // A version that opens nothing keeps nothing for itself.
      expect(hashes([_caps()]), ['9000']);
    });

    test('candidato antigo com o mesmo hash e outro requires fica', () {
      final previous = _manifest({
        'exemplo/home': [
          _candidate('aaaa', components: {'text': 2}),
          _candidate('bbbb', components: {'text': 1}),
        ],
      });
      final current = _manifest({
        'exemplo/home': [
          _candidate('aaaa', components: {'text': 3}),
        ],
      });
      final candidates = current
          .merge(previous)
          .entry('exemplo/home')!
          .candidates;
      expect(candidates.map((c) => c.hash), ['aaaa', 'aaaa', 'bbbb']);
      expect(
        [for (final c in candidates) c.requires.components['text']],
        [3, 2, 1],
      );
    });

    test('candidato antigo idêntico ao novo é descartado', () {
      final previous = _manifest({
        'exemplo/home': [
          _candidate('aaaa', components: {'text': 1}),
        ],
      });
      final current = _manifest({
        'exemplo/home': [
          _candidate('aaaa', components: {'text': 1}),
        ],
      });
      expect(
        current.merge(previous).entry('exemplo/home')!.candidates,
        hasLength(1),
      );
    });

    test('versão do spec sobe sem mudar a tela: keepFor guarda o antigo', () {
      // The same file, now asking for shop.card v2 because the spec of
      // the component went up; the app that opened it before has v1.
      final previous = _manifest({
        'exemplo/home': [
          _candidate('aaaa', components: {'shop.card': 1}),
        ],
      });
      final current = _manifest({
        'exemplo/home': [
          _candidate('aaaa', components: {'shop.card': 2}),
        ],
      });
      final old = _caps(components: {'shop.card': 1});
      final merged = current.merge(
        previous,
        keepFor: [
          old,
          _caps(components: {'shop.card': 2}),
        ],
      );
      final entry = merged.entry('exemplo/home')!;
      expect(entry.candidates, hasLength(2));
      expect(entry.select(old)!.requires.components, {'shop.card': 1});
      expect(entry.select(old)!.file, entry.candidates.first.file);
    });

    test('assinatura de requires repetida é descartada', () {
      final previous = _manifest({
        'exemplo/home': [
          _candidate('bbbb', components: {'text': 1}),
          _candidate('cccc', components: {'text': 2}),
          _candidate('dddd', components: {'text': 2}),
        ],
      });
      final current = _manifest({
        'exemplo/home': [
          _candidate('aaaa', components: {'text': 1}),
        ],
      });
      expect(
        current
            .merge(previous)
            .entry('exemplo/home')!
            .candidates
            .map((c) => c.hash),
        ['aaaa', 'cccc'],
      );
    });

    test('telas que saíram do pacote saem do manifesto; novas entram', () {
      final previous = _manifest({
        'exemplo/antiga': [_candidate('aaaa')],
        'exemplo/home': [
          _candidate('bbbb', components: {'box': 1}),
        ],
      });
      final current = _manifest({
        'exemplo/home': [_candidate('cccc')],
        'exemplo/nova': [_candidate('dddd')],
      });
      final merged = current.merge(previous);
      expect(merged.screens.map((s) => s.id), ['exemplo/home', 'exemplo/nova']);
      expect(merged.entry('exemplo/home')!.candidates, hasLength(2));
      expect(merged.entry('exemplo/nova')!.candidates, hasLength(1));
      expect(merged.package, 'example_screens');
    });

    test('namespace diferente é erro', () {
      final ofertas = Manifest(
        namespace: 'ofertas',
        package: 'p',
        screens: const [],
      );
      expect(() => _manifest({}).merge(ofertas), throwsArgumentError);
    });
  });

  group('select', () {
    final entry = ManifestEntry(
      id: 'exemplo/home',
      source: 'lib/screens/home.dart',
      candidates: [
        _candidate('cccc', components: {'text': 1, 'exemplo.cartao': 3}),
        _candidate('bbbb', components: {'text': 1, 'exemplo.cartao': 2}),
        _candidate('aaaa', components: {'text': 1, 'exemplo.cartao': 1}),
      ],
    );

    test('app novo escolhe o candidato mais novo', () {
      expect(
        entry.select(_caps(components: {'text': 1, 'exemplo.cartao': 3}))!.hash,
        'cccc',
      );
    });

    test('app antigo escolhe o candidato mais velho compatível', () {
      expect(
        entry.select(_caps(components: {'text': 1, 'exemplo.cartao': 1}))!.hash,
        'aaaa',
      );
      expect(
        entry.select(_caps(components: {'text': 1, 'exemplo.cartao': 2}))!.hash,
        'bbbb',
      );
    });

    test('Manifest.select deixa só o candidato de cada app', () {
      final manifest = _manifest({'exemplo/home': entry.candidates});
      expect(
        manifest
            .select(_caps(components: {'text': 1, 'exemplo.cartao': 2}))
            .entry('exemplo/home')!
            .candidates
            .map((c) => c.hash),
        ['bbbb'],
      );
      expect(
        manifest
            .select(_caps(components: {'text': 1}))
            .entry('exemplo/home')!
            .candidates
            .map((c) => c.hash),
        ['cccc'],
      );
    });

    test('nenhum compatível devolve null', () {
      expect(entry.select(_caps(components: {'text': 1})), isNull);
      expect(
        entry.select(
          _caps(sdui: [2, 2], components: {'text': 1, 'exemplo.cartao': 3}),
        ),
        isNull,
      );
    });
  });

  group('Capabilities', () {
    test('of reflete as versões do catálogo e o protocolo do SDK', () {
      final caps = Capabilities.of(
        TramaCatalog.merge([
          _catalog,
          TramaCatalog(services: const [ServiceSpec('cartoes', version: 2)]),
        ]),
      );
      expect(caps.protocol, (
        min: Protocol.minVersion,
        max: Protocol.maxVersion,
      ));
      expect(caps.grammar, Protocol.grammarVersion);
      expect(caps.components['exemplo.cartao'], 2);
      expect(caps.components['text'], 1);
      expect(caps.actions, {
        'app.toast': 1,
        'fetch': 1,
        for (final spec in SdkActionSpecs.navigation) spec.name: 1,
        for (final spec in SdkActionSpecs.feeds) spec.name: 1,
        for (final spec in materialActionSpecs) spec.name: 1,
      });
      expect(caps.functions['app.brl'], 3);
      expect(caps.services, {'cartoes': 2});
    });

    test('toJson e fromJson fazem ida e volta, com chaves ordenadas', () {
      final caps = _caps(
        sdui: [1, 2],
        components: {'z.b': 1, 'a.b': 2},
        services: {'cartoes': 1},
      );
      final json =
          jsonDecode(jsonEncode(caps.toJson())) as Map<String, Object?>;
      expect(json, {
        'actions': <String, Object?>{},
        'components': {'a.b': 2, 'z.b': 1},
        'expr': 1,
        'functions': <String, Object?>{},
        'sdui': [1, 2],
        'services': {'cartoes': 1},
      });
      expect(Capabilities.fromJson(json).toJson(), caps.toJson());
      expect((json['components']! as Map).keys.toList(), ['a.b', 'z.b']);
    });

    test('fromJson aceita sdui como inteiro e mapas ausentes', () {
      final caps = Capabilities.fromJson({'sdui': 1, 'expr': 1});
      expect(caps.protocol, (min: 1, max: 1));
      expect(caps.components, isEmpty);
      expect(caps.services, isEmpty);
    });

    test('fromJson inválido é TramaFormatException com o caminho', () {
      Matcher at(String path) => throwsA(
        isA<TramaFormatException>().having((e) => e.path, 'path', path),
      );
      expect(() => Capabilities.fromJson({'expr': 1}), at('sdui'));
      expect(() => Capabilities.fromJson({'sdui': 1}), at('expr'));
      expect(
        () => Capabilities.fromJson({
          'sdui': 1,
          'expr': 1,
          'services': {'cartoes': '2'},
        }),
        at('services.cartoes'),
      );
    });
  });
}
