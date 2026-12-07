import 'dart:async';

import '../../domain/errors.dart';
import '../../domain/protocol/document.dart';
import '../../domain/protocol/feed.dart';
import '../../domain/values.dart';
import '../actions/action_call.dart';
import '../eval/evaluator.dart';
import '../eval/scope.dart';

/// Runs the page action [load] with [args]; throws an [ActionException]
/// when it fails, completes with `null` when [token] is cancelled.
typedef FeedPageRunner = Future<Object?> Function(
  String load,
  Map<String, Object?> args,
  ActionContext context,
  CancelToken token,
);

final class _Load {
  _Load(this.generation, this.token, this.refresh, this.args);

  final int generation;
  final CancelToken token;
  final bool refresh;
  final _Args args;
  late final Future<void> done;
}

/// The `args` of a feed evaluated for one page, or why they failed.
typedef _Args = ({Map<String, Object?>? values, ExpressionException? error});

final class _Page {
  const _Page(this.items, {this.next, this.total, this.hasMore});

  final List<Object?> items;
  final Object? next;
  final Object? total;
  final bool? hasMore;
}

/// The feeds of a session: one load at a time per feed, each with its own
/// [CancelToken] and generation, so a late answer never overwrites a newer
/// one. Not exported; `TramaSession` drives it.
final class FeedEngine {
  /// Creates the engine of the session.
  FeedEngine({
    required Map<String, TramaFeed> Function() feeds,
    required Map<String, Object?> Function(String feed) read,
    required void Function(String feed, Map<String, Object?> value) write,
    required FeedPageRunner runPage,
    required Object? Function(TramaValue value, Scope scope) resolve,
    required CancelToken Function() token,
    required void Function(String feed, List<Object?> keys) duplicated,
    required void Function(TramaError error) report,
  }) : _feeds = feeds,
       _read = read,
       _write = write,
       _runPage = runPage,
       _resolve = resolve,
       _token = token,
       _duplicated = duplicated,
       _report = report;

  final Map<String, TramaFeed> Function() _feeds;
  final Map<String, Object?> Function(String feed) _read;
  final void Function(String feed, Map<String, Object?> value) _write;
  final FeedPageRunner _runPage;
  final Object? Function(TramaValue value, Scope scope) _resolve;
  final CancelToken Function() _token;
  final void Function(String feed, List<Object?> keys) _duplicated;
  final void Function(TramaError error) _report;
  final Map<String, _Load> _loads = {};
  final Map<String, int> _generations = {};

  TramaFeed _feed(String name) =>
      _feeds()[name] ??
      (throw ActionException(
        '"$name" is not a feed of the screen; declare it in "feeds"',
        type: 'feed-unknown',
      ));

  static FeedStatus _status(Map<String, Object?> state) =>
      FeedStatus.values
          .where((status) => status.name == state['status'])
          .firstOrNull ??
      FeedStatus.idle;

  static List<Object?> _items(Map<String, Object?> state) =>
      switch (state['items']) {
        final List<Object?> items => items,
        _ => const [],
      };

  /// The next page of [name]: the first one while nothing came or the
  /// first page failed. Ignored while a page is on its way (the returned
  /// future is that page) and after the end. [automatic] is the load the
  /// end of the list asks for: it does not retry after a failure.
  Future<void> loadMore(
    String name,
    ActionContext context, {
    bool automatic = false,
  }) {
    final feed = _feed(name);
    final running = _loads[name];
    if (running != null) return running.done;
    final state = _read(name);
    if (state['end'] == true) return Future.value();
    final status = _status(state);
    if (automatic &&
        (status == FeedStatus.moreError || status == FeedStatus.error)) {
      return Future.value();
    }
    final first = status == FeedStatus.idle || status == FeedStatus.error;
    return _start(
      feed,
      state,
      context,
      refresh: false,
      status: first ? FeedStatus.loading : FeedStatus.loadingMore,
    );
  }

  /// [name] again from the first page, cancelling the page on its way. A
  /// refresh already running with the same `args` is the one returned; with
  /// other `args` (the filter changed meanwhile) it is cancelled too.
  Future<void> refresh(String name, ActionContext context) {
    final feed = _feed(name);
    final args = _args(feed);
    final running = _loads.remove(name);
    if (running != null) {
      if (running.refresh &&
          running.args.error == null &&
          args.error == null &&
          tramaEquals(running.args.values, args.values)) {
        _loads[name] = running;
        return running.done;
      }
      running.token.cancel();
    }
    final state = _read(name);
    final status = _status(state);
    final empty =
        _items(state).isEmpty &&
        (status == FeedStatus.idle ||
            status == FeedStatus.loading ||
            status == FeedStatus.error);
    return _start(
      feed,
      state,
      context,
      refresh: true,
      status: empty ? FeedStatus.loading : FeedStatus.refreshing,
      args: args,
    );
  }

  _Args _args(TramaFeed feed) {
    try {
      return (
        values: {
          for (final MapEntry(:key, :value) in feed.args.entries)
            key: _resolve(value, Evaluator.rootScope),
        },
        error: null,
      );
    } on ExpressionException catch (error) {
      return (values: null, error: error);
    }
  }

  /// The first page of [name] when the feed loads by itself and nothing
  /// was asked yet; a renderer calls it when a node bound to the feed
  /// shows up.
  void shown(String name, ActionContext context) {
    final feed = _feeds()[name];
    if (feed == null || !feed.autoload || _loads.containsKey(name)) return;
    if (_status(_read(name)) != FeedStatus.idle) return;
    unawaited(loadMore(name, context));
  }

