import '../../domain/errors.dart';
import '../../domain/support/redact_key.dart';
import '../loading/repository.dart';
import '../ports/navigator.dart';
import '../ports/observer.dart';
import '../ports/service.dart';
import '../ports/source.dart';

/// Hides personal data and secrets before an observation reaches the
/// observers, and before an error reaches `onError`.
///
/// The SDK applies it once per observation, so every observer (the
/// `LoggingObserver`, the inspector, analytics of the app) sees the same
/// redacted copy and none sees the raw values. Configure it with
/// `TramaRegistry.redactKeys`; there is one per registry.
///
/// What it hides, replaced by [marker]:
///
/// - **Keys picked by [keys]**, at any depth of maps and lists: the values
///   of `{"password": ...}` in state, parameters, action arguments and
///   results, event data, request and response bodies, headers and query
///   parameters, and the old and new values of a state path with such a
///   segment (`user.password`).
/// - **What the document marks as sensitive**: the state keys in
///   `"sensitive"` (`state(..., sensitive: true)` in the DSL), the
///   parameters declared with `"sensitive": true`, the data of an `emit`
///   with `"sensitive": true`.
/// - **Secrets in any text**, under any key: values shaped like a JWT or a
///   JWE (`eyJ...` with three or five segments separated by dots) and
///   `Bearer <value>`, in values, messages and error texts.
///
/// It never throws: a value it fails to read becomes [marker]. Maps and
/// lists deeper than [maxDepth], and a map or list that contains itself,
/// become [marker] too.
///
/// ```dart
/// final redactor = TramaRedactor(RedactKey.defaults);
/// redactor.value({'user': 'ada', 'password': 'x'});
/// // {user: ada, password: [REDACTED]}
/// redactor.text('Authorization: Bearer abc.def');
/// // Authorization: [REDACTED]
/// ```
final class TramaRedactor {
  /// A redactor that picks the keys of [keys].
  TramaRedactor(Iterable<RedactKey> keys, {this.maxDepth = 32})
    : keys = List.unmodifiable(keys);

  /// The redactor of a registry that set no keys: [RedactKey.initial],
  /// which is [RedactKey.defaults] unless the build defines
  /// `trama.redactKeys`.
  static final TramaRedactor standard = TramaRedactor(RedactKey.initial);

  /// What replaces a hidden value.
  static const marker = '[REDACTED]';

  /// The rules that pick the keys whose values are hidden.
  final List<RedactKey> keys;

  /// How deep maps and lists are followed; deeper ones become [marker].
  final int maxDepth;

  static final _jwt = RegExp(
    r'(?<![A-Za-z0-9_\-])eyJ[A-Za-z0-9_\-]{2,}\.[A-Za-z0-9_\-]*\.'
    r'[A-Za-z0-9_\-]*(?:\.[A-Za-z0-9_\-]*\.[A-Za-z0-9_\-]*)?'
    r'(?![A-Za-z0-9_\-])',
  );

  static final _bearer = RegExp(
    r'\bBearer\s+[^\s,;"'
    "'"
    r'\]\)}]+',
    caseSensitive: false,
  );

  /// Whether one of [keys] picks [key].
  bool picks(String key) {
    for (final rule in keys) {
      if (rule.matches(key)) return true;
    }
    return false;
  }

  /// [text] with JWT and JWE shaped values and `Bearer <value>` replaced by
  /// [marker]; the same string when it has none.
  String text(String text) {
    try {
      return _text(text);
    } catch (_) {
      return marker;
    }
  }

  /// A redacted copy of [value]: maps (of any type) and iterables are
  /// copied with the values of picked keys hidden, texts lose their
  /// secrets, errors and requests are copied with redacted parts. Returns
  /// [value] itself when nothing had to change.
  Object? value(Object? value) => _safe(value, 0, null);

