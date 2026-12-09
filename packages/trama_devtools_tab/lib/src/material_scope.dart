import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

/// What the widgets of `material_ui` need above them, inside the
/// `MaterialApp` of `package:flutter/material.dart` that `DevToolsExtension`
/// builds. The two packages have separate classes, so the localizations,
/// the theme and the navigator DevTools provides are not found: a `TabBar`
/// throws without [MaterialLocalizations], and a dropdown pushes its menu
/// on the navigator of DevTools, outside of these ancestors (a release
/// build only shows a grey box).
///
/// So the tab runs in a `MaterialApp` of `material_ui` of its own: its
/// localizations, a [Theme] with the brightness DevTools chose, a
/// [Material] for ink and list tiles, and a navigator whose routes (menus,
/// dialogs) stay under all of them.
class MaterialUiScope extends StatelessWidget {
  /// Puts [child] under the `material_ui` ancestors; [dark] gives whether
  /// DevTools shows its dark theme (`() => extensionManager.darkThemeEnabled`,
  /// read when this builds: below `DevToolsExtension`, which sets it up).
  const MaterialUiScope({super.key, required this.child, this.dark});

  /// The tab.
  final Widget child;

  /// Whether the theme is dark; light without it.
  final ValueListenable<bool> Function()? dark;

  @override
  Widget build(BuildContext context) {
    final dark = this.dark;
    if (dark == null) return _app(Brightness.light);
    return ValueListenableBuilder<bool>(
      valueListenable: dark(),
      builder: (context, value, _) =>
          _app(value ? Brightness.dark : Brightness.light),
    );
  }

  Widget _app(Brightness brightness) {
    final theme = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF2E7D32),
        brightness: brightness,
      ),
    );
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: theme,
      home: Material(color: theme.colorScheme.surface, child: child),
    );
  }
}
