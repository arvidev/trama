import 'dart:io';

import 'package:trama_core/renderer.dart';

const _iterations = 1000000;
const _rounds = 7;

void main() {
  final session = TramaSession(
    document: TramaDocument.parse({
      'sdui': 1,
      'state': {
        'a': {
          'b': [for (var i = 0; i < 10; i++) i],
        },
      },
      'root': {'type': 'box'},
    }),
    functions: {'f': (args) => (args[0]! as num) * 2},
  );
  final expr = TramaExpr.parse('a.b[i] + f(x)');
  final scope = TramaSession.rootScope.child({'i': 3, 'x': 2});
  if (session.evaluate(expr, scope) != 7) {
    throw StateError('unexpected result');
  }

  _report('a.b[i] + f(x), without tracker', () {
    for (var i = 0; i < _iterations; i++) {
      session.evaluate(expr, scope);
    }
  });
  _report('a.b[i] + f(x), with a tracker per evaluation', () {
    for (var i = 0; i < _iterations; i++) {
      session.evaluate(expr, scope, tracker: Tracker());
    }
  });
}

void _report(String name, void Function() body) {
  body();
  final times = <int>[];
  for (var round = 0; round < _rounds; round++) {
    final watch = Stopwatch()..start();
    body();
    times.add(watch.elapsedMicroseconds);
  }
  times.sort();
  final median = times[times.length ~/ 2];
  stdout.writeln(
    '$name: $_iterations evaluations; '
    'median ${(median / 1000).toStringAsFixed(1)} ms '
    '(${(median * 1000 / _iterations).toStringAsFixed(1)} ns/evaluation), '
    'best ${(times.first / 1000).toStringAsFixed(1)} ms',
  );
}
