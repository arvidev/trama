import 'package:trama/trama.dart';
import 'package:trama/widgets.dart';

import 'screens/detail.dart';
import 'screens/list.dart';

const api = ServiceSpec('v3.api', version: 2);

final class NoTitle implements TramaValidator {
  const NoTitle();

  @override
  List<TramaIssue> validate(TramaDocument document, TramaCatalog catalog) => [
    if (document.root.id.startsWith('@'))
      TramaIssue(
        'no-id',
        'root',
        'the root of ${document.id} has no Key',
        severity: Severity.warning,
      ),
  ];
}

final class V3Module extends TramaModule {
  @override
  String get namespace => 'v3';

  @override
  TramaCatalog get catalog => TramaCatalog(services: const [api]);

  @override
  List<TramaValidator> get validators => const [NoTitle()];

  @override
  List<Screen> get screens => [ListScreen(), DetailScreen()];
}
