import 'package:flutter/widgets.dart';
import 'package:trama/trama.dart';
import 'package:trama_flutter/trama_flutter.dart';

/// A minimal, self-contained example of `trama_flutter` with zero Material
/// dependency: register your own component builders on top of `coreWidgets`,
/// wire a `TramaFlutter` composition root and render a JSON screen with
/// `TramaScreen.document`.
final counterDocument = TramaDocument.parse({
  'sdui': 1,
  'id': 'demo/counter',
  'state': {'count': 0},
  'root': {
    'type': 'column',
    'mainAxisAlignment': 'center',
    'crossAxisAlignment': 'center',
    'spacing': 16,
    'children': [
      {
        'type': 'text',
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
          {'type': 'text', 'data': 'Increment'},
        ],
      },
    ],
  },
});

TramaWidgets buildRegistry() => TramaWidgets()
  ..use(coreWidgets)
  ..reserve(basicCatalog)
  ..component(
    ComponentDefinition(
      columnSpec,
      (c) => Column(
        mainAxisAlignment:
            TramaStyle.enumValue(
              MainAxisAlignment.values,
              c.value('mainAxisAlignment'),
            ) ??
            MainAxisAlignment.start,
        crossAxisAlignment:
            TramaStyle.enumValue(
              CrossAxisAlignment.values,
              c.value('crossAxisAlignment'),
            ) ??
            CrossAxisAlignment.center,
        spacing: c.number('spacing') ?? 0,
        children: c.children,
      ),
    ),
  )
  ..component(
    ComponentDefinition(
      textSpec,
      (c) => Text(
        c.string('data') ?? '',
        style: TramaValues(c.context).textStyle(c.value('style')),
      ),
    ),
  )
  ..component(
    ComponentDefinition(
      filledButtonSpec,
      (c) => GestureDetector(
        onTap: c.handler('pressed'),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          color: const Color(0xFF1565C0),
          child: DefaultTextStyle.merge(
            style: const TextStyle(color: Color(0xFFFFFFFF)),
            child: c.child ?? const SizedBox.shrink(),
          ),
        ),
      ),
    ),
  );

void main() {
  final trama = TramaFlutter(registry: buildRegistry().freeze());

  runApp(
    TramaScope(
      trama: trama,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: ColoredBox(
          color: const Color(0xFFFAFAFA),
          child: Center(child: TramaScreen.document(counterDocument)),
        ),
      ),
    ),
  );
}
