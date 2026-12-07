import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';

import '../host.dart';

/// A native page around the `shop/catalog` screen: its app bar button sends
/// `refresh` to the screen with `controller.dispatch`, which runs the
/// `on.refresh` handler of the document. In debug builds the `trama` pill of
/// [TramaInspectorOverlay] opens how the screen loaded, what ran and its
/// state; release builds do not have it.
class CatalogPage extends StatefulWidget {
  /// Creates the page.
  const CatalogPage({super.key});

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

/// Holds the controller that `TramaScreen.onController` hands over, so the
/// app bar can talk to the screen.
class _CatalogPageState extends State<CatalogPage> {
  /// The controller of `shop/catalog`; `null` until the screen opens.
  TramaController? _controller;

  @override
  Widget build(BuildContext context) => ScreenFrame(
    title: 'Catalog',
    actions: [
      IconButton(
        key: const Key('refresh'),
        tooltip: 'Refresh',
        icon: const Icon(Icons.refresh),
        onPressed: _controller == null
            ? null
            : () => _controller!.dispatch('refresh'),
      ),
    ],
    child: TramaInspectorOverlay(
      controller: _controller,
      child: TramaScreen(
        'shop/catalog',
        onController: (controller) => setState(() => _controller = controller),
      ),
    ),
  );
}