  /// A redacted copy of [error]: its message, source and cause; the same
  /// error when nothing had to change.
  TramaError error(TramaError error) {
    try {
      return _error(error, 0, null);
    } catch (_) {
      return TramaError(
        kind: error.kind,
        message: marker,
        documentId: error.documentId,
        nodeId: error.nodeId,
      );
    }
  }

  /// A redacted copy of [event] for the observers. [sensitiveState] are the
  /// state keys and [sensitiveParams] the parameters the document marks as
  /// sensitive. Returns [event] itself when nothing had to change.
  TramaObservation observation(
    TramaObservation event, {
    Set<String> sensitiveState = const {},
    Set<String> sensitiveParams = const {},
  }) {
    try {
      return _observation(event, sensitiveState, sensitiveParams);
    } catch (_) {
      return event is ErrorReported
          ? ErrorReported(error(event.error), screen: event.screen)
          : _Unreadable(event);
    }
  }

  /// A redacted copy of the map [values] (the state, `env` or parameters of
  /// a screen), hiding also the values of [sensitive] top-level keys.
  Map<String, Object?> map(
    Map<String, Object?> values, {
    Set<String> sensitive = const {},
  }) {
    try {
      final result = _map(values, 0, null, sensitive);
      return result is Map<String, Object?> ? result : const {};
    } catch (_) {
      return {for (final key in values.keys) key: marker};
    }
  }

  /// Whether a write to the state [path] (`user.password`, `items[0].pin`)
  /// is hidden: its first key is in [sensitiveState] or one of its keys is
  /// picked by [keys].
  bool hidesPath(String path, Set<String> sensitiveState) {
    if (path.isEmpty) return false;
    var first = true;
    for (final part in path.split('.')) {
      final bracket = part.indexOf('[');
      final key = bracket < 0 ? part : part.substring(0, bracket);
      if (key.isEmpty) continue;
      if (first && sensitiveState.contains(key)) return true;
      first = false;
      if (picks(key)) return true;
    }
    return false;
  }

  String _text(String text) {
    if (text.length < 8) return text;
    final jwt = text.contains('eyJ');
    final bearer = _bearer.hasMatch(text);
    if (!jwt && !bearer) return text;
    var result = text;
    if (bearer) result = result.replaceAll(_bearer, marker);
    if (jwt) result = result.replaceAll(_jwt, marker);
    return result == text ? text : result;
  }

  Object? _safe(Object? value, int depth, Set<Object>? seen) {
    try {
      return _value(value, depth, seen);
    } catch (_) {
      return marker;
    }
  }

  Object? _value(Object? value, int depth, Set<Object>? seen) {
    switch (value) {
      case null || bool() || num() || Enum() || Duration() || DateTime():
        return value;
      case String():
        return _text(value);
      case _ when depth >= maxDepth:
        return marker;
      case Map<Object?, Object?>():
        return _map(value, depth, seen, const {});
      case Iterable<Object?>():
        return _iterable(value, depth, seen);
      case TramaError():
        return _error(value, depth, seen);
      case ActionException(:final message, :final type, :final data):
        final shownMessage = _text(message);
        final shownData = _safe(data, depth + 1, seen);
        if (identical(shownMessage, message) && identical(shownData, data)) {
          return value;
        }
        return ActionException(shownMessage, type: type, data: shownData);
      case TramaRequest():
        return _request(value, depth, seen);
      case TramaResponse():
        return _response(value, depth, seen);
      case LoadAttempt():
        return _attempt(value, depth, seen);
      default:
        final text = value.toString();
        final shown = _text(text);
        return identical(shown, text) ? value : shown;
    }
  }

