import 'dart:convert';

import 'package:test/test.dart';
import 'package:trama/trama.dart';

final _catalog = TramaCatalog.merge([
  basicCatalog,
  TramaCatalog(
    components: const [ComponentSpec('example.card', version: 2)],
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
  namespace: 'example',
  package: 'example_screens',
  screens: [
    for (final MapEntry(:key, :value) in screens.entries)
      ManifestEntry(
        id: key,
        source: 'lib/${key.split('/').last}.dart',
        candidates: value,
      ),
  ],
);

const _example = '''
{
  "manifest": 1,
  "namespace": "example",
  "package": "example_screens",
  "screens": [
    {
      "id": "example/counter",
      "source": "lib/counter.dart",
      "candidates": [
        {
          "file": "files/counter.3222e5f451b2.json",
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
      'lists components, host actions and functions with the catalog version',
      () {
        final document = TramaDocument.parse(<String, Object?>{
          'sdui': 1,
          'state': {'x': 1, 'items': <Object?>[]},
          'functions': {'double': '(v) => max(v, 0) * 2'},
          'actions': {
            'a': [
              {'do': 'set', 'path': 'x', 'value': 1},
              {
                'do': 'if',
                'when': 'x > 0',
                'then': {'do': 'app.toast', 'message': 'hi'},
              },
              {'do': 'run', 'name': 'a'},
              {'do': 'emit', 'name': 'e'},
              {'do': 'app.unknown'},
            ],
          },
          'root': {
            'type': 'column',
            'children': [
              {
                'type': 'example.card',
                'title': {r'$': 'app.brl(double(x))'},
              },
              {
                'type': 'chart',
                'fallback': {
                  'type': 'text',
                  'text': {r'$': 'str(len(items))'},
                },
              },
              {'type': 'defer', 'source': 'offers/featured'},
            ],
          },
        });
        final requires = requirementsOf(document, _catalog);
        expect(requires.sdui, 1);
        expect(requires.expr, Protocol.grammarVersion);
        expect(requires.components, {
          'column': 1,
          'defer': 1,
          'example.card': 2,
          'text': 1,
        });
        expect(requires.actions, {'app.unknown': 1, 'app.toast': 1});
        expect(requires.functions, {
          'app.brl': 3,
          'len': 1,
          'max': 1,
          'str': 1,
        });
        expect(requires.components.keys.toList(), [
          'column',
          'defer',
          'example.card',
          'text',
        ]);
      },
    );

    test('a task document', () {
      final document = TramaDocument.parse(<String, Object?>{
        'sdui': 1,
        'state': {'draft': '', 'tasks': <Object?>[]},
        'actions': {
          'addTask': {
            'do': 'if',
            'when': 'isNotEmpty(trim(draft))',
            'then': {
              'do': 'set',
              'path': 'tasks',
              'value': {r'$': 'append(tasks, trim(draft))'},
            },
            'else': {'do': 'app.toast', 'message': 'Enter a title'},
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
                    r'$': 'isEmpty(tasks) ? "Nothing" : str(len(filter(tasks, t => !t.done)))',
                  },
                },
                {'type': 'input', 'bind': 'draft'},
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
      components: {'text': 1, 'example.card': 2},
      actions: {'app.toast': 1},
      functions: {'app.brl': 1},
    );

    test('missingFrom is empty when the app has everything', () {
      expect(
        requires.missingFrom(
          _caps(
            sdui: [1, 2],
            expr: 2,
            components: {'text': 1, 'example.card': 3, 'box': 1},
            actions: {'app.toast': 1},
            functions: {'app.brl': 1},
          ),
        ),
        isEmpty,
      );
    });

    test('missingFrom reports what is missing, including by version', () {
      expect(
        requires.missingFrom(
          _caps(
            sdui: [2, 3],
            expr: 0,
            components: {'text': 1, 'example.card': 1},
          ),
        ),
        [
          'sdui 1',
          'expr 1',
          'component example.card v2',
          'action app.toast v1',
          'function app.brl v1',
        ],
      );
    });

    test('missingFrom with empty capabilities reports everything', () {
      expect(requires.missingFrom(_caps(sdui: [0, 0], expr: 0)), hasLength(6));
    });

    test('missingFrom checks services', () {
      final withService = Requirements(
        sdui: 1,
        expr: 1,
        services: {'cards': 2},
      );
      expect(withService.missingFrom(_caps()), ['service cards v2']);
      expect(withService.missingFrom(_caps(services: {'cards': 1})), [
        'service cards v2',
      ]);
      expect(withService.missingFrom(_caps(services: {'cards': 2})), isEmpty);
    });

    test('fromJson without services is empty', () {
      final old = Requirements.fromJson({
        'sdui': 1,
        'expr': 1,
        'components': <String, Object?>{},
        'actions': <String, Object?>{},
        'functions': <String, Object?>{},
      });
      expect(old.services, isEmpty);
      expect(old.toJson()['services'], isEmpty);
    });

    test('toJson and fromJson round trip', () {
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
        'example.card',
        'text',
      ]);
    });

    group('unknown category (fails closed)', () {
      final json = <String, Object?>{
        'actions': <String, Object?>{},
        'components': {'text': 1},
        'expr': 1,
        'functions': <String, Object?>{},
        'sdui': 1,
        'services': <String, Object?>{},
        'templates': {'shop.card': 1},
      };

      test('fromJson keeps the key in unknown', () {
        final lido = Requirements.fromJson(json);
        expect(lido.unknown, {
          'templates': {'shop.card': 1},
        });
        expect(lido.components, {'text': 1});
      });

      test(
        'missingFrom does not open, even with the app having everything else',
        () {
          final lido = Requirements.fromJson(json);
          expect(
            lido.missingFrom(
              _caps(sdui: [1, 9], expr: 9, components: {'text': 9}),
            ),
            ['unknown requirement templates'],
          );
          final withoutKey = Requirements.fromJson(
            {...json}..remove('templates'),
          );
          expect(
            withoutKey.missingFrom(_caps(components: {'text': 1})),
            isEmpty,
          );
        },
      );

      test('several unknown keys appear in order', () {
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

      test('toJson returns the key as it came, in order', () {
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

      test('the constructor rejects a known category in unknown', () {
        expect(
          () => Requirements(sdui: 1, expr: 1, unknown: {'components': {}}),
          throwsArgumentError,
        );
      });

      test('select skips the candidate and opens the previous one', () {
        final entry = ManifestEntry(
          id: 'example/home',
          source: 'lib/home.dart',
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

      test('merge keeps the unknown key of the previous manifest', () {
        final anterior = Manifest.parse(
          jsonEncode(
            _manifest({
              'example/home': [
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
        final together = _manifest({
          'example/home': [_candidate('a' * 64)],
        }).merge(anterior);
        final candidates = together.entry('example/home')!.candidates;
        expect(candidates, hasLength(2));
        expect(candidates.last.requires.unknown, contains('templates'));
        expect(
          (together.toJson()['screens']! as List).single,
          containsPair(
            'candidates',
            contains(
              containsPair('requires', containsPair('templates', isNotNull)),
            ),
          ),
        );
      });
    });

    test('invalid fromJson is a TramaFormatException', () {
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
    test('parse of the published format', () {
      final manifest = Manifest.parse(_example);
      expect(manifest.namespace, 'example');
      expect(manifest.package, 'example_screens');
      final entry = manifest.entry('example/counter')!;
      expect(entry.source, 'lib/counter.dart');
      final candidate = entry.candidates.single;
      expect(candidate.file, 'files/counter.3222e5f451b2.json');
      expect(candidate.bytes, 2620);
      expect(candidate.requires.functions, {'app.brl': 1, 'max': 1});
      expect(manifest.entry('example/nothing'), isNull);
    });

    test('toJson round trips with parse', () {
      final manifest = Manifest.parse(_example);
      final again = Manifest.parse(jsonEncode(manifest.toJson()));
      expect(again.toJson(), manifest.toJson());
      expect(
        Manifest.parse(jsonDecode(_example) as Object).toJson(),
        manifest.toJson(),
      );
    });

    test('screens sorted by id', () {
      final manifest = _manifest({
        'example/tasks': [_candidate('bbbb')],
        'example/counter': [_candidate('aaaa')],
      });
      expect(manifest.screens.map((s) => s.id), [
        'example/counter',
        'example/tasks',
      ]);
    });

    test('a screen of another namespace, or a repeated one, is an error', () {
      expect(
        () => _manifest({
          'offers/featured': [_candidate('aaaa')],
        }),
        throwsArgumentError,
      );
      expect(
        () => Manifest(
          namespace: 'example',
          package: 'p',
          screens: [
            for (var i = 0; i < 2; i++)
              ManifestEntry(
                id: 'example/home',
                source: 'lib/home.dart',
                candidates: [_candidate('aaaa')],
              ),
          ],
        ),
        throwsArgumentError,
      );
    });

    test('invalid parse', () {
      final json = jsonDecode(_example) as Map<String, Object?>;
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
        () => Manifest.parse({...json, 'namespace': 'offers'}),
        throwsA(isA<TramaFormatException>()),
      );
      expect(() => Manifest.parse('{'), throwsA(isA<TramaFormatException>()));
      expect(
        () => Manifest.parse({
          ...json,
          'screens': [
            {
              'id': 'example/x',
              'source': 'lib/x.dart',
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
      expect(Manifest.namespaceOf('example/home'), 'example');
      expect(Manifest.namespaceOf('example/cards/invoice'), 'example');
      expect(Manifest.namespaceOf('offers/featured-1'), 'offers');
      for (final id in [
        'home',
        'Example/home',
        'example/',
        '/home',
        'example//x',
      ]) {
        expect(() => Manifest.namespaceOf(id), throwsArgumentError, reason: id);
      }
    });
  });

  group('merge', () {
    test(
      'the new candidate first and the old ones with a new signature after',
      () {
        final previous = _manifest({
          'example/home': [
            _candidate('b000', components: {'text': 2}),
            _candidate('a000', components: {'text': 1}),
          ],
        });
        final current = _manifest({
          'example/home': [
            _candidate('c000', components: {'text': 3}),
          ],
        });
        final merged = current.merge(previous);
        expect(merged.entry('example/home')!.candidates.map((c) => c.hash), [
          'c000',
          'b000',
          'a000',
        ]);
      },
    );

    test('keep limits the number of candidates', () {
      final previous = _manifest({
        'example/home': [
          for (var v = 4; v >= 1; v--)
            _candidate('${v}000', components: {'text': v}),
        ],
      });
      final current = _manifest({
        'example/home': [
          _candidate('9000', components: {'text': 9}),
        ],
      });
      expect(
        current
            .merge(previous, keep: 3)
            .entry('example/home')!
            .candidates
            .map((c) => c.hash),
        ['9000', '4000', '3000'],
      );
      expect(
        current.merge(previous, keep: 1).entry('example/home')!.candidates,
        hasLength(1),
      );
      expect(
        current.merge(previous).entry('example/home')!.candidates,
        hasLength(5),
      );
      expect(() => current.merge(previous, keep: 0), throwsRangeError);
    });

    test('keepFor keeps the newest and one for each version, without keep', () {
      final previous = _manifest({
        'example/home': [
          for (var v = 4; v >= 1; v--)
            _candidate('${v}000', components: {'text': v}),
        ],
      });
      final current = _manifest({
        'example/home': [
          _candidate('9000', components: {'text': 9}),
        ],
      });
      List<String> hashes(List<Capabilities> apps) => [
        for (final candidate
            in current
                .merge(previous, keep: 1, keepFor: apps)
                .entry('example/home')!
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

    test('an old candidate with the same hash and other requires stays', () {
      final previous = _manifest({
        'example/home': [
          _candidate('aaaa', components: {'text': 2}),
          _candidate('bbbb', components: {'text': 1}),
        ],
      });
      final current = _manifest({
        'example/home': [
          _candidate('aaaa', components: {'text': 3}),
        ],
      });
      final candidates = current
          .merge(previous)
          .entry('example/home')!
          .candidates;
      expect(candidates.map((c) => c.hash), ['aaaa', 'aaaa', 'bbbb']);
      expect(
        [for (final c in candidates) c.requires.components['text']],
        [3, 2, 1],
      );
    });

    test('an old candidate identical to the new one is discarded', () {
      final previous = _manifest({
        'example/home': [
          _candidate('aaaa', components: {'text': 1}),
        ],
      });
      final current = _manifest({
        'example/home': [
          _candidate('aaaa', components: {'text': 1}),
        ],
      });
      expect(
        current.merge(previous).entry('example/home')!.candidates,
        hasLength(1),
      );
    });

    test('the spec version goes up without the screen changing: keepFor keeps the old one', () {
      // The same file, now asking for shop.card v2 because the spec of
      // the component went up; the app that opened it before has v1.
      final previous = _manifest({
        'example/home': [
          _candidate('aaaa', components: {'shop.card': 1}),
        ],
      });
      final current = _manifest({
        'example/home': [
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
      final entry = merged.entry('example/home')!;
      expect(entry.candidates, hasLength(2));
      expect(entry.select(old)!.requires.components, {'shop.card': 1});
      expect(entry.select(old)!.file, entry.candidates.first.file);
    });

    test('a repeated requires signature is discarded', () {
      final previous = _manifest({
        'example/home': [
          _candidate('bbbb', components: {'text': 1}),
          _candidate('cccc', components: {'text': 2}),
          _candidate('dddd', components: {'text': 2}),
        ],
      });
      final current = _manifest({
        'example/home': [
          _candidate('aaaa', components: {'text': 1}),
        ],
      });
      expect(
        current
            .merge(previous)
            .entry('example/home')!
            .candidates
            .map((c) => c.hash),
        ['aaaa', 'cccc'],
      );
    });

    test(
      'screens that left the package leave the manifest; new ones enter',
      () {
        final previous = _manifest({
          'example/old': [_candidate('aaaa')],
          'example/home': [
            _candidate('bbbb', components: {'box': 1}),
          ],
        });
        final current = _manifest({
          'example/home': [_candidate('cccc')],
          'example/new': [_candidate('dddd')],
        });
        final merged = current.merge(previous);
        expect(merged.screens.map((s) => s.id), [
          'example/home',
          'example/new',
        ]);
        expect(merged.entry('example/home')!.candidates, hasLength(2));
        expect(merged.entry('example/new')!.candidates, hasLength(1));
        expect(merged.package, 'example_screens');
      },
    );

    test('a different namespace is an error', () {
      final offers = Manifest(
        namespace: 'offers',
        package: 'p',
        screens: const [],
      );
      expect(() => _manifest({}).merge(offers), throwsArgumentError);
    });
  });

  group('select', () {
    final entry = ManifestEntry(
      id: 'example/home',
      source: 'lib/home.dart',
      candidates: [
        _candidate('cccc', components: {'text': 1, 'example.card': 3}),
        _candidate('bbbb', components: {'text': 1, 'example.card': 2}),
        _candidate('aaaa', components: {'text': 1, 'example.card': 1}),
      ],
    );

    test('a new app chooses the newest candidate', () {
      expect(
        entry.select(_caps(components: {'text': 1, 'example.card': 3}))!.hash,
        'cccc',
      );
    });

    test('an old app chooses the oldest compatible candidate', () {
      expect(
        entry.select(_caps(components: {'text': 1, 'example.card': 1}))!.hash,
        'aaaa',
      );
      expect(
        entry.select(_caps(components: {'text': 1, 'example.card': 2}))!.hash,
        'bbbb',
      );
    });

    test('Manifest.select leaves only the candidate of each app', () {
      final manifest = _manifest({'example/home': entry.candidates});
      expect(
        manifest
            .select(_caps(components: {'text': 1, 'example.card': 2}))
            .entry('example/home')!
            .candidates
            .map((c) => c.hash),
        ['bbbb'],
      );
      expect(
        manifest
            .select(_caps(components: {'text': 1}))
            .entry('example/home')!
            .candidates
            .map((c) => c.hash),
        ['cccc'],
      );
    });

    test('none compatible returns null', () {
      expect(entry.select(_caps(components: {'text': 1})), isNull);
      expect(
        entry.select(
          _caps(sdui: [2, 2], components: {'text': 1, 'example.card': 3}),
        ),
        isNull,
      );
    });
  });

  group('Capabilities', () {
    test('of reflects the catalog versions and the SDK protocol', () {
      final caps = Capabilities.of(
        TramaCatalog.merge([
          _catalog,
          TramaCatalog(services: const [ServiceSpec('cards', version: 2)]),
        ]),
      );
      expect(caps.protocol, (
        min: Protocol.minVersion,
        max: Protocol.maxVersion,
      ));
      expect(caps.grammar, Protocol.grammarVersion);
      expect(caps.components['example.card'], 2);
      expect(caps.components['text'], 1);
      expect(caps.actions, {
        'app.toast': 1,
        'fetch': 1,
        for (final spec in SdkActionSpecs.navigation) spec.name: 1,
        for (final spec in SdkActionSpecs.feeds) spec.name: 1,
        for (final spec in materialActionSpecs) spec.name: 1,
      });
      expect(caps.functions['app.brl'], 3);
      expect(caps.services, {'cards': 2});
    });

    test('toJson and fromJson round trip, with sorted keys', () {
      final caps = _caps(
        sdui: [1, 2],
        components: {'z.b': 1, 'a.b': 2},
        services: {'cards': 1},
      );
      final json =
          jsonDecode(jsonEncode(caps.toJson())) as Map<String, Object?>;
      expect(json, {
        'actions': <String, Object?>{},
        'components': {'a.b': 2, 'z.b': 1},
        'expr': 1,
        'functions': <String, Object?>{},
        'sdui': [1, 2],
        'services': {'cards': 1},
      });
      expect(Capabilities.fromJson(json).toJson(), caps.toJson());
      expect((json['components']! as Map).keys.toList(), ['a.b', 'z.b']);
    });

    test('fromJson accepts sdui as an integer and absent maps', () {
      final caps = Capabilities.fromJson({'sdui': 1, 'expr': 1});
      expect(caps.protocol, (min: 1, max: 1));
      expect(caps.components, isEmpty);
      expect(caps.services, isEmpty);
    });

    test('invalid fromJson is a TramaFormatException with the path', () {
      Matcher at(String path) => throwsA(
        isA<TramaFormatException>().having((e) => e.path, 'path', path),
      );
      expect(() => Capabilities.fromJson({'expr': 1}), at('sdui'));
      expect(() => Capabilities.fromJson({'sdui': 1}), at('expr'));
      expect(
        () => Capabilities.fromJson({
          'sdui': 1,
          'expr': 1,
          'services': {'cards': '2'},
        }),
        at('services.cards'),
      );
    });
  });
}
