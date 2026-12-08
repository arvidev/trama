import '../../domain/contract/specs.dart';
import '../../domain/errors.dart';
import '../ports/middleware.dart';
import '../ports/navigator.dart';
import '../ports/service.dart';

/// Sends a navigation through the `NavigationMiddleware`s composed around a
/// navigator.
typedef NavigationPipelineOf = Pipeline<NavigationRequest, Object?> Function(
  TramaNavigator navigator,
);

/// What an action reaches besides state and context: the named services of
/// the app and the navigation pipeline.
///
/// `TramaRegistry.freeze` builds it once (in `TramaExtensions.ports`), with
/// every service already wrapped by its middlewares, observers and
/// `timeout`. The SDK effects `fetch` and the navigation actions use it,
/// and so can the actions of the host.
///
/// ```dart
/// final class SyncHandler extends TramaActionHandler<Sync> {
///   const SyncHandler();
///
///   @override
///   Future<Object?> handle(Sync action, ActionCall call) async {
///     final response = await call.ports.service('shop.orders')!.send(
///       TramaRequest(
///         method: 'POST',
///         path: '/sync',
///         cancellation: call.cancellation,
///       ),
///     );
///     return response.status;
///   }
/// }
/// ```
final class ActionPorts {
  /// Creates the ports. Without [navigation], requests go straight to the
  /// navigator.
  const ActionPorts({
    this.services = const {},
    this.serviceSpecs = const {},
    NavigationPipelineOf? navigation,
  }) : _navigation = navigation;

  /// No service and the direct navigation path.
  static const none = ActionPorts();

  /// The services by name, as `RegistrySnapshot.services`.
  final Map<String, TramaService> services;

  /// The contracts of [services], by name.
  final Map<String, ServiceSpec> serviceSpecs;

  final NavigationPipelineOf? _navigation;

  /// The service [name], or `null` when the app did not register it.
  TramaService? service(String name) => services[name];

  /// The contract of the service [name], or `null`.
  ServiceSpec? serviceSpec(String name) => serviceSpecs[name];

  /// Sends [request] through the navigation middlewares to the navigator of
  /// its context. Fails with an [ActionException] when the context has no
  /// navigator, as when the action runs outside a screen.
  Future<Object?> navigate(NavigationRequest request) {
    final navigator = request.context.navigator;
    if (navigator == null) {
      return Future.error(
        ActionException(
          'no navigator: "${request.action}" needs a screen context with a '
          'TramaNavigator (TramaScreen and TramaView give one)',
        ),
      );
    }
    final navigation = _navigation;
    if (navigation == null) return request.applyTo(navigator);
    return navigation(navigator)(request);
  }
}
