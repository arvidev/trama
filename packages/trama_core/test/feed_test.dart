import 'dart:async';

import 'package:test/test.dart';
import 'package:trama_core/renderer.dart';
import 'package:trama_core/testing.dart';

import 'support/legacy_catalog.dart';
import 'support/screen.dart';

Map<String, Object?> _expr(String source) => {r'$': source};

/// The page action of the tests: each call waits for a [Completer] the
/// test completes, with the arguments it got.
final class _Pages {
  final List<Map<String, Object?>> calls = [];
  final List<Completer<Object?>> pending = [];

  ActionDefinition get definition => ActionDefinition(
    const ActionSpec(
      'test.page',
      args: {'request': Prop(PropType.map)},
    ),
    (call) {
      calls.add(Map.of(call['request']! as Map<String, Object?>));
      final completer = Completer<Object?>();
      pending.add(completer);
      return completer.future;
    },
  );

  /// Answers the oldest call still waiting.
  Future<void> answer(Object? page) async {
    pending.removeAt(0).complete(page);
    await pumpEventQueue();
  }

  /// Fails the oldest call still waiting.
  Future<void> fail(String message, {String type = 'http'}) async {
    pending.removeAt(0).completeError(ActionException(message, type: type));
    await pumpEventQueue();
  }
}

Map<String, Object?> _doc({
  Map<String, Object?> feed = const {},
  Map<String, Object?> state = const {'filter': 'open'},
  Map<String, Object?> on = const {},
}) => {
  'sdui': 1,
  'id': 'ns/orders',
  'state': state,
  'feeds': {
    'orders': {
      'load': 'loadOrders',
      'by': 'cursor',
      'pageSize': 2,
      'key': 'item.id',
      'args': {'status': _expr('filter')},
      ...feed,
    },
  },
  'actions': {
    'loadOrders': [
      {
        'do': 'test.page',
        'request': {
          'cursor': _expr('cursor'),
          'page': _expr('page'),
          'offset': _expr('offset'),
          'pageSize': _expr('pageSize'),
          'status': _expr('status'),
        },
        'as': 'r',
      },
      {'do': 'return', 'value': _expr('r')},
    ],
  },
  'on': on,
  'root': {'type': 'box'},
};

final class _Feed {
  _Feed({
    Map<String, Object?> feed = const {},
    Map<String, Object?> state = const {'filter': 'open'},
    Map<String, Object?> on = const {},
  }) {
    screen = TestScreen(
      _doc(feed: feed, state: state, on: on),
      setup: (registry) => registry
        ..use(sdkActions)
        ..action(pages.definition)
        ..observer(observer),
    );
  }

  final pages = _Pages();
  final observer = RecordingObserver();
  late final TestScreen screen;

  TramaSession get session => screen.session;

  Map<String, Object?> get state => session.feedState('orders')!;

  Object? get status => state['status'];

  List<Object?> get ids => [
    for (final item in state['items']! as List<Object?>)
      (item! as Map<String, Object?>)['id'],
  ];
}

Map<String, Object?> _item(Object id) => {'id': id};

