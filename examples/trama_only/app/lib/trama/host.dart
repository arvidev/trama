import 'package:material_ui/material_ui.dart';
import 'package:trama_components/material.dart';
import 'package:trama_flutter/trama_flutter.dart';

/// The composition root: what the screens may use and where they come
/// from. `trama capabilities` calls it to write what this build opens.
///
/// The screens are the export of `../screens` in `assets/trama`. Under
/// `trama dev` (a debug build) they come from the computer instead; pass
/// [screens] to read them from somewhere else, such as a CDN or, in tests,
/// a `MapSource`.
TramaFlutter buildTrama({TramaSource? screens}) => TramaFlutter(
  registry: (TramaWidgets()..use(materialComponents)).freeze(),
  remote: screens ?? TramaDev.sourceOr(const AssetSource('assets/trama')),
  pageRoute: (page, settings) =>
      MaterialPageRoute(settings: settings, builder: (_) => page),
);
