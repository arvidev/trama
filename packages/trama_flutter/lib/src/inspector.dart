import 'dart:collection';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:trama_core/renderer.dart';

import 'controller.dart';
import 'devtools/agent.dart';
import 'devtools/guard.dart';
import 'frame.dart';

/// One timestamped [TramaObservation] recorded by [TramaInspectorObserver].
@Deprecated(
  'The inspector reads the DevTools agent now. Read observations with an '
  'observer of your own; this class goes away in 1.0.',
)
final class TramaInspectorEntry {
  /// Creates an entry for [observation] recorded at [timestamp].
  const TramaInspectorEntry({
    required this.timestamp,
    required this.observation,
  });

  /// Local wall-clock time when the observation arrived.
  final DateTime timestamp;

  /// The SDK observation, as every observer gets it: already redacted, so
  /// personal data and secrets show as `[REDACTED]`.
  final TramaObservation observation;

  /// One-line human-readable summary shown in the inspector timeline. An
  /// observation this version does not know shows its type name.
  String get summary => switch (observation) {
    ScreenOpened(:final screen) => 'screen opened ${screen ?? '(inline)'}',
    ScreenClosed(:final screen) => 'screen closed ${screen ?? '(inline)'}',
    ScreenLoaded(:final screen, :final origin, :final duration) =>
      'loaded ${screen ?? ''} [${origin.name}] (${duration.inMilliseconds}ms)',
    ScreenLoadFailed(:final screen, :final error) =>
      'load failed ${screen ?? ''}: ${error.message}',
    ActionStarted(:final name) => 'action start $name',
    ActionCompleted(:final name, :final duration) =>
      'action ok $name (${duration.inMilliseconds}ms)',
    ActionFailed(:final name, :final errorType, :final duration) =>
      'action fail $name [$errorType] (${duration.inMilliseconds}ms)',
    ActionCancelled(:final name, :final duration) =>
      'action cancelled $name (${duration.inMilliseconds}ms)',
    StateChanged(:final path, :final value) =>
      'state ${path.isEmpty ? '<root>' : path} = ${_preview(value)}',
    EventEmitted(:final name, :final data) =>
      'emit $name${data == null ? '' : ' ${_preview(data)}'}',
    FeedDuplicated(:final feed, :final keys) =>
      'feed $feed repeated ${_preview(keys)}',
    Navigated(:final request, :final duration, :final error) =>
      'nav $request (${duration.inMilliseconds}ms)'
          '${error == null ? '' : ' ERR: $error'}',
    ServiceRequested(:final service, :final request) =>
      'req $service ${request.method} ${request.path}',
    ServiceResponded(
      :final service,
      :final request,
      :final response,
      :final duration,
      :final error,
    ) =>
      response == null
          ? 'res $service ${request.method} ${request.path} ERR: $error '
                '(${duration.inMilliseconds}ms)'
          : 'res $service ${request.method} ${request.path} → '
                '${response.status} (${duration.inMilliseconds}ms)',
    ErrorReported(:final error) =>
      'error [${error.kind.name}] ${error.message}',
    _ => '${observation.runtimeType}',
  };

  static String _preview(Object? value) {
    final text = '$value';
    return text.length <= 60 ? text : '${text.substring(0, 57)}...';
  }
}

