import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import 'describe.dart';
import 'protocol.dart';

/// The `state`, `env` and `params` of a session as a tree, with the log of
/// its state changes. A double click on a value of the state edits it; the
/// write goes through the state middlewares of the app and enters the log
/// with the author `tab` (D67).
class StatePanel extends StatefulWidget {
  /// Shows the state of one of [sessions], asking [client].
  const StatePanel({
    super.key,
    required this.client,
    required this.sessions,
    required this.entries,
  });

  /// How the panel reads and writes the state.
  final TabClient client;

  /// The open sessions.
  final List<Map<String, Object?>> sessions;

  /// The log, for the state changes.
  final List<Map<String, Object?>> entries;

  @override
  State<StatePanel> createState() => _StatePanelState();
}

class _StatePanelState extends State<StatePanel> {
  int? _session;
  Map<String, Object?>? _state;
  String? _error;
  int _seen = 0;

  @override
  void didUpdateWidget(StatePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    final changes = _changes().length;
    if (changes != _seen) {
      _seen = changes;
      unawaited(_load());
    }
  }

  List<Map<String, Object?>> _changes() => [
    for (final entry in widget.entries)
      if (entry['kind'] == 'state' && entry['session'] == _session) entry,
  ];

  Future<void> _load() async {
    final session = _session;
    if (session == null) return;
    try {
      final data = await widget.client.call('state', {'session': '$session'});
      if (mounted) {
        setState(() {
          _state = Map<String, Object?>.from(data! as Map);
          _error = null;
        });
      }
    } on Object catch (error) {
      if (mounted) setState(() => _error = '$error');
    }
  }

  Future<void> _edit(String path, Object? value) async {
    final written = await showDialog<String>(
      context: context,
      builder: (context) => _EditDialog(path: path, value: value),
    );
    if (written == null) return;
    try {
      jsonDecode(written);
      await widget.client.call('write', {
        'session': '$_session',
        'path': path,
        'value': written,
      });
      await _load();
    } on Object catch (error) {
      if (mounted) setState(() => _error = '$error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = _state;
    final steps = {
      for (final entry in widget.entries)
        if (entry['kind'] == 'step') entry['invocation']: entry['location'],
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButton<int?>(
          value: _session,
          hint: const Text('choose a session'),
          items: [
            for (final session in widget.sessions)
              DropdownMenuItem(
                value: session['id'] as int?,
                child: Text('#${session['id']} ${session['screen']}'),
              ),
          ],
          onChanged: (value) {
            setState(() {
              _session = value;
              _state = null;
              _seen = _changes().length;
            });
            unawaited(_load());
          },
        ),
        if (_error != null) Text(_error!),
        Expanded(
          child: ListView(
            children: [
              if (state != null)
                for (final root in ['state', 'env', 'params'])
                  _node(root, state[root], root == 'state' ? '' : null),
              const ListTile(dense: true, title: Text('Changes')),
              for (final change in _changes().reversed)
                ListTile(
                  dense: true,
                  title: Text(
                    '${clock(change['at'])}  ${change['path']}: '
                    '${change['old']} -> ${change['value']}',
                  ),
                  subtitle: Text(
                    describeAuthor(
                      change['author'] as String?,
                      step: steps[change['invocation']] as String?,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  /// A node of the tree; [path] is the state path below `state`, or
  /// `null` where values cannot be written (`env`, `params`).
  Widget _node(String label, Object? value, String? path) {
    String child(Object key) => path == null
        ? ''
        : key is int
        ? '$path[$key]'
        : path.isEmpty
        ? '$key'
        : '$path.$key';
    if (value is Map) {
      return ExpansionTile(
        dense: true,
        title: Text(label),
        initiallyExpanded: label == 'state',
        children: [
          for (final MapEntry(:key, value: item) in value.entries)
            _node('$key', item, path == null ? null : child('$key')),
        ],
      );
    }
    if (value is List) {
      return ExpansionTile(
        dense: true,
        title: Text('$label [${value.length}]'),
        children: [
          for (var i = 0; i < value.length; i++)
            _node('[$i]', value[i], path == null ? null : child(i)),
        ],
      );
    }
    return GestureDetector(
      onDoubleTap: path == null || path.isEmpty
          ? null
          : () => _edit(path, value),
      child: ListTile(dense: true, title: Text('$label: ${jsonEncode(value)}')),
    );
  }
}

/// Asks the new JSON value of [path].
class _EditDialog extends StatefulWidget {
  const _EditDialog({required this.path, required this.value});

  final String path;
  final Object? value;

  @override
  State<_EditDialog> createState() => _EditDialogState();
}

class _EditDialogState extends State<_EditDialog> {
  late final TextEditingController _text = TextEditingController(
    text: jsonEncode(widget.value),
  );

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('state.${widget.path}'),
    content: TextField(
      controller: _text,
      autofocus: true,
      decoration: const InputDecoration(helperText: 'JSON value'),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () => Navigator.of(context).pop(_text.text),
        child: const Text('Write'),
      ),
    ],
  );
}
