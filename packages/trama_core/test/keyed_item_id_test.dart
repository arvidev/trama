import 'package:test/test.dart';
import 'package:trama_core/src/export/semantic.dart';
import 'package:trama_core/trama.dart'
    show Severity, TramaDocument, TramaIssue, coreCatalog;

List<TramaIssue> _repeatedIds(Map<String, Object?> root) => [
  for (final issue in semanticIssues(
    TramaDocument.parse({
      'sdui': 1,
      'id': 'shop/list',
      'state': {'items': <Object?>[]},
      'root': root,
    }),
    coreCatalog,
    screens: const {'shop/list'},
  ))
    if (issue.code == 'duplicate-node-id') issue,
];

Map<String, Object?> _list(Map<String, Object?> item, {List<Object?>? tap}) => {
  'type': 'hostSlot',
  'name': 'list',
  'on': ?(tap == null ? null : {'tap': tap}),
  'children': [item],
};

void main() {
  test('a Key on the node of a ForEach with a key: is no warning', () {
    expect(
      _repeatedIds(
        _list({
          'type': 'hostSlot',
          'name': 'row',
          'id': 'product',
          'for': {'each': 'items', 'key': 'item.id'},
        }),
      ),
      isEmpty,
    );
  });

  test('it still warns when a step targets it, or inside the item', () {
    final targeted = _repeatedIds(
      _list(
        {
          'type': 'hostSlot',
          'name': 'row',
          'id': 'product',
          'for': {'each': 'items', 'key': 'item.id'},
          'children': [
            {'type': 'hostSlot', 'name': 'price', 'id': 'price'},
          ],
        },
        tap: [
          {'do': 'scrollTo', 'target': 'product'},
        ],
      ),
    );
    expect(
      [for (final issue in targeted) issue.path],
      [
        'root.children[0].id',
        'root.children[0].children[0].id',
      ],
    );
    expect(targeted.every((i) => i.severity == Severity.warning), isTrue);
  });
}
