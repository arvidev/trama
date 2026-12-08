import 'dart:io';

import 'package:trama_core/renderer.dart';

const _writes = 200000;
const _runs = 20000;
const _rounds = 7;

TramaSession _session() => TramaSession(
  document: TramaDocument.parse({
    'sdui': 1,
    'state': {'n': 0, 'total': 0},
    'root': {'type': 'box'},
    'actions': {
      'sum': [
        {
          'do': 'app.double',
          'v': {r'$': 'n'},
          'as': 'r',
        },
        {
          'do': 'set',
          'path': 'total',
          'value': {r'$': 'total + r'},
        },
      ],
    },
  }),
  actions: tramaActions({
    'app.double': ActionDefinition(
      const ActionSpec('app.double'),
      (call) => (call['v']! as num) * 2,
    ),
  }),
);

Future<void> main() async {
  final session = _session();
  var notified = 0;
  session.subscribe(const [
    ['state', 'n'],
  ], () => notified++);

  _report('state write with one subscription', _writes, () {
    for (var i = 0; i < _writes; i++) {
      session.write('n', i);
    }
  });
  if (notified == 0) throw StateError('nobody was notified');

  await _reportAsync('named action run (call + set)', _runs, () async {
    for (var i = 0; i < _runs; i++) {
      await session.run('sum');
    }
  });
}

void _report(String name, int count, void Function() body) {
  body();
  final times = <int>[];
  for (var round = 0; round < _rounds; round++) {
    final watch = Stopwatch()..start();
    body();
    times.add(watch.elapsedMicroseconds);
  }
  _print(name, count, times);
}

Future<void> _reportAsync(
  String name,
  int count,
  Future<void> Function() body,
) async {
  await body();
  final times = <int>[];
  for (var round = 0; round < _rounds; round++) {
    final watch = Stopwatch()..start();
    await body();
    times.add(watch.elapsedMicroseconds);
  }
  _print(name, count, times);
}

void _print(String name, int count, List<int> times) {
  times.sort();
  final median = times[times.length ~/ 2];
  stdout.writeln(
    '$name: $count runs; '
    'median ${(median / 1000).toStringAsFixed(1)} ms '
    '(${(median * 1000 / count).toStringAsFixed(0)} ns/run), '
    'best ${(times.first / 1000).toStringAsFixed(1)} ms',
  );
}
