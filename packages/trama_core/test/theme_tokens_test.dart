import 'package:test/test.dart';
import 'package:trama/trama.dart';
import 'package:trama/widgets.dart' as dsl;

import 'support/inline_screen.dart';

void main() {
  group('PropType.color semantic tokens', () {
    test('accepts hex colors and valid @tokens', () {
      expect(PropType.color.accepts('#123456'), isTrue);
      expect(PropType.color.accepts('#80123456'), isTrue);
      expect(PropType.color.accepts('@primary'), isTrue);
      expect(PropType.color.accepts('@onSurfaceVariant'), isTrue);
      expect(PropType.color.accepts('@brand.accent'), isTrue);
      expect(PropType.color.accepts('@brand.surface_2'), isTrue);
      expect(PropType.color.accepts(null), isTrue);
    });

    test('rejects malformed tokens and invalid hex strings', () {
      expect(PropType.color.accepts('@'), isFalse);
      expect(PropType.color.accepts('@123'), isFalse);
      expect(PropType.color.accepts('@Primary'), isFalse);
      expect(PropType.color.accepts('@brand..accent'), isFalse);
      expect(PropType.color.accepts('@brand.'), isFalse);
      expect(PropType.color.accepts('@brand accent'), isFalse);
      expect(PropType.color.accepts('primary'), isFalse);
      expect(PropType.color.accepts('#FFF'), isFalse);
    });
  });

  group('DSL Color.token and TextStyle.token', () {
    test('writes valid protocol JSON and passes basicCatalog validation', () {
      final screen = InlineScreen(
        id: 'demo/themed',
        build: () => const dsl.Container(
          decoration: dsl.BoxDecoration(
            color: dsl.Color.token('surfaceContainer'),
            border: dsl.Border.all(color: dsl.Color.token('@outline')),
          ),
          child: dsl.Text(
            'Themed title',
            style: dsl.TextStyle.token(
              'headlineMedium',
              color: dsl.Color.token('primary'),
            ),
          ),
        ),
      );

      final json = screen.toJson();
      final root = json['root']! as Map<String, Object?>;
      expect(root['decoration'], {
        'color': '@surfaceContainer',
        'border': {'color': '@outline', 'width': 1},
      });

      final child = (root['children']! as List).single as Map<String, Object?>;
      expect(child['style'], {
        'theme': 'headlineMedium',
        'color': '@primary',
      });

      final document = TramaDocument.parse(json);
      expect(tramaValidate(document, basicCatalog), isEmpty);
    });
  });

  group('TramaSession snapshots', () {
    test('exposes unmodifiable stateSnapshot and envSnapshot', () {
      final document = TramaDocument.parse({
        'sdui': 1,
        'state': {'count': 1},
        'root': {'type': 'text', 'data': 'ok'},
      });
      final session = TramaSession(
        document: document,
        env: const {'theme': 'dark'},
      );
      addTearDown(session.dispose);

      expect(session.stateSnapshot, {'count': 1});
      expect(session.envSnapshot, {'theme': 'dark'});
      expect(
        () => session.stateSnapshot['count'] = 2,
        throwsUnsupportedError,
      );
      expect(
        () => session.envSnapshot['theme'] = 'light',
        throwsUnsupportedError,
      );

      session.write('count', 42);
      expect(session.stateSnapshot, {'count': 42});
    });
  });
}