  Object? _map(
    Map<Object?, Object?> source,
    int depth,
    Set<Object>? seen,
    Set<String> sensitive,
  ) {
    final path = seen ??= Set.identity();
    if (!path.add(source)) return marker;
    try {
      final keys = <Object?>[];
      final values = <Object?>[];
      var changed = false;
      for (final entry in source.entries) {
        final key = entry.key;
        final item = entry.value;
        final Object? shown;
        if (item == null) {
          shown = null;
        } else if (key is String && (sensitive.contains(key) || picks(key))) {
          shown = marker;
        } else {
          shown = _safe(item, depth + 1, path);
        }
        if (!identical(shown, item)) changed = true;
        keys.add(key);
        values.add(shown);
      }
      if (!changed) return source;
      final Map<Object?, Object?> copy = source is Map<String, Object?>
          ? <String, Object?>{}
          : <Object?, Object?>{};
      for (var i = 0; i < keys.length; i++) {
        copy[keys[i]] = values[i];
      }
      return copy;
    } finally {
      path.remove(source);
    }
  }

  Object? _iterable(Iterable<Object?> value, int depth, Set<Object>? seen) {
    final path = seen ??= Set.identity();
    if (!path.add(value)) return marker;
    try {
      final items = <Object?>[];
      var changed = false;
      for (final item in value) {
        final shown = _safe(item, depth + 1, path);
        if (!identical(shown, item)) changed = true;
        items.add(shown);
      }
      if (!changed) return value;
      return value is Set<Object?> ? items.toSet() : items;
    } finally {
      path.remove(value);
    }
  }

  Map<String, String> _strings(Map<String, String> values) {
    Map<String, String>? copy;
    for (final MapEntry(:key, :value) in values.entries) {
      final shown = picks(key) ? marker : _text(value);
      if (copy == null && !identical(shown, value)) copy = {...values};
      copy?[key] = shown;
    }
    return copy ?? values;
  }

  TramaRequest _request(TramaRequest request, int depth, Set<Object>? seen) {
    final path = _text(request.path);
    final query = _strings(request.query);
    final headers = _strings(request.headers);
    final body = _safe(request.body, depth + 1, seen);
    if (identical(path, request.path) &&
        identical(query, request.query) &&
        identical(headers, request.headers) &&
        identical(body, request.body)) {
      return request;
    }
    return TramaRequest(
      method: request.method,
      path: path,
      query: query,
      headers: headers,
      body: body,
      service: request.service,
      cancellation: request.cancellation,
    );
  }

  TramaResponse _response(
    TramaResponse response,
    int depth,
    Set<Object>? seen,
  ) {
    final headers = _strings(response.headers);
    final body = _safe(response.body, depth + 1, seen);
    if (identical(headers, response.headers) &&
        identical(body, response.body)) {
      return response;
    }
    return TramaResponse(response.status, body: body, headers: headers);
  }

  LoadAttempt _attempt(LoadAttempt attempt, int depth, Set<Object>? seen) {
    final error = _safe(attempt.error, depth + 1, seen);
    return identical(error, attempt.error)
        ? attempt
        : LoadAttempt(attempt.origin, attempt.path, error ?? marker);
  }

  TramaError _error(TramaError error, int depth, Set<Object>? seen) {
    final message = _text(error.message);
    final source = error.source;
    final shownSource = source == null ? null : _text(source);
    if (error is TramaLoadError) {
      final attempts = [
        for (final attempt in error.attempts) _attempt(attempt, depth, seen),
      ];
      var same = identical(message, error.message);
      for (var i = 0; same && i < attempts.length; i++) {
        same = identical(attempts[i], error.attempts[i]);
      }
      if (same) return error;
      return TramaLoadError(
        kind: error.kind,
        message: message,
        screen: error.screen,
        missing: error.missing,
        attempts: List.unmodifiable(attempts),
      );
    }
    final cause = _safe(error.cause, depth + 1, seen);
    if (identical(message, error.message) &&
        identical(shownSource, source) &&
        identical(cause, error.cause)) {
      return error;
    }
    return TramaError(
      kind: error.kind,
      message: message,
      documentId: error.documentId,
      nodeId: error.nodeId,
      source: shownSource,
      cause: cause,
      stackTrace: error.stackTrace,
    );
  }

