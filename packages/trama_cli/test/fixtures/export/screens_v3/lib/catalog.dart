import 'package:trama/trama.dart';

const api = ServiceSpec('v3.api', version: 2);

final catalog = TramaCatalog(services: const [api]);

final class SemTitulo implements TramaValidator {
  const SemTitulo();

  @override
  List<TramaIssue> validate(TramaDocument document, TramaCatalog catalog) => [
    if (document.root.id.startsWith('@'))
      TramaIssue(
        'sem-id',
        'root',
        'a raiz de ${document.id} não tem Key',
        severity: Severity.warning,
      ),
  ];
}

final validators = <TramaValidator>[const SemTitulo()];
