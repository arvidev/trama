// The integration tests of Tramarket, on a device or simulator against the
// Docker server (see ../../run.sh). One file, so the app is built and
// installed once.
import 'package:integration_test/integration_test.dart';

import 'scenarios/flows.dart';
import 'scenarios/loading.dart';
import 'scenarios/redaction.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  loadingScenarios();
  flowScenarios();
  redactionScenarios();
}
