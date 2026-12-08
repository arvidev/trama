import 'package:test/test.dart';
import 'package:trama/widgets.dart';

import 'support/inline_screen.dart';

const _api = ServiceSpec('shop.api');

/// A screen with a feed whose `args` has a key with the name of a state.
Screen _screenWithArg(String argName) {
  final category = state('category', '');
  final products = feed<Map<String, Object?>>(
    'products',
    by: .cursor,
    key: (item) => item['id'],
    args: {argName: category},
    load: (page) {
      final r = local<HttpResult>('r');
      return Do.get(
        _api,
        '/products',
        query: {'category': page.arg<String>(argName), 'cursor': page.cursor},
        into: r,
      ).then(
        Do.returns(
          .literal({'items': r.body['items'], 'next': r.body['next']}),
        ),
      );
    },
  );
  return InlineScreen(
    id: 'shop/catalog',
    build: () => ListView(
      feed: products,
      children: [
        ForEach(
          products.items,
          (item) => Text('${item['name']}'),
          key: (item) => item['id'],
        ),
      ],
    ),
  );
}

void main() {
  test('an args key named like a state names the feed and the argument', () {
    expect(
      () => _screenWithArg('category').toJson(),
      throwsA(
        isA<AuthorException>().having(
          (e) => e.message,
          'message',
          allOf(
            contains(
              'in the feed "products", the argument of args: '
              '"category" hides the state of the same name',
            ),
            isNot(contains('loadProducts')),
          ),
        ),
      ),
    );
  });

  test('another name for the argument exports', () {
    expect(_screenWithArg('filter').toJson()['feeds'], isNotNull);
  });
}
