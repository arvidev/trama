/// Flutter renderer for trama, a Server-Driven UI SDK.
///
/// trama screens are JSON documents (usually written in Dart with the DSL
/// of `package:trama/widgets.dart` and exported to a CDN). This library
/// shows them with the widgets your app registers:
///
/// ```text
/// TramaFlutter (registry, repository, env, pages...)    built once in main
///   └─ TramaScope                                        InheritedWidget
///        └─ TramaScreen('shop/home')                     loads by id
///             └─ TramaRepository → TramaDocument         remote, cache, bundled
///                  └─ TramaController (TramaSession)     state, actions
///                       └─ TramaView                     one widget per node
///                            └─ TramaBuilder.build(node, TramaBuildScope)
/// ```
///
/// - [TramaWidgets]: the registry of components, actions, functions,
///   services and extensions; [coreWidgets] is its design-free base module.
/// - [TramaFlutter] + [TramaScope]: the immutable composition root.
/// - [TramaScreen], [TramaPage], [openTramaScreen], [TramaView] +
///   [TramaController]: the four ways to show a screen;
///   [showTramaGeneralDialog] and [presentTramaScreen] show one as a
///   dialog or sheet.
/// - Hybrid pages: [TramaController] reads, writes and `watch`es the state,
///   hears `events` and `call`s methods of nodes; [TramaSharedScope] with a
///   [TramaSharedState] lets fragments of one page share state; the
///   `hostSlots` of [TramaScreen] and [TramaView] put native widgets in the
///   `hostSlot` nodes of the screen.
/// - [FlutterNavigator]: the navigation actions (`push`, `pop`,
///   `popUntil`, `showGeneralDialog`...) over the Flutter `Navigator`, both
///   ways between trama screens and Flutter routes; [TramaPresenter]s show
///   dialogs and sheets.
/// - [TramaBuilder] with [TramaBuildScope] (and [TramaChildren],
///   [TramaBinding], [TramaTemplate], [TramaStyle]): what draws a
///   component written as a class, registered with
///   `registry.node(X.fromJson, const XBuilder())`.
/// - [AssetSource]: screens shipped as assets; [TramaDev.sourceOr]: the
///   screens of `trama dev` while you edit them, in debug.
///
/// ```dart
/// import 'package:material_ui/material_ui.dart';
/// import 'package:trama_components/material.dart';
/// import 'package:trama_flutter/trama_flutter.dart';
///
/// void main() {
///   final trama = TramaFlutter(
///     registry: (TramaWidgets()..use(materialComponents)).freeze(),
///     remote: const AssetSource('assets/trama'),
///   );
///   runApp(TramaScope(
///     trama: trama,
///     child: const MaterialApp(home: Scaffold(body: TramaScreen('demo/home'))),
///   ));
/// }
/// ```
///
/// It depends only on `flutter/widgets.dart` and `package:trama_core`; the
/// component contracts live in `package:trama` and their builders (with and
/// without Material) in `package:trama_components`. This library
/// re-exports `package:trama_core/trama.dart`.
library;

export 'package:trama_core/trama.dart';

export 'src/asset_source.dart' show AssetSource;
export 'src/component.dart'
    show TramaBinding, TramaChildren, TramaConfig, TramaTemplate, TramaWidgets;
export 'src/controller.dart'
    show
        ErrorBuilder,
        FlutterActionCall,
        FlutterActionContext,
        TramaController,
        UnknownBuilder;
export 'src/core_widgets.dart' show coreWidgets;
export 'src/defer.dart' show deferWidgets;
export 'src/dev/dev.dart' show TramaDev;
export 'src/feed.dart'
    show FeedPlaceholder, FeedPlaceholderBuilder, basicFeedPlaceholder;
export 'src/hybrid.dart'
    show TramaSharedScope, TramaSharedStateWatch, hostSlotWidgets;
export 'src/inspector.dart'
    show
        TramaInspector,
        TramaInspectorEntry,
        TramaInspectorObserver,
        TramaInspectorOverlay;
export 'src/nodes.dart'
    show
        TramaBuildScope,
        TramaBuilder,
        TramaComponent,
        TramaComponents,
        TramaItem;
export 'src/presentation.dart'
    show TramaPresentation, TramaPresenter, presentGeneralDialog;
export 'src/scope.dart'
    show
        TramaFlutter,
        TramaNavigatorBuilder,
        TramaPageBuilder,
        TramaPageRouteBuilder,
        TramaRouteResolver,
        TramaScope;
export 'src/screen.dart'
    show
        FlutterNavigator,
        TramaFlutterRoutes,
        TramaPage,
        TramaScreen,
        TramaView,
        openTramaScreen,
        presentTramaScreen,
        showTramaGeneralDialog;
export 'src/style.dart' show TramaStyle, TramaValues;
export 'src/theme.dart' show TramaTheme;
