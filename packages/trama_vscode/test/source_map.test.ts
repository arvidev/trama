import assert from 'node:assert/strict';
import * as path from 'node:path';
import { test } from 'node:test';

import { SourceMapIndex, parseSourceMap, sha256 } from '../src/source_map';
import { cartMap } from './fixtures';

const root = path.join(path.sep, 'work', 'shop_screens');
const cart = path.join(root, 'lib', 'cart.dart');
const helpers = path.join(root, 'lib', 'helpers.dart');


function index(): SourceMapIndex {
  const maps = new SourceMapIndex();
  maps.add(parseSourceMap(JSON.stringify(cartMap)), root);
  return maps;
}

test('parses a map of format 1 and refuses others', () => {
  const map = parseSourceMap(JSON.stringify(cartMap));
  assert.equal(map.screen, 'shop/cart');
  assert.deepEqual(map.locations['root.on.init[0]'], [
    { file: 'lib/cart.dart', line: 20, column: 9 },
  ]);
  assert.throws(() => parseSourceMap(JSON.stringify({ ...cartMap, map: 2 })));
  assert.throws(() => parseSourceMap('{"version": 3, "mappings": ""}'));
  assert.throws(() =>
    parseSourceMap(JSON.stringify({ ...cartMap, locations: { a: [['x', '1', 1]] } })),
  );
});

test('a line with steps is verified, with every location written there', () => {
  const [at88, at90] = index().verify(cart, [88, 90]);
  assert.deepEqual(at88, {
    verified: true,
    line: 88,
    locations: ['root.children[3].on.tap[1]'],
    screens: ['shop/cart'],
  });
  assert.equal(at90.verified, true);
  assert.deepEqual(at90.locations, ['root.children[3].on.tap[2]']);
});

test('an empty line moves to the next mapped line; after the last one it is unverified', () => {
  const [moved, after] = index().verify(cart, [85, 200]);
  assert.equal(moved.verified, true);
  assert.equal(moved.line, 88);
  assert.equal(after.verified, false);
  assert.equal(after.line, 200);
  assert.match(after.message ?? '', /no trama step/);
});

test('node entries do not verify lines; a helper line stands for its callers', () => {
  const maps = index();
  const [node] = maps.verify(cart, [71]);
  assert.equal(node.line, 88);
  const [helper] = maps.verify(helpers, [14]);
  assert.deepEqual(helper.locations, ['root.children[3].on.tap[1]']);
});

test('a file no map points to is not covered', () => {
  const maps = index();
  assert.equal(maps.covers(cart), true);
  assert.equal(maps.covers(path.join(root, 'lib', 'main.dart')), false);
  assert.equal(maps.covers(path.join(path.sep, 'elsewhere', 'lib', 'cart.dart')), false);
  const [line] = maps.verify(path.join(root, 'lib', 'main.dart'), [3]);
  assert.equal(line.verified, false);
});

test('a map written from another version of the file is out of date', () => {
  const maps = index();
  const [fresh] = maps.verify(cart, [88], sha256('cart v1'));
  assert.equal(fresh.message, undefined);
  const [stale] = maps.verify(cart, [88], sha256('cart v2'));
  assert.equal(stale.verified, true);
  assert.match(stale.message ?? '', /out of date; run the export/);
});

test('a newer map of the same screen replaces the older one', () => {
  const maps = index();
  maps.add(
    parseSourceMap(
      JSON.stringify({
        ...cartMap,
        hash: '7777',
        locations: { 'root.on.init[0]': [['lib/cart.dart', 30, 9]] },
      }),
    ),
    root,
  );
  assert.equal(maps.size, 1);
  assert.equal(maps.mapOf('shop/cart')?.hash, '7777');
  assert.equal(maps.verify(cart, [20])[0].line, 30);
  assert.equal(
    maps.absolutePath('shop/cart', { file: 'lib/cart.dart', line: 30, column: 9 }),
    cart,
  );
});

test('a base_sdui map points into a micro_sdui next to it', () => {
  const maps = new SourceMapIndex();
  maps.add(
    parseSourceMap(
      JSON.stringify({
        ...cartMap,
        screen: 'wallet/balance',
        locations: { 'root.on.init[0]': [['../wallet/lib/balance.dart', 12, 5]] },
      }),
    ),
    root,
  );
  const balance = path.join(root, '..', 'wallet', 'lib', 'balance.dart');
  const [line] = maps.verify(balance, [12]);
  assert.equal(line.verified, true);
  assert.deepEqual(line.screens, ['wallet/balance']);
  assert.equal(
    maps.absolutePath('wallet/balance', { file: '../wallet/lib/balance.dart', line: 12, column: 5 }),
    balance,
  );
});
