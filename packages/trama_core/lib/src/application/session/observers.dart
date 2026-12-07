import '../../domain/errors.dart';
import '../ports/observer.dart';
import '../redaction/redactor.dart';

/// Tells every observer about [event], redacted once by [redactor]: no
/// observer receives the raw values. [sensitiveState] and
/// [sensitiveParams] are what the document of the screen marks as
/// sensitive. An observer that throws is reported to [fail] and the others
/// still run. Nothing is redacted when there are no observers.
void notifyObservers(
  List<TramaObserver> observers,
  TramaObservation event,
  void Function(TramaError error) fail, {
  required TramaRedactor redactor,
  Set<String> sensitiveState = const {},
  Set<String> sensitiveParams = const {},
}) {
  if (observers.isEmpty) return;
  final shown = redactor.observation(
    event,
    sensitiveState: sensitiveState,
    sensitiveParams: sensitiveParams,
  );
  for (final observer in observers) {
    try {
      observer.observe(shown);
    } catch (error, stackTrace) {
      fail(
        TramaError(
          kind: ErrorKind.extension,
          message:
              'observer ${observer.runtimeType} failed on '
              '${event.runtimeType}: $error',
          documentId: event.screen,
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }
}

/// Sink for observer failures outside a session: the error goes to the
/// observers as [ErrorReported], and a failure while delivering it is
/// dropped, so a broken observer cannot loop.
void Function(TramaError error) observerFallback(
  List<TramaObserver> observers,
  TramaRedactor redactor,
) =>
    (error) => notifyObservers(
      observers,
      ErrorReported(error, screen: error.documentId),
      (_) {},
      redactor: redactor,
    );