/// A bounded [TramaObserver] that records the last [maxEntries]
/// observations.
///
/// Deprecated: [TramaInspector] and [TramaInspectorOverlay] read the
/// DevTools agent of trama now (the same records the DevTools tab shows),
/// so they need no observer. Remove it from the registry and from the
/// `observer:` of the overlay; to keep observations of your own, write a
/// [TramaObserver]. It goes away in 1.0.
///
/// Register it on your `TramaWidgets` registry:
///
/// ```dart
/// final inspectorObserver = TramaInspectorObserver();
/// final registry = (TramaWidgets()
///       ..use(coreWidgets)
///       ..observer(inspectorObserver))
///     .freeze();
/// ```
///
/// It records only in debug and profile builds, like the DevTools support
/// (`--dart-define=TRAMA_DEVTOOLS=false` turns both off in profile). In a
/// release build it stays registered but records nothing, and its
/// recording code is not compiled in.
@Deprecated(
  'TramaInspector and TramaInspectorOverlay read the DevTools agent and '
  'need no observer: remove it. Write a TramaObserver to keep observations '
  'of your own. It goes away in 1.0.',
)
final class TramaInspectorObserver extends ChangeNotifier
    implements TramaObserver {
  /// Creates a ring-buffer observer keeping at most [maxEntries] observations.
  TramaInspectorObserver({this.maxEntries = 200}) {
    if (maxEntries < 1) {
      throw ArgumentError.value(maxEntries, 'maxEntries', 'must be >= 1');
    }
  }

  /// Maximum number of observations retained in memory.
  final int maxEntries;

  final ListQueue<TramaInspectorEntry> _entries = ListQueue();
  bool _disposed = false;

  /// Recorded observations in chronological order (oldest to newest).
  List<TramaInspectorEntry> get entries => List.unmodifiable(_entries);

  /// Subset of [entries] whose observation is [ErrorReported].
  List<TramaInspectorEntry> get errors => List.unmodifiable([
    for (final entry in _entries)
      if (entry.observation is ErrorReported) entry,
  ]);

  @override
  void observe(TramaObservation event) {
    if (!tramaDevToolsEnabled || _disposed) return;
    while (_entries.length >= maxEntries) {
      _entries.removeFirst();
    }
    _entries.addLast(
      TramaInspectorEntry(timestamp: DateTime.now(), observation: event),
    );
    runOutsideBuild(() {
      if (!_disposed) notifyListeners();
    });
  }

  /// Clears all recorded observations and errors.
  void clear() {
    if (_disposed || _entries.isEmpty) return;
    _entries.clear();
    runOutsideBuild(() {
      if (!_disposed) notifyListeners();
    });
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

enum _InspectorTab { load, actions, state }

/// The trama panel inside the app (D66): how the screen loaded, what ran
/// and the live `state`, `env` and `params`, without breakpoints nor
/// editing. A simpler view of the DevTools tab, for a device without a
/// computer at hand.
///
/// It reads the DevTools agent of trama, the same records the tab shows,
/// already redacted: keys picked by `TramaRegistry.redactKeys`, what the
/// document marks as sensitive and JWT or `Bearer` values show as
/// `[REDACTED]`. It exists only in debug and profile builds (see
/// [TramaInspectorOverlay]).
///
/// Built purely on `flutter/widgets.dart` with no Material dependency so it
/// works with any design system. Use it directly or via
/// [TramaInspectorOverlay].
class TramaInspector extends StatefulWidget {
  /// Creates an inspection panel for [controller].
  const TramaInspector({
    super.key,
    this.controller,
    @Deprecated(
      'Not needed: the inspector reads the DevTools agent. Remove it.',
    )
    this.observer,
    this.height = 320,
    this.onClose,
  });

  /// Controller of the screen to inspect.
  final TramaController? controller;

  /// Ignored: the inspector reads the DevTools agent.
  @Deprecated('Not needed: the inspector reads the DevTools agent.')
  // ignore: deprecated_member_use_from_same_package
  final TramaInspectorObserver? observer;

  /// Panel height in logical pixels.
  final double height;

  /// Optional callback invoked when the user taps the close button.
  final VoidCallback? onClose;

  @override
  State<TramaInspector> createState() => _TramaInspectorState();
}

class _TramaInspectorState extends State<TramaInspector> {
  _InspectorTab _tab = _InspectorTab.load;
  Subscription? _storeSub;
  VoidCallback? _detachAgent;

  @override
  void initState() {
    super.initState();
    if (!tramaDevToolsEnabled) return;
    final agent = TramaDevToolsAgent.ensure();
    _detachAgent = agent.attachLocal();
    agent.changes.addListener(_refresh);
    _attachController(widget.controller);
  }

  @override
  void didUpdateWidget(TramaInspector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.controller, widget.controller)) {
      _detachController(oldWidget.controller);
      _attachController(widget.controller);
    }
  }

  @override
  void dispose() {
    _detachController(widget.controller);
    if (tramaDevToolsEnabled) {
      TramaDevToolsAgent.instance?.changes.removeListener(_refresh);
      _detachAgent?.call();
    }
    super.dispose();
  }

  void _attachController(TramaController? controller) {
    if (controller == null) return;
    controller.addListener(_refresh);
    _storeSub = controller.session.subscribe(const [
      [Protocol.stateRoot],
      [Protocol.envRoot],
    ], _refresh);
  }

  void _detachController(TramaController? controller) {
    _storeSub?.cancel();
    _storeSub = null;
    controller?.removeListener(_refresh);
  }

  void _refresh() {
    runOutsideBuild(() {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!tramaDevToolsEnabled) return const SizedBox.shrink();
    final controller = widget.controller;
    final agent = TramaDevToolsAgent.instance;
    final entries = controller == null || agent == null
        ? const <Map<String, Object?>>[]
        : agent.entriesOf(controller);
    final load = controller == null ? null : agent?.loadOf(controller);

    final panel = Container(
      height: widget.height,
      decoration: const BoxDecoration(
        color: Color(0xFF14171F),
        border: Border(top: BorderSide(color: Color(0xFF2D3548), width: 1)),
      ),
      child: DefaultTextStyle(
        style: const TextStyle(
          color: Color(0xFFE6EAF2),
          fontSize: 12,
          fontFamily: 'monospace',
          decoration: TextDecoration.none,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(controller),
            _buildTabs(entries),
            Expanded(
              child: switch (_tab) {
                _InspectorTab.load => _buildLoad(load),
                _InspectorTab.actions => _buildActions(entries),
                _InspectorTab.state => _buildState(controller),
              },
            ),
          ],
        ),
      ),
    );

    if (Directionality.maybeOf(context) != null) return panel;
    return Directionality(textDirection: TextDirection.ltr, child: panel);
  }

  Widget _buildHeader(TramaController? controller) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    color: const Color(0xFF1D2230),
    child: Row(
      children: [
        const Text(
          'trama inspector',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            controller?.documentId ?? 'attached',
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Color(0xFF8FA0BF), fontSize: 11),
          ),
        ),
        if (controller != null)
          _HeaderButton(
            key: const Key('trama-inspector-retry-defer'),
            label: 'Retry defer',
            onTap: controller.retryDeferred,
          ),
        if (widget.onClose != null) ...[
          const SizedBox(width: 6),
          _HeaderButton(
            key: const Key('trama-inspector-close'),
            label: 'x',
            onTap: widget.onClose!,
          ),
        ],
      ],
    ),
  );

  Widget _buildTabs(List<Map<String, Object?>> entries) {
    final errors = entries.where(_isError).length;
    return Container(
      color: const Color(0xFF181C27),
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Row(
        children: [
          for (final (tab, key, label) in [
            (_InspectorTab.load, 'load', 'Load'),
            (_InspectorTab.actions, 'actions', 'Actions'),
            (_InspectorTab.state, 'state', 'State'),
          ])
            _TabButton(
              key: Key('trama-inspector-tab-$key'),
              label: tab == _InspectorTab.actions && errors > 0
                  ? '$label ($errors errors)'
                  : label,
              selected: _tab == tab,
              highlightColor: tab == _InspectorTab.actions && errors > 0
                  ? const Color(0xFFEF5350)
                  : null,
              onTap: () => setState(() => _tab = tab),
            ),
        ],
      ),
    );
  }

  Widget _buildLoad(Map<String, Object?>? load) {
    if (load == null) {
      return const _EmptyNote(
        'No load recorded: the screen did not come from the repository.',
      );
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(10),
      child: Text(inspectorLoadText(load).join('\n')),
    );
  }

  Widget _buildActions(List<Map<String, Object?>> entries) {
    if (entries.isEmpty) return const _EmptyNote('Nothing ran yet.');
    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final entry = entries[index];
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Text(
            inspectorEntryText(entry),
            style: TextStyle(
              color: _isError(entry)
                  ? const Color(0xFFFF8A80)
                  : const Color(0xFFD5DCE8),
            ),
          ),
        );
      },
    );
  }

  Widget _buildState(TramaController? controller) {
    if (controller == null) {
      return const _EmptyNote('No TramaController attached.');
    }
    final session = controller.session;
    final payload = <String, Object?>{
      'state': session.redactedState,
      'env': session.redactedEnv,
      'params': session.redactedParams,
    };
    return SingleChildScrollView(
      padding: const EdgeInsets.all(10),
      child: Text(_pretty(payload)),
    );
  }

  static bool _isError(Map<String, Object?> entry) =>
      entry['kind'] == 'error' ||
      entry['status'] == 'error' ||
      entry['kind'] != 'step' && entry['error'] != null;

  static String _pretty(Object? value) {
    try {
      return const JsonEncoder.withIndent('  ').convert(value);
    } catch (_) {
      return '$value';
    }
  }
}

