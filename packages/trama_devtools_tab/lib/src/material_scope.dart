import 'package:devtools_extensions/devtools_extensions.dart'
    show extensionManager;
import 'package:material_ui/material_ui.dart';

/// What the widgets of `material_ui` need above them, inside the
/// `MaterialApp` of `package:flutter/material.dart` that `DevToolsExtension`
/// builds: their own [MaterialLocalizations] (a `TabBar` throws without
/// them, and a release build only shows a grey box), a [Theme] with the
/// brightness DevTools chose and a [Material] for ink and list tiles. The
/// two packages have separate classes, so the ones DevTools provides are
/// not found.
class MaterialUiScope extends StatelessWidget {
  /// Puts [child] under the `material_ui` ancestors.
  const MaterialUiScope({super.key, required this.child});

  /// The tab.
  final Widget child;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: extensionManager.darkThemeEnabled,
    builder: (context, dark, _) =>
        _scope(dark ? Brightness.dark : Brightness.light),
  );

  Widget _scope(Brightness brightness) {
    final theme = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF2E7D32),
        brightness: brightness,
      ),
    );
    return Localizations(
      locale: const Locale('en', 'US'),
      delegates: const [
        DefaultMaterialLocalizations.delegate,
        DefaultWidgetsLocalizations.delegate,
      ],
      child: Theme(
        data: theme,
        child: Material(color: theme.colorScheme.surface, child: child),
      ),
    );
  }
}