  /// Cancels every load: the session was disposed or got another document.
  void reset() {
    for (final load in _loads.values) {
      load.token.cancel();
    }
    _loads.clear();
  }

  Future<void> _start(
    TramaFeed feed,
    Map<String, Object?> state,
    ActionContext context, {
    required bool refresh,
    required FeedStatus status,
    _Args? args,
  }) {
    final name = feed.name;
    final generation = (_generations[name] ?? 0) + 1;
    _generations[name] = generation;
    final load = _Load(generation, _token(), refresh, args ?? _args(feed));
    _loads[name] = load;
    _write(name, {...state, 'status': status.name, 'error': null});
    load.done = _run(feed, load, state, context, status).whenComplete(() {
      if (identical(_loads[name], load)) _loads.remove(name);
    });
    return load.done;
  }

  bool _stale(String name, _Load load) =>
      load.token.isCancelled || _generations[name] != load.generation;

  Future<void> _run(
    TramaFeed feed,
    _Load load,
    Map<String, Object?> before,
    ActionContext context,
    FeedStatus status,
  ) async {
    final name = feed.name;
    final from = load.refresh ? null : before['next'];
    final request = <String, Object?>{
      'cursor': feed.by == FeedPaging.cursor ? from : null,
      'page': feed.by == FeedPaging.page ? from ?? feed.firstPage : null,
      'offset': feed.by == FeedPaging.offset ? from ?? 0 : null,
      'pageSize': feed.pageSize,
    };
    final failure = load.args.error;
    if (failure != null) {
      _fail(name, status, {
        'type': 'expression',
        'message': failure.message,
        'data': null,
      });
      return;
    }
    final Object? result;
    try {
      final args = {...request, ...?load.args.values};
      result = await _runPage(feed.load, args, context, load.token);
    } on ActionException catch (error) {
      if (!_stale(name, load)) {
        _fail(name, status, {
          'type': error.type,
          'message': error.message,
          'data': error.data,
        });
      }
      return;
    } on ExpressionException catch (error) {
      if (!_stale(name, load)) {
        _fail(name, status, {
          'type': 'expression',
          'message': error.message,
          'data': null,
        });
      }
      return;
    }
    if (_stale(name, load)) return;
    final page = _page(result);
    if (page == null) {
      const type = 'feed';
      final message =
          'the action "${feed.load}" of the feed "$name" returned no '
          '"items": a page is {"items": [...]}'
          '${feed.by == FeedPaging.cursor ? ' with "next"' : ' or the list of items'}';
      _report(
        TramaError(kind: ErrorKind.action, message: message, source: name),
      );
      _fail(name, status, {'type': type, 'message': message, 'data': null});
      return;
    }
    _merge(feed, page, load.refresh ? null : _read(name), request);
  }

  _Page? _page(Object? result) {
    if (result is List<Object?>) {
      return _Page(result);
    }
    if (result is! Map) return null;
    final items = result['items'];
    if (items is! List<Object?>) return null;
    final hasMore = result['hasMore'];
    return _Page(
      items,
      next: result['next'],
      total: result['total'],
      hasMore: hasMore is bool ? hasMore : null,
    );
  }

  void _merge(
    TramaFeed feed,
    _Page page,
    Map<String, Object?>? current,
    Map<String, Object?> request,
  ) {
    final name = feed.name;
    final base = current == null ? const <Object?>[] : _items(current);
    final key = feed.key;
    final items = [...base];
    final repeated = <Object?>[];
    if (key == null) {
      items.addAll(page.items);
    } else {
      Object? keyOf(Object? item) {
        try {
          return _resolve(
            TramaExprValue(key),
            Evaluator.rootScope.child({'item': item}),
          );
        } on ExpressionException {
          return null;
        }
      }

      // Only texts, numbers and booleans identify an item; any other key
      // (null, a map) keeps the item.
      final seen = <Object?>{
        for (final item in base)
          if (keyOf(item) case final key? when tramaIsPrimitive(key)) key,
      };
      for (final item in page.items) {
        final id = keyOf(item);
        if (id != null && tramaIsPrimitive(id) && !seen.add(id)) {
          repeated.add(id);
        } else {
          items.add(item);
        }
      }
    }
    final received = page.items.length;
    final total = page.total ?? current?['total'];
    final Object? next;
    final bool end;
    switch (feed.by) {
      case FeedPaging.cursor:
        next = page.next;
        end = next == null || page.hasMore == false;
      case FeedPaging.page:
        next = (request['page']! as int) + 1;
        end = _endOf(page, received, feed.pageSize, total, items.length);
      case FeedPaging.offset:
        next = (request['offset']! as int) + received;
        end = _endOf(page, received, feed.pageSize, total, items.length);
    }
    _write(name, {
      'items': items,
      'status': FeedStatus.ready.name,
      'end': end,
      'error': null,
      'next': next,
      'total': total,
    });
    if (repeated.isNotEmpty) _duplicated(name, repeated);
  }

  static bool _endOf(
    _Page page,
    int received,
    int pageSize,
    Object? total,
    int loaded,
  ) {
    final hasMore = page.hasMore;
    if (hasMore != null) return !hasMore;
    if (total is num && loaded >= total) return true;
    return received < pageSize;
  }

  void _fail(String name, FeedStatus status, Map<String, Object?> error) {
    final state = _read(name);
    final next = switch (status) {
      FeedStatus.loadingMore => FeedStatus.moreError,
      FeedStatus.refreshing => FeedStatus.ready,
      _ => FeedStatus.error,
    };
    _write(name, {...state, 'status': next.name, 'error': error});
  }
}
