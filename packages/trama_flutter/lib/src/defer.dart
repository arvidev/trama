import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:trama_core/renderer.dart';

import 'component.dart';
import 'controller.dart';
import 'dev/hub.dart';
import 'dev/reload.dart';
import 'scope.dart';
import 'screen.dart';

/// Module of the `defer` component, part of the protocol. Already included
/// in `coreWidgets`; register it alone only in a registry that does not use
/// `coreWidgets`.
///
/// A `defer` node holds a part of the screen that comes later, from another
/// screen id (of any namespace), while its `placeholder` slot keeps the
/// space:
///
/// ```json
/// {"type": "defer", "source": "promo/banner", "params": {"slot": "home"},
///  "slots": {"placeholder": {"type": "circularProgressIndicator"}}}
/// ```
///
/// The `DeferResolver` of `TramaFlutter` loads it (by default from the
/// repository). The child screen gets its own state, follows the `env` of
/// the parent and navigates with the navigator of the parent. A new
/// `source` or new `params` (such as `params` that read `env`) load it
/// again; a part that failed loads again with
/// `TramaController.retryDeferred` of its screen.
void deferWidgets(TramaWidgets registry) =>
    registry.component(const ComponentDefinition(deferSpec, _buildDeferred));

Widget _buildDeferred(TramaContext c) => TramaDeferred(
  nodeId: c.id,
  source: c.string('source') ?? '',
  params: c.map('params') ?? const {},
  placeholder: c.slot('placeholder') ?? const SizedBox.shrink(),
  error: c.slot('error'),
);

/// Part of the screen loaded later. The placeholder holds the space until
/// the document arrives.
///
/// Uses the controller of the nearest [TramaView].
class TramaDeferred extends StatefulWidget {
  /// A deferred part of node [nodeId] loading [source] with [params].
  const TramaDeferred({
    super.key,
    required this.nodeId,
    required this.source,
    required this.params,
    required this.placeholder,
    this.error,
  });

  /// The id of the `defer` node, for errors.
  final String nodeId;

  /// What the `DeferResolver` loads, usually a screen id.
  final String source;

  /// The parameters of the child screen.
  final Map<String, Object?> params;

  /// Shown while loading.
  final Widget placeholder;

  /// Shown when loading fails; [placeholder] when `null`.
  final Widget? error;

  @override
  State<TramaDeferred> createState() => _TramaDeferredState();
}

class _TramaDeferredState extends State<TramaDeferred> {
  TramaController? _controller;
  TramaController? _child;
  StreamSubscription<DevChange>? _dev;
  bool _failed = false;
  int _generation = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = TramaControllerScope.maybeOf(context);
    if (controller == null) {
      throw FlutterError('"defer" must be inside a TramaView');
    }
    if (!identical(controller, _controller)) {
      _controller?.deferRetries.removeListener(_retry);
      _controller = controller;
      controller.deferRetries.addListener(_retry);
      _reload();
    }
    if (kDebugMode) _listenToDev();
  }

  /// Under `trama dev`: loads the part again when the server says its
  /// screen changed.
  void _listenToDev() {
    final hub = DevHub.instance;
    if (!hub.active) return;
    hub.track(
      context.getInheritedWidgetOfExactType<TramaScope>()?.trama.repository,
    );
    _dev ??= hub.changes.listen((change) {
      if (change.affects(widget.source)) unawaited(_devReload());
    });
  }

  Future<void> _devReload() async {
    final generation = _generation;
    final controller = _controller;
    if (controller == null) return;
    final TramaDocument document;
    try {
      document = await controller.session.loadDeferred(
        DeferRequest(widget.source, widget.params),
      );
    } catch (_) {
      // The part keeps what it shows; the next save tries again.
      return;
    }
    if (generation != _generation || !mounted) return;
    final child = _child;
    if (child != null && replaceKeepingState(child, document)) return;
    setState(() {
      _generation++;
      _child?.dispose();
      _failed = false;
      _child = controller.createChild(
        document,
        source: widget.source,
        params: widget.params,
      );
    });
  }

  void _retry() {
    if (_failed && mounted) setState(_reload);
  }

  @override
  void didUpdateWidget(TramaDeferred oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.source != widget.source ||
        !tramaEquals(oldWidget.params, widget.params)) {
      _reload();
    }
  }

  void _reload() {
    _child?.dispose();
    _child = null;
    _failed = false;
    unawaited(_load());
  }

  @override
  void dispose() {
    _generation++;
    unawaited(_dev?.cancel());
    _controller?.deferRetries.removeListener(_retry);
    _child?.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final generation = ++_generation;
    final controller = _controller!;
    try {
      final document = await controller.session.loadDeferred(
        DeferRequest(widget.source, widget.params),
      );
      if (generation != _generation) return;
      final child = controller.createChild(
        document,
        source: widget.source,
        params: widget.params,
      );
      setState(() => _child = child);
    } catch (error, stackTrace) {
      if (generation != _generation) return;
      controller.session.report(
        TramaError(
          kind: ErrorKind.defer,
          message: 'failed to load "${widget.source}": $error',
          nodeId: widget.nodeId,
          source: widget.source,
          cause: error,
          stackTrace: stackTrace,
        ),
      );
      setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final child = _child;
    if (child != null) return TramaView(controller: child);
    if (_failed) return widget.error ?? widget.placeholder;
    return widget.placeholder;
  }
}
