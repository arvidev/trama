import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:trama_core/renderer.dart';
import 'package:trama_core/testing.dart';
import 'package:trama_core/widgets.dart' show Screen;

import 'fixtures/author/loja/api.dart';
import 'fixtures/author/loja/descartar.dart' as descartar;
import 'fixtures/author/loja/produto.dart' as produto;
import 'fixtures/author/loja/produtos.dart' as produtos;
import 'support/core_functions.dart';

final _update = Platform.environment['TRAMA_UPDATE_GOLDENS'] == '1';

void _golden(String name, Screen screen) {
  final file = File('test/fixtures/author/golden/$name.json');
  final text =
      '${const JsonEncoder.withIndent('  ').convert(screen.toJson())}\n';
  if (_update) {
    file.writeAsStringSync(text);
    return;
  }
  expect(file.existsSync(), isTrue, reason: 'rode com TRAMA_UPDATE_GOLDENS=1');
  expect(text, file.readAsStringSync());
}

TramaDocument _parse(Screen screen) =>
    TramaDocument.parse(jsonDecode(jsonEncode(screen.toJson())) as Object);

final _screens = {
  'loja_produtos': produtos.screen,
  'loja_produto': produto.screen,
  'loja_descartar': descartar.screen,
};

Map<String, Map<String, Prop>> get _params => {
  for (final screen in _screens.values) screen.id: _parse(screen).params,
};

final class _Loja {
  _Loja(Screen screen, {Map<String, Object?> params = const {}})
    : service = FakeService(),
      navigator = FakeNavigator() {
    final registry = TramaRegistry<void>()
      ..use(sdkActions)
      ..service(api, service);
    final snapshot = registry.freeze();
    session = TramaSession(
      document: _parse(screen),
      params: params,
      functions: coreFunctionMap,
      actions: snapshot.actions,
      extensions: snapshot.extensions,
      onError: errors.add,
    );
  }

  final FakeService service;
  final FakeNavigator navigator;
  late final TramaSession session;
  final List<TramaError> errors = [];

  Object? text(String id) {
    TramaNode? found;
    session.document.root.visit((node) {
      if (node.id == id) found = node;
    });
    return session.resolve(found!.props['data']!, TramaSession.rootScope);
  }

  Future<void> tap(String id) {
    TramaNode? found;
    session.document.root.visit((node) {
      if (node.id == id) found = node;
    });
    return session.handle(
      (found!.on['pressed'] ?? found!.on['tap'])!,
      TramaSession.rootScope,
      context: navigator.context,
    );
  }
}

void main() {
  group('loja: telas com DocFunction, params, fetch, open e close', () {
    _screens.forEach((name, screen) {
      test('$name: golden, ida e volta pelo DocumentCodec e validação', () {
        expect(jsonEncode(screen.toJson()), jsonEncode(screen.toJson()));
        expect(
          tramaValidate(_parse(screen), catalogoLoja, screens: _params),
          isEmpty,
        );
        _golden(name, screen);
      });
    });

    test('requisitos listam o serviço do fetch', () {
      final requires = requirementsOf(_parse(produtos.screen), catalogoLoja);
      expect(requires.services, {'loja.api': 1});
      expect(
        requirementsOf(_parse(descartar.screen), catalogoLoja).services,
        isEmpty,
      );
    });

    test('produto: params, DocFunction, guarda de saída e close', () async {
      final loja = _Loja(produto.screen, params: {'id': 'p1', 'preco': 2.5});
      expect(loja.text('titulo'), 'Produto p1');
      expect(loja.text('subtotal'), 2.5);
      expect(loja.session.canPop(), isTrue);

      await loja.tap('mais');
      expect(loja.text('subtotal'), 5);
      expect(loja.session.canPop(), isFalse);

      loja.navigator.results['loja/descartar'] = false;
      expect(
        await loja.session.requestPop(context: loja.navigator.context),
        isFalse,
      );
      loja.navigator.results['loja/descartar'] = true;
      expect(
        await loja.session.requestPop(context: loja.navigator.context),
        isTrue,
      );

      loja.service.replyJson('POST', '/carrinho/p1', 201, {'ok': true});
      await loja.tap('adicionar');
      final request = loja.service.requests.single;
      expect(request.body, {'quantidade': 2});
      expect(loja.navigator.popped, [2]);
      expect(loja.errors, isEmpty);
    });

    test('produto exige o parâmetro id', () {
      expect(() => _Loja(produto.screen), throwsArgumentError);
    });

    test(
      'produtos: NamedAction com Return, fetch e push com resultado',
      () async {
        final loja = _Loja(produtos.screen);
        loja.service.replyJson('GET', '/produtos', 200, [
          {'id': 'p1', 'nome': 'Café'},
        ]);
        await loja.session.start(context: loja.navigator.context);
        expect(loja.session.read('produtos'), [
          {'id': 'p1', 'nome': 'Café'},
        ]);
        expect(loja.service.requests.single.query, {'pagina': '1'});
        expect(loja.session.read('carregando'), isFalse);
        expect(loja.text('carrinho'), '0 itens');

        loja.navigator.results['loja/produto'] = 3;
        final cartao = loja.session.document.root.children[2];
        await loja.session.handle(
          cartao.on['tap']!,
          TramaSession.rootScope.child({
            '_1': {'id': 'p1', 'nome': 'Café'},
            '_2': 0,
          }),
          context: loja.navigator.context,
        );
        final aberta =
            (loja.navigator.requests.single as Push).target as ScreenTarget;
        expect(aberta.id.value, 'loja/produto');
        expect(aberta.params, {'id': 'p1'});
        expect(loja.session.read('carrinho'), 3);
        expect(loja.text('carrinho'), '3 itens');
        expect(loja.errors, isEmpty);
      },
    );

    test('produtos: erro HTTP cai no onError e o finally roda', () async {
      final loja = _Loja(produtos.screen);
      loja.service.replyJson('GET', '/produtos', 500, {'erro': 'x'});
      await loja.session.start(context: loja.navigator.context);
      expect(loja.session.read('erro'), isNotNull);
      expect(loja.session.read('carregando'), isFalse);
    });

    test('produtos: dispatch de refresh usa policy restart', () async {
      final document = _parse(produtos.screen);
      expect(document.on['refresh']!.policy, EventPolicy.restart);
      final loja = _Loja(produtos.screen);
      loja.service.replyJson('GET', '/produtos', 200, [
        {'id': 'p2', 'nome': 'Chá'},
      ]);
      await loja.session.dispatch('refresh');
      expect((loja.session.read('produtos')! as List).single, {
        'id': 'p2',
        'nome': 'Chá',
      });
    });
  });
}
