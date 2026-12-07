/// The texts of the panels, from the JSON of protocol 1. Durations come in
/// microseconds.
library;

/// `312 ms`, or `0.4 ms` under one millisecond.
String ms(Object? microseconds) {
  if (microseconds is! int) return '-';
  if (microseconds < 1000) {
    return '${(microseconds / 1000).toStringAsFixed(1)} ms';
  }
  return '${(microseconds / 1000).round()} ms';
}

/// The two lines of a load in the Load panel.
List<String> describeLoad(Map<String, Object?> load) {
  final screen = load['screen'] ?? '(inline)';
  final error = load['error'];
  if (error != null) {
    return ['$screen  ${ms(load['duration'])}  failed: $error'];
  }
  final age = load['manifestAge'];
  final manifest = StringBuffer('manifest ${load['manifestOrigin']}');
  if (age is int) manifest.write(' (${(age / 1000000).round()} s)');
  final file = StringBuffer('file ${load['origin']}');
  if (load['notModified'] == true) file.write(' 304');
  final candidates = [
    for (final candidate in load['candidates'] as List? ?? const [])
      candidate as Map<String, Object?>,
  ];
  final chosen = candidates.where((c) => c['selected'] == true).firstOrNull;
  final rejected = [
    for (final candidate in candidates)
      if ((candidate['missing'] as List?)?.isNotEmpty ?? false)
        '${candidate['file']} needs ${(candidate['missing']! as List).join(', ')}',
  ];
  final parts = [
    manifest.toString(),
    file.toString(),
    'sha ok',
    if (chosen != null)
      'candidate ${chosen['file']}'
          '${rejected.isEmpty ? '' : ' (${rejected.join('; ')})'}',
  ];
  final stages = load['stages'] as Map<String, Object?>? ?? const {};
  const names = {
    'manifest': 'manifest',
    'fetch': 'fetch',
    'sha': 'sha',
    'parse': 'parse',
    'validate': 'validate',
    'session': 'session',
    'firstDraw': 'first draw',
  };
  return [
    '$screen  ${ms(load['duration'])}  ${parts.join(' · ')}',
    [
      for (final MapEntry(:key, :value) in names.entries)
        if (stages[key] != null) '$value ${ms(stages[key])}',
    ].join(' · '),
  ];
}

/// The failed origins of a load, one line each.
List<String> describeAttempts(Map<String, Object?> load) => [
  for (final attempt in load['attempts'] as List? ?? const [])
    if (attempt case final Map<String, Object?> map)
      '${map['origin']} ${map['path']}: ${map['error']}',
];

/// The line of a session in the Sessions panel.
String describeSession(Map<String, Object?> session) {
  final issues = (session['issues'] as List?)?.length ?? 0;
  return [
    '#${session['id']} ${session['screen'] ?? '(inline)'}',
    if (session['parent'] != null)
      'defer of #${session['parent']}'
    else
      session['fragment'] == true ? 'fragment' : 'page',
    if (session['group'] != null) 'shared group ${session['group']}',
    if (session['firstDraw'] != null) 'first draw ${ms(session['firstDraw'])}',
    if (session['validate'] != null)
      issues == 0 ? 'valid' : '$issues issue${issues == 1 ? '' : 's'}',
  ].join(' · ');
}

/// `12:01:03.120` for a time in milliseconds since the epoch.
String clock(Object? millis) {
  if (millis is! int) return '';
  final time = DateTime.fromMillisecondsSinceEpoch(millis);
  String two(int value) => '$value'.padLeft(2, '0');
  return '${two(time.hour)}:${two(time.minute)}:${two(time.second)}.'
      '${'${time.millisecond}'.padLeft(3, '0')}';
}

/// The head line of a trigger: when, what fired it and where.
String describeTrigger(Map<String, Object?> trigger, Object? at) => [
  clock(at),
  '${trigger['event'] ?? '?'}',
  if (trigger['node'] != null) '#${trigger['node']}',
  if (trigger['location'] != null) '(${trigger['location']})',
].where((part) => part.isNotEmpty).join('  ');

/// The line of a step: its name and arguments, time and outcome.
String describeStep(Map<String, Object?> step) {
  final args = step['args'];
  final shown = step['sensitive'] == true
      ? ' (sensitive)'
      : args is Map && args.isNotEmpty
      ? ' $args'
      : '';
  final outcome = switch (step['status']) {
    'ok' when step['result'] != null => 'ok -> ${step['result']}',
    'ok' => 'ok',
    'error' => 'error ${step['error']}',
    'cancelled' => 'cancelled',
    _ => 'running',
  };
  return '${step['name']}$shown  ${ms(step['duration'])}  $outcome';
}

/// The line of a request to a service or of a navigation.
String describeCall(Map<String, Object?> entry) => switch (entry['kind']) {
  'service' =>
    '${entry['service']} ${entry['method']} ${entry['path']}  '
        '${ms(entry['duration'])}  '
        '${entry['status'] ?? 'failed: ${entry['error']}'}',
  _ =>
    '${entry['request']}  ${ms(entry['duration'])}  '
        '${entry['error'] == null ? 'ok -> ${entry['result']}' : 'failed: ${entry['error']}'}',
};

/// Who wrote the state, for the change log; `tool` is this tab.
String describeAuthor(String? author, {String? step}) => switch (author) {
  'step' => step == null ? 'step' : 'step $step',
  'tool' => 'tab',
  _ => author ?? '?',
};
