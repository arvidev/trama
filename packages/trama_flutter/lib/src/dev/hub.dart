import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:trama_core/trama.dart';

import 'transport.dart';

/// What the server of `trama dev` says changed: the screens of [namespace]
/// in [screens] (new or changed) and [removed]. A `null` [namespace] means
/// everything, as after the app reconnects.
final class DevChange {
  /// A change of [screens] and [removed] in [namespace].
  const DevChange(
    this.namespace, {
    this.screens = const {},
    this.removed = const {},
  });

  /// Everything may have changed.
  const DevChange.everything() : this(null);

  /// The namespace, or `null` for every one.
  final String? namespace;

  /// The ids of the new or changed screens, as `shop/home`.
  final Set<String> screens;

  /// The ids of the screens that are gone.
  final Set<String> removed;

  /// Whether the screen [id] must load again.
  bool affects(String id) =>
      namespace == null || screens.contains(id) || removed.contains(id);
}

/// An export that failed, as the server of `trama dev` reports it: the app
/// keeps the last good version and shows [message].
final class DevProblem {
  /// The failure of [package], whose screens are in [namespace].
  const DevProblem({
    required this.package,
    required this.namespace,
    required this.message,
  });

  /// Reads the data of an `error` event.
  factory DevProblem.fromJson(Map<String, Object?> json) {
    final problems = [
      for (final problem
          in json['problems'] is List
              ? json['problems']! as List
              : const <Object?>[])
        if (problem is Map && problem['severity'] != 'warning') problem,
    ];
    String describe(Map<Object?, Object?> problem) {
      final where = problem['screen'] ?? problem['source'];
      return where == null
          ? '${problem['message']}'
          : '$where: ${problem['message']}';
    }

    final message = problems.isEmpty
        ? '${json['message'] ?? 'the export failed'}'
        : describe(problems.first) +
              (problems.length > 1 ? ' (+${problems.length - 1} more)' : '');
    return DevProblem(
      package: '${json['package']}',
      namespace: json['namespace'] is String
          ? json['namespace']! as String
          : null,
      message: message,
    );
  }

  /// The screens package whose export failed.
  final String package;

  /// Its namespace, or `null` when unknown (every screen then shows it).
  final String? namespace;

  /// What failed, in one line.
  final String message;

  /// Whether it concerns the screens of [namespace].
  bool concerns(String? namespace) =>
      this.namespace == null || this.namespace == namespace;
}

/// Screens planned in the app itself, as a linked base_sdui
/// (`LocalScreens` of `local.dart`): [plan] runs again on every hot
/// reload.
abstract interface class DevPlanner {
  /// Plans the screens again and returns what changed since the last plan.
  List<DevChange> plan();

  /// What failed in the last plan, by namespace.
  Map<String, DevProblem> get problems;
}

/// The link of the app to the server of `trama dev`, or to the screens of
/// a linked base_sdui ([link]), in debug only: one
/// event stream per server, the [changes] it announces and the [problems]
/// of the exports that failed. `TramaScreen` and `defer` listen to it.
///
/// On a change, the manifests kept in memory by every repository that
/// loaded a screen ([track]) are expired first, so the next load (an open
/// screen reloading, or a screen opened later) reads the new one.
final class DevHub {
  DevHub._();

  /// The only hub.
  static final DevHub instance = DevHub._();

  final StreamController<DevChange> _changes = StreamController.broadcast();
  final ValueNotifier<Map<String, DevProblem>> _problems = ValueNotifier(
    const {},
  );
  final List<WeakReference<TramaRepository>> _repositories = [];
  Uri? _server;
  DevPlanner? _local;
  bool _replanning = false;
  DevTransport? _transport;
  StreamSubscription<DevMessage>? _subscription;
  Timer? _retry;
  int _failures = 0;
  bool _connected = false;

  /// Whether a dev source was made: only then screens listen.
  bool get active => _server != null || _local != null;

  /// The changes the server announces.
  Stream<DevChange> get changes => _changes.stream;

  /// The exports that failed, by package.
  ValueListenable<Map<String, DevProblem>> get problems => _problems;

