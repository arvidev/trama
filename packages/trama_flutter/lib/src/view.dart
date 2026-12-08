import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'package:trama_core/renderer.dart';

import 'component.dart';
import 'controller.dart';
import 'devtools/agent.dart';
import 'devtools/guard.dart';

/// The widget cache and the subscription of a widget that shows nodes:
/// the view of a screen and the view of each node. Not exported.
mixin NodeViewHost<T extends StatefulWidget> on State<T> {
  Subscription? _subscription;
  Map<String, TramaNodeView> _cache = {};
  Map<String, TramaNodeView> _previous = {};

  /// The controller of the screen shown.
  TramaController get controller;

  /// Runs [body] with a fresh [Tracker] and subscribes to what it read;
  /// a write to any of it rebuilds this widget.
  Widget tracked(Widget Function(Tracker tracker) body) {
    final tracker = Tracker();
    _previous = _cache;
    _cache = {};
    try {
      return body(tracker);
    } finally {
      tracker.close();
      if (tramaDevToolsEnabled) {
        TramaDevToolsAgent.instance?.built(
          this,
          controller.session,
          switch (widget) {
            TramaNodeView(:final node, :final scope) => (node, scope),
            _ => null,
          },
          tracker.deps,
        );
      }
      _subscription?.cancel();
      _subscription = tracker.deps.isEmpty
          ? null
          : controller.session.subscribe(tracker.deps, _invalidate);
    }
  }

  /// The widget of [entry], reused from the previous build when its node
  /// and scope did not change.
  Widget widgetForEntry(NodeInstance entry) {
    final cached = _cache[entry.key] ?? _previous[entry.key];
    final TramaNodeView view;
    if (cached != null &&
        identical(cached.controller, controller) &&
        identical(cached.node, entry.node) &&
        cached.scope == entry.scope) {
      view = cached;
    } else {
      view = TramaNodeView(
        key: ValueKey<String>(entry.key),
        controller: controller,
        node: entry.node,
        scope: entry.scope,
      );
    }
    _cache[entry.key] = view;
    return view;
  }

  /// The widget of the first of [entries], or an empty box.
  Widget singleWidget(List<NodeInstance> entries) =>
      entries.isEmpty ? const SizedBox.shrink() : widgetForEntry(entries.first);

  void _invalidate() {
    if (!mounted) return;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    } else {
      setState(() {});
    }
  }

  /// Cancels the subscription of the last build.
  void cancelSubscription() {
    _subscription?.cancel();
    _subscription = null;
  }

  @override
  void reassemble() {
    super.reassemble();
    if (tramaDevToolsEnabled) TramaDevToolsAgent.instance?.reassembled();
  }

  @override
  void dispose() {
    cancelSubscription();
    super.dispose();
  }
}

/// A node of the document in the widget tree. Rebuilds only when what it
/// read changes.
class TramaNodeView extends StatefulWidget {
  /// The view of [node] of [controller] in [scope].
  const TramaNodeView({
    super.key,
    required this.controller,
    required this.node,
    required this.scope,
  });

  /// The controller of the screen.
  final TramaController controller;

  /// The node of the document.
  final TramaNode node;

  /// The locals visible to the node.
  final Scope scope;

  @override
  State<TramaNodeView> createState() => _TramaNodeViewState();
}

