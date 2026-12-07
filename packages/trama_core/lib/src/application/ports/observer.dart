import '../../domain/errors.dart';
import '../../domain/manifest/capabilities.dart';
import '../../domain/manifest/manifest.dart';
import 'navigator.dart';
import 'service.dart';
import 'source.dart';

/// A listener of what happens in the SDK. It cannot change the flow.
///
/// Register several with `registry.observer`. An exception thrown by an
/// observer is caught and reported as a [TramaError] of kind
/// [ErrorKind.extension]; the other observers and the screen go on.
///
/// Use it for logs, analytics, performance traces and test assertions
/// (`RecordingObserver`). Observers are called synchronously: start slow
/// work without awaiting it.
///
/// Observers never see personal data or secrets: every observation is
/// redacted once by the `TramaRedactor` of the registry before the first
/// observer gets it, and all of them get the same copy. Values of keys such
/// as `password` or `token` (`TramaRegistry.redactKeys`), what the document
/// marks as sensitive and JWT or `Bearer` values in any text arrive as
/// `[REDACTED]`.
///
/// ```dart
/// final class Analytics implements TramaObserver {
///   @override
///   void observe(TramaObservation event) {
///     switch (event) {
///       case ScreenOpened(:final screen):
///         tracker.screenView(screen);
///       case ActionFailed(:final name, :final errorType):
///         tracker.error('$name:$errorType');
///       default:
///         break;
///     }
///   }
/// }
/// ```
abstract interface class TramaObserver {
  /// Called synchronously for every [event]. Switch over
  /// [TramaObservation] with a default case: new events may be added in a
  /// minor version.
  void observe(TramaObservation event);
}

/// Something an observer is told about. [screen] is the id of the screen
/// (or the `source` of a `defer` child), when there is one.
///
/// | Event | When |
/// |---|---|
/// | [ScreenOpened] / [ScreenClosed] | a session is created / disposed |
/// | [ScreenLoaded] / [ScreenLoadFailed] | the repository loaded a screen / gave up |
/// | [ActionStarted], [ActionCompleted], [ActionFailed], [ActionCancelled] | a registered action runs |
/// | [StateChanged] | a state write, after the state middlewares |
/// | [EventEmitted] | the document ran `emit` |
/// | [FeedDuplicated] | a page of a feed repeated items it already had |
/// | [Navigated] | a navigation (`push`, `pop`...) went through the navigation pipeline |
/// | [ServiceRequested] / [ServiceResponded] | a request to a named service |
/// | [ErrorReported] | an error went to `onError` |
///
/// The class is not `sealed` on purpose: new events (for tools such as
/// DevTools) arrive in minor versions, so a `switch` over an observation
/// needs a `default` (or `_`) case. Being `base`, it can only be extended,
/// never implemented, outside the SDK.
abstract base class TramaObservation {
  /// Creates an event of [screen].
  const TramaObservation({this.screen});

  /// The screen the event belongs to.
  final String? screen;

  /// What the event says, in a few words, for [toString].
  String get _details => '';

  /// A short line, such as `ActionStarted(shop/cart) shop.pay {amount: 1}`.
  /// Observers get redacted copies, so the line is redacted too. Long
  /// details are cut at 200 characters.
  @override
  String toString() {
    final details = _details;
    final shown = details.length <= 200
        ? details
        : '${details.substring(0, 197)}...';
    return '$runtimeType${screen == null ? '' : '($screen)'}'
        '${shown.isEmpty ? '' : ' $shown'}';
  }
}

String _ms(Duration duration) => '${duration.inMilliseconds} ms';

/// What started a sequence of steps: an event of a node or of the screen
/// (`tap`, `init`, `refresh`...), or the app running a named action.
///
/// Every step of the sequence, nested ones included, carries the same
/// trigger in its observations ([ActionStarted.trigger]) and in its
/// `TramaStepFrame`, so tools group the steps of one tap together.
final class ActionTrigger {
  /// Creates the trigger with the unique [id] of this firing.
  const ActionTrigger(this.id, {this.event, this.node, this.location});

  /// Unique in the process for each firing: two taps on the same button
  /// have different ids.
  final int id;

  /// The event, such as `tap`, `init` or `popRequest`; `run` when the app
  /// (or a feed) runs a named action of the document; `null` when unknown.
  final String? event;

  /// The `id` of the node whose `on` fired, as the document has it; `null`
  /// for events of the screen and calls of the app.
  final String? node;

  /// The JSON path of the handler, such as `root.children[3].on.tap`, or
  /// `actions.<name>` for a named action the app runs.
  final String? location;

