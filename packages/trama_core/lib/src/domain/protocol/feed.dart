import '../expr/ast.dart';
import 'document.dart';

/// How a feed asks for the next page: the `by` of a feed.
enum FeedPaging {
  /// The page action gets the `cursor` the previous page answered as
  /// `next` (`null` on the first page); the feed ends when `next` is
  /// `null`.
  cursor,

  /// The page action gets the `page` number, from `firstPage`.
  page,

  /// The page action gets the `offset`: how many items came so far.
  offset,
}

/// Where a feed is: the `status` of its state.
///
/// | Status | Meaning |
/// |---|---|
/// | [idle] | nothing asked yet |
/// | [loading] | the first page is on its way |
/// | [ready] | the pages loaded so far are in `items` |
/// | [loadingMore] | the next page is on its way |
/// | [refreshing] | the first page is on its way again; `items` stay until it comes |
/// | [error] | the first page failed; `error` says why |
/// | [moreError] | the next page failed; `items` stay and `error` says why |
enum FeedStatus {
  /// Nothing asked yet.
  idle,

  /// The first page is on its way.
  loading,

  /// The pages loaded so far are in `items`.
  ready,

  /// The next page is on its way.
  loadingMore,

  /// The first page is on its way again.
  refreshing,

  /// The first page failed.
  error,

  /// The next page failed.
  moreError,
}

/// A list loaded page by page, declared in the document `feeds`.
///
/// The document writes only the named action that loads **one** page; the
/// session keeps the rest: where to go on from, never asking twice at
/// once, dropping late answers and repeated items, joining the pages and
/// knowing the end. The state of the feed has the name of the feed and a
/// fixed shape ([initialState]); expressions read it as any state
/// (`orders.items`, `orders.status`), and only the session writes it.
///
/// ```json
/// "feeds": {
///   "orders": {"load": "loadOrders", "by": "cursor", "pageSize": 20,
///              "key": "item.id", "args": {"status": {"$": "filter"}}}
/// }
/// ```
///
/// The page action receives `cursor`, `page`, `offset` and `pageSize`, plus
/// the [args] evaluated when the page is asked, and returns
/// `{"items": [...], "next": ...}` (with `by: cursor`) or
/// `{"items": [...]}`, optionally with `total` or `hasMore` (with `page`
/// and `offset`, where a bare list is the items too).
final class TramaFeed {
  /// Creates the feed [name], loaded by the named action [load].
  const TramaFeed({
    required this.name,
    required this.load,
    required this.by,
    this.pageSize = 20,
    this.key,
    this.args = const {},
    this.firstPage = 1,
    this.autoload = true,
  });

  /// The names the page action receives besides [args].
  static const requestKeys = ['cursor', 'page', 'offset', 'pageSize'];

  /// The keys of the state of a feed.
  static const stateKeys = [
    'items',
    'status',
    'end',
    'error',
    'next',
    'total',
  ];

  /// The state of a feed before any page: no items, `idle`.
  static const initialState = <String, Object?>{
    'items': <Object?>[],
    'status': 'idle',
    'end': false,
    'error': null,
    'next': null,
    'total': null,
  };

  /// The name of the feed and of its state.
  final String name;

  /// The named action (`actions`) that loads one page.
  final String load;

  /// How the next page is asked for.
  final FeedPaging by;

  /// How many items a page asks for; the page action gets it as
  /// `pageSize`.
  final int pageSize;

  /// The identity of an item, an expression over the local `item`; a page
  /// item whose key is already in the feed is dropped.
  final TramaExpr? key;

  /// More arguments of the page action, evaluated each time a page is
  /// asked (`{"status": {"$": "filter"}}`).
  final Map<String, TramaValue> args;

  /// The number of the first page, with `by: page`.
  final int firstPage;

  /// Whether the first page loads by itself when a node bound to the feed
  /// shows up; without it, a `loadMore` or `refresh` starts the feed.
  final bool autoload;
}
