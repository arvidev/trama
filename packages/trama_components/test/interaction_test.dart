import 'package:flutter/gestures.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trama_flutter/trama_flutter.dart';

import 'support/harness.dart';

Map<String, Object?> _box(String text) => {
  'type': 'sizedBox',
  'width': 100,
  'height': 100,
  'children': [label(text)],
};

const _radio = ComponentSpec(
  't.radio',
  props: {'value': Prop(PropType.any)},
);

Widget _buildRadio(TramaContext c) {
  final value = c.value('value');
  return Builder(
    builder: (context) {
      final group = RadioGroup.maybeOf<Object?>(context);
      return GestureDetector(
        onTap: () => group?.onChanged(value),
        child: Text('${group?.groupValue == value ? '(x)' : '( )'} $value'),
      );
    },
  );
}

void main() {
  testWidgets('gestureDetector: eventos com os detalhes em event', (
    tester,
  ) async {
    final screen = await plain(
      tester,
      {
        'type': 'column',
        'children': [
          {
            'type': 'gestureDetector',
            'behavior': 'opaque',
            'supportedDevices': ['touch'],
            'on': {
              'tapDown': [set('down', expr('event'))],
              'tapUp': [set('up', expr('event.localPosition'))],
              'longPressStart': [set('long', expr('event.localPosition'))],
              'doubleTap': [set('double', true)],
            },
            'children': [_box('tap')],
          },
          {
            'type': 'gestureDetector',
            'dragStartBehavior': 'down',
            'on': {
              'panUpdate': [
                set('dx', expr('dx + event.delta[0]')),
              ],
              'panEnd': [set('ended', true)],
            },
            'children': [_box('pan')],
          },
        ],
      },
      state: {
        'down': null,
        'up': null,
        'long': null,
        'double': false,
        'dx': 0,
        'ended': false,
      },
    );
    final detector = all<GestureDetector>(tester).first;
    expect(detector.behavior, HitTestBehavior.opaque);
    expect(detector.supportedDevices, {PointerDeviceKind.touch});
    expect(
      all<GestureDetector>(tester)[1].dragStartBehavior,
      DragStartBehavior.down,
    );

    final origin = tester.getTopLeft(find.text('tap'));
    await tester.tapAt(origin + const Offset(10, 20));
    await tester.pump(const Duration(milliseconds: 500));
    final down = screen.read('down')! as Map;
    expect(down['localPosition'], [10, 20]);
    expect(down['kind'], 'touch');
    expect(screen.read('up'), [10, 20]);

    await tester.longPressAt(origin + const Offset(5, 5));
    await tester.pump();
    expect(screen.read('long'), [5, 5]);

    await tester.tap(find.text('tap'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.text('tap'));
    await tester.pumpAndSettle();
    expect(screen.read('double'), isTrue);

    await tester.drag(
      find.text('pan'),
      const Offset(60, 0),
      touchSlopX: 0,
      touchSlopY: 0,
    );
    await tester.pumpAndSettle();
    expect(screen.read('dx'), closeTo(60, 0.01));
    expect(screen.read('ended'), isTrue);
  });

  testWidgets('popScope: canPop e popInvokedWithResult', (tester) async {
    final screen = await plain(
      tester,
      {
        'type': 'popScope',
        'canPop': expr('!dirty'),
        'on': {
          'popInvokedWithResult': [
            set('tries', expr('tries + 1')),
            set('last', expr('event.didPop')),
          ],
        },
        'children': [label('page')],
      },
      state: {'dirty': true, 'tries': 0, 'last': null},
    );
    PopScope<Object?> scope() => tester.widget<PopScope<Object?>>(
      find
          .ancestor(
            of: find.text('page'),
            matching: find.byType(PopScope<Object?>),
          )
          .first,
    );
    expect(scope().canPop, isFalse);
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    await navigator.maybePop();
    await tester.pump();
    expect(screen.read('tries'), 1);
    expect(screen.read('last'), isFalse);
    expect(find.text('page'), findsOneWidget);
    screen.controller.write('dirty', false);
    await tester.pump();
    expect(scope().canPop, isTrue);
  });

  testWidgets('semantics: props novas e ações', (tester) async {
    final handle = tester.ensureSemantics();
    final screen = await plain(
      tester,
      {
        'type': 'semantics',
        'container': true,
        'label': 'Volume',
        'value': expr("'' + volume"),
        'increasedValue': expr("'' + (volume + 1)"),
        'slider': true,
        'headingLevel': 2,
        'header': true,
        'link': true,
        'linkUrl': 'https://example.com',
        'identifier': 'volume',
        'sortKey': 1,
        'role': 'slider',
        'minValue': '0',
        'maxValue': '10',
        'validationResult': 'invalid',
        'localeForSubtree': 'pt-BR',
        'onTapHint': 'mudar',
        'controlsNodes': ['other'],
        'on': {
          'increase': [set('volume', expr('volume + 1'))],
          'tap': [set('tapped', true)],
          'setText': [set('text', expr('event'))],
        },
        'children': [_box('vol')],
      },
      state: {'volume': 3, 'tapped': false, 'text': ''},
    );
    final semantics = all<Semantics>(tester).firstWhere(
      (widget) => widget.properties.label == 'Volume',
    );
    final properties = semantics.properties;
    expect(properties.headingLevel, 2);
    expect(properties.linkUrl, Uri.parse('https://example.com'));
    expect(properties.identifier, 'volume');
    expect((properties.sortKey! as OrdinalSortKey).order, 1);
    expect(properties.role, SemanticsRole.slider);
    expect(properties.validationResult, SemanticsValidationResult.invalid);
    expect(semantics.localeForSubtree, const Locale('pt', 'BR'));
    expect(properties.hintOverrides?.onTapHint, 'mudar');
    expect(properties.controlsNodes, {'other'});
    expect(properties.increasedValue, '4');
    expect([properties.minValue, properties.maxValue], ['0', '10']);

    final volume = find.semantics.byLabel('Volume');
    tester.semantics.increase(volume);
    await tester.pump();
    expect(screen.read('volume'), 4);
    tester.semantics.tap(volume);
    await tester.pump();
    expect(screen.read('tapped'), isTrue);
    handle.dispose();
  });

  testWidgets('radioGroup: bind e changed com os rádios abaixo', (
    tester,
  ) async {
    final screen = await plain(
      tester,
      {
        'type': 'radioGroup',
        'bind': 'plan',
        'on': {
          'changed': [set('picked', expr('event'))],
        },
        'children': [
          {
            'type': 'column',
            'children': [
              {'type': 't.radio', 'value': 'monthly'},
              {'type': 't.radio', 'value': 'yearly'},
            ],
          },
        ],
      },
      state: {'plan': 'monthly', 'picked': null},
      setup: (registry) =>
          registry.component(const ComponentDefinition(_radio, _buildRadio)),
    );
    expect(find.text('(x) monthly'), findsOneWidget);
    await tester.tap(find.text('( ) yearly'));
    await tester.pump();
    expect(screen.read('plan'), 'yearly');
    expect(screen.read('picked'), 'yearly');
    expect(find.text('(x) yearly'), findsOneWidget);
  });
}