class _TramaNodeViewState extends State<TramaNodeView>
    with NodeViewHost<TramaNodeView>
    implements NodeHost {
  bool _unknownReported = false;
  ExposedMethods? _exposed;
  final Map<Object, (Object, void Function(Object)?)> _kept = {};

  @override
  Object? get feedPlaceholder => controller.registry.feedPlaceholder;

  @override
  ComponentDefinition<ComponentBuilder>? definitionOf(String type) =>
      controller.registry.components[type];

  @override
  ActionContext actionContext(BuildContext context) => _actionContext(context);

  @override
  Widget templateFor(List<TramaNode> nodes, Scope scope) =>
      TramaTemplateView(controller: controller, nodes: nodes, scope: scope);

  @override
  void expose(Map<String, NodeMethod> methods) {
    final exposed = _exposed;
    if (exposed != null && exposed.nodeId == widget.node.id) {
      exposed.methods = methods;
      return;
    }
    exposed?.remove();
    _exposed = controller.session.exposeMethods(widget.node.id, methods);
  }

  @override
  T keep<T extends Object>(
    Object key,
    T Function() create,
    void Function(T value)? dispose,
  ) {
    final kept = _kept[key];
    if (kept != null && kept.$1 is T) return kept.$1 as T;
    final value = create();
    _kept[key] = (
      value,
      dispose == null ? null : (Object value) => dispose(value as T),
    );
    return value;
  }

  @override
  void dispose() {
    _exposed?.remove();
    for (final (value, dispose) in _kept.values) {
      dispose?.call(value);
    }
    _kept.clear();
    super.dispose();
  }

  @override
  TramaController get controller => widget.controller;

  @override
  TramaSession get session => controller.session;

  @override
  TramaNode get node => widget.node;

  @override
  Scope get scope => widget.scope;

  @override
  List<NodeInstance> expand(
    Iterable<TramaNode> nodes,
    Scope scope,
    Tracker tracker,
  ) => expandNodes(controller.session, nodes, scope, tracker);

  @override
  Widget widgetFor(NodeInstance instance) => widgetForEntry(instance);

  @override
  Future<void> fire(
    EventHandler handler,
    Object? payload,
    BuildContext context, {
    Scope? scope,
  }) => controller.session.handle(
    handler,
    (scope ?? widget.scope).child({'event': payload}),
    owner: this,
    context: _actionContext(context),
  );

  @override
  Future<Object?> fireReturning(
    EventHandler handler,
    Object? payload,
    BuildContext context, {
    Scope? scope,
  }) => controller.session.handleReturning(
    handler,
    (scope ?? widget.scope).child({'event': payload}),
    context: _actionContext(context),
  );

  FlutterActionContext _actionContext(BuildContext context) =>
      FlutterActionContext(
        context,
        navigator: controller.navigator,
        screenContext: controller.screenContext,
        controller: controller,
      );

  @override
  void didUpdateWidget(TramaNodeView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.controller, controller)) {
      cancelSubscription();
      _exposed?.remove();
      _exposed = null;
    }
    if (!identical(oldWidget.node, widget.node)) _unknownReported = false;
  }

  @override
  Widget build(BuildContext context) => tracked(_build);

  Widget _build(Tracker tracker) {
    final node = widget.node;
    if (node.template != null) return _buildTemplate(tracker);

    final type = node.type!;
    final definition = controller.registry.components[type];
    if (definition == null) {
      if (!_unknownReported) {
        _unknownReported = true;
        controller.session.report(
          TramaError(
            kind: ErrorKind.unknownComponent,
            message: 'unknown component "$type"',
            nodeId: node.id,
          ),
        );
      }
      final fallback = node.fallback;
      if (fallback == null) return controller.unknownBuilder(context, type);
      return singleWidget(
        expandNodes(controller.session, [fallback], widget.scope, tracker),
      );
    }
    final c = openTramaContext(this, context, tracker, definition.spec);
    try {
      return definition.build(c);
    } on ContractViolation {
      rethrow;
    } catch (error, stackTrace) {
      controller.session.report(
        TramaError(
          kind: ErrorKind.build,
          message: 'the component "$type" failed to build: $error',
          nodeId: node.id,
          cause: error,
          stackTrace: stackTrace,
        ),
      );
      return controller.errorBuilder(context, error);
    } finally {
      closeTramaContext(c);
    }
  }

  Widget _buildTemplate(Tracker tracker) {
    _exposed?.remove();
    _exposed = null;
    final instance = instantiateTemplate(
      controller.session,
      widget.node,
      widget.scope,
      tracker,
    );
    return instance == null
        ? const SizedBox.shrink()
        : widgetForEntry(instance);
  }
}

/// The template of a builder, shown later by Flutter: expands [nodes] in
/// [scope] (the node of the template plus the locals of the builder) and
/// rebuilds when what they read changes. Not exported.
class TramaTemplateView extends StatefulWidget {
  /// The view of [nodes] of [controller] in [scope].
  const TramaTemplateView({
    super.key,
    required this.controller,
    required this.nodes,
    required this.scope,
  });

  /// The controller of the screen.
  final TramaController controller;

  /// The nodes of the template (one slot, or the children).
  final List<TramaNode> nodes;

  /// The scope with the locals of the builder.
  final Scope scope;

  @override
  State<TramaTemplateView> createState() => _TramaTemplateViewState();
}

class _TramaTemplateViewState extends State<TramaTemplateView>
    with NodeViewHost<TramaTemplateView> {
  @override
  TramaController get controller => widget.controller;

  @override
  Widget build(BuildContext context) => tracked(
    (tracker) => singleWidget(
      expandNodes(controller.session, widget.nodes, widget.scope, tracker),
    ),
  );
}