String _ms(Object? microseconds) => microseconds is int
    ? '${(microseconds / 1000).toStringAsFixed(microseconds < 1000 ? 1 : 0)} ms'
    : '-';

String _clock(Object? millis) {
  if (millis is! int) return '';
  final t = DateTime.fromMillisecondsSinceEpoch(millis);
  String two(int value) => '$value'.padLeft(2, '0');
  return '${two(t.hour)}:${two(t.minute)}:${two(t.second)}.'
      '${'${t.millisecond}'.padLeft(3, '0')}';
}

/// The lines of the Load tab for a load of the DevTools agent.
@visibleForTesting
List<String> inspectorLoadText(Map<String, Object?> load) {
  final error = load['error'];
  if (error != null) {
    return [
      '${load['screen']}  ${_ms(load['duration'])}  failed: $error',
      for (final attempt in load['attempts'] as List? ?? const [])
        if (attempt is Map)
          '  ${attempt['origin']} ${attempt['path']}: ${attempt['error']}',
    ];
  }
  final age = load['manifestAge'];
  final stages = load['stages'] as Map? ?? const {};
  final chosen = [
    for (final candidate in load['candidates'] as List? ?? const [])
      if (candidate is Map && candidate['selected'] == true)
        '${candidate['file']}',
  ];
  return [
    '${load['screen']}  ${_ms(load['duration'])}',
    'file ${load['origin']}${load['notModified'] == true ? ' (304)' : ''}',
    'manifest ${load['manifestOrigin']}'
        '${age is int ? ' (${age ~/ 1000000} s old)' : ''}',
    if (chosen.isNotEmpty) 'candidate ${chosen.single}',
    [
      for (final stage in const [
        'manifest',
        'fetch',
        'sha',
        'parse',
        'validate',
        'session',
        'firstDraw',
      ])
        if (stages[stage] != null) '$stage ${_ms(stages[stage])}',
    ].join(' · '),
    if ((load['attempts'] as List? ?? const []).isNotEmpty)
      '${(load['attempts']! as List).length} origin(s) failed before',
  ];
}