  NavigationTarget _target(NavigationTarget target) => switch (target) {
    ScreenTarget(:final id, :final params) => switch (value(params)) {
      final Map<String, Object?> shown when !identical(shown, params) =>
        ScreenTarget(id, params: shown),
      _ => target,
    },
    RouteTarget(:final name, :final arguments) => switch (value(arguments)) {
      final shown when !identical(shown, arguments) => RouteTarget(
        name,
        arguments: shown,
      ),
      _ => target,
    },
    NodeTarget() => target,
  };

  NavigationRequest _navigation(NavigationRequest request) {
    switch (request) {
      case Push(:final target, :final context):
        final shown = _target(target);
        return identical(shown, target)
            ? request
            : Push(shown, context: context);
      case PushReplacement(:final target, :final result, :final context):
        final shown = _target(target);
        final shownResult = value(result);
        return identical(shown, target) && identical(shownResult, result)
            ? request
            : PushReplacement(shown, result: shownResult, context: context);
      case PushAndRemoveUntil(:final target, :final until, :final context):
        final shown = _target(target);
        return identical(shown, target)
            ? request
            : PushAndRemoveUntil(shown, until, context: context);
      case PopAndPush(:final target, :final result, :final context):
        final shown = _target(target);
        final shownResult = value(result);
        return identical(shown, target) && identical(shownResult, result)
            ? request
            : PopAndPush(shown, result: shownResult, context: context);
      case Pop(:final result, :final context):
        final shown = value(result);
        return identical(shown, result) ? request : Pop(shown, context);
      case MaybePop(:final result, :final context):
        final shown = value(result);
        return identical(shown, result) ? request : MaybePop(shown, context);
      case Present(:final presentation, :final context):
        final content = _target(presentation.content);
        final options = value(presentation.options);
        if (identical(content, presentation.content) &&
            identical(options, presentation.options)) {
          return request;
        }
        return Present(
          presentation.copyWith(
            content: content,
            options: options is Map<String, Object?> ? options : const {},
          ),
          context: context,
        );
      case PopUntil():
        return request;
    }
  }

