import 'dart:io';

import 'package:trama_core/renderer.dart';

const _items = 1000;
const _warmup = 30;
const _rounds = 200;

void main() {
  final session = TramaSession(
    document: TramaDocument.parse({
      'sdui': 1,
      'state': {
        'items': [
          for (var i = 0; i < _items; i++)
            {'id': i, 'name': 'item $i', 'price': i % 7, 'done': i % 10 == 0},
        ],
      },
      'root': {
        'type': 'column',
        'children': [
          {
            'type': 'text',
            'for': {'each': 'items', 'as': 'item', 'key': 'item.id'},
            'if': '!item.done',
            'text': {r'$': r"'${item.name}: ${item.price * 2}'"},
            'color': {r'$': "item.price > 3 ? '#FF0000' : '#00FF00'"},
            'size': 14,
          },
        ],
      },
    }),
  );
  final children = session.document.root.children;

  var count = 0;
  void pass() {
    final entries = expandNodes(
      session,
      children,
      TramaSession.rootScope,
      Tracker(),
    );
    for (final entry in entries) {
      final tracker = Tracker();
      for (final value in entry.node.props.values) {
        session.resolve(
          value,
          entry.scope,
          tracker: tracker,
          nodeId: entry.node.id,
        );
      }
      tracker.close();
    }
    count = entries.length;
  }

  for (var i = 0; i < _warmup; i++) {
    pass();
  }
  if (count != 900) throw StateError('expected 900 items, got $count');

  final times = <int>[];
  for (var round = 0; round < _rounds; round++) {
    final watch = Stopwatch()..start();
    pass();
    times.add(watch.elapsedMicroseconds);
  }
  times.sort();
  final median = times[times.length ~/ 2];
  stdout.writeln(
    'list of $_items items (for + if + key + 3 props), expansion and evaluation: '
    'median ${(median / 1000).toStringAsFixed(2)} ms '
    '(${(median / _items).toStringAsFixed(2)} us/item), '
    'best ${(times.first / 1000).toStringAsFixed(2)} ms, '
    '$_rounds rounds',
  );
}
