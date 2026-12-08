import '../../registry/registry.dart';
import 'feeds.dart';
import 'fetch.dart';
import 'navigation.dart';

export 'navigation.dart' show navigationTarget;

/// Registers the SDK effects: `fetch` and the navigation actions with the
/// names of the Flutter `Navigator` (`push`, `pushReplacement`,
/// `pushAndRemoveUntil`, `popAndPush`, `pop`, `maybePop`, `popUntil`,
/// `canPop`), `showGeneralDialog` and the actions of the feeds
/// (`loadMore`, `refresh`).
///
/// `coreWidgets` of `trama_flutter` (and so `materialComponents` of
/// `trama_components`) already uses it; a registry without them adds it with
/// `registry.use(sdkActions)`. The names have no dot and are reserved: only
/// these definitions can take them.
///
/// ```dart
/// final registry = TramaRegistry<void>()
///   ..use(coreFunctions)
///   ..use(sdkActions)
///   ..service(ordersApi, OrdersHttpService(client));
/// ```
void sdkActions<B>(TramaRegistry<B> registry) => registry
  ..action(fetchAction)
  ..action(pushAction)
  ..action(pushReplacementAction)
  ..action(pushAndRemoveUntilAction)
  ..action(popAndPushAction)
  ..action(popAction)
  ..action(maybePopAction)
  ..action(popUntilAction)
  ..action(canPopAction)
  ..action(showGeneralDialogAction)
  ..action(loadMoreAction)
  ..action(refreshAction);