/// The line of the Actions tab for a log entry of the DevTools agent.
@visibleForTesting
String inspectorEntryText(Map<String, Object?> entry) {
  final at = _clock(entry['at']);
  final source = entry['source'];
  final where = source is Map ? '  (${source['file']}:${source['line']})' : '';
  final text = switch (entry['kind']) {
    'step' =>
      '${entry['name']}  ${entry['location']}  ${_ms(entry['duration'])}  '
          '${switch (entry['status']) {
            'error' => 'error ${entry['error']}',
            final String status => status,
            _ => '',
          }}',
    'service' =>
      '${entry['service']} ${entry['method']} ${entry['path']}  '
          '${entry['status'] ?? 'failed ${entry['error']}'}  '
          '${_ms(entry['duration'])}',
    'navigation' =>
      '${entry['request']}  ${_ms(entry['duration'])}'
          '${entry['error'] == null ? '' : '  failed ${entry['error']}'}',
    'state' =>
      'state ${entry['path']} = ${entry['value']} (${entry['author']})',
    'emit' => 'emit ${entry['name']} ${entry['data']}',
    'error' =>
      'error [${entry['errorKind']}] ${entry['message']}'
          '${entry['node'] == null ? '' : ' #${entry['node']}'}',
    'log' => 'log ${entry['message']}',
    _ => '${entry['kind']}',
  };
  return '$at  $text$where';
}

