import 'package:trama/widgets.dart';

import 'catalog.dart';

final class HomeScreen extends Screen {
  HomeScreen() : super('example/home');

  late final screens = state('screens', [
    {
      'id': 'example/counter',
      'title': 'Counter',
      'description': 'State, named action and condition',
    },
    {
      'id': 'example/tasks',
      'title': 'Tasks',
      'description': 'List, binding and actions',
    },
  ]);

  @override
  Widget build() => SingleChildScrollView(
    padding: const .all(24),
    child: Column(
      crossAxisAlignment: .stretch,
      spacing: 16,
      children: [
        Text(
          'Hello, ${env['user']['name'].orElse(const .literal('visitor'))}',
          key: const Key('greeting'),
          style: const TextStyle(fontSize: 28, fontWeight: .bold),
        ),
        const Text(
          'Screens',
          style: TextStyle(fontWeight: .w500, color: Color(0xFF616161)),
        ),
        ForEach(
          screens,
          (t) => InfoCard(
            title: t['title'].asText,
            description: t['description'].asText,
            onTap: navigate(t['id'].asText),
          ),
          key: (t) => t['id'],
        ),
        const Text(
          'Offers (deferred part)',
          style: TextStyle(fontWeight: .w500, color: Color(0xFF616161)),
        ),
        const Defer(
          key: Key('offers'),
          source: 'offers/featured',
          placeholder: Container(
            height: 132,
            alignment: .center,
            decoration: BoxDecoration(
              color: Color(0xFFEEEEEE),
              borderRadius: const .circular(12),
            ),
            child: CircularProgressIndicator(),
          ),
          error: Text(
            'Could not load the offers.',
            style: TextStyle(color: Color(0xFFB00020)),
          ),
        ),
      ],
    ),
  );
}
