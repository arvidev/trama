import 'package:material_ui/material_ui.dart';
import 'package:trama_components/material.dart';
import 'package:trama_flutter/trama_flutter.dart';

/// The composition root of the base_app: the components every micro_sdui
/// may use and where their screens come from.
///
/// `assets/trama` holds one folder per namespace, all written by the
/// `trama export` of the base_sdui. Under `trama dev` (a debug build) the
/// screens come from the computer instead, and `lib/main_dev.dart` of
/// `trama link` builds them in the app; pass [screens] to read them from
/// somewhere else, such as a CDN or, in tests, a `MapSource`.
TramaFlutter buildTrama({TramaSource? screens}) => TramaFlutter(
  registry: (TramaWidgets()..use(materialComponents)).freeze(),
  remote: screens ?? TramaDev.sourceOr(const AssetSource('assets/trama')),
  pageRoute: (page, settings) =>
      MaterialPageRoute(settings: settings, builder: (_) => page),
);
