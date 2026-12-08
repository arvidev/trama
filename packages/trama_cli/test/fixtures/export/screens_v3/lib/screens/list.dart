import 'package:trama/widgets.dart';

import '../v3_module.dart';
import 'detail.dart';

final class ListScreen extends Screen {
  ListScreen() : super('v3/list');

  late final items = state<List<Object?>>('items', []);

  @override
  Action get onInit => Do.all([
    fetch(api, path: '/items', result: local('r')),
    items.set(local<Map<String, Object?>>('r')['body'].cast()),
  ]);

  @override
  Widget build() => Column(
    children: [
      ForEach(
        items,
        (item) => TextButton(
          onPressed: Do.push(DetailScreen(), params: {'id': item['id']}),
          child: Text(item['name'].asText),
        ),
      ),
    ],
  );
}
