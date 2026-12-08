part of 'author.dart';

/// The page a [Feed] asks for, handed to its `load`: what the page action
/// receives, as expressions of its parameters.
///
/// ```dart
/// load: (page) => Do.get(api, '/orders',
///     query: {'cursor': page.cursor, 'limit': page.size}, into: response)
/// ```
final class FeedPage {
  FeedPage._(this._params);

  final Params _params;

  /// The `next` of the previous page with `by: .cursor`; `null` on the
  /// first page.
  Expr<Object?> get cursor => _params('cursor');

  /// The page number with `by: .page`, from `firstPage`.
  Expr<int?> get page => _params('page');

  /// How many items came so far, with `by: .offset`.
  Expr<int?> get offset => _params('offset');

  /// The `pageSize` of the feed.
  Expr<int> get size => _params('pageSize');

  /// The argument [name] of the `args` of the feed, evaluated when the
  /// page is asked.
  Expr<R> arg<R extends Object?>(String name) => _params<R>(name);
}

/// A list loaded page by page from a service, created with [feed]: the
/// document `feeds`.
///
/// Its state has the name of the feed and is read as any state: [items],
/// [status], [end], [error], [next] and [total]. Only the pages write it;
/// [loadMore] and [refresh] ask for them. A scrollable bound to it with
/// `feed:` loads the next page by itself near the end of the list and
/// shows the slots `loading`, `error`, `empty`, `end`, `loadingMore` and
/// `moreError` by status.
final class Feed<T extends Object?> {
  Feed._(
    this.name, {
    required this.by,
    required this.pageSize,
    required this.args,
    required this.firstPage,
    required this.autoload,
    required Value<Object?> Function(Ref<T> item)? key,
    required Action Function(FeedPage page) load,
  }) : _key = key {
    _born(this);
    _load = NamedAction<Object?>(
      'load${name[0].toUpperCase()}${name.substring(1)}',
      params: [...TramaFeed.requestKeys, ...args.keys],
      build: (p) => load(FeedPage._(p)),
    );
    _paramLabels[_load] = (param) => TramaFeed.requestKeys.contains(param)
        ? 'in the feed "$name", the page key'
        : 'in the feed "$name", the argument of args:';
  }

  /// The name of the feed and of its state.
  final String name;

  /// How the next page is asked for.
  final FeedPaging by;

  /// How many items a page asks for.
  final int pageSize;

  /// More arguments of the page action, evaluated when each page is
  /// asked.
  final Map<String, Value<Object?>> args;

  /// The number of the first page, with `by: .page`.
  final int firstPage;

  /// Whether the first page loads when a node bound to the feed shows up.
  final bool autoload;

  final Value<Object?> Function(Ref<T> item)? _key;
  late final NamedAction<Object?> _load;

  _N get _root => _Root(name)..feed = this;

  /// The items loaded so far, the pages joined in order.
  Expr<List<T>> get items => Expr._(_Member(_root, 'items'));

  /// `idle`, `loading`, `ready`, `loadingMore`, `refreshing`, `error` or
  /// `moreError`.
  Expr<String> get status => Expr._(_Member(_root, 'status'));

  /// Whether the last page came.
  Expr<bool> get end => Expr._(_Member(_root, 'end'));

  /// Why the last page failed, as `{type, message, data}`, or `null`.
  Expr<Map<String, Object?>?> get error => Expr._(_Member(_root, 'error'));

  /// Where the next page starts: the cursor, page or offset.
  Expr<Object?> get next => Expr._(_Member(_root, 'next'));

  /// The `total` the pages answered, or `null`.
  Expr<num?> get total => Expr._(_Member(_root, 'total'));

  /// `{"do": "loadMore", "feed": ...}`: the next page; ends when it comes
  /// or fails.
  Action loadMore() =>
      HostAction(SdkActionSpecs.loadMore, args: {'feed': this});

  /// `{"do": "refresh", "feed": ...}`: the feed again from the first page;
  /// ends when it comes or fails. The action of a `RefreshIndicator`.
  Action refresh() => HostAction(SdkActionSpecs.refresh, args: {'feed': this});

