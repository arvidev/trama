import '../../../domain/contract/sdk_action_specs.dart';
import '../../../domain/errors.dart';
import '../../registry/definitions.dart';
import '../action_call.dart';

/// `{"do": "loadMore", "feed": "orders"}`: the next page of a feed of the
/// screen. A failure of the page goes to the `error` of the feed.
const loadMoreAction = ActionDefinition(SdkActionSpecs.loadMore, _loadMore);

/// `{"do": "refresh", "feed": "orders"}`: the feed again from the first
/// page. A failure of the page goes to the `error` of the feed.
const refreshAction = ActionDefinition(SdkActionSpecs.refresh, _refresh);

Future<Object?> _loadMore(ActionCall call) async {
  final (feeds, name) = _feed(call);
  await feeds.loadMore(name, call.context);
  return null;
}

Future<Object?> _refresh(ActionCall call) async {
  final (feeds, name) = _feed(call);
  await feeds.refresh(name, call.context);
  return null;
}

(FeedAccess, String) _feed(ActionCall call) {
  final state = call.state;
  if (state is! FeedAccess) {
    throw ActionException(
      '"${call.name}" runs only in a screen, whose feeds it loads',
    );
  }
  final feeds = state as FeedAccess;
  final name = call.string('feed');
  if (name == null || name.isEmpty) {
    throw ActionException('"${call.name}" needs "feed" with the feed name');
  }
  return (feeds, name);
}