  @override
  String toString() => [
    ?event,
    if (node != null) '#$node',
    if (location != null) '($location)',
  ].join(' ');
}

/// A session was opened with [params].
final class ScreenOpened extends TramaObservation {
  /// Creates the event.
  const ScreenOpened({super.screen, this.params = const {}});

  /// The checked screen parameters.
  final Map<String, Object?> params;

  @override
  String get _details => params.isEmpty ? 'opened' : 'opened $params';
}

/// A session was disposed.
final class ScreenClosed extends TramaObservation {
  /// Creates the event.
  const ScreenClosed({super.screen});

  @override
  String get _details => 'closed';
}

/// An event of a registered action run by a step: [ActionStarted] and the
/// one that ends it ([ActionCompleted], [ActionFailed] or
/// [ActionCancelled]).
///
/// Besides the action [name], it tells which step ran it ([invocation],
/// [location]), the step it is nested in ([parent]) and what started the
/// sequence ([trigger]), so tools pair the start with the end of
/// concurrent runs and draw the `then`/`onError`/`finally` chain.
abstract base class ActionObservation extends TramaObservation {
  /// Creates the event of the action [name].
  const ActionObservation({
    super.screen,
    required this.name,
    this.invocation,
    this.parent,
    this.location,
    this.trigger,
  });

  /// The action name.
  final String name;

  /// The id of the step that ran the action, unique in the process; the
  /// same in the [ActionStarted] and in the event that ends it. `null`
  /// when the event was not made by the interpreter.
  final int? invocation;

  /// The [invocation] of the step this one is nested in: the `run` or `if`
  /// around it, or the step whose `onError` or `finally` runs it. `null`
  /// at the top of a sequence.
  final int? parent;

  /// The JSON path of the step, such as `root.on.tap[1]`.
  final String? location;

  /// What started the sequence the step is part of.
  final ActionTrigger? trigger;
}

/// A registered action started. With [sensitive], [args] is `null`.
final class ActionStarted extends ActionObservation {
  /// Creates the event.
  const ActionStarted({
    super.screen,
    required super.name,
    this.args,
    this.sensitive = false,
    super.invocation,
    super.parent,
    super.location,
    super.trigger,
  });

  /// The evaluated arguments, or `null` for a sensitive action.
  final Map<String, Object?>? args;

  /// Whether the action spec is `sensitive`.
  final bool sensitive;

  @override
  String get _details =>
      sensitive ? '$name (sensitive)' : '$name ${args ?? {}}';
}

/// A registered action finished. With [sensitive], [result] is `null`.
final class ActionCompleted extends ActionObservation {
  /// Creates the event.
  const ActionCompleted({
    super.screen,
    required super.name,
    required this.duration,
    this.result,
    this.sensitive = false,
    super.invocation,
    super.parent,
    super.location,
    super.trigger,
  });

  /// Time from start to result, middlewares included.
  final Duration duration;

  /// The normalized result, or `null` for a sensitive action.
  final Object? result;

  /// Whether the action spec is `sensitive`.
  final bool sensitive;

  @override
  String get _details =>
      '$name done in ${_ms(duration)}${sensitive ? '' : ' -> $result'}';
}

/// A registered action failed. With [sensitive], [error] is `null` and only
/// [errorType] is told.
final class ActionFailed extends ActionObservation {
  /// Creates the event.
  const ActionFailed({
    super.screen,
    required super.name,
    required this.duration,
    required this.errorType,
    this.error,
    this.sensitive = false,
    super.invocation,
    super.parent,
    super.location,
    super.trigger,
  });

  /// Time from start to failure, middlewares included.
  final Duration duration;

  /// The `error.type` the document sees: `action`, `timeout`, `http`...
  final String errorType;

  /// What was thrown, or `null` for a sensitive action.
  final Object? error;

  /// Whether the action spec is `sensitive`.
  final bool sensitive;

  @override
  String get _details =>
      '$name failed ($errorType) in ${_ms(duration)}'
      '${error == null ? '' : ': $error'}';
}

/// A registered action was abandoned because its sequence was cancelled.
final class ActionCancelled extends ActionObservation {
  /// Creates the event.
  const ActionCancelled({
    super.screen,
    required super.name,
    required this.duration,
    super.invocation,
    super.parent,
    super.location,
    super.trigger,
  });

  /// Time from start to cancellation.
  final Duration duration;

  @override
  String get _details => '$name cancelled after ${_ms(duration)}';
}

