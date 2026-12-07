import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:trama_flutter/src/devtools/agent.dart';
import 'package:trama_flutter/testing.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'support/plain_widgets.dart';

void main() {
  testWidgets('a tool pauses and resumes from outside the test zone', (
    tester,
  ) async {
    TramaDevToolsAgent.reset();
    final t = await pumpTramaScreen(
      tester,
      {
        'sdui': 1,
        'id': 'x/y',
        'state': {'a': 0, 'b': 0, 'c': 0},
        'root': {
          'type': 'filledButton',
          'id': 'go',
          'on': {
            'pressed': [
              {'do': 'set', 'path': 'a', 'value': 1},
              {'do': 'fetch', 'service': 'api', 'path': '/x', 'as': 'r'},
              {'do': 'set', 'path': 'b', 'value': 1},
              {'do': 'set', 'path': 'c', 'value': 1},
            ],
          },
          'children': [
            {'type': 'text', 'data': 'go'},
          ],
        },
      },
      components: plainWidgets,
      services: {
        const ServiceSpec('api'): FakeService()
          ..replyJson('GET', '/x', 200, {'ok': true}),
      },
    );
    final agent = TramaDevToolsAgent.instance!;
    // The tool (VS Code, DevTools) talks through the VM service: outside
    // the fake zone of the test.
    Zone.root.run(() {
      agent
        ..handle('hello', const {})
        ..handle('setBreakpoints', {
          'breakpoints': jsonEncode([
            {'id': 'b', 'kind': 'action', 'location': 'root.on.pressed[2]'},
          ]),
        });
      Timer(const Duration(milliseconds: 50), () {
        agent.handle('resume', {'mode': 'continue'});
      });
    });
    await t.tap('go');
    expect(t.read('a'), 1);
    expect(t.read('b'), 1);
    expect(t.read('c'), 1);
    TramaDevToolsAgent.reset();
  });
}
