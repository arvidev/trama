import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import 'protocol.dart';

/// The breakpoints (on and off, hits) and, while trama is paused, the step
/// that waits: its arguments, locals, `run` stack and the outcome of the
/// step before it, with Continue, Next, Step into, Step out and a field
/// that evaluates an expression in the scope of the step.
class BreakpointsPanel extends StatefulWidget {
  /// Shows the breakpoints and the [paused] step, asking [client].
  const BreakpointsPanel({
    super.key,
    required this.client,
    required this.paused,
    this.revision = 0,
    this.open,
  });

  /// How the panel talks to the app.
  final TabClient client;

  /// The step trama is paused at (`trama:paused`), or `null`.
  final Map<String, Object?>? paused;

  /// Grows when the app changes a breakpoint (`trama:breakpoint`, one an
  /// expression error turned off): the list is read again.
  final int revision;

  /// Opens a source in the editor, or `null` when no editor can.
  final void Function(Map<String, Object?> source)? open;

  @override
  State<BreakpointsPanel> createState() => _BreakpointsPanelState();
}

class _BreakpointsPanelState extends State<BreakpointsPanel> {
  final List<Map<String, Object?>> _breakpoints = [];
  final TextEditingController _target = TextEditingController();
  final TextEditingController _screen = TextEditingController();
  final TextEditingController _expression = TextEditingController();
  final TextEditingController _condition = TextEditingController();
  final TextEditingController _hits = TextEditingController();
  final TextEditingController _log = TextEditingController();
  String _kind = 'location';
  bool _wholeApp = false;
  String? _result;
  int _next = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_refresh());
  }

  @override
  void didUpdateWidget(BreakpointsPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.revision != widget.revision) unawaited(_refresh());
    if (oldWidget.paused?['pause'] != widget.paused?['pause']) {
      _result = null;
      unawaited(_refresh());
    }
  }

  @override
  void dispose() {
    _target.dispose();
    _screen.dispose();
    _expression.dispose();
    _condition.dispose();
    _hits.dispose();
    _log.dispose();
    super.dispose();
  }

  Future<void> _refresh() => _run(() async {
    final list = await widget.client.call('breakpoints') as List? ?? [];
    _breakpoints
      ..clear()
      ..addAll([
        for (final item in list) Map<String, Object?>.from(item as Map),
      ]);
  });

  Future<void> _send() => _run(() async {
    final list =
        await widget.client.call('setBreakpoints', {
          'breakpoints': jsonEncode(_breakpoints),
        }) as List? ??
        [];
    _breakpoints
      ..clear()
      ..addAll([
        for (final item in list) Map<String, Object?>.from(item as Map),
      ]);
  });

  Future<void> _run(Future<void> Function() body) async {
    try {
      await body();
    } on Object catch (error) {
      _result = '$error';
    }
    if (mounted) setState(() {});
  }

  Widget? _openButton(Object? source) {
    final open = widget.open;
    if (open == null || source is! Map) return null;
    return IconButton(
      tooltip: 'Open in editor',
      icon: const Icon(Icons.open_in_new),
      onPressed: () => open(Map<String, Object?>.from(source)),
    );
  }

  /// Adds an action breakpoint on each step written at `file:line`, from
  /// the source maps of the app.
  Future<void> _addAtLine(String target) => _run(() async {
    final colon = target.lastIndexOf(':');
    final line = colon < 0 ? null : int.tryParse(target.substring(colon + 1));
    if (line == null) throw FormatException('expected file:line', target);
    final found =
        await widget.client.call('locationsAt', {
          'file': target.substring(0, colon),
          'line': '$line',
        }) as List? ??
        const [];
    if (found.isEmpty) {
      throw StateError('no screen with a source map has steps at $target');
    }
    for (final place in found.cast<Map<Object?, Object?>>()) {
      _breakpoints.add({
        'id': 'b${++_next}',
        'kind': 'action',
        'location': place['location'],
        'screen': place['screen'],
        'enabled': true,
      });
    }
    _target.clear();
    await _send();
  });

  void _add() {
    final target = _target.text.trim();
    if (_kind == 'line') {
      if (target.isNotEmpty) unawaited(_addAtLine(target));
      return;
    }
    if (target.isEmpty && _kind != 'failure') return;
    String? text(TextEditingController field) =>
        field.text.trim().isEmpty ? null : field.text.trim();
    _breakpoints.add({
      'id': 'b${++_next}',
      'kind': switch (_kind) {
        'location' || 'name' => 'action',
        final kind => kind,
      },
      if (_kind != 'failure')
        switch (_kind) {
          'location' => 'location',
          'name' => 'name',
          'node' => 'node',
          'expression' => 'expression',
          _ => 'path',
        }: target,
      'screen': ?text(_screen),
      'condition': ?text(_condition),
      'hitCondition': ?text(_hits),
      'logMessage': ?text(_log),
      'wholeApp': _wholeApp,
      'enabled': true,
    });
    _target.clear();
    unawaited(_send());
  }

  Future<void> _resume(String mode) =>
      _run(() => widget.client.call('resume', {'mode': mode}));

  Future<void> _eval() => _run(() async {
    final data = await widget.client.call('eval', {
      'expression': _expression.text,
    });
    _result = jsonEncode((data as Map?)?['value']);
  });

  @override
  Widget build(BuildContext context) {
    final paused = widget.paused;
    return ListView(
      children: [
        Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            DropdownButton<String>(
              value: _kind,
              items: const [
                DropdownMenuItem(value: 'location', child: Text('step at')),
                DropdownMenuItem(value: 'name', child: Text('action named')),
                DropdownMenuItem(value: 'line', child: Text('file:line')),
                DropdownMenuItem(value: 'node', child: Text('node')),
                DropdownMenuItem(
                  value: 'expression',
                  child: Text('expression turns true'),
                ),
                DropdownMenuItem(value: 'state', child: Text('state changes')),
                DropdownMenuItem(value: 'failure', child: Text('a step fails')),
              ],
              onChanged: (value) => setState(() => _kind = value ?? _kind),
            ),
            SizedBox(
              width: 220,
              child: TextField(
                controller: _target,
                decoration: const InputDecoration(
                  hintText: 'location, action, node id, expression or path',
                ),
                onSubmitted: (_) => _add(),
              ),
            ),
            SizedBox(
              width: 140,
              child: TextField(
                controller: _screen,
                decoration: const InputDecoration(hintText: 'screen (any)'),
              ),
            ),
            for (final (field, hint) in [
              (_condition, 'condition'),
              (_hits, 'hits: 3, %3, >=3'),
              (_log, r'log message with ${...}'),
            ])
              SizedBox(
                width: 160,
                child: TextField(
                  controller: field,
                  decoration: InputDecoration(hintText: hint),
                ),
              ),
            FilterChip(
              label: const Text('whole app'),
              selected: _wholeApp,
              onSelected: (value) => setState(() => _wholeApp = value),
            ),
            TextButton(onPressed: _add, child: const Text('Add')),
            if (paused == null)
              TextButton(
                onPressed: () => _run(() => widget.client.call('pauseAll')),
                child: const Text('Pause all'),
              ),
          ],
        ),
        for (final breakpoint in _breakpoints)
          ListTile(
            dense: true,
            leading: Switch(
              value: breakpoint['enabled'] != false,
              onChanged: (value) {
                breakpoint['enabled'] = value;
                unawaited(_send());
              },
            ),
            title: Text(
              [
                describeBreakpoint(breakpoint),
                ?sourceText(breakpoint['source']),
              ].join('  '),
            ),
            trailing: IconButton(
              tooltip: 'Remove',
              icon: const Icon(Icons.delete_outline),
              onPressed: () {
                _breakpoints.remove(breakpoint);
                unawaited(_send());
              },
            ),
          ),
        if (paused != null) ..._paused(paused),
        if (_result != null) ListTile(dense: true, title: Text(_result!)),
      ],
    );
  }

  List<Widget> _paused(Map<String, Object?> paused) {
    final previous = paused['previous'];
    if (paused['wholeApp'] == true) {
      return [
        const Divider(),
        ListTile(
          dense: true,
          title: Text(
            'The whole app is stopped in the Dart debugger before '
            '${paused['location'] ?? 'a state change'}; resume it there.',
          ),
        ),
      ];
    }
    return [
      const Divider(),
      ListTile(
        dense: true,
        title: Text(
          'Paused at ${paused['location']} (${paused['name']}), '
          '${paused['reason']}'
          '${paused['author'] == null ? '' : ', paused by ${paused['author']}'}',
        ),
        subtitle: Text(
          [
            if (paused['screen'] != null) 'screen ${paused['screen']}',
            ?sourceText(paused['source']),
            if ((paused['runs'] as List? ?? []).isNotEmpty)
              'run ${(paused['runs']! as List).join(' > ')}',
            if (paused['error'] != null) 'error ${jsonEncode(paused['error'])}',
            if (paused['change'] case final Map<Object?, Object?> change)
              'state ${change['path']}: ${change['old']} -> '
                  '${change['value']} (${change['author']})',
            if (previous is Map)
              'before: ${previous['location']} '
                  '${previous['error'] != null ? 'error ${previous['error']}' : '-> ${previous['result']}'}',
          ].join('\n'),
        ),
        trailing: _openButton(paused['source']),
      ),
      for (final (index, location) in [
        for (final (i, item) in (paused['stack'] as List? ?? const []).indexed)
          (i, item),
      ])
        if (index > 0)
          ListTile(
            dense: true,
            contentPadding: const EdgeInsets.only(left: 32),
            title: Text(
              [
                'in $location',
                ?sourceText(
                  (paused['sources'] as List? ?? const []).elementAtOrNull(
                    index,
                  ),
                ),
              ].join('  '),
            ),
            trailing: _openButton(
              (paused['sources'] as List? ?? const []).elementAtOrNull(index),
            ),
          ),
      Wrap(
        spacing: 8,
        children: [
          for (final (label, mode) in const [
            ('Continue', 'continue'),
            ('Next', 'next'),
            ('Step into', 'in'),
            ('Step out', 'out'),
          ])
            FilledButton(onPressed: () => _resume(mode), child: Text(label)),
        ],
      ),
      ListTile(
        dense: true,
        title: Text(
          paused['sensitive'] == true
              ? 'arguments hidden (sensitive)'
              : 'arguments ${jsonEncode(paused['args'])}',
        ),
      ),
      ListTile(
        dense: true,
        title: Text('locals ${jsonEncode(paused['locals'])}'),
      ),
      Row(
        children: [
          Expanded(
            child: TextField(
              controller: _expression,
              decoration: const InputDecoration(
                hintText: 'expression in the scope of the step',
              ),
              onSubmitted: (_) => _eval(),
            ),
          ),
          TextButton(onPressed: _eval, child: const Text('Evaluate')),
        ],
      ),
    ];
  }
}

/// The line of a breakpoint.
String describeBreakpoint(Map<String, Object?> breakpoint) {
  final what = switch (breakpoint['kind']) {
    'node' => 'node #${breakpoint['node']}',
    'expression' => 'when ${breakpoint['expression']}',
    'state' => 'state ${breakpoint['path']} changes',
    'failure' =>
      breakpoint['unhandledOnly'] == true
          ? 'a step fails without onError'
          : 'a step fails',
    _ when breakpoint['location'] != null => 'step ${breakpoint['location']}',
    _ => 'action ${breakpoint['name']}',
  };
  return [
    what,
    if (breakpoint['screen'] != null) 'in ${breakpoint['screen']}',
    if (breakpoint['condition'] != null) 'if ${breakpoint['condition']}',
    if (breakpoint['hitCondition'] != null)
      'hits ${breakpoint['hitCondition']}',
    if (breakpoint['logMessage'] != null) 'log "${breakpoint['logMessage']}"',
    if (breakpoint['wholeApp'] == true) 'whole app',
    if (breakpoint['author'] != null) 'set by ${breakpoint['author']}',
    '${breakpoint['hits'] ?? 0} hits',
    if (breakpoint['error'] != null) 'off: ${breakpoint['error']}',
  ].join('  ');
}