/// The state changed at [path] (as `carrinho.itens[0]`; empty for the whole
/// state), after the state middlewares.
final class StateChanged extends TramaObservation {
  /// Creates the event.
  const StateChanged({
    super.screen,
    required this.path,
    this.old,
    this.value,
    this.author = StateAuthor.app,
    this.invocation,
  });

  /// The written path, relative to the state.
  final String path;

  /// The value before the write.
  final Object? old;

  /// The value written.
  final Object? value;

  /// Who wrote it.
  final StateAuthor author;

  /// The id of the `set` step that wrote it, when [author] is
  /// [StateAuthor.step] and someone observes or debugs the steps.
  final int? invocation;

  @override
  String get _details =>
      '${path.isEmpty ? '(all)' : path} = $value (${author.name})';
}

/// Who wrote the state, as [StateChanged.author] tells. New values may be
/// added in a minor version.
enum StateAuthor {
  /// A `set` step of the document.
  step,

  /// A component bound to the path (`bind`), as the user types or taps.
  bind,

  /// The app: `TramaSession.write` or a controller.
  app,

  /// A page of a feed.
  feed,

  /// A session hook restoring a value, as `PersistedState` does.
  restore,

  /// A development tool, such as the State panel of DevTools.
  tool,
}

/// A page of the feed [feed] brought items whose `key` the feed already
/// had; they were dropped. A warning: the service repeats items across
/// pages (the list changed between two pages, a cursor that goes back).
final class FeedDuplicated extends TramaObservation {
  /// Creates the event.
  const FeedDuplicated({super.screen, required this.feed, required this.keys});

  /// The name of the feed.
  final String feed;

  /// The keys of the items dropped.
  final List<Object?> keys;

  @override
  String get _details => '$feed dropped repeated $keys';
}

/// The document emitted [name] with [data]. With [sensitive] (an `emit`
/// with `"sensitive": true`), observers get `[REDACTED]` as the data.
final class EventEmitted extends TramaObservation {
  /// Creates the event.
  const EventEmitted({
    super.screen,
    required this.name,
    this.data,
    this.sensitive = false,
  });

  /// The event name.
  final String name;

  /// The event data.
  final Object? data;

  /// Whether the `emit` step marks its data as sensitive.
  final bool sensitive;

  @override
  String get _details => '$name $data';
}

/// A navigation went through the navigation pipeline and ended with
/// [result] or [error].
final class Navigated extends TramaObservation {
  /// Creates the event.
  const Navigated({
    super.screen,
    required this.request,
    required this.duration,
    this.result,
    this.error,
    this.invocation,
  });

  /// The request as it entered the pipeline.
  final NavigationRequest request;

  /// Time until the navigation completed.
  final Duration duration;

  /// What the opened screen or route returned.
  final Object? result;

  /// What was thrown, if the navigation failed.
  final Object? error;

  /// The id of the step whose action made this request (the
  /// [ActionObservation.invocation] of its `fetch`, for instance); `null`
  /// outside a step or when no observer watched the step.
  final int? invocation;

  @override
  String get _details =>
      '${request.action} in ${_ms(duration)}'
      '${error == null ? ' -> $result' : ' failed: $error'}';
}

/// A request is about to go through the pipeline of [service]. For a
/// [sensitive] service, [request] carries only the method and the path.
final class ServiceRequested extends TramaObservation {
  /// Creates the event.
  const ServiceRequested({
    super.screen,
    required this.service,
    required this.request,
    this.sensitive = false,
    this.invocation,
  });

  /// The service name.
  final String service;

  /// The request as it entered the pipeline.
  final TramaRequest request;

  /// Whether the service spec is `sensitive`.
  final bool sensitive;

  /// The id of the step whose action made this request (the
  /// [ActionObservation.invocation] of its `fetch`, for instance); `null`
  /// outside a step or when no observer watched the step.
  final int? invocation;

  @override
  String get _details => '$service ${request.method} ${request.path}';
}

/// The pipeline of [service] answered with [response] or failed with
/// [error]. For a [sensitive] service, [response] carries only the status
/// and [error] is `null`.
final class ServiceResponded extends TramaObservation {
  /// Creates the event.
  const ServiceResponded({
    super.screen,
    required this.service,
    required this.request,
    required this.duration,
    this.response,
    this.error,
    this.sensitive = false,
    this.invocation,
  });

  /// The service name.
  final String service;

  /// The request as it entered the pipeline.
  final TramaRequest request;

  /// Time until the response, middlewares included.
  final Duration duration;

  /// The response, unless the service threw.
  final TramaResponse? response;

  /// What was thrown, if the service failed.
  final Object? error;

  /// Whether the service spec is `sensitive`.
  final bool sensitive;

