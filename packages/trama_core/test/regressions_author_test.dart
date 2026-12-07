// These tests check the JSON of request steps, so the requests have no onError
// on purpose.
// ignore_for_file: trama_lint/unhandled_request_error

import 'package:test/test.dart';
import 'package:trama/widgets.dart';

const _api = ServiceSpec('teste.api');

Object? _root(Widget Function() build) =>
    Screen(id: 'teste/tela', build: build).toJson()['root'];

Matcher _authorError(String fragment) => throwsA(
  isA<AuthorException>().having(
    (e) => e.message,
    'message',
    contains(fragment),
  ),
);

final _mapa = state<Map<String, Object?>>('mapa', {'a': 1});
final _id = state('id', 1);

void main() {
  test('B2 DSL recusa path de fetch que sai do caminho-base', () {
    for (final path in ['/../x', '/%2e%2e/x', '/x?a=1', '/x#f']) {
      expect(
        () => Screen(
          id: 'teste/tela',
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
      () => Screen(
        id: 'teste/tela',
        build: () => FilledButton(
          onPressed: fetch(_api, path: '/x/$_id?all=1'),
          child: const Text('x'),
        ),
      ).toJson(),
      _authorError('relative to the service'),
    );
    expect(
      Screen(
        id: 'teste/tela',
        build: () => FilledButton(
          onPressed: fetch(_api, path: '/x/$_id'),
          child: const Text('x'),
        ),
      ).toJson(),
      isA<Map<String, Object?>>(),
    );
  });

  test('M8 texto com U+E000 do autor é texto comum', () {
    expect(_root(() => const Text('\u{E000} icon')), {
      'type': 'text',
      'data': '\u{E000} icon',
    });
    expect(_root(() => Text('\u{E000}\u{E001} $_id')), {
      'type': 'text',
      'data': {r'$': "'\u{E000}\u{E001} \${id}'"},
    });
  });

  test('M9 estados criados dentro da geração não crescem a tabela', () {
    Screen tela() => Screen(
      id: 'teste/por-requisicao',
      build: () {
        final contador = state('contador', 0);
        final nome = state('nome', 'x');
        return Column(
          children: [
            Text('Total: ${contador + 1}'),
            Text('Olá, $nome'),
          ],
        );
      },
    );
    final primeiro = tela().toJson();
    final antes = AuthoringContext.sharedMarkerCount;
    for (var i = 0; i < 50; i++) {
      expect(tela().toJson(), primeiro);
    }
    expect(AuthoringContext.sharedMarkerCount, antes);
  });

  test("M10 m['length'] continua índice e não vira contagem", () {
    expect(_root(() => Text('${_mapa['length']}')), {
      'type': 'text',
      'data': {r'$': "'\${mapa['length']}'"},
    });
    expect(_root(() => Text('${_mapa['a']}')), {
      'type': 'text',
      'data': {r'$': "'\${mapa.a}'"},
    });
  });
}
