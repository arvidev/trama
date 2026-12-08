// These tests check the JSON of request steps, so the requests have no onError
// on purpose.
// ignore_for_file: trama_lint/unhandled_request_error

import 'package:test/test.dart';
import 'package:trama/widgets.dart';

import 'support/inline_screen.dart';

const _api = ServiceSpec('test.api');

Object? _root(Widget Function() build) =>
    InlineScreen(id: 'test/screen', build: build).toJson()['root'];

Matcher _authorError(String fragment) => throwsA(
  isA<AuthorException>().having(
    (e) => e.message,
    'message',
    contains(fragment),
  ),
);

final _map = state<Map<String, Object?>>('map', {'a': 1});
final _id = state('id', 1);

void main() {
  test('B2 the DSL refuses a fetch path that leaves the base path', () {
    for (final path in ['/../x', '/%2e%2e/x', '/x?a=1', '/x#f']) {
      expect(
        () => InlineScreen(
          id: 'test/screen',
          build: () => FilledButton(
            onPressed: fetch(_api, path: path),
            child: const Text('x'),
          ),
        ).toJson(),
        _authorError('relative to the service'),
        reason: path,
      );
    }
    expect(
      () => InlineScreen(
        id: 'test/screen',
        build: () => FilledButton(
          onPressed: fetch(_api, path: '/x/$_id?all=1'),
          child: const Text('x'),
        ),
      ).toJson(),
      _authorError('relative to the service'),
    );
    expect(
      InlineScreen(
        id: 'test/screen',
        build: () => FilledButton(
          onPressed: fetch(_api, path: '/x/$_id'),
          child: const Text('x'),
        ),
      ).toJson(),
      isA<Map<String, Object?>>(),
    );
  });

  test('M8 an author text with U+E000 is plain text', () {
    expect(_root(() => const Text('\u{E000} icon')), {
      'type': 'text',
      'data': '\u{E000} icon',
    });
    expect(_root(() => Text('\u{E000}\u{E001} $_id')), {
      'type': 'text',
      'data': {r'$': "'\u{E000}\u{E001} \${id}'"},
    });
  });

  test('M9 states created inside generation do not grow the table', () {
    Screen makeScreen() => InlineScreen(
      id: 'test/per-request',
      build: () {
        final counter = state('counter', 0);
        final name = state('name', 'x');
        return Column(
          children: [
            Text('Total: ${counter + const .literal(1)}'),
            Text('Hello, $name'),
          ],
        );
      },
    );
    final first = makeScreen().toJson();
    final before = AuthoringContext.sharedMarkerCount;
    for (var i = 0; i < 50; i++) {
      expect(makeScreen().toJson(), first);
    }
    expect(AuthoringContext.sharedMarkerCount, before);
  });

  test("M10 m['length'] stays an index and does not become a count", () {
    expect(_root(() => Text('${_map['length']}')), {
      'type': 'text',
      'data': {r'$': "'\${map['length']}'"},
    });
    expect(_root(() => Text('${_map['a']}')), {
      'type': 'text',
      'data': {r'$': "'\${map.a}'"},
    });
  });
}