  /// The id of the step whose action made this request (the
  /// [ActionObservation.invocation] of its `fetch`, for instance); `null`
  /// outside a step or when no observer watched the step.
  final int? invocation;

  /// Whether the pipeline threw instead of answering.
  bool get failed => response == null;

  @override
  String get _details =>
      '$service ${request.method} ${request.path} '
      '${response?.status ?? 'failed'} in ${_ms(duration)}';
}

/// A screen was loaded by the repository: its file came from [origin] and
/// its manifest from [manifestOrigin].
final class ScreenLoaded extends TramaObservation {
  /// Creates the event.
  const ScreenLoaded({
    super.screen,
    required this.origin,
    required this.manifestOrigin,
    required this.hash,
    required this.duration,
    this.attempts = const [],
    this.stages = LoadStages.unknown,
    this.notModified = false,
    this.etag,
    this.manifestAge,
    this.entry,
    this.capabilities,
  });

  /// Where the screen file came from.
  final ScreenOrigin origin;

  /// Where the manifest came from.
  final ScreenOrigin manifestOrigin;

  /// The SHA-256 of the file, as in the manifest.
  final String hash;

  /// Time from `load` to the decoded document.
  final Duration duration;

  /// The origins that failed before the one that answered.
  final List<LoadAttempt> attempts;

  /// How the [duration] splits into the stages of the load.
  final LoadStages stages;

  /// Whether the file came from the remote source with no body: an HTTP
  /// `304 Not Modified` answered with the bytes the source kept
  /// ([SourceResponse.notModified]).
  final bool notModified;

  /// The `etag` the source gave for the file, when it gave one.
  final String? etag;

  /// How old the manifest was when it came from [ScreenOrigin.memory];
  /// `null` for the other origins.
  final Duration? manifestAge;

  /// The entry of the manifest that chose the file, with every candidate:
  /// `entry.explainSelection(capabilities)` tells why this one was opened.
  final ManifestEntry? entry;

  /// The capabilities the candidate was selected against.
  final Capabilities? capabilities;

  @override
  String get _details =>
      'from ${origin.name} (manifest ${manifestOrigin.name}) '
      'in ${_ms(duration)}';
}

/// The time of each stage of a screen load, as told by [ScreenLoaded].
///
/// The repository measures [manifest], [fetch], [sha] and [parse] for the
/// origin that answered; the time of the origins that failed before it is
/// only in [ScreenLoaded.duration]. [validate] is measured by tools that
/// check the document on load (DevTools, in debug and profile builds).
///
/// ```dart
/// case ScreenLoaded(:final screen, :final stages):
///   metrics.record(screen, 'parse', stages.parse);
/// ```
final class LoadStages {
  /// Creates the stages.
  const LoadStages({
    this.manifest = Duration.zero,
    this.fetch = Duration.zero,
    this.sha = Duration.zero,
    this.parse = Duration.zero,
    this.validate,
  });

  /// Nothing measured: every stage is zero.
  static const unknown = LoadStages();

  /// Getting the manifest that chose the file: from memory, the remote
  /// source, the cache or the bundled source.
  final Duration manifest;

  /// Reading the bytes of the file from the cache or a source.
  final Duration fetch;

  /// Checking the SHA-256 of the bytes against the manifest.
  final Duration sha;

  /// Decoding the bytes into the document, the `DocumentMiddleware`s
  /// included.
  final Duration parse;

  /// Checking the document against the contracts of the app; `null` when
  /// it was not checked (always, outside tools).
  final Duration? validate;

  @override
  String toString() =>
      'manifest ${manifest.inMilliseconds} ms, '
      'fetch ${fetch.inMilliseconds} ms, sha ${sha.inMilliseconds} ms, '
      'parse ${parse.inMilliseconds} ms'
      '${validate == null ? '' : ', validate ${validate!.inMilliseconds} ms'}';
}

/// The repository could not load a screen from any origin.
final class ScreenLoadFailed extends TramaObservation {
  /// Creates the event.
  const ScreenLoadFailed(this.error, {super.screen, required this.duration});

  /// The error `load` threw, of kind `load` or `version`.
  final TramaError error;

  /// Time from `load` to the failure.
  final Duration duration;

  @override
  String get _details => 'failed in ${_ms(duration)}: ${error.message}';
}

/// An error was reported by a screen.
final class ErrorReported extends TramaObservation {
  /// Creates the event.
  const ErrorReported(this.error, {super.screen});

  /// The reported error.
  final TramaError error;

  @override
  String get _details => '${error.kind.name}: ${error.message}';
}
