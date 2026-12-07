import 'package:material_ui/material_ui.dart';

import 'describe.dart';
import 'protocol.dart';

/// The executions, one per trigger (newest first), opening into the tree
/// of their steps: `run`, `if`, `onError` and `finally` nest under the step
/// that runs them, and the requests and navigations of a step sit under
/// it.
class ActionsPanel extends StatefulWidget {
  /// Shows the log [entries] of the [sessions].
  const ActionsPanel({
    super.key,
    required this.entries,
    required this.sessions,
    this.open,
  });

  /// The log, as `ext.trama.actions` and `trama:log` give it.
  final List<Map<String, Object?>> entries;

  /// The open sessions, for the filter.
  final List<Map<String, Object?>> sessions;

  /// Opens a source in the editor, or `null` when no editor can.
  final void Function(Map<String, Object?> source)? open;

  @override
  State<ActionsPanel> createState() => _ActionsPanelState();
}

class _ActionsPanelState extends State<ActionsPanel> {
  Widget? _openButton(Object? source) {
    final open = widget.open;
    if (open == null || source is! Map) return null;
    return IconButton(
      tooltip: 'Open in editor',
      icon: const Icon(Icons.open_in_new),
      onPressed: () => open(Map<String, Object?>.from(source)),
    );
  }

  String _name = '';
  bool _errors = false;
  bool _services = false;
  int? _session;

  bool _keeps(Map<String, Object?> entry) =>
      _session == null || entry['session'] == _session;

  @override
  Widget build(BuildContext context) {
    final entries = widget.entries.where(_keeps).toList();
    return Column(
      children: [
        Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 200,
              child: TextField(
                decoration: const InputDecoration(hintText: 'action name'),
                onChanged: (value) => setState(() => _name = value),
              ),
            ),
            FilterChip(
              label: const Text('errors'),
              selected: _errors,
              onSelected: (value) => setState(() => _errors = value),
            ),
            FilterChip(
              label: const Text('services only'),
              selected: _services,
              onSelected: (value) => setState(() => _services = value),
            ),
            DropdownButton<int?>(
              value: _session,
              items: [
                const DropdownMenuItem(child: Text('all sessions')),
                for (final session in widget.sessions)
                  DropdownMenuItem(
                    value: session['id'] as int?,
                    child: Text('#${session['id']} ${session['screen']}'),
                  ),
              ],
              onChanged: (value) => setState(() => _session = value),
            ),
          ],
        ),
        Expanded(child: _services ? _calls(entries) : _triggers(entries)),
      ],
    );
  }

  Widget _calls(List<Map<String, Object?>> entries) => ListView(
    children: [
      for (final entry in entries.reversed)
        if (entry['kind'] == 'service' || entry['kind'] == 'navigation')
          if (!_errors || entry['error'] != null)
            ListTile(dense: true, title: Text(describeCall(entry))),
    ],
  );

  Widget _triggers(List<Map<String, Object?>> entries) {
    final steps = [
      for (final entry in entries)
        if (entry['kind'] == 'step') entry,
    ];
    final byTrigger = <Object?, List<Map<String, Object?>>>{};
    for (final step in steps) {
      final trigger = step['trigger'];
      (byTrigger[trigger is Map ? trigger['id'] : null] ??= []).add(step);
    }
    final calls = <Object?, List<Map<String, Object?>>>{};
    for (final entry in entries) {
      if (entry['kind'] == 'service' || entry['kind'] == 'navigation') {
        (calls[entry['invocation']] ??= []).add(entry);
      }
    }
    final shown = [
      for (final group in byTrigger.values)
        if (_name.isEmpty ||
            group.any((step) => '${step['name']}'.contains(_name)))
          if (!_errors || group.any((step) => step['status'] == 'error')) group,
    ];
    return ListView(
      children: [for (final group in shown.reversed) _trigger(group, calls)],
    );
  }

  Widget _trigger(
    List<Map<String, Object?>> steps,
    Map<Object?, List<Map<String, Object?>>> calls,
  ) {
    final ids = {for (final step in steps) step['invocation']};
    final children = <Object?, List<Map<String, Object?>>>{};
    for (final step in steps) {
      final parent = ids.contains(step['parent']) ? step['parent'] : null;
      (children[parent] ??= []).add(step);
    }
    final top = children[null] ?? const [];
    var total = 0;
    for (final step in top) {
      total += step['duration'] as int? ?? 0;
    }
    final failed = steps.any((step) => step['status'] == 'error');
    final trigger = steps.first['trigger'];
    return ExpansionTile(
      dense: true,
      title: Text(
        '${trigger is Map ? describeTrigger(Map<String, Object?>.from(trigger), steps.first['at']) : 'steps'}'
        '  ${ms(total)}  ${failed ? 'error' : 'ok'}',
      ),
      children: [for (final step in top) ..._lines(step, children, calls, 0)],
    );
  }

  List<Widget> _lines(
    Map<String, Object?> step,
    Map<Object?, List<Map<String, Object?>>> children,
    Map<Object?, List<Map<String, Object?>>> calls,
    int level,
  ) {
    final location = '${step['location']}';
    final label = location.contains('.onError')
        ? 'onError '
        : location.contains('.finally')
        ? 'finally '
        : '';
    final indent = 16.0 + 24 * level;
    return [
      ListTile(
        dense: true,
        contentPadding: EdgeInsets.only(left: indent),
        title: Text('$label${describeStep(step)}'),
        subtitle: Text([location, ?sourceText(step['source'])].join('  ')),
        trailing: _openButton(step['source']),
      ),
      for (final call
          in calls[step['invocation']] ?? const <Map<String, Object?>>[])
        ListTile(
          dense: true,
          contentPadding: EdgeInsets.only(left: indent + 24),
          title: Text(describeCall(call)),
        ),
      for (final child
          in children[step['invocation']] ?? const <Map<String, Object?>>[])
        ..._lines(child, children, calls, level + 1),
    ];
  }
}
