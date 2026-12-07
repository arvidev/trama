import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';
import 'package:trama_components/material.dart';

final counter = TramaDocument.parse({
  'sdui': 1,
  'id': 'demo/counter',
  'state': {'count': 0},
  'root': {
    'type': 'column',
    'mainAxisAlignment': 'center',
    'crossAxisAlignment': 'stretch',
    'spacing': 16,
    'children': [
      {
        'type': 'text',
        'textAlign': 'center',
        'data': {r'$': r"'Tapped ${count} times'"},
        'style': {'fontSize': 24},
      },
      {
        'type': 'filledButton',
        'on': {
          'pressed': [
            {
              'do': 'set',
              'path': 'count',
              'value': {r'$': 'count + 1'},
            },
          ],
        },
        'children': [
          {'type': 'text', 'data': 'Tap me'},
        ],
      },
    ],
  },
});

void main() {
  final trama = TramaFlutter(
    registry: (TramaWidgets()..use(materialComponents)).freeze(),
  );
  runApp(
    TramaScope(
      trama: trama,
      child: MaterialApp(
        home: Scaffold(
          appBar: AppBar(title: const Text('trama_components')),
          body: Center(child: TramaScreen.document(counter)),
        ),
      ),
    ),
  );
}
