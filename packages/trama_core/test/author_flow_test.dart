import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:trama_core/renderer.dart';
import 'package:trama_core/testing.dart';
import 'package:trama_core/widgets.dart' show Screen;

import 'fixtures/author/shop/api.dart';
import 'fixtures/author/shop/discard.dart' as discard;
import 'fixtures/author/shop/product.dart' as product;
import 'fixtures/author/shop/products.dart' as products;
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
  expect(file.existsSync(), isTrue, reason: 'run with TRAMA_UPDATE_GOLDENS=1');
  expect(text, file.readAsStringSync());
}

TramaDocument _parse(Screen screen) =>
    TramaDocument.parse(jsonDecode(jsonEncode(screen.toJson())) as Object);

final _screens = {
  'shop_products': products.ProductsScreen(),
  'shop_product': product.ProductScreen(),
  'shop_discard': discard.DiscardScreen(),
};

Map<String, Map<String, Prop>> get _params => {
  for (final screen in _screens.values) screen.id: _parse(screen).params,
};

final class _Shop {
  _Shop(Screen screen, {Map<String, Object?> params = const {}})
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
  group('shop: screens with DocFunction, params, fetch, open and close', () {
    _screens.forEach((name, screen) {
      test(
        '$name: golden, round trip through the DocumentCodec and validation',
        () {
          expect(jsonEncode(screen.toJson()), jsonEncode(screen.toJson()));
          expect(
            tramaValidate(_parse(screen), shopCatalog, screens: _params),
            isEmpty,
          );
          _golden(name, screen);
        },
      );
    });

    test('requirements list the service of the fetch', () {
      final requires = requirementsOf(
        _parse(products.ProductsScreen()),
        shopCatalog,
      );
      expect(requires.services, {'shop.api': 1});
      expect(
        requirementsOf(
          _parse(discard.DiscardScreen()),
          shopCatalog,
        ).services,
        isEmpty,
      );
    });

    test('product: params, DocFunction, exit guard and close', () async {
      final shop = _Shop(
        product.ProductScreen(),
        params: {'id': 'p1', 'price': 2.5},
      );
      expect(shop.text('title'), 'Product p1');
      expect(shop.text('subtotal'), 2.5);
      expect(shop.session.canPop(), isTrue);

      await shop.tap('plus');
      expect(shop.text('subtotal'), 5);
      expect(shop.session.canPop(), isFalse);

      shop.navigator.results['shop/discard'] = false;
      expect(
        await shop.session.requestPop(context: shop.navigator.context),
        isFalse,
      );
      shop.navigator.results['shop/discard'] = true;
      expect(
        await shop.session.requestPop(context: shop.navigator.context),
        isTrue,
      );

      shop.service.replyJson('POST', '/cart/p1', 201, {'ok': true});
      await shop.tap('add');
      final request = shop.service.requests.single;
      expect(request.body, {'quantity': 2});
      expect(shop.navigator.popped, [2]);
      expect(shop.errors, isEmpty);
    });

    test('product requires the id parameter', () {
      expect(() => _Shop(product.ProductScreen()), throwsArgumentError);
    });

    test(
      'products: NamedAction with Return, fetch and push with a result',
      () async {
        final shop = _Shop(products.ProductsScreen());
        shop.service.replyJson('GET', '/products', 200, [
          {'id': 'p1', 'name': 'Coffee'},
        ]);
        await shop.session.start(context: shop.navigator.context);
        expect(shop.session.read('products'), [
          {'id': 'p1', 'name': 'Coffee'},
        ]);
        expect(shop.service.requests.single.query, {'page': '1'});
        expect(shop.session.read('loading'), isFalse);
        expect(shop.text('cart'), '0 items');

        shop.navigator.results['shop/product'] = 3;
        final card = shop.session.document.root.children[2];
        await shop.session.handle(
          card.on['tap']!,
          TramaSession.rootScope.child({
            '_1': {'id': 'p1', 'name': 'Coffee'},
            '_2': 0,
          }),
          context: shop.navigator.context,
        );
        final opened =
            (shop.navigator.requests.single as Push).target as ScreenTarget;
        expect(opened.id.value, 'shop/product');
        expect(opened.params, {'id': 'p1'});
        expect(shop.session.read('cart'), 3);
        expect(shop.text('cart'), '3 items');
        expect(shop.errors, isEmpty);
      },
    );

    test(
      'products: an HTTP error goes to onError and the finally runs',
      () async {
        final shop = _Shop(products.ProductsScreen());
        shop.service.replyJson('GET', '/products', 500, {'error': 'x'});
        await shop.session.start(context: shop.navigator.context);
        expect(shop.session.read('errorText'), isNotNull);
        expect(shop.session.read('loading'), isFalse);
      },
    );

    test('products: dispatching refresh uses the restart policy', () async {
      final document = _parse(products.ProductsScreen());
      expect(document.on['refresh']!.policy, EventPolicy.restart);
      final shop = _Shop(products.ProductsScreen());
      shop.service.replyJson('GET', '/products', 200, [
        {'id': 'p2', 'name': 'Tea'},
      ]);
      await shop.session.dispatch('refresh');
      expect((shop.session.read('products')! as List).single, {
        'id': 'p2',
        'name': 'Tea',
      });
    });
  });
}
