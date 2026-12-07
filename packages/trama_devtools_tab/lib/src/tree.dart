import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import 'protocol.dart';

/// The nodes of a session at the left, from the document (`if`, `for`,
/// how many show, rebuilds and their last cause, errors, `host` leaves);
/// at the right, the JSON of the chosen node with the values its props
/// have now in each place it shows.
class TreePanel extends StatefulWidget {
  /// Shows the tree of one of [sessions], asking [client].
  const TreePanel({
    super.key,
    required this.client,
    required this.sessions,
    this.open,
  });

  /// How the panel reads the tree.
  final TabClient client;

  /// The open sessions.
  final List<Map<String, Object?>> sessions;

  /// Opens a source in the editor, or `null` when no editor can.
  final void Function(Map<String, Object?> source)? open;

  @override
  State<TreePanel> createState() => _TreePanelState();
}

class _TreePanelState extends State<TreePanel> {
  int? _session;
  Map<String, Object?>? _tree;
  Map<String, Object?>? _node;
  Object? _source;
  String? _error;

  Future<void> _ask(String command, [String? node]) async {
    try {
      final data = await widget.client.call(command, {
        'session': '$_session',
        'node': ?node,
      });
      if (!mounted) return;
      setState(() {
        final map = Map<String, Object?>.from(data! as Map);
        if (command == 'node') {
          _node = map;
        } else {
          _tree = map;
        }
        _error = null;
      });
    } on Object catch (error) {
      if (mounted) setState(() => _error = '$error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final tree = _tree;
    final node = _node;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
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
                  _tree = null;
                  _node = null;
                });
                unawaited(_ask('tree'));
              },
            ),
            TextButton(
              onPressed: _session == null ? null : () => _ask('tree'),
              child: const Text('Refresh'),
            ),
            TextButton(
              onPressed: _session == null ? null : () => _ask('resetRebuilds'),
              child: const Text('Reset rebuilds'),
            ),
          ],
        ),
        if (_error != null) Text(_error!),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ListView(
                  children: [
                    if (tree != null) ...[
                      ..._lines(tree['root'], 0),
                      for (final template in tree['templates'] as List? ?? [])
                        ..._lines(template, 0),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: node == null
                    ? const SizedBox.shrink()
                    : ListView(children: _details(node, _source)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _lines(Object? branch, int level) {
    if (branch is! Map) return const [];
    final errors = branch['errors'] as int? ?? 0;
    final id = '${branch['id']}';
    return [
      ListTile(
        dense: true,
        contentPadding: EdgeInsets.only(left: 8.0 + 16 * level),
        title: Text(
          [
            describeNode(Map<String, Object?>.from(branch)),
            ?sourceText(branch['source']),
          ].join('  '),
          style: TextStyle(
            color: errors > 0
                ? Colors.red
                : branch['shown'] == true
                ? null
                : Colors.grey,
          ),
        ),
        onTap: () {
          _source = branch['source'];
          unawaited(_ask('node', id));
        },
      ),
      for (final child in branch['children'] as List? ?? const [])
        ..._lines(child, level + 1),
    ];
  }

  List<Widget> _details(Map<String, Object?> node, Object? source) => [
    ListTile(
      dense: true,
      title: Text(['#${node['id']}', ?sourceText(source)].join('  ')),
      trailing: widget.open == null || source is! Map
          ? null
          : IconButton(
              tooltip: 'Open in editor',
              icon: const Icon(Icons.open_in_new),
              onPressed: () => widget.open!(Map<String, Object?>.from(source)),
            ),
    ),
    ListTile(
      dense: true,
      title: SelectableText(
        const JsonEncoder.withIndent('  ').convert(node['json']),
      ),
    ),
    for (final error in node['errors'] as List? ?? const [])
      ListTile(
        dense: true,
        title: Text('$error', style: const TextStyle(color: Colors.red)),
      ),
    for (final instance in node['instances'] as List? ?? const [])
      if (instance is Map)
        ListTile(
          dense: true,
          title: Text(
            [
              if (instance['key'] != null) 'item ${instance['key']}',
              '${instance['rebuilds']} rebuilds',
              if (instance['reason'] != null) 'last: ${instance['reason']}',
            ].join('  '),
          ),
          subtitle: Text(
            [
              for (final MapEntry(:key, :value)
                  in (instance['props'] as Map? ?? const {}).entries)
                '$key = ${jsonEncode(value)}',
            ].join('\n'),
          ),
        ),
  ];
}

/// The line of a node in the tree.
String describeNode(Map<String, Object?> node) {
  final what = node['type'] ?? 'use ${node['use']}';
  final rebuilds = node['rebuilds'] as int? ?? 0;
  final errors = node['errors'] as int? ?? 0;
  final instances = node['instances'] as int? ?? 0;
  return [
    if (node['slot'] != null) '${node['slot']}:',
    if ('${node['id']}'.startsWith('@')) '$what' else '#${node['id']} $what',
    if (node['host'] != null) 'host: ${node['host']}',
    if (node['if'] != null) 'if ${node['if']} = ${node['shown'] == true}',
    if (node['for'] != null) 'for ${node['for']}: $instances items',
    if (rebuilds > 0)
      '$rebuilds rebuilds'
          '${node['reason'] == null ? '' : '  last: ${node['reason']}'}',
    if (errors > 0) '$errors error${errors == 1 ? '' : 's'}',
  ].join('  ');
}
