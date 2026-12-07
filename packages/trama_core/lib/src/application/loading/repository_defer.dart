import '../../domain/errors.dart';
import '../../domain/protocol/screen_id.dart';
import '../ports/defer_resolver.dart';
import 'repository.dart';

/// The default [DeferResolver]: each `defer.source` is a screen id
/// (`ns/screen`, of any namespace) loaded by [repository].
///
/// ```dart
/// final session = TramaSession(
///   document: loaded.document,
///   defer: RepositoryDeferResolver(repository),
/// );
/// ```
///
/// Answers by position; a source that is not a screen id, or that fails to
/// load, fails only its own request. The `defer.params` become the
/// parameters of the child session, not part of the load.
final class RepositoryDeferResolver implements DeferResolver {
  /// Creates the resolver over [repository].
  const RepositoryDeferResolver(this.repository);

  /// Where the screens come from.
  final TramaRepository repository;

  @override
  Future<List<Object?>> resolve(List<DeferRequest> requests) =>
      Future.wait([for (final request in requests) _resolve(request)]);

  Future<Object?> _resolve(DeferRequest request) async {
    if (!ScreenId.isValid(request.source)) {
      return TramaError(
        kind: ErrorKind.defer,
        message: '"${request.source}" is not a screen id, such as "ns/screen"',
        source: request.source,
      );
    }
    try {
      return (await repository.load(ScreenId.parse(request.source))).document;
    } catch (error) {
      return error is Exception || error is Error ? error : Exception('$error');
    }
  }
}
