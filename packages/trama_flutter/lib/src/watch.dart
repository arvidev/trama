import 'package:flutter/foundation.dart';

import 'package:trama_core/trama.dart';

/// A value of the state as a [ValueListenable]: it listens to the state
/// only while it has listeners, and reads the current value otherwise.
/// What `TramaController.watch` and `TramaSharedState.watch` return. Not
/// exported.
final class PathWatch implements ValueListenable<Object?> {
  /// Reads the value with [read] and follows it with [listen].
  PathWatch(this._read, this._listen);

  final Object? Function() _read;
  final Subscription Function(void Function(Object? value) onChange) _listen;
  final List<VoidCallback> _listeners = [];
  Subscription? _subscription;
  Object? _value;
  bool _stopped = false;

  @override
  Object? get value => _subscription == null ? _read() : _value;

  @override
  void addListener(VoidCallback listener) {
    _listeners.add(listener);
    if (_listeners.length == 1 && !_stopped) {
      _value = _read();
      _subscription = _listen(_changed);
    }
  }

  @override
  void removeListener(VoidCallback listener) {
    if (!_listeners.remove(listener) || _listeners.isNotEmpty) return;
    _subscription?.cancel();
    _subscription = null;
  }

  void _changed(Object? value) {
    _value = value;
    for (final listener in List.of(_listeners)) {
      if (_listeners.contains(listener)) listener();
    }
  }

  /// Stops listening for good, as when the controller is disposed.
  void stop() {
    _stopped = true;
    _subscription?.cancel();
    _subscription = null;
  }
}