  Map<String, Object?> _toJson(AuthoringContext gen) {
    final where = 'feed "$name"';
    final key = _key;
    return {
      'load': _defineFeedLoad(_load),
      'by': by.name,
      'pageSize': pageSize,
      if (key != null)
        'key': gen.barrier(
          where,
          kind: _OwnerKind.function,
          () => gen.scoped(
            [_BuilderKey('item')],
            (bindings) =>
                _top(_toNode(key(Ref<T>._(_Bound(bindings.single.key))))),
          ),
        ),
      if (args.isNotEmpty)
        'args': gen.barrier(where, kind: _OwnerKind.function, () {
          gen.where.add(where);
          return {
            for (final MapEntry(:key, :value) in args.entries)
              key: _json(value),
          };
        }),
      if (by == FeedPaging.page && firstPage != 1) 'firstPage': firstPage,
      if (!autoload) 'autoload': false,
    };
  }
}

String _defineFeedLoad(NamedAction<Object?> action) {
  _define(action);
  return action.name;
}

/// Declares the feed [name]: a list loaded page by page, whose `load`
/// returns the action of **one** page. The session keeps the rest: where
/// to go on from, never asking twice at once, dropping late answers and
/// repeated items ([key]), joining the pages and knowing the end.
///
/// `load` becomes the named action `load<Name>` (`loadOrders`). It gets the
/// [FeedPage] and hands the page back with [Do.returns]: with
/// `by: .cursor`, `{'items': [...], 'next': cursor}` (a `null` `next` is
/// the end); with `.page` and `.offset`, `{'items': [...]}` or the list,
/// optionally with `total` or `hasMore` (a page shorter than [pageSize] is
/// the end). [args] are evaluated each time a page is asked, so two feeds
/// can share the same service with different filters.
///
/// ```dart
/// final filter = state('filter', 'open');
///
/// final orders = feed<Map<String, Object?>>(
///   'orders',
///   by: .cursor,
///   pageSize: 20,
///   key: (order) => order['id'],
///   args: {'status': filter},
///   load: (page) {
///     final r = local<HttpResult>('r');
///     return Do.get(shopApi, '/orders',
///             query: {'cursor': page.cursor, 'limit': page.size,
///                     'status': page.arg('status')},
///             into: r)
///         .then(Do.returns(.literal({'items': r.body['data'], 'next': r.body['next']})));
///   },
/// );
///
/// RefreshIndicator(
///   onRefresh: orders.refresh(),
///   child: ListView(
///     feed: orders,
///     empty: const Center(child: Text('No orders')),
///     children: [
///       ForEach(orders.items, (order) => ListTile(title: Text('${order['number']}')),
///           key: (order) => order['id']),
///     ],
///   ),
/// )
/// ```
///
/// When a filter changes, call [Feed.refresh] (with `debounce` on a
/// search field). [firstPage] goes only with `by: .page`; with
/// `autoload: false` the feed waits for a [Feed.loadMore] or
/// [Feed.refresh].
Feed<T> feed<T extends Object?>(
  String name, {
  required FeedPaging by,
  required Action Function(FeedPage page) load,
  int pageSize = 20,
  Value<Object?> Function(Ref<T> item)? key,
  Map<String, Value<Object?>> args = const {},
  int firstPage = 1,
  bool autoload = true,
}) {
  _checkName(name, 'feed name');
  if (pageSize < 1) _fail('feed "$name": pageSize must be at least 1');
  if (firstPage != 1 && by != FeedPaging.page) {
    _fail('feed "$name": firstPage goes only with by: .page');
  }
  if (firstPage < 0) _fail('feed "$name": firstPage must be at least 0');
  for (final arg in args.keys) {
    _checkName(arg, 'argument name of the feed "$name"');
    if (TramaFeed.requestKeys.contains(arg)) {
      _fail(
        'feed "$name": "$arg" is what the page already receives; pick '
        'another argument name',
      );
    }
  }
  return Feed._(
    name,
    by: by,
    pageSize: pageSize,
    args: Map.unmodifiable(args),
    firstPage: firstPage,
    autoload: autoload,
    key: key,
    load: load,
  );
}
