// The source map of the tests: the screen `shop/cart` of `shop_screens`.

import { sha256 } from '../src/source_map';

export const cartMap = {
  map: 1,
  screen: 'shop/cart',
  hash: '6cd8',
  package: 'shop_screens',
  sourceHash: { 'lib/screens/cart.dart': sha256('cart v1') },
  locations: {
    'root.on.init[0]': [['lib/screens/cart.dart', 20, 9]],
    'root.children[3].on.tap[1]': [
      ['lib/screens/helpers.dart', 14, 3],
      ['lib/screens/cart.dart', 88, 9],
    ],
    'root.children[3].on.tap[2]': [['lib/screens/cart.dart', 90, 9]],
    '@node:checkout': [['lib/screens/cart.dart', 71, 7]],
  },
};
