import 'package:material_ui/material_ui.dart';
import 'package:trama_components/material.dart';
import 'package:trama_flutter/trama_flutter.dart';

/// The composition root of the base app: the components every micro-app
/// may use and where their screens come from.
///
/// `assets/trama` holds one folder per namespace, each written by the
/// `trama export` of its micro-app. Under `trama dev` (a debug build) the
/// screens come from the computer instead; pass [screens] to read them
/// from somewhere else, such as a CDN or, in tests, a `MapSource`.
TramaFlutter buildTrama({TramaSource? screens}) => TramaFlutter(
  registry: (TramaWidgets()..use(materialComponents)).freeze(),
  remote: screens ?? TramaDev.sourceOr(const AssetSource('assets/trama')),
  pageRoute: (page, settings) =>
      MaterialPageRoute(settings: settings, builder: (_) => page),
);
