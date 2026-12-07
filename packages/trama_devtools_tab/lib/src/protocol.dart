import 'dart:async';

/// An event the app posted: `trama:sessions` or `trama:load`.
final class TabEvent {
  /// Creates the event [kind] with [data].
  const TabEvent(this.kind, this.data);

  /// The kind, such as `trama:load`.
  final String kind;

  /// The JSON the app posted.
  final Map<String, Object?> data;
}

/// What the tab asks the app (`ext.trama.*`, protocol 1) and hears from
/// it. `ServiceTabClient` talks to the app through DevTools; tests give a
/// fake.
abstract interface class TabClient {
  /// Runs the command `ext.trama.<command>` and returns its `data`; throws
  /// a [StateError] with the error of the app.
  Future<Object?> call(String command, [Map<String, String> args]);

  /// The `trama:*` events of the app.
  Stream<TabEvent> get events;
}

/// Opens a place of the screen DSL in the editor of the developer. The
/// sources come from the source maps of the app:
/// `{package, file, line, column}`.
abstract interface class SourceOpener {
  /// Whether an editor can open files now.
  Future<bool> available();

  /// Opens [source] in the editor.
  Future<void> open(Map<String, Object?> source);
}

/// `lib/screens/cart.dart:88` for a source of the app, or `null`.
String? sourceText(Object? source) =>
    source is Map ? '${source['file']}:${source['line']}' : null;
