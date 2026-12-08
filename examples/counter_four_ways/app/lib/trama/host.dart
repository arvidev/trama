import 'package:counter_four_ways_contracts/contracts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trama_components/material.dart';
import 'package:trama_flutter/trama_flutter.dart';

import '../counter/counter_panel_builder.dart';

/// The composition root: the components the screens may use (Material,
/// plus the [CounterPanel] of the app) and where the screens come from.
///
/// The screens are the export of `../screens` in `assets/trama`. Under
/// `trama dev` (a debug build) they come from the computer instead; pass
/// [screens] to read them from somewhere else, such as a CDN or, in tests,
/// a `MapSource`.
TramaFlutter buildTrama({TramaSource? screens}) => TramaFlutter(
  registry:
      (TramaWidgets()
            ..use(materialComponents)
            ..node(CounterPanel.fromJson, const CounterPanelBuilder()))
          .freeze(),
  remote: screens ?? TramaDev.sourceOr(const AssetSource('assets/trama')),
  pageRoute: (page, settings) =>
      MaterialPageRoute(settings: settings, builder: (_) => page),
);