  TramaObservation _observation(
    TramaObservation event,
    Set<String> sensitiveState,
    Set<String> sensitiveParams,
  ) {
    final screen = event.screen;
    switch (event) {
      case ScreenOpened(:final params):
        final shown = map(params, sensitive: sensitiveParams);
        return identical(shown, params)
            ? event
            : ScreenOpened(screen: screen, params: shown);
      case ActionStarted(:final name, :final args, :final sensitive):
        if (args == null) return event;
        final shown = map(args);
        return identical(shown, args)
            ? event
            : ActionStarted(
                screen: screen,
                name: name,
                args: shown,
                sensitive: sensitive,
                invocation: event.invocation,
                parent: event.parent,
                location: event.location,
                trigger: event.trigger,
              );
      case ActionCompleted(
        :final name,
        :final duration,
        :final result,
        :final sensitive,
      ):
        final shown = value(result);
        return identical(shown, result)
            ? event
            : ActionCompleted(
                screen: screen,
                name: name,
                duration: duration,
                result: shown,
                sensitive: sensitive,
                invocation: event.invocation,
                parent: event.parent,
                location: event.location,
                trigger: event.trigger,
              );
      case ActionFailed(
        :final name,
        :final duration,
        :final errorType,
        :final error,
        :final sensitive,
      ):
        final shown = value(error);
        return identical(shown, error)
            ? event
            : ActionFailed(
                screen: screen,
                name: name,
                duration: duration,
                errorType: errorType,
                error: shown,
                sensitive: sensitive,
                invocation: event.invocation,
                parent: event.parent,
                location: event.location,
                trigger: event.trigger,
              );
      case StateChanged(:final path, :final old, value: final written):
        final Object? shownOld;
        final Object? shownValue;
        if (hidesPath(path, sensitiveState)) {
          shownOld = old == null ? null : marker;
          shownValue = written == null ? null : marker;
        } else if (path.isEmpty) {
          shownOld = _whole(old, sensitiveState);
          shownValue = _whole(written, sensitiveState);
        } else {
          shownOld = value(old);
          shownValue = value(written);
        }
        return identical(shownOld, old) && identical(shownValue, written)
            ? event
            : StateChanged(
                screen: screen,
                path: path,
                old: shownOld,
                value: shownValue,
                author: event.author,
                invocation: event.invocation,
              );
      case FeedDuplicated(:final feed, :final keys):
        final shown = value(keys);
        return identical(shown, keys)
            ? event
            : FeedDuplicated(
                screen: screen,
                feed: feed,
                keys: shown is List<Object?> ? shown : const [],
              );
      case EventEmitted(:final name, :final data, :final sensitive):
        final shown = sensitive ? (data == null ? null : marker) : value(data);
        return identical(shown, data)
            ? event
            : EventEmitted(
                screen: screen,
                name: name,
                data: shown,
                sensitive: sensitive,
              );
      case Navigated(
        :final request,
        :final duration,
        :final result,
        :final error,
      ):
        final shownRequest = _navigation(request);
        final shownResult = value(result);
        final shownError = value(error);
        return identical(shownRequest, request) &&
                identical(shownResult, result) &&
                identical(shownError, error)
            ? event
            : Navigated(
                screen: screen,
                request: shownRequest,
                duration: duration,
                result: shownResult,
                error: shownError,
                invocation: event.invocation,
              );
      case ServiceRequested(:final service, :final request, :final sensitive):
        final shown = _request(request, 0, null);
        return identical(shown, request)
            ? event
            : ServiceRequested(
                screen: screen,
                service: service,
                request: shown,
                sensitive: sensitive,
                invocation: event.invocation,
              );
      case ServiceResponded(
        :final service,
        :final request,
        :final duration,
        :final response,
        :final error,
        :final sensitive,
      ):
        final shownRequest = _request(request, 0, null);
        final shownResponse = response == null
            ? null
            : _response(response, 0, null);
        final shownError = value(error);
        return identical(shownRequest, request) &&
                identical(shownResponse, response) &&
                identical(shownError, error)
            ? event
            : ServiceResponded(
                screen: screen,
                service: service,
                request: shownRequest,
                duration: duration,
                response: shownResponse,
                error: shownError,
                sensitive: sensitive,
                invocation: event.invocation,
              );
      case ScreenLoaded(
        :final origin,
        :final manifestOrigin,
        :final hash,
        :final duration,
        :final attempts,
      ):
        final shown = [
          for (final attempt in attempts) _attempt(attempt, 0, null),
        ];
        var same = true;
        for (var i = 0; same && i < shown.length; i++) {
          same = identical(shown[i], attempts[i]);
        }
        return same
            ? event
            : ScreenLoaded(
                screen: screen,
                origin: origin,
                manifestOrigin: manifestOrigin,
                hash: hash,
                duration: duration,
                attempts: List.unmodifiable(shown),
                stages: event.stages,
                notModified: event.notModified,
                etag: event.etag,
                manifestAge: event.manifestAge,
                entry: event.entry,
                capabilities: event.capabilities,
              );
      case ScreenLoadFailed(:final error, :final duration):
        final shown = this.error(error);
        return identical(shown, error)
            ? event
            : ScreenLoadFailed(shown, screen: screen, duration: duration);
      case ErrorReported(:final error):
        final shown = this.error(error);
        return identical(shown, error)
            ? event
            : ErrorReported(shown, screen: screen);
      default:
        return event;
    }
  }

  Object? _whole(Object? state, Set<String> sensitiveState) =>
      state is Map<String, Object?>
      ? map(state, sensitive: sensitiveState)
      : value(state);
}

/// What observers get for an observation the redactor could not read: only
/// its screen and type.
final class _Unreadable extends TramaObservation {
  _Unreadable(TramaObservation event)
    : type = event.runtimeType.toString(),
      super(screen: event.screen);

  final String type;

  @override
  String toString() => '$type ${TramaRedactor.marker}';
}
