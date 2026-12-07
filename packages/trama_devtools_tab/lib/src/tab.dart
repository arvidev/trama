import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'actions.dart';
import 'breakpoints.dart';
import 'describe.dart';
import 'protocol.dart';
import 'state.dart';
import 'tree.dart';

/// The trama tab: Sessions, Load, Actions, State, Tree and Breakpoints
/// panels over a
/// [TabClient].
class TramaTab extends StatefulWidget {
  /// Creates the tab talking to the app through [client].
  const TramaTab({super.key, required this.client, this.opener});

  /// How the tab reaches the app.
  final TabClient client;

  /// Opens places of the screen DSL in the editor, when there is one.
  final SourceOpener? opener;

  @override
  State<TramaTab> createState() => _TramaTabState();
}

class _TramaTabState extends State<TramaTab> {
  StreamSubscription<TabEvent>? _events;
  String? _error;
  bool _ready = false;
  List<Map<String, Object?>> _sessions = const [];
  List<Map<String, Object?>> _groups = const [];
  final Map<Object?, Map<String, Object?>> _loads = {};
  final Map<Object?, Map<String, Object?>> _log = {};
  Map<String, Object?>? _paused;
  bool _canOpen = false;
  int _breakpointChanges = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_connect());
  }

  Future<void> _connect() async {
    try {
      final hello = await widget.client.call('hello') as Map? ?? const {};
      if (hello['protocol'] != 1) {
        throw StateError(
          'the app speaks protocol ${hello['protocol']}; this tab knows 1',
        );
      }
      _events = widget.client.events.listen(_onEvent);
      _setSessions(await widget.client.call('sessions'));
      for (final load in await widget.client.call('load') as List? ?? []) {
        _addLoad(load);
      }
      _addEntries(await widget.client.call('actions'));
      final paused = await widget.client.call('paused');
      if (paused is Map) _paused = Map<String, Object?>.from(paused);
      _canOpen = await widget.opener?.available() ?? false;
      if (mounted) setState(() => _ready = true);
    } on Object catch (error) {
      if (mounted) setState(() => _error = '$error');
    }
  }

  void _onEvent(TabEvent event) {
    if (!mounted) return;
    setState(() {
      switch (event.kind) {
        case 'trama:sessions':
          _setSessions(event.data);
        case 'trama:load':
          _addLoad(event.data);
        case 'trama:log':
          _addEntries(event.data['entries']);
        case 'trama:paused':
          _paused = event.data;
        case 'trama:breakpoint':
          _breakpointChanges++;
        case 'trama:sourceMap':
          unawaited(_refreshSources());
        case 'trama:resumed':
          if (_paused?['pause'] == event.data['pause']) _paused = null;
      }
    });
  }

  void _setSessions(Object? data) {
    if (data is! Map) return;
    _sessions = [
      for (final session in data['sessions'] as List? ?? const [])
        Map<String, Object?>.from(session as Map),
    ];
    _groups = [
      for (final group in data['groups'] as List? ?? const [])
        Map<String, Object?>.from(group as Map),
    ];
  }

  /// A source map arrived: the entries and breakpoints now have sources.
  Future<void> _refreshSources() async {
    try {
      _addEntries(await widget.client.call('actions'));
      _breakpointChanges++;
      if (mounted) setState(() {});
    } on Object {
      // The next event brings them.
    }
  }

  void _open(Map<String, Object?> source) {
    final opener = widget.opener;
    if (opener != null) unawaited(opener.open(source).catchError((_) {}));
  }

  void _addEntries(Object? entries) {
    if (entries is! List) return;
    for (final entry in entries) {
      if (entry is Map) _log[entry['seq']] = Map<String, Object?>.from(entry);
    }
  }

  void _addLoad(Object? load) {
    if (load is! Map) return;
    _loads[load['id']] = Map<String, Object?>.from(load);
  }

  @override
  void dispose() {
    unawaited(_events?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    if (error != null) return Center(child: Text('trama: $error'));
    if (!_ready) return const Center(child: Text('Connecting to the app...'));
    return DefaultTabController(
      length: 6,
      child: Column(
        children: [
          const TabBar(
            tabs: [
              Tab(text: 'Sessions'),
              Tab(text: 'Load'),
              Tab(text: 'Actions'),
              Tab(text: 'State'),
              Tab(text: 'Tree'),
              Tab(text: 'Breakpoints'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                SessionsPanel(sessions: _sessions, groups: _groups),
                LoadPanel(loads: _loads.values.toList().reversed.toList()),
                ActionsPanel(
                  entries: _log.values.toList(),
                  sessions: _sessions,
                  open: _canOpen ? _open : null,
                ),
                StatePanel(
                  client: widget.client,
                  sessions: _sessions,
                  entries: _log.values.toList(),
                ),
                TreePanel(
                  client: widget.client,
                  sessions: _sessions,
                  open: _canOpen ? _open : null,
                ),
                BreakpointsPanel(
                  client: widget.client,
                  paused: _paused,
                  revision: _breakpointChanges,
                  open: _canOpen ? _open : null,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The open trama sessions, grouped by the Flutter route that shows them,
/// and the groups of shared state.
class SessionsPanel extends StatelessWidget {
  /// Shows [sessions] and [groups] as the app sent them.
  const SessionsPanel({
    super.key,
    required this.sessions,
    required this.groups,
  });

  /// The sessions, as `ext.trama.sessions` gives them.
  final List<Map<String, Object?>> sessions;

  /// The groups of shared state.
  final List<Map<String, Object?>> groups;

  @override
  Widget build(BuildContext context) {
    if (sessions.isEmpty) {
      return const Center(child: Text('No trama screen is open.'));
    }
    final byRoute = <String, List<Map<String, Object?>>>{};
    for (final session in sessions) {
      (byRoute['${session['route'] ?? '(no route)'}'] ??= []).add(session);
    }
    return ListView(
      children: [
        for (final MapEntry(:key, :value) in byRoute.entries) ...[
          ListTile(dense: true, title: Text('route $key')),
          for (final session in value)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.only(
                left: session['parent'] == null ? 32 : 56,
              ),
              title: Text(describeSession(session)),
              subtitle: _issues(session),
            ),
        ],
        for (final group in groups)
          ListTile(
            dense: true,
            title: Text(
              'shared group ${group['id']}: '
              '${[for (final id in group['sessions'] as List) '#$id'].join(', ')}',
            ),
          ),
      ],
    );
  }

  static Widget? _issues(Map<String, Object?> session) {
    final issues = session['issues'] as List? ?? const [];
    if (issues.isEmpty) return null;
    return Text(
      [
        for (final issue in issues.cast<Map<Object?, Object?>>())
          '${issue['severity']} ${issue['code']} at ${issue['path']}: '
              '${issue['message']}',
      ].join('\n'),
    );
  }
}

/// The screen loads, newest first: time per stage, origin, `304`, SHA,
/// the chosen candidate and why, and the origins that failed.
class LoadPanel extends StatelessWidget {
  /// Shows [loads], newest first.
  const LoadPanel({super.key, required this.loads});

  /// The loads, as `ext.trama.load` gives them.
  final List<Map<String, Object?>> loads;

  @override
  Widget build(BuildContext context) {
    if (loads.isEmpty) return const Center(child: Text('No screen loaded.'));
    return ListView(
      children: [
        for (final load in loads)
          ExpansionTile(
            dense: true,
            title: Text(describeLoad(load).first),
            subtitle: Text(describeLoad(load).skip(1).join()),
            children: [
              for (final line in [
                ...describeAttempts(load),
                if (load['hash'] != null) 'sha-256 ${load['hash']}',
                if (load['etag'] != null) 'etag ${load['etag']}',
              ])
                ListTile(dense: true, title: SelectableText(line)),
            ],
          ),
      ],
    );
  }
}
