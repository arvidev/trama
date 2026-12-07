import 'package:example_screens_journey/screens/offer.dart' as offer;
import 'package:test/test.dart';
import 'package:trama/export.dart';

void main() {
  test('journey/offer exports without diagnostics and declares what the '
      'app relies on', () {
    final plan = ExportPlanner(base: basicCatalog).plan([
      ScreenEntry('lib/screens/offer.dart', () => offer.screen),
    ]);
    expect(plan.diagnostics, isEmpty, reason: plan.diagnostics.join('\n'));
    expect(plan.namespace, 'journey');
    expect(plan.manifest!.entry('journey/offer')!.params.keys, [
      'customer',
      'pricePerSeat',
    ]);
    final document = plan.screens.single.document;
    expect(document.functions.keys, ['total']);
    expect(document.actions.keys, ['changeSeats']);
  });
}
