import 'package:market_contracts/widgets.dart';
import 'package:trama/widgets.dart';

import '../catalog/catalog_screen.dart';

final class HomeScreen extends Screen {
  HomeScreen() : super('market/home');

  /// The categories of `GET /categories`.
  late final categories = state<List<Object?>>('categories', []);

  /// Why the categories did not load.
  late final failure = state<String?>('failure', null);

  /// Loads the categories; a failure shows a line with a retry.
  late final loadCategories = NamedAction<void>(
    'loadCategories',
    build: (_) => _loadCategories(),
  );

  @override
  Action get onInit => Do.run(loadCategories);

  @override
  Map<String, Action> get on => {
    'refresh': Do.run(loadCategories).policy(.restart),
  };

  @override
  Widget build() => SingleChildScrollView(
    key: const Key('home-scroll'),
    padding: const .all(16),
    child: Column(
      crossAxisAlignment: .stretch,
      spacing: 16,
      children: [
        Text(
          'Hi, ${env['user']['name'].orElse(const .literal('there'))}',
          key: const Key('greeting'),
          style: const TextStyle.token('headlineSmall'),
        ),
        const Text(
          'What do you need today?',
          key: Key('home-headline'),
          style: TextStyle.token('titleMedium'),
        ),
        const Defer(
          key: Key('home-banner'),
          source: 'market/home_banner',
          params: {'placement': .literal('home')},
          placeholder: SizedBox(
            height: 96,
            child: Center(child: CircularProgressIndicator()),
          ),
          error: Text('Offers are not available right now.'),
        ),
        const Text('Categories', style: TextStyle.token('titleMedium')),
        Visibility(
          visible: failure.isNotNull,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  failure.orElse(const .literal('')).asText,
                  key: const Key('categories-failure'),
                  style: const TextStyle(color: Color.token('error')),
                ),
              ),
              TextButton(
                key: const Key('categories-retry'),
                onPressed: Do.run(loadCategories),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ForEach(
              categories,
              (category) => ActionChip(
                label: Text('${category['name']}'),
                onPressed: Do.push(
                  CatalogScreen(),
                  params: {'category': category['id']},
                ),
              ),
              key: (category) => category['id'],
            ),
          ],
        ),
        const Text('Picked for you', style: TextStyle.token('titleMedium')),
        const Defer(
          key: Key('home-recommendations'),
          source: 'market/home_recommendations',
          placeholder: SizedBox(
            height: 120,
            child: Center(child: CircularProgressIndicator()),
          ),
          error: Text('Recommendations are not available right now.'),
        ),
      ],
    ),
  );

  Action _loadCategories() {
    final loaded = local<HttpResult>('loaded');
    return Do.set(failure, const .literal(null))
        .then(Do.get(marketApi, '/categories', into: loaded))
        .onError(
          (e) => Do.set(
            failure,
            when(
              e.isHttp,
              .literal('Categories are unavailable (${e.status})'),
              .literal('Categories are unavailable (${e.type})'),
            ),
          ),
        )
        .then(Do.when(loaded.ok, then: Do.set(categories, loaded.body)));
  }
}
