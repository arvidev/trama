import 'package:market_contracts/widgets.dart';
import 'package:trama/widgets.dart';

import '../cart/cart_state.dart';
import 'product_screen.dart';

/// The categories of the filter chips.
const _categories = [
  ('', 'All'),
  ('fruit', 'Fruit'),
  ('vegetables', 'Vegetables'),
  ('bakery', 'Bakery'),
  ('dairy', 'Dairy'),
  ('pantry', 'Pantry'),
  ('drinks', 'Drinks'),
];

final class CatalogScreen extends Screen {
  CatalogScreen() : super('market/catalog');

  /// The category the screen opens with, from the chips of the home.
  late final initialCategory = param<String?>('category');

  /// What the search field holds.
  late final query = state('query', '');

  /// The category filter; empty is every category.
  late final category = state('category', '');

  /// The order of the list: `name` or `price`.
  late final sort = state('sort', 'name');

  /// The products of `GET /products`, 12 per page, filtered by the search,
  /// the category and the order.
  late final products = feed<Map<String, Object?>>(
    'products',
    by: .cursor,
    pageSize: 12,
    key: (item) => item['id'],
    args: {'q': query, 'filter': category, 'order': sort},
    load: (page) {
      final answer = local<HttpResult>('answer');
      return Do.get(
        marketApi,
        '/products',
        query: {
          'q': page.arg<String>('q'),
          'category': page.arg<String>('filter'),
          'sort': page.arg<String>('order'),
          'cursor': page.cursor,
          'limit': page.size,
        },
        into: answer,
      ).then(
        Do.returns(
          .literal({
            'items': answer.body['items'],
            'next': answer.body['next'],
            'total': answer.body['total'],
          }),
        ),
      );
    },
  );

  @override
  List<ParamRef<Object?>> get params => [initialCategory];

  @override
  List<StateRef<Object?>> get shared => [cart];

  @override
  Action get onInit => Do.when(
    initialCategory.isNotNull,
    then: Do.set(category, initialCategory).then(products.refresh()),
  );

  @override
  Map<String, Action> get on => {'refresh': products.refresh()};

  @override
  Widget build() => Column(
    crossAxisAlignment: .stretch,
    children: [
      Padding(
        padding: const .fromLTRB(16, 8, 16, 0),
        child: TextField(
          key: const Key('search'),
          bind: query,
          decoration: const InputDecoration(
            labelText: 'Search products',
            prefixIcon: Icon(Icons.search),
          ),
          onChanged: products.refresh().debounce(
            const Duration(milliseconds: 350),
            policy: .restart,
          ),
        ),
      ),
      SingleChildScrollView(
        scrollDirection: .horizontal,
        padding: const .symmetric(horizontal: 16, vertical: 8),
        child: Row(
          spacing: 8,
          children: [
            for (final (id, label) in _categories)
              ChoiceChip(
                key: Key('filter-${id.isEmpty ? 'all' : id}'),
                label: Text(label),
                selected: category.eq(.literal(id)),
                onSelected: Do.set(
                  category,
                  .literal(id),
                ).then(products.refresh()),
              ),
          ],
        ),
      ),
      Padding(
        padding: const .symmetric(horizontal: 16),
        child: Row(
          children: [
            Expanded(
              child: Text(
                '${products.total.orElse(const .literal(0))} products',
                key: const Key('product-count'),
              ),
            ),
            DropdownButton(
              key: const Key('sort'),
              bind: sort,
              onChanged: products.refresh(),
              items: const [
                DropdownMenuItem(
                  value: .literal('name'),
                  child: Text('By name'),
                ),
                DropdownMenuItem(
                  value: .literal('price'),
                  child: Text('By price'),
                ),
              ],
            ),
          ],
        ),
      ),
      Visibility(
        visible: products.error.isNotNull.and(
          products.status.eq(const .literal('ready')),
        ),
        child: const Padding(
          padding: .symmetric(horizontal: 16),
          child: Text(
            'Could not refresh: showing the last products',
            key: Key('catalog-stale'),
            style: TextStyle(color: Color.token('error')),
          ),
        ),
      ),
      Expanded(
        child: RefreshIndicator(
          key: const Key('catalog-refresh'),
          onRefresh: products.refresh(),
          child: ListView(
            key: const Key('product-list'),
            feed: products,
            physics: 'alwaysScrollable',
            padding: const .all(16),
            empty: const Padding(
              padding: .all(24),
              child: Center(
                child: Text('No products match', key: Key('no-products')),
              ),
            ),
            end: const Padding(
              padding: .all(16),
              child: Center(
                child: Text('You have seen it all', key: Key('catalog-end')),
              ),
            ),
            error: Column(
              spacing: 8,
              children: [
                const Text(
                  'Could not load products',
                  key: Key('catalog-error'),
                ),
                OutlinedButton(
                  key: const Key('catalog-retry'),
                  onPressed: products.refresh(),
                  child: const Text('Try again'),
                ),
              ],
            ),
            moreError: OutlinedButton(
              key: const Key('catalog-more-retry'),
              onPressed: products.loadMore(),
              child: const Text('Load more'),
            ),
            children: [
              ForEach(
                products.items,
                // Each item is the widget `product/<id>` for the tests.
                (item) => Padding(
                  key: const Key('product'),
                  padding: const .only(bottom: 8),
                  child: ProductCard(
                    title: item['name'].asText,
                    price: item.field<int>('price'),
                    unit: item['unit'].asText,
                    badge: item['badge'].asText,
                    color: item.field<String>('color'),
                    onTap: Do.push(
                      ProductScreen(),
                      params: {'id': item['id']},
                    ),
                    onAdd: addToCart(item['id'], item['name']),
                  ),
                ),
                key: (item) => item['id'],
              ),
            ],
          ),
        ),
      ),
    ],
  );
}
