/// The components of trama drawn with Material.
///
/// Register [materialComponents] in a `TramaWidgets` registry to render
/// every component of `basicCatalog` (from `package:trama`): the ones of
/// `package:trama_components/widgets.dart` plus the Material ones
/// (`filledButton`, `textField`, `checkbox`...), and every icon of
/// Material ([materialIcons]). It also brings `coreWidgets` of
/// `trama_flutter`: the built-in functions, `fetch`, the navigation,
/// `defer`, `hostSlot` and `builderChild`.
///
/// It implements the Material actions of `package:trama` ([materialActions]):
/// `showDialog` and `showModalBottomSheet` (the presenters `dialog` and
/// `modalBottomSheet`), `showSnackBar` (the presenter `snackBar`),
/// `hideCurrentSnackBar`, `removeCurrentSnackBar` and `clearSnackBars`, and
/// the pickers `showDatePicker`, `showDateRangePicker` and `showTimePicker`,
/// which use the `MaterialLocalizations` of the app (list the
/// `localizationsDelegates` of its languages).
///
/// A Flutter page opens a trama screen as a Material dialog or sheet with
/// [showTramaDialog] and [showTramaModalBottomSheet], through the same
/// presenters.
///
/// ```dart
/// import 'package:material_ui/material_ui.dart';
/// import 'package:trama_components/material.dart';
/// import 'package:trama_flutter/trama_flutter.dart';
///
/// final trama = TramaFlutter(
///   registry: (TramaWidgets()..use(materialComponents)).freeze(),
///   remote: const AssetSource('assets/trama'),
/// );
/// ```
///
/// The specs live in `package:trama`, so a screen exported against the
/// basic catalog opens with this library, with
/// `package:trama_components/widgets.dart` plus builders of your own, or
/// with your own design system only.
library;

export 'src/material/material_components.dart'
    show
        buttonStyleOf,
        inputDecorationOf,
        materialColorTokens,
        materialComponents,
        materialTextStyles;
export 'src/material/material_icons.g.dart' show materialIcons;
export 'src/material/material_presenters.dart'
    show
        materialActions,
        presentMaterialDialog,
        presentMaterialModalBottomSheet,
        presentMaterialSnackBar,
        showTramaDialog,
        showTramaModalBottomSheet;
