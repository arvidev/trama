/// The products and categories of Tramarket. Fixed data, so tests can name
/// them.
library;

/// A category of the catalog.
typedef Category = ({String id, String name, String color});

/// The categories, in the order the home shows them.
const categories = <Category>[
  (id: 'fruit', name: 'Fruit', color: '#F9A825'),
  (id: 'vegetables', name: 'Vegetables', color: '#2E7D32'),
  (id: 'bakery', name: 'Bakery', color: '#8D6E63'),
  (id: 'dairy', name: 'Dairy', color: '#1565C0'),
  (id: 'pantry', name: 'Pantry', color: '#6A1B9A'),
  (id: 'drinks', name: 'Drinks', color: '#00838F'),
];

const _names = {
  'fruit': [
    'Bananas',
    'Green apples',
    'Mandarins',
    'Strawberries',
    'Blueberries',
    'Mangoes',
    'Pears',
    'Kiwis',
    'Grapes',
    'Lemons',
  ],
  'vegetables': [
    'Carrots',
    'Spinach',
    'Broccoli',
    'Tomatoes',
    'Cucumbers',
    'Red onions',
    'Sweet potatoes',
    'Zucchini',
    'Bell peppers',
    'Garlic',
  ],
  'bakery': [
    'Sourdough loaf',
    'Rye bread',
    'Croissants',
    'Bagels',
    'Cheese rolls',
    'Banana bread',
    'Baguette',
    'Cinnamon buns',
    'Pita bread',
    'Corn bread',
  ],
  'dairy': [
    'Whole milk',
    'Greek yogurt',
    'Butter',
    'Cheddar',
    'Mozzarella',
    'Cream cheese',
    'Oat drink',
    'Kefir',
    'Ricotta',
    'Eggs',
  ],
  'pantry': [
    'Basmati rice',
    'Black beans',
    'Olive oil',
    'Rolled oats',
    'Pasta shells',
    'Peanut butter',
    'Honey',
    'Lentils',
    'Coffee beans',
    'Sea salt',
  ],
  'drinks': [
    'Orange juice',
    'Sparkling water',
    'Iced tea',
    'Lemonade',
    'Coconut water',
    'Apple juice',
    'Cold brew',
    'Ginger beer',
    'Kombucha',
    'Tomato juice',
  ],
};

const _units = {
  'fruit': 'kg',
  'vegetables': 'kg',
  'bakery': 'unit',
  'dairy': 'unit',
  'pantry': 'pack',
  'drinks': 'bottle',
};

/// The 60 products: 10 per category, with ids `p01` to `p60`.
final List<Map<String, Object?>> products = () {
  final result = <Map<String, Object?>>[];
  var n = 0;
  for (final category in categories) {
    for (final name in _names[category.id]!) {
      n++;
      final id = 'p${n.toString().padLeft(2, '0')}';
      result.add({
        'id': id,
        'name': name,
        'category': category.id,
        'price': 149 + (n * 37) % 900,
        'unit': _units[category.id],
        'color': category.color,
        'badge': n % 7 == 0 ? '-20%' : null,
        'etaMinutes': 15 + (n * 7) % 40,
        'rating': 3 + (n % 3),
        'description':
            '$name from local growers and makers, picked up '
            'fresh every morning.',
      });
    }
  }
  return result;
}();
