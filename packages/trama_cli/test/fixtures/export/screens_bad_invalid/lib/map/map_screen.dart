import 'package:trama/widgets.dart';

/// A component that no catalog lists: the export refuses it.
final class MapView extends TramaWidget {
  const MapView();

  @override
  String get type => 'invalid.map';

  @override
  void encode(NodeWriter w) {}
}

final class MapScreen extends Screen {
  MapScreen() : super('invalid/map');

  @override
  Widget build() => const Column(children: [Text('Map'), MapView()]);
}
