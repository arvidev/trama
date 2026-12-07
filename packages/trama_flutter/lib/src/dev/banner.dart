import 'package:flutter/widgets.dart';

import 'hub.dart';

/// [child] under a thin warning while an export of the screens of
/// [namespace] fails under `trama dev`: the screen shows the last good
/// version. Debug only; it needs no Material.
class DevBanner extends StatelessWidget {
  /// The warning over [child] for the problems of [namespace].
  const DevBanner({super.key, required this.namespace, required this.child});

  /// The namespace of the screen.
  final String? namespace;

  /// The screen.
  final Widget child;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: DevHub.instance.problems,
    builder: (context, _, child) {
      final problem = DevHub.instance.problemOf(namespace);
      return Stack(
        children: [
          child!,
          if (problem != null)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: _Warning(problem.message),
            ),
        ],
      );
    },
    child: child,
  );
}

class _Warning extends StatelessWidget {
  const _Warning(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: Semantics(
      container: true,
      liveRegion: true,
      child: ColoredBox(
        key: const ValueKey('trama-dev-banner'),
        color: const Color(0xFFFFD54F),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            8,
            4 + (MediaQuery.maybePaddingOf(context)?.top ?? 0),
            8,
            4,
          ),
          child: Text(
            'trama dev: $message. Showing the last good version.',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF000000),
              fontSize: 12,
              decoration: TextDecoration.none,
              fontWeight: FontWeight.normal,
            ),
          ),
        ),
      ),
    ),
  );
}
