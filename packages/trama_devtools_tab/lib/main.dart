import 'package:devtools_extensions/devtools_extensions.dart';
import 'package:material_ui/material_ui.dart';

import 'src/client.dart';
import 'src/material_scope.dart';
import 'src/tab.dart';

/// Runs the trama tab inside DevTools. Run it alone, with a fake DevTools
/// around it, with
/// `flutter run -d chrome --dart-define=use_simulated_environment=true`.
void main() => runApp(
  DevToolsExtension(
    child: MaterialUiScope(
      dark: () => extensionManager.darkThemeEnabled,
      child: TramaTab(
        client: const ServiceTabClient(),
        opener: DtdSourceOpener(),
      ),
    ),
  ),
);