void main() {
  group('document', () {
    test('reads feeds with the defaults', () {
      final document = TramaDocument.parse({
        'sdui': 1,
        'actions': {'load': <Object?>[]},
        'feeds': {
          'orders': {'load': 'load', 'by': 'page'},
        },
        'root': {'type': 'box'},
      });
      final feed = document.feeds['orders']!;
      expect(feed.load, 'load');
      expect(feed.by, FeedPaging.page);
      expect(feed.pageSize, 20);
      expect(feed.firstPage, 1);
      expect(feed.autoload, isTrue);
      expect(feed.key, isNull);
    });

    void rejects(
      Map<String, Object?> feed,
      String path, {
      Map<String, Object?>? state,
    }) {
      expect(
        () => TramaDocument.parse({
          'sdui': 1,
          'state': state ?? const <String, Object?>{},
          'actions': {'load': <Object?>[]},
          'feeds': {'orders': feed},
          'root': {'type': 'box'},
        }),
        throwsA(
          isA<TramaFormatException>().having((e) => e.path, 'path', path),
        ),
      );
    }

    test('an invalid shape is a TramaFormatException with the path', () {
      rejects({'by': 'page'}, 'feeds.orders.load');
      rejects({'load': 'nope', 'by': 'page'}, 'feeds.orders.load');
      rejects({'load': 'load', 'by': 'pages'}, 'feeds.orders.by');
      rejects({
        'load': 'load',
        'by': 'page',
        'pageSize': 0,
      }, 'feeds.orders.pageSize');
      rejects({
        'load': 'load',
        'by': 'cursor',
        'firstPage': 0,
      }, 'feeds.orders.firstPage');
      rejects({
        'load': 'load',
        'by': 'page',
        'autoload': 'yes',
      }, 'feeds.orders.autoload');
      rejects({'load': 'load', 'by': 'page', 'size': 3}, 'feeds.orders.size');
      rejects({
        'load': 'load',
        'by': 'page',
        'args': {'cursor': 1},
      }, 'feeds.orders.args.cursor');
      rejects(
        {'load': 'load', 'by': 'page'},
        'feeds.orders',
        state: {'orders': <Object?>[]},
      );
    });

    test('the feed expressions go into visitExpressions', () {
      final document = TramaDocument.parse(_doc());
      final sources = <String>[];
      document.visitExpressions((expr) => sources.add(expr.source));
      expect(sources, containsAll(['item.id', 'filter']));
    });
  });

  group('session', () {
    test('the state starts empty and only the engine writes', () async {
      final feed = _Feed();
      expect(feed.state, TramaFeed.initialState);
      expect(feed.session.read('orders.status'), 'idle');
      expect(
        () => feed.session.write('orders.items', const <Object?>[]),
        throwsA(
          isA<ActionException>().having((e) => e.type, 'type', 'feed-readonly'),
        ),
      );
    });

    test('cursor: pages, next cursor, args and end', () async {
      final feed = _Feed();
      final first = feed.session.loadMore('orders');
      expect(feed.status, 'loading');
      expect(feed.pages.calls.single, {
        'cursor': null,
        'page': null,
        'offset': null,
        'pageSize': 2,
        'status': 'open',
      });
      await feed.pages.answer({
        'items': [_item(1), _item(2)],
        'next': 'c2',
      });
      await first;
      expect(feed.status, 'ready');
      expect(feed.ids, [1, 2]);
      expect(feed.state['next'], 'c2');
      expect(feed.state['end'], isFalse);

      final second = feed.session.loadMore('orders');
      expect(feed.status, 'loadingMore');
      expect(feed.pages.calls.last['cursor'], 'c2');
      await feed.pages.answer({
        'items': [_item(3)],
        'next': null,
      });
      await second;
      expect(feed.ids, [1, 2, 3]);
      expect(feed.state['end'], isTrue);

      await feed.session.loadMore('orders');
      expect(feed.pages.calls, hasLength(2));
    });

    test('page: firstPage, plain list and end by a short page', () async {
      final feed = _Feed(feed: {'by': 'page', 'firstPage': 0});
      unawaited(feed.session.loadMore('orders'));
      expect(feed.pages.calls.last['page'], 0);
      await feed.pages.answer([_item(1), _item(2)]);
      expect(feed.state['next'], 1);
      unawaited(feed.session.loadMore('orders'));
      expect(feed.pages.calls.last['page'], 1);
      await feed.pages.answer([_item(3)]);
      expect(feed.ids, [1, 2, 3]);
      expect(feed.state['end'], isTrue);
    });

    test('offset: total and hasMore decide the end', () async {
      final feed = _Feed(feed: {'by': 'offset'});
      unawaited(feed.session.loadMore('orders'));
      expect(feed.pages.calls.last['offset'], 0);
      await feed.pages.answer({
        'items': [_item(1), _item(2)],
        'total': 4,
      });
      expect(feed.state['total'], 4);
      unawaited(feed.session.loadMore('orders'));
      expect(feed.pages.calls.last['offset'], 2);
      await feed.pages.answer({
        'items': [_item(3), _item(4)],
      });
      expect(feed.state['end'], isTrue);

      final more = _Feed(feed: {'by': 'offset'});
      unawaited(more.session.loadMore('orders'));
      await more.pages.answer({
        'items': [_item(1)],
        'hasMore': true,
      });
      expect(more.state['end'], isFalse);
    });

    test('loadMore with a load in progress returns the same load', () async {
      final feed = _Feed();
      final first = feed.session.loadMore('orders');
      final again = feed.session.loadMore('orders');
      expect(feed.pages.calls, hasLength(1));
      await feed.pages.answer({
        'items': [_item(1)],
        'next': 'c2',
      });
      await Future.wait([first, again]);
      expect(feed.ids, [1]);
    });

    test('a repeated item is dropped by key and warns the observer', () async {
      final feed = _Feed();
      unawaited(feed.session.loadMore('orders'));
      await feed.pages.answer({
        'items': [_item(1), _item(2)],
        'next': 'c2',
      });
      unawaited(feed.session.loadMore('orders'));
      await feed.pages.answer({
        'items': [_item(2), _item(3)],
        'next': 'c3',
      });
      expect(feed.ids, [1, 2, 3]);
      final warning = feed.observer.of<FeedDuplicated>().single;
      expect(warning.feed, 'orders');
      expect(warning.keys, [2]);
      expect(warning.screen, 'ns/orders');
    });

    test('error on the first page: error, and loadMore tries again', () async {
      final feed = _Feed();
      unawaited(feed.session.loadMore('orders'));
      await feed.pages.fail('server down');
      expect(feed.status, 'error');
      expect(feed.state['error'], {
        'type': 'http',
        'message': 'server down',
        'data': null,
      });
      expect(feed.screen.errors, isEmpty);

      await feed.session.loadMore('orders', automatic: true);
      expect(feed.pages.calls, hasLength(1));

      unawaited(feed.session.loadMore('orders'));
      expect(feed.status, 'loading');
      expect(feed.state['error'], isNull);
      await feed.pages.answer({
        'items': [_item(1)],
        'next': null,
      });
      expect(feed.status, 'ready');
    });

    test('error on a later page: moreError keeps the items and the automatic '
        'one does not repeat', () async {
      final feed = _Feed();
      unawaited(feed.session.loadMore('orders'));
      await feed.pages.answer({
        'items': [_item(1), _item(2)],
        'next': 'c2',
      });
      unawaited(feed.session.loadMore('orders'));
      await feed.pages.fail('timeout', type: 'timeout');
      expect(feed.status, 'moreError');
      expect(feed.ids, [1, 2]);

      await feed.session.loadMore('orders', automatic: true);
      expect(feed.pages.calls, hasLength(2));

      unawaited(feed.session.loadMore('orders'));
      expect(feed.status, 'loadingMore');
      expect(feed.pages.calls.last['cursor'], 'c2');
    });

    test('refresh replaces the items when the page arrives', () async {
      final feed = _Feed();
      unawaited(feed.session.loadMore('orders'));
      await feed.pages.answer({
        'items': [_item(1), _item(2)],
        'next': 'c2',
      });
      final refresh = feed.session.refresh('orders');
      expect(feed.status, 'refreshing');
      expect(feed.ids, [1, 2]);
      expect(feed.pages.calls.last['cursor'], isNull);
      await feed.pages.answer({
        'items': [_item(9)],
        'next': 'n2',
      });
      await refresh;
      expect(feed.status, 'ready');
      expect(feed.ids, [9]);
      expect(feed.state['next'], 'n2');
    });

    test('refresh beats the load in progress and the old response is '
        'discarded', () async {
      final feed = _Feed();
      unawaited(feed.session.loadMore('orders'));
      await feed.pages.answer({
        'items': [_item(1), _item(2)],
        'next': 'c2',
      });
      final more = feed.session.loadMore('orders');
      final refresh = feed.session.refresh('orders');
      final joined = feed.session.refresh('orders');
      expect(feed.pages.calls, hasLength(3));
      await more;
      // The page of the cancelled loadMore arrives late and is dropped.
      await feed.pages.answer({
        'items': [_item(3)],
        'next': 'c3',
      });
      expect(feed.status, 'refreshing');
      await feed.pages.answer({
        'items': [_item(9)],
        'next': 'n2',
      });
      await Future.wait([refresh, joined]);
      expect(feed.ids, [9]);
      expect(feed.state['next'], 'n2');
    });

    test('refresh with other args (the filter changed) restarts instead of '
        'joining', () async {
      final feed = _Feed();
      final first = feed.session.refresh('orders');
      feed.session.write('filter', 'done');
      final second = feed.session.refresh('orders');
      expect(feed.pages.calls.map((call) => call['status']), [
        'open',
        'done',
      ]);
      await first;
      await feed.pages.answer({
        'items': [_item(1)],
        'next': null,
      });
      await feed.pages.answer({
        'items': [_item(2)],
        'next': null,
      });
      await second;
      expect(feed.ids, [2]);
    });

    test(
      'refresh with an error keeps the items and goes back to ready with error',
      () async {
        final feed = _Feed();
        unawaited(feed.session.loadMore('orders'));
        await feed.pages.answer({
          'items': [_item(1)],
          'next': 'c2',
        });
        unawaited(feed.session.refresh('orders'));
        await feed.pages.fail('offline', type: 'network');
        expect(feed.status, 'ready');
        expect(feed.ids, [1]);
        expect((feed.state['error']! as Map)['type'], 'network');
      },
    );

    test('showFeed loads only with autoload and when idle', () async {
      final feed = _Feed();
      feed.session.showFeed('orders');
      feed.session.showFeed('orders');
      expect(feed.pages.calls, hasLength(1));
      await feed.pages.answer({'items': <Object?>[], 'next': null});
      feed.session.showFeed('orders');
      expect(feed.pages.calls, hasLength(1));

      final manual = _Feed(feed: {'autoload': false});
      manual.session.showFeed('orders');
      expect(manual.pages.calls, isEmpty);
    });

    test('a response without items is an error of type feed', () async {
      final feed = _Feed();
      unawaited(feed.session.loadMore('orders'));
      await feed.pages.answer({'rows': <Object?>[]});
      expect(feed.status, 'error');
      expect((feed.state['error']! as Map)['type'], 'feed');
      expect(
        feed.screen.errors.single.message,
        contains('returned no "items"'),
      );
    });

    test(
      'dispose cancels the load; the late response does not write',
      () async {
        final feed = _Feed();
        unawaited(feed.session.loadMore('orders'));
        feed.session.dispose();
        await feed.pages.answer({
          'items': [_item(1)],
          'next': null,
        });
        expect(feed.status, 'loading');
        expect(feed.ids, isEmpty);
      },
    );

    test('replace puts the feeds back at the start', () async {
      final feed = _Feed();
      unawaited(feed.session.loadMore('orders'));
      await feed.pages.answer({
        'items': [_item(1)],
        'next': null,
      });
      feed.session.replace(TramaDocument.parse(_doc()), keepState: true);
      expect(feed.state, TramaFeed.initialState);
    });

    test('an unknown feed is an ActionException feed-unknown', () {
      final feed = _Feed();
      expect(
        () => feed.session.loadMore('nope'),
        throwsA(
          isA<ActionException>().having((e) => e.type, 'type', 'feed-unknown'),
        ),
      );
    });
  });

  group('actions', () {
    test('loadMore and refresh end with the page; set on the feed fails with '
        'feed-readonly', () async {
      final feed = _Feed(
        on: {
          'more': [
            {'do': 'loadMore', 'feed': 'orders'},
            {'do': 'set', 'path': 'done', 'value': true},
          ],
          'again': [
            {'do': 'refresh', 'feed': 'orders'},
          ],
          'write': [
            {
              'do': 'set',
              'path': 'orders.items',
              'value': <Object?>[],
              'onError': [
                {'do': 'set', 'path': 'failure', 'value': _expr('error.type')},
              ],
            },
          ],
        },
        state: {'filter': 'open', 'done': false, 'failure': null},
      );
      final more = feed.session.dispatch('more');
      await pumpEventQueue();
      expect(feed.screen.read('done'), isFalse);
      await feed.pages.answer({
        'items': [_item(1)],
        'next': 'c2',
      });
      await more;
      expect(feed.screen.read('done'), isTrue);

      final again = feed.session.dispatch('again');
      await pumpEventQueue();
      expect(feed.status, 'refreshing');
      await feed.pages.answer({
        'items': [_item(5)],
        'next': null,
      });
      await again;
      expect(feed.ids, [5]);

      await feed.session.dispatch('write');
      expect(feed.screen.read('failure'), 'feed-readonly');
    });
  });

  group('validation', () {
    List<String> codes(Map<String, Object?> json) => [
      for (final issue in tramaValidate(
        TramaDocument.parse({'sdui': 1, ...json}),
        TramaCatalog.merge([legacyCatalog, _pageCatalog]),
      ))
        issue.code,
    ];

    test(
      'the page action sees cursor, page, offset, pageSize and the args',
      () {
        expect(
          codes({
            ..._doc(),
            'root': {'type': 'box'},
          }),
          isEmpty,
        );
      },
    );

    test('feed-unknown e feed-readonly', () {
      final issues = codes({
        ..._doc(),
        'on': {
          'x': [
            {'do': 'loadMore', 'feed': 'nope'},
            {'do': 'refresh', 'feed': 'orders'},
            {'do': 'set', 'path': 'orders.items', 'value': <Object?>[]},
          ],
        },
        'root': {'type': 'box'},
      });
      expect(issues, ['feed-unknown', 'feed-readonly']);
    });

    test('the feed state is known in expressions', () {
      expect(
        codes({
          ..._doc(),
          'root': {
            'type': 'text',
            'text': _expr(r"'${len(orders.items)} ${orders.status}'"),
          },
        }),
        isEmpty,
      );
    });
  });
}

final _pageCatalog = TramaCatalog(
  actions: [
    const ActionSpec('test.page', args: {'request': const Prop(PropType.map)}),
  ],
);
