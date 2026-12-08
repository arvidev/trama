import 'package:test/test.dart';
import 'package:trama/testing.dart';
import 'package:trama/trama.dart';
import 'package:trama/widgets.dart' as dsl;

import 'support/inline_screen.dart';

final _confirmed = dsl.state<bool?>('confirmed', null);
final _day = dsl.state<String?>('day', null);

/// A screen that asks with a dialog, then picks a day.
final _screen = InlineScreen(
  id: 'shop/confirm',
  build: () {
    final ok = dsl.local<bool?>('ok');
    final picked = dsl.local<String?>('picked');
    return dsl.FilledButton(
      key: const dsl.Key('go'),
      onPressed:
          dsl.Do.showDialog(
                child: const dsl.Text('Sure?'),
                into: ok,
              )
              .then(dsl.Do.set(_confirmed, ok))
              .then(
                dsl.Do.showDatePicker(
                  firstDate: const .literal('2026-01-01'),
                  lastDate: const .literal('2026-12-31'),
                  into: picked,
                ),
              )
              .then(dsl.Do.set(_day, picked))
              .then(
                dsl.Do.showSnackBar(
                  const dsl.SnackBar(content: dsl.Text('Done')),
                ),
              ),
      child: const dsl.Text('Go'),
    );
  },
);

void main() {
  test(
    'a FakeNavigator answers the Material actions by presentation type',
    () async {
      final registry =
          (TramaRegistry<void>()
                ..use(coreFunctions)
                ..use(sdkActions)
                ..use(materialPresentations))
              .freeze();
      final navigator = FakeNavigator()
        ..answer('dialog', (_) => true)
        ..answer('datePicker', (_) => '2026-12-24');
      final errors = <TramaError>[];
      final session = TramaSession(
        document: TramaDocument.parse(_screen.toJson()),
        functions: registry.functions,
        actions: registry.actions,
        extensions: registry.extensions,
        onError: errors.add,
      );
      TramaNode? button;
      session.document.root.visit((node) {
        if (node.id == 'go') button = node;
      });
      await session.handle(
        button!.on['pressed']!,
        TramaSession.rootScope,
        context: navigator.context,
      );

      expect(errors, isEmpty);
      expect(navigator.pushed, ['dialog', 'datePicker', 'snackBar']);
      expect(session.read('confirmed'), isTrue);
      expect(session.read('day'), '2026-12-24');
    },
  );
}
