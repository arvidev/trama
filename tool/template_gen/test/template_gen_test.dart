import 'package:template_gen/template_gen.dart';
import 'package:test/test.dart';

void main() {
  test('the names of the example become placeholders', () {
    expect(
      toTemplate('''
import 'package:example_contracts/widgets.dart';

/// Calls `shop.api` from `shop/catalog`; the shop has a card.
const shopCard = ComponentSpec('shop.card');
final screen = Screen(id: 'shop/catalog', build: () => ShopCard());
Widget buildShopCard(TramaContext c) => shopWidgets(c);
'''),
      '''
import '{{contracts}}/widgets.dart';

/// Calls `{{prefix}}.api` from `{{ns}}/catalog`; the shop has a card.
const {{prefix}}Card = ComponentSpec('{{prefix}}.card');
final screen = Screen(id: '{{ns}}/catalog', build: () => {{Prefix}}Card());
Widget build{{Prefix}}Card(TramaContext c) => {{prefix}}Widgets(c);
''',
    );
  });

  test('top-level declarations come with their doc comments', () {
    final found = declarationsOf('''
import 'package:trama/widgets.dart';

/// A spec.
const card = ComponentSpec('shop.card');

/// A class.
final class Card extends StatelessWidget {
  const Card();

  @override
  Widget build(BuildContext context) => Node(card);
}

/// A function.
Expr<String> money(Object value) => invoke('shop.money', [value]);
''');
    expect(found.keys, ['card', 'Card', 'money']);
    expect(
      found['card'],
      "/// A spec.\nconst card = ComponentSpec('shop.card');",
    );
    expect(found['Card'], startsWith('/// A class.\nfinal class Card'));
    expect(found['Card'], endsWith('Node(card);\n}'));
    expect(found['money'], startsWith('/// A function.\nExpr<String> money('));
  });
}
