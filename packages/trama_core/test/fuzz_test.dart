import 'dart:math';

import 'package:test/test.dart';
import 'package:trama_core/trama.dart';

void main() {
  group('fuzzing & adversarial inputs', () {
    test('TramaExpr.parse never throws unhandled errors on random inputs', () {
      final rng = Random(20261129);
      const tokens = [
        'a',
        'b',
        '0',
        '9999999999999999999999999999',
        'true',
        'null',
        '(',
        ')',
        '[',
        ']',
        '{',
        '}',
        '+',
        '-',
        '*',
        '/',
        '%',
        '??',
        '?.',
        '.',
        ',',
        ':',
        '?',
        '=>',
        '!',
        '==',
        '!=',
        '&&',
        '||',
        "'",
        '"',
        r'${',
        r'\n',
        ' ',
        '\u{1F600}',
      ];

      for (var i = 0; i < 1000; i++) {
        final len = rng.nextInt(32);
        final source = [
          for (var j = 0; j < len; j++) tokens[rng.nextInt(tokens.length)],
        ].join();
        try {
          TramaExpr.parse(source);
        } on ExpressionException {
          // Expected for invalid expressions.
        }
      }

      // Deep nesting must fail gracefully with ExpressionException, never stack overflow.
      final deepParens = '${'(' * 200}1${')' * 200}';
      expect(
        () => TramaExpr.parse(deepParens),
        throwsA(isA<ExpressionException>()),
      );
      final deepInterp = "${r"'${" * 300}1${r"}'" * 300}";
      expect(
        () => TramaExpr.parse(deepInterp),
        throwsA(isA<ExpressionException>()),
      );
    });

    test(
      'TramaDocument.parse never throws unhandled errors on random JSON',
      () {
        final rng = Random(20261130);

        Object? randomJson(int depth) {
          if (depth >= 4) return rng.nextInt(10);
          return switch (rng.nextInt(7)) {
            0 => null,
            1 => rng.nextBool(),
            2 => rng.nextInt(1000) - 500,
            3 => 's${rng.nextInt(50)}',
            4 => [
              for (var i = 0; i < rng.nextInt(4); i++) randomJson(depth + 1),
            ],
            5 => {
              for (final key in [
                'sdui',
                'id',
                'type',
                'use',
                'root',
                'state',
                'params',
                'on',
                'children',
                r'$',
              ])
                if (rng.nextBool()) key: randomJson(depth + 1),
            },
            _ => {r'$': 'a + ${rng.nextInt(10)}'},
          };
        }

        for (var i = 0; i < 500; i++) {
          final payload = randomJson(0);
          if (payload == null) continue;
          try {
            TramaDocument.parse(payload);
          } on TramaFormatException {
            // Expected for malformed documents.
          }
        }

        // Deep nesting beyond Protocol.maxDocumentDepth must throw TramaFormatException.
        Map<String, Object?> node = {'type': 'text', 'text': 'leaf'};
        for (var i = 0; i < Protocol.maxDocumentDepth + 10; i++) {
          node = {
            'type': 'box',
            'children': [node],
          };
        }
        expect(
          () => TramaDocument.parse({'sdui': 1, 'root': node}),
          throwsA(isA<TramaFormatException>()),
        );
      },
    );

    test(
      'Manifest.parse rejects malformed manifests with TramaFormatException',
      () {
        final rng = Random(20261201);
        final samples = <Object>[
          '',
          '{not json',
          '[]',
          '{}',
          {'manifest': 999},
          {'manifest': 1, 'namespace': '../evil', 'screens': <Object?>[]},
          {'manifest': 1, 'namespace': 'ok', 'screens': 'bad'},
          {
            'manifest': 1,
            'namespace': 'ok',
            'screens': [
              {'id': 'bad', 'candidates': <Object?>[]},
            ],
          },
        ];
        for (var i = 0; i < 100; i++) {
          samples.add({
            'manifest': rng.nextInt(3),
            'namespace': rng.nextBool() ? 'ns' : 123,
            'screens': rng.nextBool() ? <Object?>[] : null,
          });
        }
        for (final sample in samples) {
          try {
            Manifest.parse(sample);
          } on TramaFormatException {
            // Expected.
          }
        }
      },
    );

    test('SdkActionSpecs.fetchPathProblem blocks path traversal variants', () {
      const dangerous = [
        '',
        'orders/1',
        '/../secret',
        '/orders/../../secret',
        '/orders/%2e%2e/secret',
        '/orders/%2E%2E/secret',
        '/orders/%2e/secret',
        r'/orders\..\secret',
        '/orders?admin=true',
        '/orders#frag',
        'https://evil.example.com/pwn',
        '//evil.example.com/pwn',
      ];
      for (final path in dangerous) {
        expect(
          SdkActionSpecs.fetchPathProblem(path),
          isNotNull,
          reason: 'expected "$path" to be rejected',
        );
      }

      const safe = [
        '/',
        '/orders',
        '/orders/123',
        '/v1/users/ada_lovelace/profile',
      ];
      for (final path in safe) {
        expect(
          SdkActionSpecs.fetchPathProblem(path),
          isNull,
          reason: 'expected "$path" to be accepted',
        );
      }
    });

    test('evaluation budget stops expensive expressions cleanly', () {
      final registry = TramaRegistry<void>()
        ..use(coreFunctions)
        ..evaluationLimits(const EvaluationLimits(maxSteps: 100));
      final snapshot = registry.freeze();

      final errors = <TramaError>[];
      final document = TramaDocument.parse({
        'sdui': 1,
        'state': {
          'items': List.generate(50, (i) => 'item-$i'),
        },
        'root': {
          'type': 'text',
          'text': {
            r'$': "join(map(items, x => upper(x) + '-' + lower(x)), ',')",
          },
        },
      });
      final session = TramaSession(
        document: document,
        functions: snapshot.functions,
        extensions: snapshot.extensions,
        onError: errors.add,
      );
      addTearDown(session.dispose);

      session.resolve(document.root.props['text']!, TramaSession.rootScope);
      expect(errors, isNotEmpty);
      expect(errors.first.kind, ErrorKind.expression);
    });
  });
}