  /// The first problem that concerns [namespace], or `null`.
  DevProblem? problemOf(String? namespace) {
    for (final problem in _problems.value.values) {
      if (problem.concerns(namespace)) return problem;
    }
    return null;
  }

  /// Listens to the events of [server] through [transport]; a second call
  /// for the same server does nothing.
  void connect(Uri server, DevTransport transport) {
    if (_server == server) return;
    reset();
    _server = server;
    _transport = transport;
    _listen();
  }

  /// Takes the changes from [screens], a base_sdui linked to the app: they
  /// are planned again on every hot reload ([reassembled]). A second call
  /// with the same screens does nothing.
  void link(DevPlanner screens) {
    if (identical(_local, screens)) return;
    reset();
    _local = screens;
    _problems.value = screens.problems;
  }

  /// Called on a hot reload (by every `TramaScope`): with a linked
  /// base_sdui, plans its screens again once the reload is done and
  /// announces what changed. Nothing otherwise.
  void reassembled() {
    final local = _local;
    if (local == null || _replanning) return;
    _replanning = true;
    scheduleMicrotask(() {
      _replanning = false;
      if (!identical(_local, local)) return;
      final changes = local.plan();
      _problems.value = local.problems;
      changes.forEach(announce);
    });
  }

  /// Expires the manifests of [repository] on every change.
  void track(TramaRepository? repository) {
    if (repository == null) return;
    _repositories.removeWhere((reference) => reference.target == null);
    if (_repositories.any(
      (reference) => identical(reference.target, repository),
    )) {
      return;
    }
    _repositories.add(WeakReference(repository));
  }

  /// Announces [change]: expires the tracked repositories, then tells the
  /// listeners.
  void announce(DevChange change) {
    for (final reference in _repositories) {
      reference.target?.expire(change.namespace);
    }
    _changes.add(change);
  }

  /// Forgets the server, the problems and the repositories (tests).
  void reset() {
    _retry?.cancel();
    _retry = null;
    unawaited(_subscription?.cancel());
    _subscription = null;
    _transport?.close();
    _transport = null;
    _server = null;
    _local = null;
    _replanning = false;
    _connected = false;
    _failures = 0;
    _repositories.clear();
    _problems.value = const {};
  }

  void _listen() {
    final server = _server;
    final transport = _transport;
    if (server == null || transport == null) return;
    _subscription = transport
        .events(devUri(server, 'events'))
        .listen(
          _message,
          onError: (Object _) {},
          onDone: _reconnect,
          cancelOnError: false,
        );
  }

  void _reconnect() {
    _subscription = null;
    if (_server == null) return;
    final delay = Duration(seconds: _failures < 5 ? 1 : 5);
    _failures++;
    _retry = Timer(delay, () {
      _retry = null;
      _listen();
    });
  }

  void _message(DevMessage message) {
    final Object? json;
    try {
      json = jsonDecode(message.data);
    } on FormatException {
      return;
    }
    if (json is! Map<String, Object?>) return;
    switch (message.event) {
      case 'ready':
        _failures = 0;
        _problems.value = {
          for (final error
              in json['errors'] is List
                  ? json['errors']! as List
                  : const <Object?>[])
            if (error is Map<String, Object?>)
              '${error['package']}': DevProblem.fromJson(error),
        };
        // Back after a drop: the screens may have changed meanwhile.
        if (_connected) announce(const DevChange.everything());
        _connected = true;
      case 'change':
        final namespace = json['namespace'];
        if (namespace is! String) return;
        announce(
          DevChange(
            namespace,
            screens: {...?_strings(json['screens'])},
            removed: {...?_strings(json['removed'])},
          ),
        );
      case 'error':
        final problem = DevProblem.fromJson(json);
        _problems.value = {..._problems.value, problem.package: problem};
      case 'fixed':
        _problems.value = {..._problems.value}..remove('${json['package']}');
    }
  }

  static Iterable<String>? _strings(Object? list) =>
      list is List ? list.whereType<String>() : null;
}

/// [base] and [child] joined by one `/`.
String _join(String base, String child) =>
    base.endsWith('/') ? '$base$child' : '$base/$child';

/// The URI of [path] under the server [base].
Uri devUri(Uri base, String path) => base.replace(path: _join(base.path, path));