/// Wraps [child] with a collapsible floating toggle that opens
/// [TramaInspector] at the bottom of the screen.
///
/// It exists only in debug and profile builds, like the DevTools support
/// (`--dart-define=TRAMA_DEVTOOLS=false` turns it off in profile), and only
/// while [enabled] (by default `kDebugMode`): otherwise it returns [child]
/// with zero extra widgets, and in release builds its code is not compiled
/// in.
///
/// ```dart
/// TramaInspectorOverlay(
///   controller: controller,
///   child: TramaView(controller: controller),
/// )
/// ```
class TramaInspectorOverlay extends StatefulWidget {
  /// Wraps [child] with an optional debug inspector drawer.
  const TramaInspectorOverlay({
    super.key,
    required this.child,
    this.controller,
    @Deprecated(
      'Not needed: the inspector reads the DevTools agent. Remove it.',
    )
    this.observer,
    this.enabled = kDebugMode,
    this.initiallyOpen = false,
    this.panelHeight = 320,
  });

  /// The application or screen widget beneath the overlay.
  final Widget child;

  /// Controller to inspect. Falls back to the nearest `TramaControllerScope`
  /// when `null`.
  final TramaController? controller;

  /// Ignored: the inspector reads the DevTools agent.
  @Deprecated('Not needed: the inspector reads the DevTools agent.')
  // ignore: deprecated_member_use_from_same_package
  final TramaInspectorObserver? observer;

  /// When `false`, returns [child] directly without adding any overlay widgets.
  final bool enabled;

  /// Whether the inspector panel starts expanded.
  final bool initiallyOpen;

  /// Height of the expanded inspector panel.
  final double panelHeight;

  @override
  State<TramaInspectorOverlay> createState() => _TramaInspectorOverlayState();
}

class _TramaInspectorOverlayState extends State<TramaInspectorOverlay> {
  late bool _open = widget.initiallyOpen;

  @override
  Widget build(BuildContext context) {
    if (!tramaDevToolsEnabled || !widget.enabled) return widget.child;

    final controller =
        widget.controller ?? TramaControllerScope.maybeOf(context);

    final stack = Stack(
      children: [
        widget.child,
        if (_open)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: TramaInspector(
              controller: controller,
              height: widget.panelHeight,
              onClose: () => setState(() => _open = false),
            ),
          )
        else
          Positioned(
            right: 12,
            bottom: 12,
            child: GestureDetector(
              key: const Key('trama-inspector-toggle'),
              onTap: () => setState(() => _open = true),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xE614171F),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFF3E4C66)),
                ),
                child: const Text(
                  'trama',
                  style: TextStyle(
                    color: Color(0xFFE6EAF2),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'monospace',
                    decoration: TextDecoration.none,
                  ),
                ),
              ),
            ),
          ),
      ],
    );

    if (Directionality.maybeOf(context) != null) return stack;
    return Directionality(textDirection: TextDirection.ltr, child: stack);
  }
}

class _HeaderButton extends StatelessWidget {
  const _HeaderButton({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFF2A3244),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(label, style: const TextStyle(fontSize: 11)),
    ),
  );
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.highlightColor,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? highlightColor;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: selected
                ? (highlightColor ?? const Color(0xFF64B5F6))
                : const Color(0x00000000),
            width: 2,
          ),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
          color:
              highlightColor ??
              (selected ? const Color(0xFFFFFFFF) : const Color(0xFF8FA0BF)),
        ),
      ),
    ),
  );
}

class _EmptyNote extends StatelessWidget {
  const _EmptyNote(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(12),
    child: Text(message, style: const TextStyle(color: Color(0xFF8FA0BF))),
  );
}
